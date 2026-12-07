// Package activation: códigos de activación de la app móvil por plantilla (M1).
//
// M1.2: los códigos se generan en el servidor. Solo se guarda su HMAC con pepper y
// el código en claro se muestra una única vez. Un owner/admin solo puede emitir
// códigos con módulos que su negocio ya tiene (tenants.modules, que únicamente
// cambia facturación o el superadmin: hallazgo C4) y con el cupo de dispositivos
// de su plan. El superadmin (en el papel del sistema de cobro) puede emitirlos
// para cualquier negocio con las mismas reglas.
package activation

import (
	"context"
	"errors"
	"net/http"
	"strings"
	"time"

	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgconn"
	"github.com/labstack/echo/v5"
	"go.uber.org/zap"

	"github.com/ariel/omniserv-api/internal/platform/db"
	"github.com/ariel/omniserv-api/internal/platform/middleware"
	"github.com/ariel/omniserv-api/internal/platform/ratelimit"
)

// Dispositivos por código según el plan del negocio.
var planDeviceLimit = map[string]int{"starter": 1, "pro": 3, "enterprise": 10}

var validModules = map[string]bool{"pos": true, "agenda": true, "crm": true, "inventory": true}

const (
	defaultExpiryDays = 7
	maxExpiryDays     = 30
)

type Service struct {
	db     *db.Pool
	pepper []byte
	signer Signer
	log    *zap.Logger
}

func NewService(pool *db.Pool, pepper string, signer Signer, log *zap.Logger) *Service {
	return &Service{db: pool, pepper: []byte(pepper), signer: signer, log: log.Named("activation")}
}

// RegisterRoutes: tenantAuth para owners/admins; platformAuth para el superadmin;
// deviceAuth para los teléfonos activados.
func (s *Service) RegisterRoutes(g *echo.Group, tenantAuth, tenantMW, platformAuth, deviceAuth echo.MiddlewareFunc, rl ratelimit.Limiter) {
	// Canje público: 5 intentos por IP cada 15 min (auditoría, sección 8.4).
	redeemLimit := ratelimit.Middleware(rl, s.log, "activation_redeem",
		ratelimit.Rule{Name: "ip", Limit: 5, Window: 15 * time.Minute, Key: ratelimit.ByIP})
	refreshLimit := ratelimit.Middleware(rl, s.log, "device_refresh",
		ratelimit.Rule{Name: "ip", Limit: 60, Window: time.Minute, Key: ratelimit.ByIP})
	g.POST("/activation/redeem", s.handleRedeem, redeemLimit)
	g.POST("/activation/refresh", s.handleDeviceRefresh, refreshLimit)

	dev := g.Group("/device", deviceAuth, tenantMW, s.requireActiveDevice)
	dev.GET("/me", s.handleDeviceMe)
	dev.GET("/license", s.handleDeviceLicense)
	dev.GET("/catalog", s.handleDeviceCatalog)
	dev.GET("/payment", s.handleDevicePayment)
	// El teléfono se desvincula a sí mismo (dueño/admin identificado con su PIN en la app).
	dev.POST("/unlink", s.handleDeviceUnlink)
	// El dueño que pagó crea su PIN la primera vez desde el teléfono (mismo flujo que el escritorio).
	dev.POST("/owner-pin", s.handleDeviceOwnerPIN)

	grp := g.Group("/activation/codes", tenantAuth, tenantMW, middleware.RBAC("owner", "admin"))
	grp.POST("", s.handleCreate)
	grp.GET("", s.handleList)
	grp.POST("/:id/revoke", s.handleRevoke)

	g.POST("/platform/tenants/:tenant_id/activation-codes", s.handlePlatformCreate,
		platformAuth, middleware.RBAC(middleware.RoleSuperAdmin))
}

type createReq struct {
	Template      string   `json:"template"`
	Modules       []string `json:"modules"`
	MaxDevices    int      `json:"max_devices"`
	ExpiresInDays int      `json:"expires_in_days"`
}

// CodeInfo es lo que se muestra de un código; Code solo viene al crearlo.
type CodeInfo struct {
	ID          string     `json:"id"`
	Code        string     `json:"code,omitempty"`
	CodeHint    string     `json:"code_hint"`
	Template    string     `json:"template"`
	Modules     []string   `json:"modules"`
	MaxDevices  int        `json:"max_devices"`
	UsedDevices int        `json:"used_devices"`
	ExpiresAt   time.Time  `json:"expires_at"`
	CreatedAt   time.Time  `json:"created_at"`
	RevokedAt   *time.Time `json:"revoked_at,omitempty"`
	Status      string     `json:"status"`
}

