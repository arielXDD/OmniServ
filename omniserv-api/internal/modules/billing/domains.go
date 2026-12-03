package billing

import (
	"context"
	"errors"
	"net"
	"net/http"
	"regexp"
	"strings"
	"time"
	"unicode"

	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgconn"
	"github.com/labstack/echo/v5"
	"go.uber.org/zap"

	"github.com/ariel/omniserv-api/internal/platform/ratelimit"
)

// Dominio propio para el sitio del negocio (migración 024).

const verifyPrefix = "_omniserv"

func (a *Account) registerDomainRoutes(g *echo.Group, cg *echo.Group, rl ratelimit.Limiter) {
	searchLim := ratelimit.Middleware(rl, a.log, "dominios_buscar",
		ratelimit.Rule{Name: "ip", Limit: 40, Window: time.Minute, Key: ratelimit.ByIP})
	lookupLim := ratelimit.Middleware(rl, a.log, "dominios_host",
		ratelimit.Rule{Name: "ip", Limit: 300, Window: time.Minute, Key: ratelimit.ByIP})
	writeLim := ratelimit.Middleware(rl, a.log, "dominios_pedir",
		ratelimit.Rule{Name: "ip", Limit: 20, Window: 15 * time.Minute, Key: ratelimit.ByIP})

	g.GET("/dominios/disponibles", a.handleAvailability, searchLim)
	// Caddy (on_demand_tls ask) pregunta aquí antes de emitir un certificado.
	g.GET("/dominios/permitido", a.handleAllowed, lookupLim)
	g.GET("/public/dominios/:host", a.handleHostSite, lookupLim)

	cg.GET("/dominios", a.handleListDomains)
	cg.POST("/dominios", a.handleCreateDomain, writeLim)
	cg.POST("/dominios/:id/verificar", a.handleVerifyDomain, writeLim)
	cg.DELETE("/dominios/:id", a.handleCancelDomain, writeLim)
}

func (a *Account) handleAvailability(c *echo.Context) error {
	label, ok := cleanLabel(c.QueryParam("nombre"))
	if !ok {
		return echo.NewHTTPError(http.StatusBadRequest, "usa letras, números y guiones (de 1 a 63), sin empezar ni terminar con guion")
	}
	ctx, cancel := context.WithTimeout(c.Request().Context(), 8*time.Second)
	defer cancel()
	c.Response().Header().Set("Cache-Control", "no-store")
	return c.JSON(http.StatusOK, map[string]any{"nombre": label, "resultados": a.checker.Check(ctx, label)})
}

func (a *Account) lookupSlug(ctx context.Context, host string) (string, error) {
	var slug string
	err := a.pool.WithNoTenant(ctx, func(tx pgx.Tx) error {
		return tx.QueryRow(ctx, `SELECT slug FROM site_domain_lookup($1)`, host).Scan(&slug)
	})
	return slug, err
}

func (a *Account) handleAllowed(c *echo.Context) error {
	host := strings.ToLower(strings.TrimSpace(c.QueryParam("domain")))
	if _, ok := cleanHost(host); !ok {
		return c.NoContent(http.StatusNotFound)
	}
	if _, err := a.lookupSlug(c.Request().Context(), host); err != nil {
		return c.NoContent(http.StatusNotFound)
	}
	return c.NoContent(http.StatusOK)
}

func (a *Account) handleHostSite(c *echo.Context) error {
	host := strings.ToLower(c.Param("host"))
	if _, ok := cleanHost(host); !ok {
		return echo.NewHTTPError(http.StatusNotFound, "no encontrado")
	}
	slug, err := a.lookupSlug(c.Request().Context(), host)
	if err != nil {
		return echo.NewHTTPError(http.StatusNotFound, "no encontrado")
	}
	return c.JSON(http.StatusOK, map[string]string{"slug": slug})
}

type domainRow struct {
	ID          string     `json:"id"`
	OrderID     string     `json:"order_id"`
	Domain      string     `json:"dominio"`
	Mode        string     `json:"modo"`
	Status      string     `json:"estado"`
	Years       *int       `json:"anios,omitempty"`
	PriceCents  *int       `json:"precio_cents,omitempty"`
	CreatedAt   time.Time  `json:"created_at"`
	ActivatedAt *time.Time `json:"activado_at,omitempty"`
	DNS         []dnsRec   `json:"dns,omitempty"`
}

type dnsRec struct {
	Type  string `json:"tipo"`
	Name  string `json:"nombre"`
	Value string `json:"valor"`
	Note  string `json:"nota"`
}

