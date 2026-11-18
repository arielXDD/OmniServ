// Package ratelimit limita intentos por cuenta, dispositivo e IP en los endpoints
// sensibles (login, MFA, PIN, pairing, activación). Hallazgo M1, tarea F1.6.
//
// Usa Redis (contadores compartidos entre instancias de la API) con ventana fija.
// Si Redis falla, cae a un contador en memoria para no quedar sin protección.
package ratelimit

import (
	"bytes"
	"context"
	"crypto/sha256"
	"encoding/hex"
	"encoding/json"
	"fmt"
	"io"
	"net/http"
	"strings"
	"sync"
	"time"

	"github.com/labstack/echo/v5"
	"github.com/redis/go-redis/v9"
	"go.uber.org/zap"
)

// Limiter cuenta un intento en `key` y dice si todavía está dentro del límite.
type Limiter interface {
	Allow(ctx context.Context, key string, limit int, window time.Duration) (ok bool, retryAfter time.Duration, err error)
}

// ─── Redis ────────────────────────────────────────────────────────────────────

// INCR + PEXPIRE atómico: la ventana empieza con el primer intento.
var incrScript = redis.NewScript(`
local c = redis.call('INCR', KEYS[1])
if c == 1 then redis.call('PEXPIRE', KEYS[1], ARGV[1]) end
local ttl = redis.call('PTTL', KEYS[1])
if ttl < 0 then redis.call('PEXPIRE', KEYS[1], ARGV[1]); ttl = tonumber(ARGV[1]) end
return {c, ttl}
`)

// RedisLimiter guarda los contadores en Redis con prefijo "rl:".
type RedisLimiter struct {
	client   redis.Scripter
	fallback *MemoryLimiter
	log      *zap.Logger
}

// NewRedis crea el limitador; si Redis devuelve error, usa el contador en memoria.
func NewRedis(client redis.Scripter, log *zap.Logger) *RedisLimiter {
	return &RedisLimiter{client: client, fallback: NewMemory(), log: log}
}

func (r *RedisLimiter) Allow(ctx context.Context, key string, limit int, window time.Duration) (bool, time.Duration, error) {
	res, err := incrScript.Run(ctx, r.client, []string{"rl:" + key}, window.Milliseconds()).Int64Slice()
	if err != nil || len(res) != 2 {
		r.log.Error("rate limit: Redis no disponible, usando contador en memoria", zap.Error(err))
		return r.fallback.Allow(ctx, key, limit, window)
	}
	if res[0] > int64(limit) {
		return false, time.Duration(res[1]) * time.Millisecond, nil
	}
	return true, 0, nil
}

// ─── Memoria (desarrollo sin Redis y respaldo) ────────────────────────────────

type memEntry struct {
	count int
	reset time.Time
}

// MemoryLimiter es un contador de ventana fija en memoria (solo una instancia).
type MemoryLimiter struct {
	mu      sync.Mutex
	entries map[string]*memEntry
	now     func() time.Time
}

func NewMemory() *MemoryLimiter {
	return &MemoryLimiter{entries: map[string]*memEntry{}, now: time.Now}
}

func (m *MemoryLimiter) Allow(_ context.Context, key string, limit int, window time.Duration) (bool, time.Duration, error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	now := m.now()
	e, ok := m.entries[key]
	if !ok || now.After(e.reset) {
		e = &memEntry{reset: now.Add(window)}
		m.entries[key] = e
		if len(m.entries) > 100000 { // limpieza simple para no crecer sin límite
			for k, v := range m.entries {
				if now.After(v.reset) {
					delete(m.entries, k)
				}
			}
		}
	}
	e.count++
	if e.count > limit {
		return false, e.reset.Sub(now), nil
	}
	return true, 0, nil
}

// ─── Reglas y middleware ──────────────────────────────────────────────────────

// Rule limita `Limit` intentos por `Window` para el valor que devuelve Key.
// Si Key devuelve "", la regla no aplica a esa petición.
type Rule struct {
	Name   string
	Limit  int
	Window time.Duration
	Key    func(c *echo.Context) string
}

// Middleware aplica todas las reglas; basta con que una se exceda para responder 429.
func Middleware(l Limiter, log *zap.Logger, scope string, rules ...Rule) echo.MiddlewareFunc {
	return func(next echo.HandlerFunc) echo.HandlerFunc {
		return func(c *echo.Context) error {
			for _, r := range rules {
				v := r.Key(c)
				if v == "" {
					continue
				}
				key := fmt.Sprintf("%s:%s:%s", scope, r.Name, hashKey(v))
				ok, retry, err := l.Allow(c.Request().Context(), key, r.Limit, r.Window)
				if err != nil {
					log.Error("rate limit", zap.Error(err))
					continue
				}
				if !ok {
					log.Warn("SECURITY_RATE_LIMIT: demasiados intentos",
						zap.String("scope", scope),
						zap.String("rule", r.Name),
						zap.String("ip", c.RealIP()),
					)
					secs := int(retry.Seconds()) + 1
					c.Response().Header().Set("Retry-After", fmt.Sprintf("%d", secs))
					return echo.NewHTTPError(http.StatusTooManyRequests, "demasiados intentos; espere antes de volver a intentar")
				}
			}
			return next(c)
		}
	}
}

// hashKey evita guardar emails o tokens en claro en Redis.
func hashKey(v string) string {
	h := sha256.Sum256([]byte(v))
	return hex.EncodeToString(h[:12])
}

// ─── Extractores de claves ────────────────────────────────────────────────────

// ByIP usa la IP del cliente (ya resuelta por el IPExtractor de confianza).
func ByIP(c *echo.Context) string { return c.RealIP() }

// ByContext usa un valor del contexto de Echo (p. ej. user_id o device_id del token).
func ByContext(name string) func(*echo.Context) string {
	return func(c *echo.Context) string {
		v, _ := c.Get(name).(string)
		return v
	}
}

// ByJSONField lee un campo del body JSON sin consumirlo (el handler lo vuelve a leer).
// Los valores se normalizan (minúsculas, sin espacios) para que "A@x.com " cuente
// igual que "a@x.com".
func ByJSONField(field string) func(*echo.Context) string {
	return func(c *echo.Context) string {
		body := peekBody(c)
		if len(body) == 0 {
			return ""
		}
		var m map[string]interface{}
		if json.Unmarshal(body, &m) != nil {
			return ""
		}
		s, _ := m[field].(string)
		return strings.ToLower(strings.TrimSpace(s))
	}
}

// peekBody lee el body (máx. 64 KiB) y lo repone para el siguiente lector.
func peekBody(c *echo.Context) []byte {
	req := c.Request()
	if req.Body == nil {
		return nil
	}
	if cached, ok := c.Get("ratelimit.body").([]byte); ok {
		req.Body = io.NopCloser(bytes.NewReader(cached))
		return cached
	}
	b, err := io.ReadAll(io.LimitReader(req.Body, 64<<10))
	_ = req.Body.Close()
	if err != nil {
		b = nil
	}
	c.Set("ratelimit.body", b)
	req.Body = io.NopCloser(bytes.NewReader(b))
	return b
}
