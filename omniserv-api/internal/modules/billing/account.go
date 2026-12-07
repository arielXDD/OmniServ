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
	"golang.org/x/crypto/bcrypt"

	"github.com/ariel/omniserv-api/internal/modules/activation"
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
	cg.POST("/login", a.handlePasswordLogin, loginLim)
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
		cg.POST("/clave", a.handleNewKey, payLim)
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
	// Password: al registrarse o al recuperar el acceso. Se aplica cuando se verifica el código.
	Password string `json:"password"`
}

// Contraseñas de "Mi cuenta" y del negocio: 8 a 72 caracteres (límite de bcrypt).
func validAccountPassword(pw string) string {
	if len(pw) < 8 {
		return "la contraseña debe tener al menos 8 caracteres"
	}
	if len(pw) > 72 {
		return "la contraseña es demasiado larga (máximo 72 caracteres)"
	}
	return ""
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
	var pwHash *string
	if req.Password != "" {
		if msg := validAccountPassword(req.Password); msg != "" {
			return echo.NewHTTPError(http.StatusBadRequest, msg)
		}
		h, err := bcrypt.GenerateFromPassword([]byte(req.Password), 12)
		if err != nil {
			return echo.NewHTTPError(http.StatusInternalServerError, "no se pudo enviar el código")
		}
		hs := string(h)
		pwHash = &hs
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
		_, err := tx.Exec(ctx, `SELECT buyer_request_code_pw($1, $2, $3, $4, $5)`,
			email, name, a.codeHash(email, code), int(loginCodeTTL.Seconds()), pwHash)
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

type passwordLoginReq struct {
	Email    string `json:"email"`
	Password string `json:"password"`
}

// Hash de relleno: con un correo sin contraseña se compara igual (mismo tiempo de respuesta).
var dummyAccountHash, _ = bcrypt.GenerateFromPassword([]byte("omniserv-relleno-sin-cuenta"), 12)

// POST /cuenta/login — entrar a "Mi cuenta" con correo y contraseña.
func (a *Account) handlePasswordLogin(c *echo.Context) error {
	var req passwordLoginReq
	if err := c.Bind(&req); err != nil {
		return echo.NewHTTPError(http.StatusBadRequest, "datos inválidos")
	}
	email, err := cleanEmail(req.Email)
	if err != nil || req.Password == "" || len(req.Password) > 72 {
		return echo.NewHTTPError(http.StatusBadRequest, "escribe tu correo y tu contraseña")
	}
	ctx := c.Request().Context()
	var hash *string
	var locked *time.Time
	err = a.pool.WithNoTenant(ctx, func(tx pgx.Tx) error {
		err := tx.QueryRow(ctx, `SELECT password_hash, locked_until FROM buyer_password_get($1)`, email).Scan(&hash, &locked)
		if errors.Is(err, pgx.ErrNoRows) {
			return nil
		}
		return err
	})
	if err != nil {
		a.log.Error("leer contraseña de la cuenta", zap.Error(err))
		return echo.NewHTTPError(http.StatusInternalServerError, "no se pudo entrar")
	}
	if locked != nil && locked.After(time.Now()) {
		return echo.NewHTTPError(http.StatusTooManyRequests, "demasiados intentos: espera 15 minutos o recupera tu contraseña con un código")
	}
	stored := dummyAccountHash
	if hash != nil {
		stored = []byte(*hash)
	}
	if bcrypt.CompareHashAndPassword(stored, []byte(req.Password)) != nil || hash == nil {
		if hash != nil {
			_ = a.pool.WithNoTenant(ctx, func(tx pgx.Tx) error {
				_, err := tx.Exec(ctx, `SELECT buyer_password_failed($1)`, email)
				return err
			})
		}
		a.log.Warn("SECURITY_CUENTA: contraseña incorrecta", zap.String("ip", c.RealIP()))
		return echo.NewHTTPError(http.StatusUnauthorized, "correo o contraseña incorrectos")
	}
	token, err := newToken()
	if err != nil {
		return echo.NewHTTPError(http.StatusInternalServerError, "no se pudo entrar")
	}
	err = a.pool.WithNoTenant(ctx, func(tx pgx.Tx) error {
		_, err := tx.Exec(ctx, `SELECT buyer_password_login($1, $2, $3)`, email, claimHash(token), int(accountSession.Seconds()))
		return err
	})
	if err != nil {
		a.log.Error("abrir sesión con contraseña", zap.Error(err))
		return echo.NewHTTPError(http.StatusInternalServerError, "no se pudo entrar")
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
	// OwnerEmail: correo de la cuenta del negocio (puede ser distinto al de "Mi cuenta").
	OwnerEmail string `json:"owner_email"`
}

func (a *Account) writeProfile(c *echo.Context, th string) error {
	ctx := c.Request().Context()
	var email, name string
	var since time.Time
	var hasPassword bool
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
		if err := tx.QueryRow(ctx, `SELECT COALESCE(buyer_has_password($1), false)`, th).Scan(&hasPassword); err != nil {
			return err
		}
		rows, err := tx.Query(ctx, `
			SELECT id::text, business_name, billing_period, scale_tier, users_count, branches_count,
			       service_ids, COALESCE(vertical_id, ''), amount_cents, status, created_at, paid_at, COALESCE(slug, ''),
			       owner_email
			FROM buyer_orders($1)`, th)
		if err != nil {
			return err
		}
		defer rows.Close()
		for rows.Next() {
			var o accountOrder
			if err := rows.Scan(&o.ID, &o.BusinessName, &o.Billing, &o.ScaleTier, &o.Users, &o.Branches,
				&o.ServiceIDs, &o.VerticalID, &o.AmountCents, &o.Status, &o.CreatedAt, &o.PaidAt, &o.Slug, &o.OwnerEmail); err != nil {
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
		"email": email, "name": name, "created_at": since, "orders": orders, "has_password": hasPassword,
	})
}

// payReq: el plan más la cuenta del negocio (su correo va en Email) y su contraseña.
type payReq struct {
	checkoutReq
	OwnerPassword string `json:"owner_password"`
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
	var req payReq
	if err := c.Bind(&req); err != nil {
		return echo.NewHTTPError(http.StatusBadRequest, "datos inválidos")
	}
	// Cuenta del negocio: correo y contraseña que elige quien paga (distinta de "Mi cuenta").
	if msg := validAccountPassword(req.OwnerPassword); msg != "" {
		return echo.NewHTTPError(http.StatusBadRequest, "contraseña del negocio: "+msg)
	}
	ownerHash, err := bcrypt.GenerateFromPassword([]byte(req.OwnerPassword), 12)
	if err != nil {
		return echo.NewHTTPError(http.StatusInternalServerError, "no se pudo iniciar el pago")
	}
	ctx := c.Request().Context()
	var email, name string
	err = a.pool.WithNoTenant(ctx, func(tx pgx.Tx) error {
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
	if strings.TrimSpace(req.Email) == "" {
		req.Email = email
	}
	if strings.TrimSpace(req.OwnerName) == "" {
		req.OwnerName = name
	}
	res, err := a.billing.Checkout(ctx, req.checkoutReq)
	if err != nil {
		return err
	}
	err = a.pool.WithNoTenant(ctx, func(tx pgx.Tx) error {
		_, err := tx.Exec(ctx, `SELECT billing_set_order_owner($1::uuid, $2, $3)`, res.OrderID, email, string(ownerHash))
		return err
	})
	if err != nil {
		a.log.Error("guardar la cuenta del negocio en el pedido", zap.Error(err))
		return echo.NewHTTPError(http.StatusInternalServerError, "no se pudo iniciar el pago")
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

type newKeyReq struct {
	OrderID string `json:"order_id"`
}

// POST /cuenta/clave — genera una clave de activación nueva para un negocio pagado de
// la sesión. La clave se guarda como HMAC y no se puede volver a mostrar: si el dueño
// la pierde, pide otra. La anterior se revoca (los equipos activados siguen) y la
// nueva trae los lugares libres del plan. La clave solo viaja en esta respuesta.
func (a *Account) handleNewKey(c *echo.Context) error {
	th, ok := a.tokenHash(c)
	if !ok {
		return echo.NewHTTPError(http.StatusUnauthorized, "inicia sesión")
	}
	var req newKeyReq
	if err := c.Bind(&req); err != nil || len(req.OrderID) != 36 {
		return echo.NewHTTPError(http.StatusBadRequest, "datos inválidos")
	}
	code, codeHash, hint, err := activation.IssueCode(a.billing.pepper)
	if err != nil {
		return echo.NewHTTPError(http.StatusInternalServerError, "no se pudo generar la clave")
	}
	ctx := c.Request().Context()
	var status string
	var seats, used int
	err = a.pool.WithNoTenant(ctx, func(tx pgx.Tx) error {
		return tx.QueryRow(ctx, `SELECT status, seats, used FROM buyer_new_activation_code($1, $2::uuid, $3, $4)`,
			th, req.OrderID, codeHash, hint).Scan(&status, &seats, &used)
	})
	if err != nil {
		a.log.Error("generar clave nueva", zap.Error(err))
		return echo.NewHTTPError(http.StatusInternalServerError, "no se pudo generar la clave")
	}
	switch status {
	case "ok":
		return c.JSON(http.StatusCreated, map[string]any{"code": code, "seats": seats})
	case "full":
		return echo.NewHTTPError(http.StatusConflict, fmt.Sprintf(
			"ya activaste los %d equipos de tu plan. Para usar otro, desactiva uno (en el punto de venta: Ajustes → Terminales, o en el teléfono: Desvincular) o agrega usuarios a tu plan", seats))
	default:
		return echo.NewHTTPError(http.StatusNotFound, "no encontramos ese negocio en tu cuenta")
	}
}
