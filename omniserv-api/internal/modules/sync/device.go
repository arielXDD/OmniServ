package sync

// Sincronización de los teléfonos activados con código (M2.2, M2.3).
//
//   GET  /device/sync/pull?since=<cursor>  cambios del negocio desde el cursor
//   POST /device/sync/batch                eventos del outbox del teléfono
//
// El teléfono no es un usuario: se autentica con su sesión de dispositivo y cada
// evento dice qué empleado lo hizo (`actor_id`, identificado en el teléfono con su
// PIN, M2.4). El servidor solo acepta empleados activos del negocio con PIN y con
// un rol que pueda hacer ese tipo de evento, y solo tipos de evento de módulos que
// la licencia del teléfono incluye hoy.

import (
	"context"
	"fmt"
	"net/http"
	"time"

	"github.com/jackc/pgx/v5"
	"github.com/labstack/echo/v5"
	"go.uber.org/zap"

	"github.com/ariel/omniserv-api/internal/platform/middleware"
	"github.com/ariel/omniserv-api/internal/platform/salecalc"
)

// pullOverlap: margen hacia atrás al leer deltas. Una transacción que empezó antes
// del cursor pero confirmó después tiene updated_at < cursor; con el margen no se
// pierde. Los duplicados no importan: la app hace upsert.
const pullOverlap = 5 * time.Minute

// eventRules: módulo que debe tener la licencia y roles del empleado que pueden
// generar cada tipo de evento desde un teléfono.
var eventRules = map[string]struct {
	modules []string
	roles   []string
}{
	"sale.create":     {[]string{"pos"}, []string{"owner", "admin", "cajero"}},
	"shift.open":      {[]string{"pos"}, []string{"owner", "admin", "cajero"}},
	"shift.close":     {[]string{"pos"}, []string{"owner", "admin", "cajero"}},
	"customer.upsert": {[]string{"crm", "pos"}, []string{"owner", "admin", "cajero"}},
}

// RegisterDeviceRoutes: requireActive es el middleware de activation que verifica
// el dispositivo en cada petición y deja sus módulos efectivos en el contexto.
func (s *Service) RegisterDeviceRoutes(g *echo.Group, deviceAuth, tenantMW, requireActive echo.MiddlewareFunc) {
	dev := g.Group("/device/sync", deviceAuth, tenantMW, requireActive)
	dev.GET("/pull", s.handleDevicePull)
	dev.POST("/batch", s.handleDeviceBatch)
}

// ─── Pull ─────────────────────────────────────────────────────────────────────

type pullItem struct {
	ID         string   `json:"id"`
	SKU        string   `json:"sku"`
	Barcode    string   `json:"barcode"`
	Name       string   `json:"name"`
	Type       string   `json:"type"`
	Unit       string   `json:"unit"`
	BasePrice  float64  `json:"base_price"`
	TaxRatePct float64  `json:"tax_rate_pct"`
	Version    int64    `json:"catalog_version"`
	Stock      *float64 `json:"stock,omitempty"`
	MinStock   *float64 `json:"min_stock,omitempty"`
}

type pullEmployee struct {
	ID       string `json:"id"`
	FullName string `json:"full_name"`
	Role     string `json:"role"`
	PINHash  string `json:"pin_hash"`
}

type pullSection[T any] struct {
	Upserts []T      `json:"upserts"`
	Deletes []string `json:"deletes"`
}

type pullResponse struct {
	Cursor    string                    `json:"cursor"`
	Full      bool                      `json:"full"`
	Modules   []string                  `json:"modules"`
	Catalog   *pullSection[pullItem]    `json:"catalog,omitempty"`
	Employees pullSection[pullEmployee] `json:"employees"`
}

