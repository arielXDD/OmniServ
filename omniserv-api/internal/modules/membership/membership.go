// Package membership expone, para la app del negocio, qué funciones (módulos) tiene
// contratadas, cuáles puede agregar y su precio mensual (tarea D.15).
//
// Los módulos del negocio solo cambian por facturación o por la plataforma (hallazgo C4):
//   - Agregar: se crea una solicitud 'pendiente' con el precio que calcula el servidor.
//     El módulo se activa cuando la solicitud se paga. En desarrollo sin Mercado Pago
//     hay un pago simulado (dev-approve), igual que /billing/dev/approve.
//   - Quitar: reduce permisos, así que el dueño puede hacerlo al momento.
//
// Los módulos del token se renuevan en el siguiente /auth/refresh (lee tenants.modules).
package membership

import (
	"context"
	"encoding/json"
	"errors"
	"net/http"
	"slices"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5"
	"github.com/labstack/echo/v5"
	"go.uber.org/zap"

	"github.com/ariel/omniserv-api/internal/modules/billing"
	"github.com/ariel/omniserv-api/internal/platform/db"
	"github.com/ariel/omniserv-api/internal/platform/middleware"
)

// Feature es una función de la app que se puede agregar o quitar.
type Feature struct {
	ID          string // módulo de la app (pos, agenda, crm, inventory)
	Service     string // servicio del cotizador que define el precio
	Name        string
	Description string
}

// Catalog es el orden en que la app muestra las funciones.
var Catalog = []Feature{
	{ID: "pos", Service: "caja", Name: "Cobrar y caja", Description: "Turnos, cobro en efectivo, tarjeta o transferencia y tickets."},
	{ID: "agenda", Service: "agenda", Name: "Agenda y citas", Description: "Citas por persona y hora, con estado y recordatorio."},
	{ID: "crm", Service: "clientes", Name: "Clientes", Description: "Fichas de clientes con su historial de compras y citas."},
	{ID: "inventory", Service: "inventario", Name: "Inventario y proveedores", Description: "Existencias, stock crítico, proveedores y compras."},
}

// FeatureByID busca una función del catálogo.
func FeatureByID(id string) (Feature, bool) {
	for _, f := range Catalog {
		if f.ID == id {
			return f, true
		}
	}
	return Feature{}, false
}

// PriceCents es el precio mensual (sin IVA) de una función.
func PriceCents(f Feature) int {
	cents, _ := billing.ServiceMonthlyCents(f.Service)
	return cents
}

type Service struct {
	db         *db.Pool
	log        *zap.Logger
	devPayment bool
}

// NewService: devPayment habilita el pago simulado (solo desarrollo y sin Mercado Pago).
func NewService(pool *db.Pool, log *zap.Logger, devPayment bool) *Service {
	return &Service{db: pool, log: log.Named("membership"), devPayment: devPayment}
}

func (s *Service) RegisterRoutes(g *echo.Group, authMW, tenantMW echo.MiddlewareFunc) {
	grp := g.Group("/tenant/membership", authMW, tenantMW)
	grp.GET("", s.handleGet)
	owner := middleware.RBAC("owner")
	grp.POST("/requests", s.handleRequest, owner)
	grp.POST("/requests/:id/dev-approve", s.handleDevApprove, owner)
	grp.POST("/requests/:id/cancel", s.handleCancel, owner)
	grp.POST("/modules/:module/remove", s.handleRemove, owner)
}

// FeatureView es lo que ve la app por cada función.
type FeatureView struct {
	ID           string `json:"id"`
	Name         string `json:"name"`
	Description  string `json:"description"`
	MonthlyCents int    `json:"monthly_cents"`
	Active       bool   `json:"active"`
	RequestID    string `json:"request_id,omitempty"` // solicitud pendiente, si hay
}

