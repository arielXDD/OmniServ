package billing

import (
	"context"
	"crypto/hmac"
	"crypto/rand"
	"crypto/sha256"
	"encoding/hex"
	"errors"
	"fmt"
	"math/big"
	"net/http"
	"net/mail"
	"net/url"
	"strings"
	"time"
	"unicode"

	"github.com/jackc/pgx/v5"
	"github.com/labstack/echo/v5"
	"go.uber.org/zap"

	"github.com/ariel/omniserv-api/internal/platform/db"
	"github.com/ariel/omniserv-api/internal/platform/ratelimit"
)

// "Mi cuenta" de la web pública: entrar sin contraseña con un código de 6 dígitos
// que llega al correo. La sesión es una cookie HttpOnly + SameSite=Strict con un
// token aleatorio; en la base solo quedan los hashes del código y del token.

const (
	accountCookie  = "omni_cuenta"
	accountPath    = "/api/v1/cuenta"
	loginCodeTTL   = 10 * time.Minute
	accountSession = 7 * 24 * time.Hour
	maxEmailLength = 120
	accountNameMin = 2
	accountNameMax = 80
)

type AccountOptions struct {
	Pool      *db.Pool
	Pepper    string
	Mail      Mailer
	PublicURL string
	// Development: cookie sin Secure (http://localhost) y, si no hay SMTP,
	// el código vuelve en la respuesta para poder probar.
	Development bool
	Log         *zap.Logger
	// Destino DNS para dominios propios: IP del servidor (registro A) y host para el CNAME de www.
	DNSIP     string
	DNSTarget string
}

type Account struct {
	pool   *db.Pool
	key    []byte
	mail   Mailer
	origin string
	dev    bool
	log    *zap.Logger

	// D.38: pagar desde la sesión de "Mi cuenta" (EnableCheckout).
	billing *Service

	checker   *domainChecker
	lookupTXT func(ctx context.Context, name string) ([]string, error)
	dnsIP     string
	dnsTarget string
}

func NewAccount(opt AccountOptions) *Account {
	key := opt.Pepper
	if key == "" {
		key = devSealKey
	}
	log := opt.Log
	if log == nil {
		log = zap.NewNop()
	}
	return &Account{
		pool: opt.Pool, key: []byte("cuenta:" + key), mail: opt.Mail,
		origin: originOf(opt.PublicURL), dev: opt.Development, log: log.Named("cuenta"),
		checker: newDomainChecker(), lookupTXT: defaultLookupTXT,
		dnsIP: orDefault(opt.DNSIP, "IP-DEL-SERVIDOR"), dnsTarget: orDefault(opt.DNSTarget, "sitios.omniserv.mx"),
	}
}

func (a *Account) RegisterRoutes(g *echo.Group, rl ratelimit.Limiter) {
	codeLim := ratelimit.Middleware(rl, a.log, "cuenta_codigo",
		ratelimit.Rule{Name: "ip", Limit: 10, Window: 15 * time.Minute, Key: ratelimit.ByIP},
		ratelimit.Rule{Name: "email", Limit: 5, Window: time.Hour, Key: ratelimit.ByJSONField("email")})
	loginLim := ratelimit.Middleware(rl, a.log, "cuenta_entrar",
		ratelimit.Rule{Name: "ip", Limit: 30, Window: 15 * time.Minute, Key: ratelimit.ByIP},
		ratelimit.Rule{Name: "email", Limit: 10, Window: 15 * time.Minute, Key: ratelimit.ByJSONField("email")})
	readLim := ratelimit.Middleware(rl, a.log, "cuenta_perfil",
		ratelimit.Rule{Name: "ip", Limit: 120, Window: time.Minute, Key: ratelimit.ByIP})

	cg := g.Group("/cuenta", a.sameOrigin, noStore)
	cg.POST("/codigo", a.handleRequestCode, codeLim)
	cg.POST("/entrar", a.handleVerify, loginLim)
	cg.GET("/perfil", a.handleProfile, readLim)
	cg.PATCH("/perfil", a.handleRename, readLim)
	cg.POST("/salir", a.handleLogout, readLim)
	if a.billing != nil {
		payLimit := 10
		if a.dev {
			payLimit = 200 // pago simulado: se prueba muchas veces seguidas
		}
		payLim := ratelimit.Middleware(rl, a.log, "cuenta_pagar",
			ratelimit.Rule{Name: "ip", Limit: payLimit, Window: 15 * time.Minute, Key: ratelimit.ByIP})
		cg.POST("/pagar", a.handlePay, payLim)
	}
	a.registerDomainRoutes(g, cg, rl)
}