type validationError struct{ msg string }

func (e *validationError) Error() string { return e.msg }

func invalid(msg string) error { return &validationError{msg} }

func (s *Service) handleCreate(c *echo.Context) error {
	return s.create(c, middleware.GetTenantID(c), middleware.GetUserID(c))
}

func (s *Service) handlePlatformCreate(c *echo.Context) error {
	// El superadmin no es un usuario del negocio: created_by queda NULL y se audita aparte.
	return s.create(c, c.Param("tenant_id"), "")
}

func (s *Service) create(c *echo.Context, tenantID, actorID string) error {
	var req createReq
	if err := c.Bind(&req); err != nil {
		return echo.NewHTTPError(http.StatusBadRequest, "request inválida")
	}
	req.Template = strings.ToLower(strings.TrimSpace(req.Template))
	if req.Template == "" {
		req.Template = "personalizada"
	}
	if req.ExpiresInDays == 0 {
		req.ExpiresInDays = defaultExpiryDays
	}
	if req.ExpiresInDays < 1 || req.ExpiresInDays > maxExpiryDays {
		return echo.NewHTTPError(http.StatusBadRequest, "expires_in_days debe estar entre 1 y 30")
	}
	ctx := c.Request().Context()

	var info CodeInfo
	err := s.db.WithTenant(ctx, tenantID, func(tx pgx.Tx) error {
		var plan, status string
		var tenantMods []string
		if err := tx.QueryRow(ctx, `
			SELECT plan, status, COALESCE(modules, '{}') FROM tenants WHERE id = $1 AND deleted_at IS NULL
		`, tenantID).Scan(&plan, &status, &tenantMods); err != nil {
			if errors.Is(err, pgx.ErrNoRows) {
				return invalid("negocio no encontrado")
			}
			return err
		}
		if status != "active" {
			return invalid("el negocio no está activo")
		}
		mods, err := resolveModules(req.Modules, tenantMods)
		if err != nil {
			return err
		}
		limit := planDeviceLimit[plan]
		if limit == 0 {
			limit = 1
		}
		if req.MaxDevices == 0 {
			req.MaxDevices = 1
		}
		if req.MaxDevices < 1 || req.MaxDevices > limit {
			return invalid("max_devices supera el límite de tu plan")
		}

		code, err := generateCode()
		if err != nil {
			return err
		}
		body, _ := normalizeCode(code)
		var createdBy *string
		if actorID != "" {
			createdBy = &actorID
		}
		info = CodeInfo{Code: code, CodeHint: body[8:], Template: req.Template, Modules: mods, MaxDevices: req.MaxDevices}
		return tx.QueryRow(ctx, `
			INSERT INTO activation_codes (tenant_id, code_hash, code_hint, template, modules, max_devices, expires_at, created_by)
			VALUES ($1, $2, $3, $4, $5, $6, now() + make_interval(days => $7), $8)
			RETURNING id::text, expires_at, created_at
		`, tenantID, hashCode(s.pepper, body), info.CodeHint, req.Template, mods, req.MaxDevices, req.ExpiresInDays, createdBy,
		).Scan(&info.ID, &info.ExpiresAt, &info.CreatedAt)
	})
	if err != nil {
		var ve *validationError
		if errors.As(err, &ve) {
			return echo.NewHTTPError(http.StatusBadRequest, ve.msg)
		}
		var pgErr *pgconn.PgError
		if errors.As(err, &pgErr) && pgErr.Code == "23514" { // check_violation
			return echo.NewHTTPError(http.StatusBadRequest, "datos del código inválidos")
		}
		s.log.Error("crear código de activación", zap.Error(err))
		return echo.NewHTTPError(http.StatusInternalServerError, "no se pudo generar el código")
	}
	info.Status = "active"
	s.audit(ctx, tenantID, actorID, "activation.code_created", info.ID, map[string]interface{}{
		"modules": info.Modules, "max_devices": info.MaxDevices, "template": info.Template,
		"hint": info.CodeHint, "por_superadmin": actorID == "",
	})
	return c.JSON(http.StatusCreated, info)
}