func (s *Service) handleDevicePull(c *echo.Context) error {
	tenantID := middleware.GetTenantID(c)
	mods, _ := c.Get(string(middleware.CtxModules)).([]string)
	ctx := c.Request().Context()

	var since time.Time
	full := true
	if raw := c.QueryParam("since"); raw != "" {
		t, err := time.Parse(time.RFC3339Nano, raw)
		if err != nil || t.After(time.Now().Add(time.Minute)) {
			return echo.NewHTTPError(http.StatusBadRequest, "cursor inválido")
		}
		since, full = t.Add(-pullOverlap), false
	}

	res := pullResponse{Full: full, Modules: mods}
	res.Employees = pullSection[pullEmployee]{Upserts: []pullEmployee{}, Deletes: []string{}}
	withCatalog := middleware.HasModule(mods, "pos") || middleware.HasModule(mods, "inventory")
	withStock := middleware.HasModule(mods, "inventory")

	err := s.db.WithTenant(ctx, tenantID, func(tx pgx.Tx) error {
		// El cursor es la hora de inicio de esta transacción (la misma base que updated_at).
		var now time.Time
		if err := tx.QueryRow(ctx, `SELECT now()`).Scan(&now); err != nil {
			return err
		}
		res.Cursor = now.UTC().Format(time.RFC3339Nano)

		if err := s.pullEmployees(ctx, tx, tenantID, full, since, &res.Employees); err != nil {
			return fmt.Errorf("empleados: %w", err)
		}
		if withCatalog {
			sec := pullSection[pullItem]{Upserts: []pullItem{}, Deletes: []string{}}
			if err := s.pullCatalog(ctx, tx, tenantID, full, since, withStock, &sec); err != nil {
				return fmt.Errorf("catálogo: %w", err)
			}
			res.Catalog = &sec
		}
		return nil
	})
	if err != nil {
		s.log.Error("pull del dispositivo", zap.Error(err))
		return echo.NewHTTPError(http.StatusInternalServerError, "no se pudieron leer los cambios")
	}
	return c.JSON(http.StatusOK, res)
}

// pullEmployees: solo empleados activos con PIN. Los que dejaron de serlo (suspendidos,
// borrados, sin PIN) dentro de la ventana van en `deletes` para que el teléfono los quite.
func (s *Service) pullEmployees(ctx context.Context, tx pgx.Tx, tenantID string, full bool, since time.Time, out *pullSection[pullEmployee]) error {
	rows, err := tx.Query(ctx, `
		SELECT id::text, full_name, role, COALESCE(pin_hash, ''),
		       (status = 'active' AND deleted_at IS NULL AND pin_hash IS NOT NULL) AS eligible
		FROM users
		WHERE tenant_id = $1 AND ($2 OR updated_at > $3)
		ORDER BY full_name
	`, tenantID, full, since)
	if err != nil {
		return err
	}
	defer rows.Close()
	for rows.Next() {
		var e pullEmployee
		var eligible bool
		if err := rows.Scan(&e.ID, &e.FullName, &e.Role, &e.PINHash, &eligible); err != nil {
			return err
		}
		switch {
		case eligible:
			out.Upserts = append(out.Upserts, e)
		case !full:
			out.Deletes = append(out.Deletes, e.ID)
		}
	}
	return rows.Err()
}

// pullCatalog: ítems activos (sin costos). Un cambio de existencias también cuenta
// como cambio del ítem. Ítems desactivados o borrados en la ventana van en `deletes`.
func (s *Service) pullCatalog(ctx context.Context, tx pgx.Tx, tenantID string, full bool, since time.Time, withStock bool, out *pullSection[pullItem]) error {
	rows, err := tx.Query(ctx, `
		SELECT i.id::text, COALESCE(i.sku,''), COALESCE(i.barcode,''), i.name, i.type,
		       COALESCE(i.unit,''), i.base_price, i.tax_rate_pct, i.catalog_version,
		       inv.quantity, inv.min_stock,
		       (i.is_active AND i.deleted_at IS NULL) AS eligible
		FROM items i
		LEFT JOIN inventory inv ON inv.item_id = i.id AND inv.tenant_id = i.tenant_id
		WHERE i.tenant_id = $1
		  AND ($2 OR i.updated_at > $3 OR inv.updated_at > $3)
		  AND ($2 = false OR (i.is_active AND i.deleted_at IS NULL))
		ORDER BY i.name
	`, tenantID, full, since)
	if err != nil {
		return err
	}
	defer rows.Close()
	for rows.Next() {
		var it pullItem
		var qty, minStock *float64
		var eligible bool
		if err := rows.Scan(&it.ID, &it.SKU, &it.Barcode, &it.Name, &it.Type, &it.Unit,
			&it.BasePrice, &it.TaxRatePct, &it.Version, &qty, &minStock, &eligible); err != nil {
			return err
		}
		if !eligible {
			out.Deletes = append(out.Deletes, it.ID)
			continue
		}
		if withStock {
			it.Stock, it.MinStock = qty, minStock
		}
		out.Upserts = append(out.Upserts, it)
	}
	return rows.Err()
}