func orDefault(v, def string) string {
	if strings.TrimSpace(v) == "" {
		return def
	}
	return strings.TrimSpace(v)
}

// sameOrigin rechaza peticiones que cambian algo desde otro sitio (CSRF), además de SameSite=Strict.
func (a *Account) sameOrigin(next echo.HandlerFunc) echo.HandlerFunc {
	return func(c *echo.Context) error {
		if c.Request().Method == http.MethodGet {
			return next(c)
		}
		o := c.Request().Header.Get("Origin")
		if o == "" || o == a.origin || (a.dev && isLocalOrigin(o)) {
			return next(c)
		}
		a.log.Warn("SECURITY_CUENTA: origen no permitido", zap.String("origin", o), zap.String("ip", c.RealIP()))
		return echo.NewHTTPError(http.StatusForbidden, "origen no permitido")
	}
}

func noStore(next echo.HandlerFunc) echo.HandlerFunc {
	return func(c *echo.Context) error {
		c.Response().Header().Set("Cache-Control", "no-store")
		return next(c)
	}
}

type codeReq struct {
	Email string `json:"email"`
	Name  string `json:"name"`
}

func (a *Account) handleRequestCode(c *echo.Context) error {
	var req codeReq
	if err := c.Bind(&req); err != nil {
		return echo.NewHTTPError(http.StatusBadRequest, "datos inválidos")
	}
	email, err := cleanEmail(req.Email)
	if err != nil {
		return echo.NewHTTPError(http.StatusBadRequest, err.Error())
	}
	name := strings.TrimSpace(req.Name)
	if name != "" {
		if name, err = cleanName(name); err != nil {
			return echo.NewHTTPError(http.StatusBadRequest, err.Error())
		}
	}
	if a.mail == nil && !a.dev {
		return echo.NewHTTPError(http.StatusServiceUnavailable, "el envío de correos no está configurado")
	}
	code, err := sixDigits()
	if err != nil {
		return echo.NewHTTPError(http.StatusInternalServerError, "no se pudo enviar el código")
	}
	ctx := c.Request().Context()
	err = a.pool.WithNoTenant(ctx, func(tx pgx.Tx) error {
		_, err := tx.Exec(ctx, `SELECT buyer_request_code($1, $2, $3, $4)`,
			email, name, a.codeHash(email, code), int(loginCodeTTL.Seconds()))
		return err
	})
	if err != nil {
		a.log.Error("guardar código", zap.Error(err))
		return echo.NewHTTPError(http.StatusInternalServerError, "no se pudo enviar el código")
	}
	// Misma respuesta exista o no la cuenta: no revela qué correos están registrados.
	out := map[string]any{"status": "sent"}
	if a.mail != nil {
		if err := a.mail.SendLoginCode(ctx, email, code); err != nil {
			a.log.Error("enviar código", zap.Error(err))
			return echo.NewHTTPError(http.StatusBadGateway, "no se pudo enviar el correo; intenta de nuevo")
		}
	} else {
		// Solo desarrollo sin SMTP (producción ya respondió 503 arriba).
		a.log.Info("código de acceso (solo desarrollo)", zap.String("email", email), zap.String("code", code))
		out["dev_code"] = code
	}
	return c.JSON(http.StatusOK, out)
}

type verifyReq struct {
	Email string `json:"email"`
	Code  string `json:"code"`
}

func (a *Account) handleVerify(c *echo.Context) error {
	var req verifyReq
	if err := c.Bind(&req); err != nil {
		return echo.NewHTTPError(http.StatusBadRequest, "datos inválidos")
	}
	email, err := cleanEmail(req.Email)
	code := strings.TrimSpace(req.Code)
	if err != nil || len(code) != 6 || strings.Trim(code, "0123456789") != "" {
		return echo.NewHTTPError(http.StatusBadRequest, "el código son 6 números")
	}
	token, err := newToken()
	if err != nil {
		return echo.NewHTTPError(http.StatusInternalServerError, "no se pudo entrar")
	}
	ctx := c.Request().Context()
	var status string
	err = a.pool.WithNoTenant(ctx, func(tx pgx.Tx) error {
		return tx.QueryRow(ctx, `SELECT buyer_verify_code($1, $2, $3, $4)`,
			email, a.codeHash(email, code), claimHash(token), int(accountSession.Seconds())).Scan(&status)
	})
	if err != nil {
		a.log.Error("verificar código", zap.Error(err))
		return echo.NewHTTPError(http.StatusInternalServerError, "no se pudo entrar")
	}
	switch status {
	case "ok":
	case "locked":
		a.log.Warn("SECURITY_CUENTA: código bloqueado por intentos", zap.String("ip", c.RealIP()))
		return echo.NewHTTPError(http.StatusUnauthorized, "demasiados intentos con este código; pide uno nuevo")
	default:
		return echo.NewHTTPError(http.StatusUnauthorized, "el código no es válido o ya venció")
	}
	a.setCookie(c, token, int(accountSession.Seconds()))
	return a.writeProfile(c, claimHash(token))
}