// resolveModules: sin módulos pedidos se usan los del negocio; si se piden, deben
// ser válidos y estar contratados.
func resolveModules(requested, tenantMods []string) ([]string, error) {
	owned := map[string]bool{}
	for _, m := range tenantMods {
		owned[middleware.NormalizeModule(m)] = true
	}
	if len(requested) == 0 {
		for _, m := range tenantMods {
			requested = append(requested, m)
		}
	}
	seen := map[string]bool{}
	var out []string
	for _, m := range requested {
		n := middleware.NormalizeModule(m)
		if !validModules[n] {
			return nil, invalid("módulo desconocido: " + m)
		}
		if !owned[n] {
			return nil, invalid("el módulo " + n + " no está contratado por el negocio")
		}
		if !seen[n] {
			seen[n] = true
			out = append(out, n)
		}
	}
	if len(out) == 0 {
		return nil, invalid("el negocio no tiene módulos contratados")
	}
	return out, nil
}

func (s *Service) handleList(c *echo.Context) error {
	tenantID := middleware.GetTenantID(c)
	ctx := c.Request().Context()
	list := []CodeInfo{}
	err := s.db.WithTenant(ctx, tenantID, func(tx pgx.Tx) error {
		rows, err := tx.Query(ctx, `
			SELECT id::text, code_hint, template, modules, max_devices, used_devices, expires_at, created_at, revoked_at
			FROM activation_codes WHERE tenant_id = $1
			ORDER BY created_at DESC LIMIT 200
		`, tenantID)
		if err != nil {
			return err
		}
		defer rows.Close()
		now := time.Now()
		for rows.Next() {
			var ci CodeInfo
			if err := rows.Scan(&ci.ID, &ci.CodeHint, &ci.Template, &ci.Modules, &ci.MaxDevices, &ci.UsedDevices, &ci.ExpiresAt, &ci.CreatedAt, &ci.RevokedAt); err != nil {
				return err
			}
			switch {
			case ci.RevokedAt != nil:
				ci.Status = "revoked"
			case ci.UsedDevices >= ci.MaxDevices:
				ci.Status = "used"
			case now.After(ci.ExpiresAt):
				ci.Status = "expired"
			default:
				ci.Status = "active"
			}
			list = append(list, ci)
		}
		return rows.Err()
	})
	if err != nil {
		s.log.Error("listar códigos", zap.Error(err))
		return echo.NewHTTPError(http.StatusInternalServerError, "no se pudieron listar los códigos")
	}
	return c.JSON(http.StatusOK, list)
}

// handleRevoke invalida un código (no desvincula dispositivos ya activados: eso es M1.8).
func (s *Service) handleRevoke(c *echo.Context) error {
	tenantID := middleware.GetTenantID(c)
	id := c.Param("id")
	ctx := c.Request().Context()
	var n int64
	err := s.db.WithTenant(ctx, tenantID, func(tx pgx.Tx) error {
		tag, err := tx.Exec(ctx, `
			UPDATE activation_codes SET revoked_at = now()
			WHERE id::text = $1 AND tenant_id = $2 AND revoked_at IS NULL
		`, id, tenantID)
		n = tag.RowsAffected()
		return err
	})
	if err != nil {
		return echo.NewHTTPError(http.StatusInternalServerError, "no se pudo revocar")
	}
	if n == 0 {
		return echo.NewHTTPError(http.StatusNotFound, "código no encontrado o ya revocado")
	}
	s.audit(ctx, tenantID, middleware.GetUserID(c), "activation.code_revoked", id, nil)
	return c.JSON(http.StatusOK, map[string]string{"id": id, "status": "revoked"})
}

func (s *Service) audit(ctx context.Context, tenantID, actorID, action, resourceID string, meta map[string]interface{}) {
	if meta == nil {
		meta = map[string]interface{}{}
	}
	var actor *string
	if actorID != "" {
		actor = &actorID
	}
	err := s.db.WithTenant(ctx, tenantID, func(tx pgx.Tx) error {
		_, err := tx.Exec(ctx, `
			INSERT INTO audit_logs (tenant_id, actor_id, actor_type, action, resource_type, resource_id, metadata, severity)
			VALUES ($1, $2, 'user', $3, 'activation_code', $4, $5, 'warning')
		`, tenantID, actor, action, resourceID, meta)
		return err
	})
	if err != nil {
		s.log.Error("auditar código de activación", zap.Error(err))
	}
}
