package billing

import (
	"context"
	"encoding/json"
	"errors"
	"net/http"
	"time"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5"
	"github.com/labstack/echo/v5"
	"go.uber.org/zap"

	"github.com/ariel/omniserv-api/internal/platform/db"
	"github.com/ariel/omniserv-api/internal/platform/middleware"
)

// Platform es el panel del superadmin (PA.1): ver los negocios que compraron,
// su plan completo y editarlo. El listado y las compras salen de funciones
// SECURITY DEFINER (migración 021); el detalle y la edición usan WithTenant,
// así que la RLS limita cada operación al negocio indicado.
type Platform struct {
	db  *db.Pool
	log *zap.Logger
}

func NewPlatform(pool *db.Pool, log *zap.Logger) *Platform {
	return &Platform{db: pool, log: log.Named("platform")}
}

// RegisterRoutes exige el token de superadmin (audiencia exclusiva) en todas las rutas.
func (p *Platform) RegisterRoutes(g *echo.Group, platformAuth echo.MiddlewareFunc) {
	grp := g.Group("/platform/subscriptions", platformAuth, middleware.RBAC(middleware.RoleSuperAdmin))
	grp.GET("", p.handleList)
	grp.GET("/:tenant_id", p.handleDetail)
	grp.PATCH("/:tenant_id", p.handleUpdate)
}

// PlanContents es lo que el negocio tiene contratado (se guarda en tenant_settings.branding).
type PlanContents struct {
	Billing    string   `json:"billing"`
	ScaleTier  string   `json:"scale_tier"`
	Users      int      `json:"users"`
	Branches   int      `json:"branches"`
	ServiceIDs []string `json:"service_ids"`
	VerticalID string   `json:"vertical_id"`
}

type subscriptionRow struct {
	ID            string        `json:"id"`
	Name          string        `json:"name"`
	Slug          string        `json:"slug"`
	Status        string        `json:"status"`
	Plan          string        `json:"plan"`
	Modules       []string      `json:"modules"`
	CreatedAt     time.Time     `json:"created_at"`
	OwnerName     string        `json:"owner_name"`
	OwnerEmail    string        `json:"owner_email"`
	Contents      *PlanContents `json:"contents"`
	PeriodCents   *int          `json:"period_cents"`
	ActiveUsers   int           `json:"active_users"`
	ActiveDevices int           `json:"active_devices"`
	PaidOrders    int           `json:"paid_orders"`
	LastPaidAt    *time.Time    `json:"last_paid_at"`
	LastAmount    *int          `json:"last_amount_cents"`
}

// contentsFromBranding lee el plan que dejó billing_provision en branding.
func contentsFromBranding(raw []byte) *PlanContents {
	var b struct {
		Billing  string   `json:"billing"`
		Scale    string   `json:"scale"`
		Users    int      `json:"users"`
		Branches int      `json:"branches"`
		Services []string `json:"services"`
		Vertical *string  `json:"vertical"`
	}
	if json.Unmarshal(raw, &b) != nil || b.Scale == "" {
		return nil
	}
	pc := &PlanContents{Billing: b.Billing, ScaleTier: b.Scale, Users: b.Users, Branches: b.Branches, ServiceIDs: b.Services}
	if pc.ServiceIDs == nil {
		pc.ServiceIDs = []string{}
	}
	if b.Vertical != nil {
		pc.VerticalID = *b.Vertical
	}
	return pc
}

// periodCents es lo que cuesta el plan por periodo (IVA incluido), o nil si no cuadra con el catálogo.
func periodCents(pc *PlanContents) *int {
	if pc == nil {
		return nil
	}
	q, ok := buildQuote(QuoteInput{Billing: pc.Billing, ScaleTier: pc.ScaleTier, Users: pc.Users,
		Branches: pc.Branches, ServiceIDs: pc.ServiceIDs, VerticalID: pc.VerticalID})
	if !ok {
		return nil
	}
	return &q.DueCents
}