func (a *Account) handleProfile(c *echo.Context) error {
	th, ok := a.tokenHash(c)
	if !ok {
		return echo.NewHTTPError(http.StatusUnauthorized, "inicia sesión")
	}
	return a.writeProfile(c, th)
}

type renameReq struct {
	Name string `json:"name"`
}

func (a *Account) handleRename(c *echo.Context) error {
	th, ok := a.tokenHash(c)
	if !ok {
		return echo.NewHTTPError(http.StatusUnauthorized, "inicia sesión")
	}
	var req renameReq
	if err := c.Bind(&req); err != nil {
		return echo.NewHTTPError(http.StatusBadRequest, "datos inválidos")
	}
	name, err := cleanName(req.Name)
	if err != nil {
		return echo.NewHTTPError(http.StatusBadRequest, err.Error())
	}
	ctx := c.Request().Context()
	var updated bool
	err = a.pool.WithNoTenant(ctx, func(tx pgx.Tx) error {
		return tx.QueryRow(ctx, `SELECT buyer_update_name($1, $2)`, th, name).Scan(&updated)
	})
	if err != nil {
		a.log.Error("cambiar nombre", zap.Error(err))
		return echo.NewHTTPError(http.StatusInternalServerError, "no se pudo guardar")
	}
	if !updated {
		a.clearCookie(c)
		return echo.NewHTTPError(http.StatusUnauthorized, "inicia sesión")
	}
	return a.writeProfile(c, th)
}

type logoutReq struct {
	All bool `json:"todas"`
}

func (a *Account) handleLogout(c *echo.Context) error {
	var req logoutReq
	_ = c.Bind(&req)
	if th, ok := a.tokenHash(c); ok {
		ctx := c.Request().Context()
		err := a.pool.WithNoTenant(ctx, func(tx pgx.Tx) error {
			_, err := tx.Exec(ctx, `SELECT buyer_logout($1, $2)`, th, req.All)
			return err
		})
		if err != nil {
			a.log.Error("cerrar sesión", zap.Error(err))
		}
	}
	a.clearCookie(c)
	return c.NoContent(http.StatusNoContent)
}

type accountOrder struct {
	ID           string     `json:"id"`
	BusinessName string     `json:"business_name"`
	Billing      string     `json:"billing"`
	ScaleTier    string     `json:"scale_tier"`
	Users        int        `json:"users"`
	Branches     int        `json:"branches"`
	ServiceIDs   []string   `json:"service_ids"`
	VerticalID   string     `json:"vertical_id"`
	AmountCents  int        `json:"amount_cents"`
	Status       string     `json:"status"`
	CreatedAt    time.Time  `json:"created_at"`
	PaidAt       *time.Time `json:"paid_at"`
	Slug         string     `json:"slug"`
}

func (a *Account) writeProfile(c *echo.Context, th string) error {
	ctx := c.Request().Context()
	var email, name string
	var since time.Time
	orders := []accountOrder{}
	found := false
	err := a.pool.WithNoTenant(ctx, func(tx pgx.Tx) error {
		err := tx.QueryRow(ctx, `SELECT email, name, created_at FROM buyer_session($1)`, th).Scan(&email, &name, &since)
		if errors.Is(err, pgx.ErrNoRows) {
			return nil
		}
		if err != nil {
			return err
		}
		found = true
		rows, err := tx.Query(ctx, `
			SELECT id::text, business_name, billing_period, scale_tier, users_count, branches_count,
			       service_ids, COALESCE(vertical_id, ''), amount_cents, status, created_at, paid_at, COALESCE(slug, '')
			FROM buyer_orders($1)`, th)
		if err != nil {
			return err
		}
		defer rows.Close()
		for rows.Next() {
			var o accountOrder
			if err := rows.Scan(&o.ID, &o.BusinessName, &o.Billing, &o.ScaleTier, &o.Users, &o.Branches,
				&o.ServiceIDs, &o.VerticalID, &o.AmountCents, &o.Status, &o.CreatedAt, &o.PaidAt, &o.Slug); err != nil {
				return err
			}
			orders = append(orders, o)
		}
		return rows.Err()
	})
	if err != nil {
		a.log.Error("leer perfil", zap.Error(err))
		return echo.NewHTTPError(http.StatusInternalServerError, "no se pudo cargar tu cuenta")
	}
	if !found {
		a.clearCookie(c)
		return echo.NewHTTPError(http.StatusUnauthorized, "inicia sesión")
	}
	return c.JSON(http.StatusOK, map[string]any{
		"email": email, "name": name, "created_at": since, "orders": orders,
	})
}