// dnsFor son los registros que el cliente agrega en su proveedor para un dominio propio.
func (a *Account) dnsFor(domain, token string) []dnsRec {
	return []dnsRec{
		{Type: "TXT", Name: verifyPrefix + "." + domain, Value: token, Note: "Comprueba que el dominio es tuyo."},
		{Type: "A", Name: domain, Value: a.dnsIP, Note: "Lleva el dominio a tu sitio."},
		{Type: "CNAME", Name: "www." + domain, Value: a.dnsTarget, Note: "Para que también abra con www."},
	}
}

func (a *Account) listDomains(ctx context.Context, th string) ([]domainRow, error) {
	out := []domainRow{}
	err := a.pool.WithNoTenant(ctx, func(tx pgx.Tx) error {
		rows, err := tx.Query(ctx, `
			SELECT id::text, order_id::text, domain, mode, status, verify_token, years, price_cents, created_at, activated_at
			FROM buyer_domains($1)`, th)
		if err != nil {
			return err
		}
		defer rows.Close()
		for rows.Next() {
			var d domainRow
			var token string
			if err := rows.Scan(&d.ID, &d.OrderID, &d.Domain, &d.Mode, &d.Status, &token,
				&d.Years, &d.PriceCents, &d.CreatedAt, &d.ActivatedAt); err != nil {
				return err
			}
			if d.Mode == "propio" {
				d.DNS = a.dnsFor(d.Domain, token)
			}
			out = append(out, d)
		}
		return rows.Err()
	})
	return out, err
}

func (a *Account) handleListDomains(c *echo.Context) error {
	th, ok := a.tokenHash(c)
	if !ok {
		return echo.NewHTTPError(http.StatusUnauthorized, "inicia sesión")
	}
	list, err := a.listDomains(c.Request().Context(), th)
	if err != nil {
		a.log.Error("listar dominios", zap.Error(err))
		return echo.NewHTTPError(http.StatusInternalServerError, "no se pudieron cargar tus dominios")
	}
	return c.JSON(http.StatusOK, map[string]any{"dominios": list})
}

type createDomainReq struct {
	OrderID string `json:"order_id"`
	Mode    string `json:"modo"`
	Domain  string `json:"dominio"`
	Holder  string `json:"titular"`
	Phone   string `json:"telefono"`
	Years   int    `json:"anios"`
}

var (
	reUUID  = regexp.MustCompile(`^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$`)
	rePhone = regexp.MustCompile(`^\+?[0-9 ]{10,16}$`)
)

func (a *Account) handleCreateDomain(c *echo.Context) error {
	th, ok := a.tokenHash(c)
	if !ok {
		return echo.NewHTTPError(http.StatusUnauthorized, "inicia sesión")
	}
	var req createDomainReq
	if err := c.Bind(&req); err != nil {
		return echo.NewHTTPError(http.StatusBadRequest, "datos inválidos")
	}
	if !reUUID.MatchString(req.OrderID) {
		return echo.NewHTTPError(http.StatusBadRequest, "elige el negocio")
	}
	domain, ok := cleanHost(req.Domain)
	if !ok {
		return echo.NewHTTPError(http.StatusBadRequest, "escribe un dominio válido, por ejemplo mitienda.com.mx")
	}
	var holder, phone string
	var years, price *int
	ctx := c.Request().Context()
	switch req.Mode {
	case "administrado":
		offer, ok := offerFor(domain)
		if !ok || strings.Count(strings.TrimSuffix(domain, "."+offer.TLD), ".") > 0 {
			return echo.NewHTTPError(http.StatusBadRequest, "ese dominio no está entre los que registramos")
		}
		if req.Years < 1 || req.Years > 5 {
			return echo.NewHTTPError(http.StatusBadRequest, "elige de 1 a 5 años")
		}
		var err error
		if holder, err = cleanName(req.Holder); err != nil {
			return echo.NewHTTPError(http.StatusBadRequest, "titular: "+err.Error())
		}
		phone = strings.TrimSpace(req.Phone)
		if !rePhone.MatchString(phone) {
			return echo.NewHTTPError(http.StatusBadRequest, "escribe un teléfono de 10 dígitos (puede llevar lada internacional)")
		}
		// El servidor vuelve a consultar: no se pide un dominio que ya está ocupado.
		if st := a.checker.status(ctx, domain, offer); st == "ocupado" {
			return echo.NewHTTPError(http.StatusConflict, "ese dominio ya está registrado; busca otro")
		}
		y, p := req.Years, offer.PriceCents*req.Years
		years, price = &y, &p
	case "propio":
	default:
		return echo.NewHTTPError(http.StatusBadRequest, "elige cómo quieres el dominio")
	}
	token, err := newToken()
	if err != nil {
		return echo.NewHTTPError(http.StatusInternalServerError, "no se pudo guardar")
	}
	token = "omniserv-" + token[:32]
	err = a.pool.WithNoTenant(ctx, func(tx pgx.Tx) error {
		_, err := tx.Exec(ctx, `SELECT buyer_domain_create($1,$2,$3,$4,$5,$6,$7,$8,$9)`,
			th, req.OrderID, req.Mode, domain, token, holder, phone, years, price)
		return err
	})
	if err != nil {
		var pg *pgconn.PgError
		if errors.As(err, &pg) {
			switch pg.Code {
			case "28000":
				a.clearCookie(c)
				return echo.NewHTTPError(http.StatusUnauthorized, "inicia sesión")
			case "P0002":
				return echo.NewHTTPError(http.StatusNotFound, "ese negocio no está activo en tu cuenta")
			case "54000":
				return echo.NewHTTPError(http.StatusConflict, "ya tienes 5 dominios en este negocio")
			case "23505":
				return echo.NewHTTPError(http.StatusConflict, "ese dominio ya está ligado a un sitio")
			}
		}
		a.log.Error("pedir dominio", zap.Error(err))
		return echo.NewHTTPError(http.StatusInternalServerError, "no se pudo guardar")
	}
	return a.handleListDomains(c)
}