// ─── Batch ────────────────────────────────────────────────────────────────────

type deviceBatchRequest struct {
	Events []SyncEvent `json:"events"`
}

func (s *Service) handleDeviceBatch(c *echo.Context) error {
	var req deviceBatchRequest
	if err := c.Bind(&req); err != nil {
		return echo.NewHTTPError(http.StatusBadRequest, "request inválida")
	}
	if len(req.Events) == 0 {
		return echo.NewHTTPError(http.StatusBadRequest, "el lote no tiene eventos")
	}
	if len(req.Events) > s.cfg.MaxBatchSize {
		return echo.NewHTTPError(http.StatusRequestEntityTooLarge,
			fmt.Sprintf("batch excede el máximo de %d eventos", s.cfg.MaxBatchSize))
	}
	tenantID, deviceID := middleware.GetTenantID(c), middleware.GetDeviceID(c)
	mods, _ := c.Get(string(middleware.CtxModules)).([]string)
	ctx := c.Request().Context()

	// Empleados habilitados en teléfonos (activos y con PIN), leídos una vez por lote.
	staff := map[string]string{}
	var batchID string
	err := s.db.WithTenant(ctx, tenantID, func(tx pgx.Tx) error {
		if err := salecalc.VerifyDevice(ctx, tx, tenantID, deviceID); err != nil {
			return err
		}
		rows, err := tx.Query(ctx, `
			SELECT id::text, role FROM users
			WHERE tenant_id = $1 AND status = 'active' AND deleted_at IS NULL AND pin_hash IS NOT NULL
		`, tenantID)
		if err != nil {
			return err
		}
		for rows.Next() {
			var id, role string
			if err := rows.Scan(&id, &role); err != nil {
				rows.Close()
				return err
			}
			staff[id] = role
		}
		rows.Close()
		if err := rows.Err(); err != nil {
			return err
		}
		return tx.QueryRow(ctx, `
			INSERT INTO sync_batches (tenant_id, device_id, event_count)
			VALUES ($1, $2, $3) RETURNING id::text
		`, tenantID, deviceID, len(req.Events)).Scan(&batchID)
	})
	if err != nil {
		if salecalc.IsValidation(err) {
			return echo.NewHTTPError(http.StatusForbidden, err.Error())
		}
		s.log.Error("crear sync batch del dispositivo", zap.Error(err))
		return echo.NewHTTPError(http.StatusInternalServerError, "no se pudo registrar el lote")
	}

	res := SyncBatchResponse{BatchID: batchID, Received: len(req.Events)}
	for _, evt := range req.Events {
		if reason := authorizeDeviceEvent(evt, mods, staff); reason != "" {
			res.Rejected++
			res.RejectedItems = append(res.RejectedItems, RejectedEvent{EventID: evt.EventID, Reason: reason})
			continue
		}
		result, reason := s.processEvent(ctx, tenantID, deviceID, evt.ActorID, evt)
		switch result {
		case "rejected":
			res.Rejected++
			res.RejectedItems = append(res.RejectedItems, RejectedEvent{EventID: evt.EventID, Reason: reason})
		case "duplicate":
			res.Duplicates++
		default:
			res.Applied++
		}
	}
	s.finishBatch(ctx, tenantID, batchID, res.Applied+res.Duplicates, res.Rejected)
	s.log.Info("sync batch del dispositivo",
		zap.String("batch_id", batchID), zap.String("device_id", deviceID),
		zap.Int("applied", res.Applied), zap.Int("rejected", res.Rejected))
	return c.JSON(http.StatusOK, res)
}

// authorizeDeviceEvent devuelve el motivo de rechazo, o "" si el evento se puede procesar.
func authorizeDeviceEvent(evt SyncEvent, mods []string, staff map[string]string) string {
	rule, ok := eventRules[evt.EventType]
	if !ok {
		return "tipo de evento no permitido desde un teléfono: " + evt.EventType
	}
	licensed := false
	for _, m := range rule.modules {
		licensed = licensed || middleware.HasModule(mods, m)
	}
	if !licensed {
		return "la licencia de este teléfono no incluye este tipo de evento"
	}
	role, ok := staff[evt.ActorID]
	if !ok {
		return "empleado no válido, suspendido o sin PIN"
	}
	for _, r := range rule.roles {
		if r == role {
			return ""
		}
	}
	return "el rol del empleado no permite esta acción"
}