type MembershipView struct {
	Modules            []string      `json:"modules"`
	Features           []FeatureView `json:"features"`
	ActiveMonthlyCents int           `json:"active_monthly_cents"`
	TaxRate            float64       `json:"tax_rate"`
	CanManage          bool          `json:"can_manage"`
	DevPayment         bool          `json:"dev_payment"`
	// D.36: el plan que se contrató en la web (escala, usuarios, sucursales y todos los
	// servicios, no solo las funciones de la app), al mes y sin IVA. 0 si el negocio no
	// se dio de alta por la web (p. ej. la demo).
	PlanMonthlyCents int    `json:"plan_monthly_cents"`
	PlanName         string `json:"plan_name,omitempty"`
	PlanBilling      string `json:"plan_billing,omitempty"`
}

var (
	errNotFound   = errors.New("no encontrado")
	errLastModule = errors.New("último módulo")
)

// BuildView arma la vista a partir de los módulos activos y las solicitudes pendientes.
func BuildView(active []string, pending map[string]string) MembershipView {
	v := MembershipView{Modules: []string{}, Features: make([]FeatureView, 0, len(Catalog)), TaxRate: 0.16}
	for _, f := range Catalog {
		on := slices.Contains(active, f.ID)
		price := PriceCents(f)
		if on {
			v.Modules = append(v.Modules, f.ID)
			v.ActiveMonthlyCents += price
		}
		fv := FeatureView{ID: f.ID, Name: f.Name, Description: f.Description, MonthlyCents: price, Active: on}
		if !on {
			fv.RequestID = pending[f.ID]
		}
		v.Features = append(v.Features, fv)
	}
	return v
}

func (s *Service) load(ctx context.Context, tx pgx.Tx, tenantID string) (MembershipView, error) {
	var mods []string
	if err := tx.QueryRow(ctx, `
		SELECT COALESCE(modules, '{}') FROM tenants WHERE id = $1 AND deleted_at IS NULL
	`, tenantID).Scan(&mods); err != nil {
		return MembershipView{}, err
	}
	rows, err := tx.Query(ctx, `
		SELECT id::text, module FROM module_requests
		WHERE tenant_id = $1 AND status = 'pendiente'
	`, tenantID)
	if err != nil {
		return MembershipView{}, err
	}
	pending := map[string]string{}
	for rows.Next() {
		var id, mod string
		if err := rows.Scan(&id, &mod); err != nil {
			rows.Close()
			return MembershipView{}, err
		}
		pending[mod] = id
	}
	rows.Close()
	if err := rows.Err(); err != nil {
		return MembershipView{}, err
	}
	v := BuildView(normalize(mods), pending)
	if err := addContractedPlan(ctx, tx, tenantID, &v); err != nil {
		return MembershipView{}, err
	}
	return v, nil
}

// addContractedPlan lee lo que se guardó al pagar (tenant_settings.branding, migración 020)
// y recalcula el plan con el mismo cotizador del cobro.
func addContractedPlan(ctx context.Context, tx pgx.Tx, tenantID string, v *MembershipView) error {
	var raw []byte
	err := tx.QueryRow(ctx, `SELECT branding FROM tenant_settings WHERE tenant_id = $1`, tenantID).Scan(&raw)
	if errors.Is(err, pgx.ErrNoRows) || raw == nil {
		return nil
	}
	if err != nil {
		return err
	}
	var b struct {
		Services []string `json:"services"`
		Scale    string   `json:"scale"`
		Users    int      `json:"users"`
		Branches int      `json:"branches"`
		Vertical *string  `json:"vertical"`
		Billing  string   `json:"billing"`
	}
	if json.Unmarshal(raw, &b) != nil || b.Scale == "" {
		return nil
	}
	vertical := ""
	if b.Vertical != nil {
		vertical = *b.Vertical
	}
	q, ok := billing.PlanQuote(billing.QuoteInput{
		Billing: b.Billing, ScaleTier: b.Scale, Users: b.Users, Branches: b.Branches,
		ServiceIDs: b.Services, VerticalID: vertical,
	})
	if !ok {
		return nil
	}
	v.PlanMonthlyCents = q.MonthlyCents
	v.PlanName = billing.ScaleTierName(b.Scale)
	v.PlanBilling = b.Billing
	return nil
}