// EnableCheckout permite pagar desde la sesión (D.38). Va antes de RegisterRoutes.
func (a *Account) EnableCheckout(s *Service) { a.billing = s }

// POST /cuenta/pagar — inicia el pago de un plan con la sesión de "Mi cuenta". El correo
// del dueño del negocio es siempre el de la sesión: así el mismo correo entra después a
// "Mi cuenta", al punto de venta y al .exe con un código, sin depender de una contraseña.
func (a *Account) handlePay(c *echo.Context) error {
	th, ok := a.tokenHash(c)
	if !ok {
		return echo.NewHTTPError(http.StatusUnauthorized, "inicia sesión para pagar")
	}
	var req checkoutReq
	if err := c.Bind(&req); err != nil {
		return echo.NewHTTPError(http.StatusBadRequest, "datos inválidos")
	}
	ctx := c.Request().Context()
	var email, name string
	err := a.pool.WithNoTenant(ctx, func(tx pgx.Tx) error {
		return tx.QueryRow(ctx, `SELECT email, name FROM buyer_session($1)`, th).Scan(&email, &name)
	})
	if errors.Is(err, pgx.ErrNoRows) {
		a.clearCookie(c)
		return echo.NewHTTPError(http.StatusUnauthorized, "tu sesión venció: vuelve a entrar")
	}
	if err != nil {
		a.log.Error("leer sesión para pagar", zap.Error(err))
		return echo.NewHTTPError(http.StatusInternalServerError, "no se pudo iniciar el pago")
	}
	req.Email = email
	if strings.TrimSpace(req.OwnerName) == "" {
		req.OwnerName = name
	}
	res, err := a.billing.Checkout(ctx, req)
	if err != nil {
		return err
	}
	return c.JSON(http.StatusCreated, res)
}

func (a *Account) tokenHash(c *echo.Context) (string, bool) {
	ck, err := c.Cookie(accountCookie)
	if err != nil || len(ck.Value) != 64 {
		return "", false
	}
	return claimHash(ck.Value), true
}

func (a *Account) setCookie(c *echo.Context, value string, maxAge int) {
	c.SetCookie(&http.Cookie{
		Name: accountCookie, Value: value, Path: accountPath, MaxAge: maxAge,
		HttpOnly: true, Secure: !a.dev, SameSite: http.SameSiteStrictMode,
	})
}

func (a *Account) clearCookie(c *echo.Context) { a.setCookie(c, "", -1) }

func (a *Account) codeHash(email, code string) string {
	m := hmac.New(sha256.New, a.key)
	m.Write([]byte(email + "|" + code))
	return hex.EncodeToString(m.Sum(nil))
}

func sixDigits() (string, error) {
	n, err := rand.Int(rand.Reader, big.NewInt(1_000_000))
	if err != nil {
		return "", err
	}
	return fmt.Sprintf("%06d", n.Int64()), nil
}

// cleanEmail exige una dirección sola ("a@b.com"), sin nombre ni saltos de línea.
func cleanEmail(v string) (string, error) {
	email := strings.ToLower(strings.TrimSpace(v))
	addr, err := mail.ParseAddress(email)
	if err != nil || addr.Address != email || len(email) > maxEmailLength || !strings.Contains(email, ".") {
		return "", fmt.Errorf("escribe un correo válido")
	}
	return email, nil
}

func cleanName(v string) (string, error) {
	name := strings.Join(strings.Fields(v), " ")
	n := len([]rune(name))
	if n < accountNameMin || n > accountNameMax {
		return "", fmt.Errorf("el nombre debe tener entre %d y %d caracteres", accountNameMin, accountNameMax)
	}
	for _, r := range name {
		if unicode.IsControl(r) || strings.ContainsRune("<>", r) {
			return "", fmt.Errorf("el nombre tiene caracteres no permitidos")
		}
	}
	return name, nil
}

func originOf(raw string) string {
	u, err := url.Parse(strings.TrimSpace(raw))
	if err != nil || u.Scheme == "" || u.Host == "" {
		return ""
	}
	return u.Scheme + "://" + u.Host
}

func isLocalOrigin(o string) bool {
	u, err := url.Parse(o)
	if err != nil {
		return false
	}
	h := u.Hostname()
	return h == "localhost" || h == "127.0.0.1"
}
