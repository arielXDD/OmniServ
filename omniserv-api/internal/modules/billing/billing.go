package billing

import (
	"context"
	"crypto/hmac"
	"crypto/rand"
	"crypto/sha256"
	"encoding/json"
	"errors"
	"io"
	"net/http"
	"net/mail"
	"strings"
	"time"
	"unicode"

	"github.com/jackc/pgx/v5/pgconn"
	"github.com/labstack/echo/v5"
	"go.uber.org/zap"
	"golang.org/x/crypto/bcrypt"

	"github.com/ariel/omniserv-api/internal/modules/activation"
	"github.com/ariel/omniserv-api/internal/platform/ratelimit"
)

const devSealKey = "omniserv-billing-dev-key"

// Options configura el cobro. Gateway nil y DevMode solo en desarrollo:
// el navegador confirma el pedido sin salir a Mercado Pago.
type Options struct {
	Store         Store
	Gateway       Gateway
	WebhookSecret string
	PublicURL     string
	Pepper        string
	SealKey       []byte
	DevMode       bool
	Log           *zap.Logger
	Mail          Mailer
	// D.38: el pago solo se inicia desde "Mi cuenta" (POST /cuenta/pagar): el correo del
	// dueño es el de la sesión. /billing/checkout responde 401.
	RequireAccount bool
}

// Service es el checkout público y el alta del negocio al pagarse.
type Service struct {
	store   Store
	gateway Gateway
	secret  string
	public  string
	pepper  string
	sealKey []byte
	devMode bool
	log     *zap.Logger
	mail    Mailer

	requireAccount bool
}

func New(opt Options) *Service {
	pub := strings.TrimRight(opt.PublicURL, "/")
	if pub == "" {
		pub = "http://localhost:5173"
	}
	key := opt.SealKey
	if len(key) == 0 {
		key = deriveKey(devSealKey)
	}
	log := opt.Log
	if log == nil {
		log = zap.NewNop()
	}
	return &Service{
		store: opt.Store, gateway: opt.Gateway, secret: opt.WebhookSecret,
		public: pub, pepper: opt.Pepper, sealKey: key, devMode: opt.DevMode,
		log: log.Named("billing"), mail: opt.Mail, requireAccount: opt.RequireAccount,
	}
}

func (s *Service) RegisterRoutes(g *echo.Group, rl ratelimit.Limiter) {
	checkoutLimit := 10
	if s.devMode {
		checkoutLimit = 200 // pago simulado: se prueba muchas veces seguidas; en producción sigue en 10
	}
	checkoutLim := ratelimit.Middleware(rl, s.log, "billing_checkout",
		ratelimit.Rule{Name: "ip", Limit: checkoutLimit, Window: 15 * time.Minute, Key: ratelimit.ByIP})
	readLim := ratelimit.Middleware(rl, s.log, "billing_reveal",
		ratelimit.Rule{Name: "ip", Limit: 30, Window: time.Minute, Key: ratelimit.ByIP})
	hookLim := ratelimit.Middleware(rl, s.log, "billing_webhook",
		ratelimit.Rule{Name: "ip", Limit: 120, Window: time.Minute, Key: ratelimit.ByIP})
	g.POST("/billing/checkout", s.handleCheckout, checkoutLim)
	g.POST("/billing/confirm", s.handleConfirm, checkoutLim)
	g.POST("/billing/dev/approve", s.handleDevApprove, checkoutLim)
	g.GET("/billing/orders/:id", s.handleReveal, readLim)
	g.POST("/billing/webhook", s.handleWebhook, hookLim)
}

type checkoutReq struct {
	Email        string   `json:"email"`
	OwnerName    string   `json:"owner_name"`
	BusinessName string   `json:"business_name"`
	Billing      string   `json:"billing"`
	ScaleTier    string   `json:"scale_tier"`
	Users        int      `json:"users"`
	Branches     int      `json:"branches"`
	ServiceIDs   []string `json:"service_ids"`
	VerticalID   string   `json:"vertical_id"`
}

type checkoutRes struct {
	OrderID     string `json:"order_id"`
	AmountCents int    `json:"amount_cents"`
	Currency    string `json:"currency"`
	InitPoint   string `json:"init_point,omitempty"`
	ClaimToken  string `json:"claim_token"`
	DevMode     bool   `json:"dev_mode"`
}