// normalize pasa los nombres viejos (caja, citas, clientes…) a los módulos de la app.
func normalize(mods []string) []string {
	out := make([]string, 0, len(mods))
	for _, m := range mods {
		n := middleware.NormalizeModule(m)
		if !slices.Contains(out, n) {
			out = append(out, n)
		}
	}
	return out
}

func (s *Service) respond(c *echo.Context, status int, fn func(ctx context.Context, tx pgx.Tx, tenantID string) error) error {
	tenantID := middleware.GetTenantID(c)
	ctx := c.Request().Context()
	var view MembershipView
	err := s.db.WithTenant(ctx, tenantID, func(tx pgx.Tx) error {
		if fn != nil {
			if err := fn(ctx, tx, tenantID); err != nil {
				return err
			}
		}
		var e error
		view, e = s.load(ctx, tx, tenantID)
		return e
	})
	if err != nil {
		var he *echo.HTTPError
		switch {
		case errors.As(err, &he):
			return he
		case errors.Is(err, errNotFound), errors.Is(err, pgx.ErrNoRows):
			return echo.NewHTTPError(http.StatusNotFound, "solicitud no encontrada")
		case errors.Is(err, errLastModule):
			return echo.NewHTTPError(http.StatusConflict, "el negocio debe conservar al menos una función")
		}
		s.log.Error("membresía", zap.Error(err), zap.String("tenant_id", tenantID))
		return echo.NewHTTPError(http.StatusInternalServerError, "no se pudo leer la membresía")
	}
	view.CanManage = middleware.GetUserRole(c) == "owner"
	view.DevPayment = s.devPayment
	return c.JSON(status, view)
}

func (s *Service) handleGet(c *echo.Context) error {
	return s.respond(c, http.StatusOK, nil)
}

type requestReq struct {
	Module string `json:"module"`
}

func (s *Service) handleRequest(c *echo.Context) error {
	var req requestReq
	if err := c.Bind(&req); err != nil {
		return echo.NewHTTPError(http.StatusBadRequest, "datos inválidos")
	}
	f, ok := FeatureByID(req.Module)
	if !ok {
		return echo.NewHTTPError(http.StatusBadRequest, "función desconocida")
	}
	userID := middleware.GetUserID(c)
	return s.respond(c, http.StatusCreated, func(ctx context.Context, tx pgx.Tx, tenantID string) error {
		var mods []string
		if err := tx.QueryRow(ctx, `SELECT COALESCE(modules, '{}') FROM tenants WHERE id = $1 FOR UPDATE`, tenantID).Scan(&mods); err != nil {
			return err
		}
		if slices.Contains(normalize(mods), f.ID) {
			return echo.NewHTTPError(http.StatusConflict, "esa función ya está en tu membresía")
		}
		// Si ya hay una pendiente se reutiliza (índice único parcial).
		_, err := tx.Exec(ctx, `
			INSERT INTO module_requests (tenant_id, module, monthly_cents, requested_by)
			VALUES ($1, $2, $3, NULLIF($4, '')::uuid)
			ON CONFLICT (tenant_id, module) WHERE status = 'pendiente' DO NOTHING
		`, tenantID, f.ID, PriceCents(f), userID)
		return err
	})
}

func requestID(c *echo.Context) (string, error) {
	id := c.Param("id")
	if _, err := uuid.Parse(id); err != nil {
		return "", echo.NewHTTPError(http.StatusNotFound, "solicitud no encontrada")
	}
	return id, nil
}

