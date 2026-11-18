package ratelimit

import (
	"context"
	"io"
	"net/http"
	"net/http/httptest"
	"os"
	"strings"
	"testing"
	"time"

	"github.com/google/uuid"
	"github.com/labstack/echo/v5"
	"github.com/redis/go-redis/v9"
	"go.uber.org/zap"
)

func TestMemoryLimiter_VentanaFija(t *testing.T) {
	m := NewMemory()
	now := time.Unix(1000, 0)
	m.now = func() time.Time { return now }
	for i := 1; i <= 3; i++ {
		if ok, _, _ := m.Allow(context.Background(), "k", 3, time.Minute); !ok {
			t.Fatalf("intento %d rechazado", i)
		}
	}
	ok, retry, _ := m.Allow(context.Background(), "k", 3, time.Minute)
	if ok || retry <= 0 {
		t.Fatalf("4.º intento aceptado (retry=%v)", retry)
	}
	if ok, _, _ := m.Allow(context.Background(), "otra", 3, time.Minute); !ok {
		t.Fatal("las claves deben ser independientes")
	}
	now = now.Add(61 * time.Second)
	if ok, _, _ := m.Allow(context.Background(), "k", 3, time.Minute); !ok {
		t.Fatal("la ventana debería haberse reiniciado")
	}
}

// Simula /auth/login: límite por cuenta leído del body, que el handler debe poder volver a leer.
func TestMiddleware_PorCuentaYBodyIntacto(t *testing.T) {
	e := echo.New()
	mw := Middleware(NewMemory(), zap.NewNop(), "login",
		Rule{Name: "cuenta", Limit: 2, Window: time.Minute, Key: ByJSONField("email")})
	var seen string
	h := mw(func(c *echo.Context) error {
		b, _ := io.ReadAll(c.Request().Body)
		seen = string(b)
		return c.NoContent(http.StatusOK)
	})
	call := func(body, ip string) int {
		req := httptest.NewRequest(http.MethodPost, "/", strings.NewReader(body))
		req.RemoteAddr = ip + ":1234"
		rec := httptest.NewRecorder()
		err := h(e.NewContext(req, rec))
		if he, ok := err.(*echo.HTTPError); ok {
			if rec.Header().Get("Retry-After") == "" {
				t.Error("falta Retry-After")
			}
			return he.Code
		}
		return rec.Code
	}
	body := `{"email":"Victima@Demo.com","password":"x"}`
	if call(body, "1.1.1.1") != 200 || seen != body {
		t.Fatalf("el handler no recibió el body intacto: %q", seen)
	}
	// Otra IP y el email con otro formato cuentan para la misma cuenta.
	if call(`{"email":" victima@demo.com ","password":"y"}`, "2.2.2.2") != 200 {
		t.Fatal("2.º intento rechazado")
	}
	if got := call(body, "3.3.3.3"); got != http.StatusTooManyRequests {
		t.Fatalf("3.er intento a la misma cuenta: %d, se esperaba 429", got)
	}
	if call(`{"email":"otra@demo.com"}`, "3.3.3.3") != 200 {
		t.Fatal("otra cuenta no debería estar limitada")
	}
}

func TestMiddleware_ClaveVaciaNoAplica(t *testing.T) {
	e := echo.New()
	mw := Middleware(NewMemory(), zap.NewNop(), "pin",
		Rule{Name: "dispositivo", Limit: 1, Window: time.Minute, Key: ByContext("device_id")})
	h := mw(func(c *echo.Context) error { return c.NoContent(200) })
	for i := 0; i < 3; i++ {
		req := httptest.NewRequest(http.MethodPost, "/", nil)
		if err := h(e.NewContext(req, httptest.NewRecorder())); err != nil {
			t.Fatalf("sin device_id la regla no debe aplicar: %v", err)
		}
	}
}

func TestHashKeyNoContieneValor(t *testing.T) {
	if k := hashKey("victima@demo.com"); strings.Contains(k, "victima") || len(k) != 24 {
		t.Fatalf("clave inesperada: %s", k)
	}
}

// Con Redis local (OMNISERV_INTEGRATION=1): contadores compartidos y expiración.
func TestRedisLimiter(t *testing.T) {
	if os.Getenv("OMNISERV_INTEGRATION") != "1" {
		t.Skip("OMNISERV_INTEGRATION=1 para probar contra Redis")
	}
	pw := os.Getenv("REDIS_PASSWORD")
	if pw == "" {
		pw = "redis_dev_password"
	}
	addr := os.Getenv("REDIS_ADDR")
	if addr == "" {
		addr = "127.0.0.1:6379"
	}
	rdb := redis.NewClient(&redis.Options{Addr: addr, Password: pw})
	defer rdb.Close()
	if err := rdb.Ping(context.Background()).Err(); err != nil {
		t.Fatalf("Redis no disponible: %v", err)
	}
	l := NewRedis(rdb, zap.NewNop())
	key := "test:" + uuid.NewString()
	ctx := context.Background()
	for i := 1; i <= 3; i++ {
		if ok, _, err := l.Allow(ctx, key, 3, 2*time.Second); !ok || err != nil {
			t.Fatalf("intento %d rechazado: %v", i, err)
		}
	}
	ok, retry, _ := l.Allow(ctx, key, 3, 2*time.Second)
	if ok || retry <= 0 || retry > 2*time.Second {
		t.Fatalf("4.º intento: ok=%v retry=%v", ok, retry)
	}
	// Otra instancia de la API (otro limitador) ve el mismo contador.
	if ok, _, _ := NewRedis(rdb, zap.NewNop()).Allow(ctx, key, 3, 2*time.Second); ok {
		t.Fatal("el contador no se comparte entre instancias")
	}
	time.Sleep(2100 * time.Millisecond)
	if ok, _, _ := l.Allow(ctx, key, 3, 2*time.Second); !ok {
		t.Fatal("la ventana no expiró en Redis")
	}
	if ttl := rdb.PTTL(ctx, "rl:"+key).Val(); ttl <= 0 {
		t.Fatalf("la clave debe tener expiración, PTTL=%v", ttl)
	}
}