func (s *Service) handleCheckout(c *echo.Context) error {
	if s.requireAccount {
		return echo.NewHTTPError(http.StatusUnauthorized, "inicia sesión en Mi cuenta para pagar")
	}
	var req checkoutReq
	if err := c.Bind(&req); err != nil {
		return echo.NewHTTPError(http.StatusBadRequest, "datos inválidos")
	}
	res, err := s.Checkout(c.Request().Context(), req)
	if err != nil {
		return err
	}
	return c.JSON(http.StatusCreated, res)
}

// Checkout crea el pedido con el monto recalculado y, si hay token de Mercado
// Pago, la preferencia. El claim_token solo vive en el navegador que compra.
func (s *Service) Checkout(ctx context.Context, req checkoutReq) (checkoutRes, error) {
	if s.gateway == nil && !s.devMode {
		return checkoutRes{}, echo.NewHTTPError(http.StatusServiceUnavailable, "los pagos no están configurados")
	}
	email, owner, business, err := cleanBuyer(req.Email, req.OwnerName, req.BusinessName)
	if err != nil {
		return checkoutRes{}, echo.NewHTTPError(http.StatusBadRequest, err.Error())
	}
	quote, ok := buildQuote(QuoteInput{
		Billing: req.Billing, ScaleTier: req.ScaleTier, Users: req.Users, Branches: req.Branches,
		ServiceIDs: req.ServiceIDs, VerticalID: req.VerticalID,
	})
	if !ok {
		return checkoutRes{}, echo.NewHTTPError(http.StatusBadRequest, "el plan no tiene un total cobrable")
	}
	claim, err := newToken()
	if err != nil {
		return checkoutRes{}, echo.NewHTTPError(http.StatusInternalServerError, "no se pudo iniciar el pago")
	}
	order := Order{
		Email: email, OwnerName: owner, BusinessName: business, Slug: slugify(business),
		Billing: req.Billing, ScaleTier: req.ScaleTier, Users: req.Users, Branches: req.Branches,
		ServiceIDs: uniqueIDs(req.ServiceIDs), VerticalID: req.VerticalID,
		AmountCents: quote.DueCents, ClaimHash: claimHash(claim),
	}
	id, err := s.store.Create(ctx, order)
	if err != nil {
		s.log.Error("crear pedido", zap.Error(err))
		return checkoutRes{}, echo.NewHTTPError(http.StatusInternalServerError, "no se pudo iniciar el pago")
	}
	res := checkoutRes{
		OrderID: id, AmountCents: quote.DueCents, Currency: "MXN",
		ClaimToken: claim, DevMode: s.devMode && s.gateway == nil,
	}
	if s.gateway == nil {
		return res, nil
	}
	back := s.public + "/?contratacion=" + id
	prefID, initPoint, err := s.gateway.CreatePreference(ctx, Preference{
		Title: "OmniServ — " + business, AmountCents: quote.DueCents, ExternalRef: id,
		NotificationURL: s.notificationURL(), PayerEmail: email,
		SuccessURL: back, FailureURL: back + "&pago=fallo", PendingURL: back + "&pago=pendiente",
	})
	if err != nil {
		s.log.Error("preferencia de Mercado Pago", zap.Error(err))
		return checkoutRes{}, echo.NewHTTPError(http.StatusBadGateway, "Mercado Pago no pudo iniciar el cobro")
	}
	if err := s.store.AttachPreference(ctx, id, prefID); err != nil {
		s.log.Error("guardar preferencia", zap.Error(err))
		return checkoutRes{}, echo.NewHTTPError(http.StatusInternalServerError, "no se pudo iniciar el pago")
	}
	res.InitPoint = initPoint
	return res, nil
}

func (s *Service) notificationURL() string {
	if strings.Contains(s.public, "localhost") || strings.Contains(s.public, "127.0.0.1") {
		return ""
	}
	return s.public + "/api/v1/billing/webhook"
}

type claimReq struct {
	OrderID    string `json:"order_id"`
	ClaimToken string `json:"claim_token"`
	PaymentID  string `json:"payment_id"`
}

func (s *Service) handleConfirm(c *echo.Context) error {
	var req claimReq
	if err := c.Bind(&req); err != nil {
		return echo.NewHTTPError(http.StatusBadRequest, "datos inválidos")
	}
	if err := s.confirmFromGateway(c.Request().Context(), req.OrderID, req.PaymentID, req.ClaimToken); err != nil {
		return err
	}
	return c.JSON(http.StatusOK, map[string]string{"status": "ok"})
}