func (p *Platform) handleList(c *echo.Context) error {
	ctx := c.Request().Context()
	list := []subscriptionRow{}
	err := p.db.WithNoTenant(ctx, func(tx pgx.Tx) error {
		rows, err := tx.Query(ctx, `
			SELECT id::text, name, slug, status, plan, modules, created_at,
			       COALESCE(owner_name, ''), COALESCE(owner_email, ''), branding,
			       active_users, active_devices, paid_orders, last_paid_at, last_amount_cents
			FROM platform_list_subscriptions()
		`)
		if err != nil {
			return err
		}
		defer rows.Close()
		for rows.Next() {
			var r subscriptionRow
			var branding []byte
			if err := rows.Scan(&r.ID, &r.Name, &r.Slug, &r.Status, &r.Plan, &r.Modules, &r.CreatedAt,
				&r.OwnerName, &r.OwnerEmail, &branding, &r.ActiveUsers, &r.ActiveDevices,
				&r.PaidOrders, &r.LastPaidAt, &r.LastAmount); err != nil {
				return err
			}
			r.Contents = contentsFromBranding(branding)
			r.PeriodCents = periodCents(r.Contents)
			list = append(list, r)
		}
		return rows.Err()
	})
	if err != nil {
		p.log.Error("listar suscripciones", zap.Error(err))
		return echo.NewHTTPError(http.StatusInternalServerError, "no se pudieron listar los negocios")
	}
	return c.JSON(http.StatusOK, list)
}

type tenantUser struct {
	ID          string     `json:"id"`
	FullName    string     `json:"full_name"`
	Email       string     `json:"email"`
	Role        string     `json:"role"`
	Status      string     `json:"status"`
	LastLoginAt *time.Time `json:"last_login_at"`
}

type orderRow struct {
	ID          string     `json:"id"`
	Status      string     `json:"status"`
	Billing     string     `json:"billing"`
	ScaleTier   string     `json:"scale_tier"`
	Users       int        `json:"users"`
	Branches    int        `json:"branches"`
	ServiceIDs  []string   `json:"service_ids"`
	VerticalID  *string    `json:"vertical_id"`
	AmountCents int        `json:"amount_cents"`
	Currency    string     `json:"currency"`
	MPPaymentID *string    `json:"mp_payment_id"`
	CreatedAt   time.Time  `json:"created_at"`
	PaidAt      *time.Time `json:"paid_at"`
}

type subscriptionDetail struct {
	ID            string        `json:"id"`
	Name          string        `json:"name"`
	Slug          string        `json:"slug"`
	Status        string        `json:"status"`
	Plan          string        `json:"plan"`
	Modules       []string      `json:"modules"`
	CreatedAt     time.Time     `json:"created_at"`
	Contents      *PlanContents `json:"contents"`
	PeriodCents   *int          `json:"period_cents"`
	ActiveDevices int           `json:"active_devices"`
	Users         []tenantUser  `json:"users"`
	Orders        []orderRow    `json:"orders"`
}

var errTenantNotFound = errors.New("negocio no encontrado")

func tenantParam(c *echo.Context) (string, error) {
	id := c.Param("tenant_id")
	if _, err := uuid.Parse(id); err != nil {
		return "", echo.NewHTTPError(http.StatusBadRequest, "id de negocio inválido")
	}
	return id, nil
}