func (a *Account) handleVerifyDomain(c *echo.Context) error {
	th, ok := a.tokenHash(c)
	if !ok {
		return echo.NewHTTPError(http.StatusUnauthorized, "inicia sesión")
	}
	id := c.Param("id")
	ctx := c.Request().Context()
	list, err := a.listDomains(ctx, th)
	if err != nil {
		return echo.NewHTTPError(http.StatusInternalServerError, "no se pudo verificar")
	}
	var target *domainRow
	for i := range list {
		if list[i].ID == id {
			target = &list[i]
		}
	}
	if target == nil || target.Mode != "propio" {
		return echo.NewHTTPError(http.StatusNotFound, "no encontrado")
	}
	if target.Status == "pendiente_dns" {
		token := target.DNS[0].Value
		lctx, cancel := context.WithTimeout(ctx, 5*time.Second)
		defer cancel()
		txts, _ := a.lookupTXT(lctx, verifyPrefix+"."+target.Domain)
		found := false
		for _, t := range txts {
			if strings.TrimFunc(t, unicode.IsSpace) == token {
				found = true
			}
		}
		if !found {
			return echo.NewHTTPError(http.StatusConflict, "todavía no vemos el registro TXT; los cambios de DNS pueden tardar hasta unas horas")
		}
		err = a.pool.WithNoTenant(ctx, func(tx pgx.Tx) error {
			_, err := tx.Exec(ctx, `SELECT buyer_domain_activate($1, $2)`, th, id)
			return err
		})
		if err != nil {
			a.log.Error("activar dominio", zap.Error(err))
			return echo.NewHTTPError(http.StatusInternalServerError, "no se pudo verificar")
		}
	}
	return a.handleListDomains(c)
}

func (a *Account) handleCancelDomain(c *echo.Context) error {
	th, ok := a.tokenHash(c)
	if !ok {
		return echo.NewHTTPError(http.StatusUnauthorized, "inicia sesión")
	}
	id := c.Param("id")
	if !reUUID.MatchString(id) {
		return echo.NewHTTPError(http.StatusNotFound, "no encontrado")
	}
	ctx := c.Request().Context()
	var done bool
	err := a.pool.WithNoTenant(ctx, func(tx pgx.Tx) error {
		return tx.QueryRow(ctx, `SELECT buyer_domain_cancel($1, $2)`, th, id).Scan(&done)
	})
	if err != nil {
		a.log.Error("cancelar dominio", zap.Error(err))
		return echo.NewHTTPError(http.StatusInternalServerError, "no se pudo cancelar")
	}
	if !done {
		return echo.NewHTTPError(http.StatusConflict, "ese dominio ya está activo; escríbenos para quitarlo")
	}
	return a.handleListDomains(c)
}

func defaultLookupTXT(ctx context.Context, name string) ([]string, error) {
	return net.DefaultResolver.LookupTXT(ctx, name)
}