func (s *Service) handleDevApprove(c *echo.Context) error {
	if !s.devMode {
		return echo.NewHTTPError(http.StatusNotFound, "no encontrado")
	}
	var req claimReq
	if err := c.Bind(&req); err != nil {
		return echo.NewHTTPError(http.StatusBadRequest, "datos inválidos")
	}
	order, err := s.orderForClaim(c.Request().Context(), req.OrderID, req.ClaimToken)
	if err != nil {
		return err
	}
	if order.Status == "provisioned" {
		return c.JSON(http.StatusOK, map[string]string{"status": "ok"})
	}
	if order.Status != "pending" {
		return echo.NewHTTPError(http.StatusConflict, "el pedido no se puede confirmar")
	}
	if err := s.provision(c.Request().Context(), req.OrderID, "dev-"+req.OrderID, order.AmountCents); err != nil {
		return err
	}
	return c.JSON(http.StatusOK, map[string]string{"status": "ok"})
}

func (s *Service) confirmFromGateway(ctx context.Context, orderID, paymentID, claim string) error {
	if s.gateway == nil {
		return echo.NewHTTPError(http.StatusServiceUnavailable, "los pagos no están configurados")
	}
	order, err := s.orderForClaim(ctx, orderID, claim)
	if err != nil {
		return err
	}
	if order.Status == "provisioned" {
		return nil
	}
	if order.Status != "pending" {
		return echo.NewHTTPError(http.StatusConflict, "el pedido no se puede confirmar")
	}
	pay, err := s.gateway.GetPayment(ctx, paymentID)
	if err != nil {
		s.log.Error("consultar pago", zap.Error(err))
		return echo.NewHTTPError(http.StatusBadGateway, "no se pudo confirmar el pago")
	}
	if pay.ExternalReference != orderID || pay.Currency != "MXN" {
		return echo.NewHTTPError(http.StatusBadRequest, "el pago no corresponde a este pedido")
	}
	if pay.Status != "approved" {
		return echo.NewHTTPError(http.StatusConflict, "el pago todavía no está aprobado")
	}
	return s.provision(ctx, orderID, pay.ID, pay.AmountCents)
}

func (s *Service) orderForClaim(ctx context.Context, orderID, token string) (Order, error) {
	order, err := s.store.Load(ctx, orderID)
	if err != nil {
		if errors.Is(err, errOrderNotFound) {
			return Order{}, echo.NewHTTPError(http.StatusNotFound, "no encontrado")
		}
		s.log.Error("leer pedido", zap.Error(err))
		return Order{}, echo.NewHTTPError(http.StatusInternalServerError, "no se pudo confirmar el pago")
	}
	if !hmac.Equal(sha256b(order.ClaimHash), sha256b(claimHash(token))) {
		return Order{}, echo.NewHTTPError(http.StatusNotFound, "no encontrado")
	}
	return order, nil
}

func sha256b(s string) []byte {
	sum := sha256.Sum256([]byte(s))
	return sum[:]
}