func (p *Platform) loadDetail(ctx context.Context, tenantID string) (subscriptionDetail, error) {
	d := subscriptionDetail{Users: []tenantUser{}, Orders: []orderRow{}}
	err := p.db.WithTenant(ctx, tenantID, func(tx pgx.Tx) error {
		var branding []byte
		err := tx.QueryRow(ctx, `
			SELECT t.id::text, t.name, t.slug, t.status, t.plan, COALESCE(t.modules, '{}'), t.created_at,
			       COALESCE(ts.branding, '{}'::jsonb),
			       (SELECT count(*)::int FROM devices dv WHERE dv.tenant_id = t.id AND dv.status = 'active')
			FROM tenants t
			LEFT JOIN tenant_settings ts ON ts.tenant_id = t.id
			WHERE t.id = $1 AND t.deleted_at IS NULL
		`, tenantID).Scan(&d.ID, &d.Name, &d.Slug, &d.Status, &d.Plan, &d.Modules, &d.CreatedAt, &branding, &d.ActiveDevices)
		if errors.Is(err, pgx.ErrNoRows) {
			return errTenantNotFound
		}
		if err != nil {
			return err
		}
		d.Contents = contentsFromBranding(branding)
		d.PeriodCents = periodCents(d.Contents)

		rows, err := tx.Query(ctx, `
			SELECT id::text, full_name, email, role, status, last_login_at
			FROM users WHERE tenant_id = $1 AND deleted_at IS NULL
			ORDER BY (role = 'owner') DESC, created_at
		`, tenantID)
		if err != nil {
			return err
		}
		for rows.Next() {
			var u tenantUser
			if err := rows.Scan(&u.ID, &u.FullName, &u.Email, &u.Role, &u.Status, &u.LastLoginAt); err != nil {
				rows.Close()
				return err
			}
			d.Users = append(d.Users, u)
		}
		rows.Close()
		if err := rows.Err(); err != nil {
			return err
		}

		orows, err := tx.Query(ctx, `
			SELECT id::text, status, billing_period, scale_tier, users_count, branches_count,
			       service_ids, vertical_id, amount_cents, currency, mp_payment_id, created_at, paid_at
			FROM platform_tenant_orders($1)
		`, tenantID)
		if err != nil {
			return err
		}
		defer orows.Close()
		for orows.Next() {
			var o orderRow
			if err := orows.Scan(&o.ID, &o.Status, &o.Billing, &o.ScaleTier, &o.Users, &o.Branches,
				&o.ServiceIDs, &o.VerticalID, &o.AmountCents, &o.Currency, &o.MPPaymentID, &o.CreatedAt, &o.PaidAt); err != nil {
				return err
			}
			d.Orders = append(d.Orders, o)
		}
		return orows.Err()
	})
	return d, err
}

func (p *Platform) handleDetail(c *echo.Context) error {
	tenantID, err := tenantParam(c)
	if err != nil {
		return err
	}
	d, err := p.loadDetail(c.Request().Context(), tenantID)
	if errors.Is(err, errTenantNotFound) {
		return echo.NewHTTPError(http.StatusNotFound, "negocio no encontrado")
	}
	if err != nil {
		p.log.Error("detalle de suscripción", zap.Error(err), zap.String("tenant_id", tenantID))
		return echo.NewHTTPError(http.StatusInternalServerError, "no se pudo cargar el negocio")
	}
	return c.JSON(http.StatusOK, d)
}

type updateReq struct {
	Status *string       `json:"status"`
	Plan   *PlanContents `json:"plan"`
}

var validTenantStatus = map[string]bool{"active": true, "suspended": true, "cancelled": true}