func (s *Service) handleDevApprove(c *echo.Context) error {
	if !s.devPayment {
		return echo.NewHTTPError(http.StatusNotFound, "no disponible")
	}
	id, err := requestID(c)
	if err != nil {
		return err
	}
	userID := middleware.GetUserID(c)
	ip := c.RealIP()
	return s.respond(c, http.StatusOK, func(ctx context.Context, tx pgx.Tx, tenantID string) error {
		var mod string
		var cents int
		err := tx.QueryRow(ctx, `
			UPDATE module_requests SET status = 'pagada', paid_at = now()
			WHERE id = $1 AND tenant_id = $2 AND status = 'pendiente'
			RETURNING module, monthly_cents
		`, id, tenantID).Scan(&mod, &cents)
		if errors.Is(err, pgx.ErrNoRows) {
			return errNotFound
		}
		if err != nil {
			return err
		}
		if _, err := tx.Exec(ctx, `
			UPDATE tenants SET modules = array_append(modules, $2)
			WHERE id = $1 AND NOT ($2 = ANY(modules))
		`, tenantID, mod); err != nil {
			return err
		}
		return audit(ctx, tx, tenantID, userID, "membership.module_added", id, map[string]any{
			"module": mod, "monthly_cents": cents, "payment": "simulado", "ip": ip,
		})
	})
}

func (s *Service) handleCancel(c *echo.Context) error {
	id, err := requestID(c)
	if err != nil {
		return err
	}
	return s.respond(c, http.StatusOK, func(ctx context.Context, tx pgx.Tx, tenantID string) error {
		tag, err := tx.Exec(ctx, `
			UPDATE module_requests SET status = 'cancelada'
			WHERE id = $1 AND tenant_id = $2 AND status = 'pendiente'
		`, id, tenantID)
		if err != nil {
			return err
		}
		if tag.RowsAffected() == 0 {
			return errNotFound
		}
		return nil
	})
}

func (s *Service) handleRemove(c *echo.Context) error {
	f, ok := FeatureByID(c.Param("module"))
	if !ok {
		return echo.NewHTTPError(http.StatusBadRequest, "función desconocida")
	}
	userID := middleware.GetUserID(c)
	ip := c.RealIP()
	return s.respond(c, http.StatusOK, func(ctx context.Context, tx pgx.Tx, tenantID string) error {
		var mods []string
		if err := tx.QueryRow(ctx, `SELECT COALESCE(modules, '{}') FROM tenants WHERE id = $1 FOR UPDATE`, tenantID).Scan(&mods); err != nil {
			return err
		}
		norm := normalize(mods)
		if !slices.Contains(norm, f.ID) {
			return echo.NewHTTPError(http.StatusConflict, "esa función no está en tu membresía")
		}
		rest := slices.DeleteFunc(slices.Clone(norm), func(m string) bool { return m == f.ID })
		if len(rest) == 0 {
			return errLastModule
		}
		// Se guardan los nombres normalizados (los alias viejos de ese módulo también se van).
		if _, err := tx.Exec(ctx, `UPDATE tenants SET modules = $2 WHERE id = $1`, tenantID, rest); err != nil {
			return err
		}
		return audit(ctx, tx, tenantID, userID, "membership.module_removed", "", map[string]any{
			"module": f.ID, "before": mods, "after": rest, "ip": ip,
		})
	})
}

// audit registra el cambio en la misma transacción: si no se registra, no se aplica.
func audit(ctx context.Context, tx pgx.Tx, tenantID, userID, action, resourceID string, meta map[string]any) error {
	raw, err := json.Marshal(meta)
	if err != nil {
		return err
	}
	_, err = tx.Exec(ctx, `
		INSERT INTO audit_logs (tenant_id, actor_id, actor_type, action, resource_type, resource_id, metadata, severity)
		VALUES ($1, NULLIF($2, '')::uuid, 'user', $3, 'module_request', NULLIF($4, '')::uuid, $5, 'warning')
	`, tenantID, userID, action, resourceID, raw)
	return err
}