func (s *Service) provision(ctx context.Context, orderID, paymentID string, amountCents int) error {
	order, err := s.store.Load(ctx, orderID)
	if err != nil {
		if errors.Is(err, errOrderNotFound) {
			return echo.NewHTTPError(http.StatusNotFound, "no encontrado")
		}
		s.log.Error("leer pedido", zap.Error(err))
		return echo.NewHTTPError(http.StatusInternalServerError, "no se pudo activar el negocio")
	}
	if order.Status == "provisioned" {
		return nil
	}
	password, err := randomString(16)
	if err != nil {
		return echo.NewHTTPError(http.StatusInternalServerError, "no se pudo activar el negocio")
	}
	hash, err := bcrypt.GenerateFromPassword([]byte(password), 12)
	if err != nil {
		return echo.NewHTTPError(http.StatusInternalServerError, "no se pudo activar el negocio")
	}
	// Pagado desde "Mi cuenta": el dueño ya eligió la contraseña de su negocio. Se usa esa
	// y no se muestra ni se envía ninguna contraseña temporal.
	if op, ok := s.store.(ownerPasswordStore); ok {
		chosen, err := op.OwnerPasswordHash(ctx, orderID)
		if err != nil {
			s.log.Error("leer la contraseña del negocio", zap.Error(err))
			return echo.NewHTTPError(http.StatusInternalServerError, "no se pudo activar el negocio")
		}
		if chosen != "" {
			hash = []byte(chosen)
			password = ""
		}
	}
	code, codeHash, hint, err := activation.IssueCode(s.pepper)
	if err != nil {
		return echo.NewHTTPError(http.StatusInternalServerError, "no se pudo activar el negocio")
	}
	blob, err := seal(s.sealKey, mustJSON(credentials{Password: password, ActivationCode: code}))
	if err != nil {
		return echo.NewHTTPError(http.StatusInternalServerError, "no se pudo activar el negocio")
	}
	quote, ok := buildQuote(QuoteInput{
		Billing: order.Billing, ScaleTier: order.ScaleTier, Users: order.Users, Branches: order.Branches,
		ServiceIDs: order.ServiceIDs, VerticalID: order.VerticalID,
	})
	if !ok {
		s.log.Error("el pedido guardado ya no cotiza", zap.String("order", orderID))
		return echo.NewHTTPError(http.StatusConflict, "el pedido no se puede confirmar")
	}
	_, created, err := s.store.Provision(ctx, ProvisionInput{
		OrderID: orderID, PaymentID: paymentID, AmountCents: amountCents,
		PasswordHash: string(hash), CodeHash: codeHash, CodeHint: hint,
		Template: quote.Template, Modules: quote.CoreModules, WebModules: quote.WebModules, Plan: quote.TenantPlan, Secret: blob,
	})
	if err != nil {
		if errors.Is(err, errAmountMismatch) {
			s.log.Warn("SECURITY_BILLING: monto distinto al pedido", zap.String("order", orderID))
			return echo.NewHTTPError(http.StatusBadRequest, "el monto pagado no coincide")
		}
		if errors.Is(err, errOrderNotFound) {
			return echo.NewHTTPError(http.StatusNotFound, "no encontrado")
		}
		var pgErr *pgconn.PgError
		if errors.As(err, &pgErr) && pgErr.Code == "23505" {
			return nil
		}
		s.log.Error("aprovisionar negocio", zap.Error(err))
		return echo.NewHTTPError(http.StatusInternalServerError, "no se pudo activar el negocio")
	}
	if created {
		s.sendWelcome(ctx, Welcome{
			To: order.Email, Business: order.BusinessName, Email: order.Email,
			Password: password, Code: code,
		})
	}
	return nil
}

func (s *Service) sendWelcome(ctx context.Context, w Welcome) {
	if s.mail == nil {
		s.log.Info("alta lista; las credenciales se entregan una vez en el navegador")
		return
	}
	if err := s.mail.SendWelcome(ctx, w); err != nil {
		s.log.Error("no se pudo enviar el correo de bienvenida", zap.Error(err))
	}
}

// ownerPasswordStore: el pedido trae la contraseña que eligió el dueño (D.39).
type ownerPasswordStore interface {
	OwnerPasswordHash(ctx context.Context, orderID string) (string, error)
}

type credentials struct {
	Password       string `json:"password"`
	ActivationCode string `json:"activation_code"`
}

func (s *Service) handleReveal(c *echo.Context) error {
	id := c.Param("id")
	claim := c.QueryParam("claim")
	rev, err := s.store.Reveal(c.Request().Context(), id, claimHash(claim))
	if err != nil {
		return echo.NewHTTPError(http.StatusNotFound, "no encontrado")
	}
	out := map[string]any{
		"status":        rev.Status,
		"business_name": rev.BusinessName,
		"email":         rev.Email,
	}
	if rev.Fresh && len(rev.Secret) > 0 {
		plain, err := open(s.sealKey, rev.Secret)
		if err != nil {
			s.log.Error("abrir credenciales", zap.Error(err))
			return echo.NewHTTPError(http.StatusInternalServerError, "no se pudieron mostrar los accesos")
		}
		var cred credentials
		if err := json.Unmarshal(plain, &cred); err != nil {
			return echo.NewHTTPError(http.StatusInternalServerError, "no se pudieron mostrar los accesos")
		}
		out["credentials"] = cred
	}
	return c.JSON(http.StatusOK, out)
}