// handleUpdate cambia el plan (nivel, servicios, usuarios, sucursales, periodo) y/o el estado.
// Los módulos de la app se recalculan desde los servicios, igual que en el checkout.
func (p *Platform) handleUpdate(c *echo.Context) error {
	tenantID, err := tenantParam(c)
	if err != nil {
		return err
	}
	var req updateReq
	if err := c.Bind(&req); err != nil {
		return echo.NewHTTPError(http.StatusBadRequest, "request inválida")
	}
	if req.Status == nil && req.Plan == nil {
		return echo.NewHTTPError(http.StatusBadRequest, "no hay cambios")
	}
	if req.Status != nil && !validTenantStatus[*req.Status] {
		return echo.NewHTTPError(http.StatusBadRequest, "estado inválido")
	}

	var quote Quote
	var branding []byte
	if req.Plan != nil {
		pl := req.Plan
		pl.ServiceIDs = uniqueIDs(pl.ServiceIDs)
		q, ok := buildQuote(QuoteInput{Billing: pl.Billing, ScaleTier: pl.ScaleTier, Users: pl.Users,
			Branches: pl.Branches, ServiceIDs: pl.ServiceIDs, VerticalID: pl.VerticalID})
		if !ok {
			return echo.NewHTTPError(http.StatusBadRequest, "plan inválido: revisa nivel, servicios, usuarios (1–200), sucursales (1–50) y periodo")
		}
		quote = q
		var vertical any
		if pl.VerticalID != "" {
			vertical = pl.VerticalID
		}
		branding = mustJSON(map[string]any{
			"services": pl.ServiceIDs, "scale": pl.ScaleTier, "users": pl.Users,
			"branches": pl.Branches, "vertical": vertical, "billing": pl.Billing,
		})
	}

	ctx := c.Request().Context()
	actorID := middleware.GetUserID(c)
	err = p.db.WithTenant(ctx, tenantID, func(tx pgx.Tx) error {
		var oldStatus, oldPlan string
		var oldModules []string
		var oldBranding []byte
		err := tx.QueryRow(ctx, `
			SELECT t.status, t.plan, COALESCE(t.modules, '{}'), COALESCE(ts.branding, '{}'::jsonb)
			FROM tenants t LEFT JOIN tenant_settings ts ON ts.tenant_id = t.id
			WHERE t.id = $1 AND t.deleted_at IS NULL
			FOR UPDATE OF t
		`, tenantID).Scan(&oldStatus, &oldPlan, &oldModules, &oldBranding)
		if errors.Is(err, pgx.ErrNoRows) {
			return errTenantNotFound
		}
		if err != nil {
			return err
		}

		newStatus, newPlan, newModules := oldStatus, oldPlan, oldModules
		if req.Status != nil {
			newStatus = *req.Status
		}
		if req.Plan != nil {
			newPlan, newModules = quote.TenantPlan, append(append([]string{}, quote.CoreModules...), quote.WebModules...)
			if _, err := tx.Exec(ctx, `
				INSERT INTO tenant_settings (tenant_id, branding) VALUES ($1, $2)
				ON CONFLICT (tenant_id) DO UPDATE SET branding = tenant_settings.branding || EXCLUDED.branding
			`, tenantID, branding); err != nil {
				return err
			}
		}
		if _, err := tx.Exec(ctx, `
			UPDATE tenants SET status = $2, plan = $3, modules = $4 WHERE id = $1
		`, tenantID, newStatus, newPlan, newModules); err != nil {
			return err
		}
		// Suspender o cancelar cierra todas las sesiones del negocio (el refresh ya
		// rechaza negocios inactivos; esto además corta las familias vivas).
		if newStatus != "active" && oldStatus == "active" {
			if _, err := tx.Exec(ctx, `
				UPDATE refresh_token_families SET revoked_at = now(), revoke_reason = 'tenant_' || $2
				WHERE tenant_id = $1 AND revoked_at IS NULL
			`, tenantID, newStatus); err != nil {
				return err
			}
		}

		// Auditoría en la misma transacción: si no se registra, no se aplica el cambio.
		meta := mustJSON(map[string]any{
			"before": map[string]any{"status": oldStatus, "plan": oldPlan, "modules": oldModules, "contents": contentsFromBranding(oldBranding)},
			"after":  map[string]any{"status": newStatus, "plan": newPlan, "modules": newModules, "contents": req.Plan},
			"ip":     c.RealIP(),
		})
		_, err = tx.Exec(ctx, `
			INSERT INTO audit_logs (tenant_id, actor_id, actor_type, action, resource_type, resource_id, metadata, severity)
			VALUES ($1, $2, 'superadmin', 'platform.subscription_updated', 'tenant', $1, $3, 'critical')
		`, tenantID, actorID, meta)
		return err
	})
	if errors.Is(err, errTenantNotFound) {
		return echo.NewHTTPError(http.StatusNotFound, "negocio no encontrado")
	}
	if err != nil {
		p.log.Error("actualizar suscripción", zap.Error(err), zap.String("tenant_id", tenantID))
		return echo.NewHTTPError(http.StatusInternalServerError, "no se pudo actualizar el plan")
	}

	d, err := p.loadDetail(ctx, tenantID)
	if err != nil {
		p.log.Error("detalle tras actualizar", zap.Error(err), zap.String("tenant_id", tenantID))
		return echo.NewHTTPError(http.StatusInternalServerError, "plan actualizado; no se pudo recargar el detalle")
	}
	return c.JSON(http.StatusOK, d)
}