func (s *Service) handleWebhook(c *echo.Context) error {
	body, err := io.ReadAll(io.LimitReader(c.Request().Body, 1<<20))
	if err != nil {
		return echo.NewHTTPError(http.StatusBadRequest, "aviso inválido")
	}
	dataID := paymentIDFromNotice(body, c.QueryParam("id"), c.QueryParam("data.id"))
	if s.secret == "" {
		if !s.devMode {
			return echo.NewHTTPError(http.StatusUnauthorized, "aviso no verificable")
		}
		return c.NoContent(http.StatusOK)
	}
	if !VerifyWebhookSignature(s.secret, dataID, c.Request().Header.Get("x-request-id"), c.Request().Header.Get("x-signature")) {
		s.log.Warn("SECURITY_BILLING: firma de webhook inválida", zap.String("ip", c.RealIP()))
		return echo.NewHTTPError(http.StatusUnauthorized, "aviso no verificable")
	}
	if dataID == "" || s.gateway == nil {
		return c.NoContent(http.StatusOK)
	}
	pay, err := s.gateway.GetPayment(c.Request().Context(), dataID)
	if err != nil {
		s.log.Error("webhook: consultar pago", zap.Error(err))
		return echo.NewHTTPError(http.StatusBadGateway, "no se pudo confirmar el pago")
	}
	if pay.Status != "approved" {
		return c.NoContent(http.StatusOK)
	}
	if pay.Currency != "MXN" || pay.ExternalReference == "" {
		return echo.NewHTTPError(http.StatusBadRequest, "el pago no corresponde a un pedido")
	}
	if err := s.provision(c.Request().Context(), pay.ExternalReference, pay.ID, pay.AmountCents); err != nil {
		return err
	}
	return c.NoContent(http.StatusOK)
}

func paymentIDFromNotice(body []byte, queryID, queryDataID string) string {
	var notice struct {
		Data struct {
			ID json.RawMessage `json:"id"`
		} `json:"data"`
		Type string `json:"type"`
	}
	_ = json.Unmarshal(body, &notice)
	if id := strings.Trim(string(notice.Data.ID), `"`); id != "" && id != "null" {
		return id
	}
	if queryDataID != "" {
		return queryDataID
	}
	return queryID
}

func mustJSON(v any) []byte {
	b, err := json.Marshal(v)
	if err != nil {
		return []byte("{}")
	}
	return b
}

func cleanBuyer(email, owner, business string) (string, string, string, error) {
	email = strings.ToLower(strings.TrimSpace(email))
	owner = strings.TrimSpace(owner)
	business = strings.TrimSpace(business)
	if _, err := mail.ParseAddress(email); err != nil || len(email) > 120 {
		return "", "", "", errors.New("escribe un correo válido")
	}
	if len([]rune(owner)) < 2 || len([]rune(owner)) > 80 {
		return "", "", "", errors.New("el nombre de quien administra debe tener entre 2 y 80 caracteres")
	}
	if len([]rune(business)) < 2 || len([]rune(business)) > 80 {
		return "", "", "", errors.New("el nombre del negocio debe tener entre 2 y 80 caracteres")
	}
	return email, owner, business, nil
}

func uniqueIDs(ids []string) []string {
	seen := map[string]struct{}{}
	out := make([]string, 0, len(ids))
	for _, id := range ids {
		id = strings.TrimSpace(id)
		if id == "" {
			continue
		}
		if _, ok := seen[id]; ok {
			continue
		}
		seen[id] = struct{}{}
		out = append(out, id)
	}
	return out
}

func slugify(name string) string {
	var b strings.Builder
	dash := false
	for _, r := range strings.ToLower(strings.TrimSpace(name)) {
		switch r {
		case 'á', 'à', 'ä':
			r = 'a'
		case 'é', 'è', 'ë':
			r = 'e'
		case 'í', 'ì', 'ï':
			r = 'i'
		case 'ó', 'ò', 'ö':
			r = 'o'
		case 'ú', 'ù', 'ü':
			r = 'u'
		case 'ñ':
			r = 'n'
		}
		if unicode.IsLetter(r) || unicode.IsDigit(r) {
			b.WriteRune(r)
			dash = false
			continue
		}
		if !dash && b.Len() > 0 {
			b.WriteByte('-')
			dash = true
		}
	}
	out := strings.Trim(b.String(), "-")
	if len(out) < 2 {
		out = "negocio"
	}
	if len(out) > 40 {
		out = strings.Trim(out[:40], "-")
	}
	return out
}

func randomString(n int) (string, error) {
	const alphabet = "ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnpqrstuvwxyz23456789"
	buf := make([]byte, n)
	if _, err := rand.Read(buf); err != nil {
		return "", err
	}
	for i := range buf {
		buf[i] = alphabet[int(buf[i])%len(alphabet)]
	}
	return string(buf), nil
}
