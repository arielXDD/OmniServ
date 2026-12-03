package pos

import (
	"bytes"
	"context"
	"errors"
	"fmt"
	"net/http"
	"strings"
	"time"

	"github.com/jackc/pgx/v5"
	"github.com/labstack/echo/v5"
	"go.uber.org/zap"

	"github.com/ariel/omniserv-api/internal/platform/config"
	"github.com/ariel/omniserv-api/internal/platform/db"
	"github.com/ariel/omniserv-api/internal/platform/middleware"
	"github.com/ariel/omniserv-api/internal/platform/salecalc"
)

// Service implementa la lógica de caja (POS) del sistema.
type Service struct {
	db  *db.Pool
	cfg *config.Config
	log *zap.Logger
}

func NewService(pool *db.Pool, cfg *config.Config, log *zap.Logger) *Service {
	return &Service{db: pool, cfg: cfg, log: log}
}

// RegisterRoutes registra los endpoints del módulo POS.
func (s *Service) RegisterRoutes(g *echo.Group, authMW, tenantMW echo.MiddlewareFunc) {
	pos := g.Group("/pos", authMW, tenantMW, middleware.RequireModule("pos"))

	// Turno de caja
	pos.POST("/shifts", s.handleOpenShift, middleware.RBAC("owner", "admin", "cajero"))
	pos.POST("/shifts/open", s.handleOpenShift, middleware.RBAC("owner", "admin", "cajero"))
	pos.POST("/shifts/:id/close", s.handleCloseShift, middleware.RBAC("owner", "admin", "cajero"))
	pos.GET("/shifts/current", s.handleCurrentShift, middleware.RBAC("owner", "admin", "cajero"))

	// Ventas
	pos.POST("/sales", s.handleCreateSale, middleware.RBAC("owner", "admin", "cajero"))
	pos.POST("/sales/:id/void", s.handleVoidSale, middleware.RBAC("owner", "admin"))
	pos.GET("/sales", s.handleListSales, middleware.RBAC("owner", "admin", "cajero"))
	pos.GET("/sales/:id", s.handleGetSale, middleware.RBAC("owner", "admin", "cajero"))
	pos.GET("/sales/:id/ticket", s.handleGetTicket, middleware.RBAC("owner", "admin", "cajero"))
	pos.GET("/sales/:id/ticket/escpos", s.handleGetTicketEscPos, middleware.RBAC("owner", "admin", "cajero"))

	// Caja
	pos.POST("/drawer/open", s.handleOpenDrawer, middleware.RBAC("owner", "admin", "cajero"))
}

// ─── DTOs ─────────────────────────────────────────────────────────────────────

type OpenShiftRequest struct {
	OpeningAmount float64 `json:"opening_amount" validate:"min=0"`
	DeviceID      string  `json:"device_id"`
}

type CloseShiftRequest struct {
	ClosingAmount float64 `json:"closing_amount" validate:"min=0"`
	Notes         string  `json:"notes"`
}

// SaleItemRequest representa un ítem en la petición de venta desde el cliente.
// El servidor SIEMPRE recalcula el precio; estos valores se usan para comparar.
type SaleItemRequest struct {
	ItemID      string  `json:"item_id"      validate:"required"`
	Quantity    float64 `json:"quantity"     validate:"required,gt=0"`
	DiscountPct float64 `json:"discount_pct" validate:"min=0,max=100"`
}

type PaymentRequest struct {
	Method    string  `json:"method"    validate:"required,oneof=cash card transfer voucher"`
	Amount    float64 `json:"amount"    validate:"required,gt=0"`
	Reference string  `json:"reference"`
}

type CreateSaleRequest struct {
	// event_id: UUIDv7 generado en el POS para idempotencia (reintento seguro)
	EventID    string            `json:"event_id"    validate:"required"`
	CustomerID string            `json:"customer_id"`
	ShiftID    string            `json:"shift_id"    validate:"required"`
	Items      []SaleItemRequest `json:"items"       validate:"required,min=1"`
	Payments   []PaymentRequest  `json:"payments"    validate:"required,min=1"`
	DeviceID   string            `json:"device_id"`
	ClientTime *time.Time        `json:"client_time"`
	Notes      string            `json:"notes"`
	// El cliente puede enviar sus totales calculados para detección de drift
	ClientSubtotal float64 `json:"client_subtotal"`
	ClientTotal    float64 `json:"client_total"`
}

// toCalcInputs convierte los DTOs de la petición al formato de salecalc.
func toCalcInputs(items []SaleItemRequest, payments []PaymentRequest) ([]salecalc.ItemInput, []salecalc.PaymentInput) {
	ii := make([]salecalc.ItemInput, len(items))
	for i, it := range items {
		ii[i] = salecalc.ItemInput{ItemID: it.ItemID, Quantity: it.Quantity, DiscountPct: it.DiscountPct}
	}
	pp := make([]salecalc.PaymentInput, len(payments))
	for i, p := range payments {
		pp[i] = salecalc.PaymentInput{Method: p.Method, Amount: p.Amount, Reference: p.Reference}
	}
	return ii, pp
}

type VoidSaleRequest struct {
	Reason       string `json:"reason"        validate:"required,min=10"`
	AuthorizerID string `json:"authorizer_id"` // supervisor que autoriza
}

// ─── Handlers ────────────────────────────────────────────────────────────────

func (s *Service) handleOpenShift(c *echo.Context) error {
	var req OpenShiftRequest
	if err := c.Bind(&req); err != nil {
		return echo.NewHTTPError(http.StatusBadRequest, "request inválida")
	}

	tenantID := middleware.GetTenantID(c)
	cashierID := middleware.GetUserID(c)
	ctx := c.Request().Context()

	var shiftID string
	err := s.db.WithTenant(ctx, tenantID, func(tx pgx.Tx) error {
		// Verificar que no haya un turno abierto para este cajero
		var exists bool
		err := tx.QueryRow(ctx, `
			SELECT EXISTS(
			    SELECT 1 FROM cash_shifts
			    WHERE tenant_id = $1 AND cashier_id = $2 AND status = 'open'
			)
		`, tenantID, cashierID).Scan(&exists)
		if err != nil {
			return err
		}
		if exists {
			return fmt.Errorf("ya existe un turno abierto para este cajero")
		}

		var devIDPtr *string
		if req.DeviceID != "" {
			devIDPtr = &req.DeviceID
		}

		return tx.QueryRow(ctx, `
			INSERT INTO cash_shifts (tenant_id, cashier_id, device_id, opening_amount)
			VALUES ($1, $2, $3, $4)
			RETURNING id::text
		`, tenantID, cashierID, devIDPtr, req.OpeningAmount).Scan(&shiftID)
	})
	if err != nil {
		return echo.NewHTTPError(http.StatusConflict, err.Error())
	}

	s.auditAsync(tenantID, cashierID, "shift.open", "cash_shift", shiftID,
		map[string]interface{}{"opening_amount": req.OpeningAmount}, "info")

	return c.JSON(http.StatusCreated, map[string]string{
		"shift_id": shiftID,
		"message":  "turno de caja abierto",
	})
}

func (s *Service) handleCloseShift(c *echo.Context) error {
	shiftID := c.Param("id")
	var req CloseShiftRequest
	if err := c.Bind(&req); err != nil {
		return echo.NewHTTPError(http.StatusBadRequest, "request inválida")
	}

	tenantID := middleware.GetTenantID(c)
	cashierID := middleware.GetUserID(c)
	ctx := c.Request().Context()

	var expectedAmount float64
	err := s.db.WithTenant(ctx, tenantID, func(tx pgx.Tx) error {
		// Calcular el monto esperado: apertura + suma de ventas en efectivo - devoluciones
		err := tx.QueryRow(ctx, `
			SELECT cs.opening_amount + COALESCE(SUM(
			    CASE WHEN sp.method = 'cash' THEN sp.amount ELSE 0 END
			), 0)
			FROM cash_shifts cs
			LEFT JOIN sales s ON s.shift_id = cs.id AND s.status = 'confirmed'
			LEFT JOIN sale_payments sp ON sp.sale_id = s.id
			WHERE cs.id = $1 AND cs.cashier_id = $2 AND cs.status = 'open'
			GROUP BY cs.id, cs.opening_amount
		`, shiftID, cashierID).Scan(&expectedAmount)
		if err != nil {
			return fmt.Errorf("turno no encontrado o no pertenece a este cajero")
		}

		difference := req.ClosingAmount - expectedAmount
		_, err = tx.Exec(ctx, `
			UPDATE cash_shifts
			SET status = 'closed',
			    closed_at = now(),
			    closing_amount = $1,
			    expected_amount = $2,
			    difference = $3,
			    notes = $4
			WHERE id = $5
		`, req.ClosingAmount, expectedAmount, difference, req.Notes, shiftID)
		return err
	})
	if err != nil {
		return echo.NewHTTPError(http.StatusBadRequest, err.Error())
	}

	s.auditAsync(tenantID, cashierID, "shift.close", "cash_shift", shiftID,
		map[string]interface{}{
			"closing_amount":  req.ClosingAmount,
			"expected_amount": expectedAmount,
		}, "info")

	return c.JSON(http.StatusOK, map[string]interface{}{
		"shift_id":        shiftID,
		"expected_amount": expectedAmount,
		"closing_amount":  req.ClosingAmount,
		"difference":      req.ClosingAmount - expectedAmount,
	})
}

func (s *Service) handleCurrentShift(c *echo.Context) error {
	tenantID := middleware.GetTenantID(c)
	cashierID := middleware.GetUserID(c)
	ctx := c.Request().Context()

	type ShiftResponse struct {
		ID            string    `json:"id"`
		OpeningAmount float64   `json:"opening_amount"`
		OpenedAt      time.Time `json:"opened_at"`
		Status        string    `json:"status"`
	}

	var shift ShiftResponse
	err := s.db.WithTenant(ctx, tenantID, func(tx pgx.Tx) error {
		return tx.QueryRow(ctx, `
			SELECT id::text, opening_amount, opened_at, status
			FROM cash_shifts
			WHERE tenant_id = $1 AND cashier_id = $2 AND status = 'open'
			LIMIT 1
		`, tenantID, cashierID).Scan(&shift.ID, &shift.OpeningAmount, &shift.OpenedAt, &shift.Status)
	})
	if err == pgx.ErrNoRows {
		return echo.NewHTTPError(http.StatusNotFound, "no hay turno abierto")
	}
	if err != nil {
		return err
	}

	return c.JSON(http.StatusOK, shift)
}

// handleCreateSale es el endpoint más crítico del sistema.
// El servidor RECALCULA todos los precios y totales. Nunca confía en los del cliente.
func (s *Service) handleCreateSale(c *echo.Context) error {
	var req CreateSaleRequest
	if err := c.Bind(&req); err != nil {
		return echo.NewHTTPError(http.StatusBadRequest, "request inválida")
	}

	tenantID := middleware.GetTenantID(c)
	cashierID := middleware.GetUserID(c)
	// El dispositivo sale del token (claim "did"), nunca del body.
	deviceID := middleware.GetDeviceID(c)
	ctx := c.Request().Context()

	itemsIn, paymentsIn := toCalcInputs(req.Items, req.Payments)
	if req.EventID == "" {
		return echo.NewHTTPError(http.StatusBadRequest, "event_id requerido")
	}
	if err := salecalc.ValidateInput(itemsIn, paymentsIn); err != nil {
		return echo.NewHTTPError(http.StatusBadRequest, err.Error())
	}

	var saleID string
	var ticketNum int64
	var negatives []StockWarning
	err := s.db.WithTenant(ctx, tenantID, func(tx pgx.Tx) error {
		// 1. Verificar que el event_id no existe (idempotencia)
		var exists bool
		if err := tx.QueryRow(ctx,
			"SELECT EXISTS(SELECT 1 FROM sales WHERE tenant_id = $1 AND event_id = $2)",
			tenantID, req.EventID,
		).Scan(&exists); err != nil {
			return err
		}
		if exists {
			// Idempotente: devolver el ID existente
			return tx.QueryRow(ctx,
				"SELECT id::text FROM sales WHERE tenant_id = $1 AND event_id = $2",
				tenantID, req.EventID,
			).Scan(&saleID)
		}

		// 2. Verificar turno abierto del cajero y, si la sesión es de un dispositivo, que siga activo
		if err := salecalc.VerifyShift(ctx, tx, tenantID, req.ShiftID, cashierID, true); err != nil {
			return err
		}
		if deviceID != "" {
			if err := salecalc.VerifyDevice(ctx, tx, tenantID, deviceID); err != nil {
				return err
			}
		}

		// 3. Recalcular precios en el servidor (NUNCA del cliente) con el tope de descuento
		calc, err := salecalc.Compute(ctx, tx, tenantID, itemsIn)
		if err != nil {
			return err
		}
		subtotal, taxTotal, total := calc.Subtotal, calc.TaxTotal, calc.Total

		// 4. Verificar totales contra lo que mandó el cliente (detección de drift)
		if req.ClientTotal > 0 {
			drift := total - req.ClientTotal
			if drift < -0.05 || drift > 0.05 {
				s.log.Warn("drift de total detectado en venta",
					zap.String("tenant_id", tenantID),
					zap.String("cashier_id", cashierID),
					zap.Float64("server_total", total),
					zap.Float64("client_total", req.ClientTotal),
				)
				// Audit pero NO rechazar automáticamente (puede ser redondeo)
				// En casos extremos: poner en quarantine
			}
		}

		// 5. Verificar que los pagos cubren el total
		if err := salecalc.CheckPayments(total, paymentsIn); err != nil {
			return err
		}

		// 6. Detectar reloj: calcular drift
		var clockDrift *int
		if req.ClientTime != nil {
			driftSecs := int(time.Since(*req.ClientTime).Abs().Seconds())
			maxDriftSecs := s.cfg.Sync.MaxClockDriftMins * 60
			if driftSecs > maxDriftSecs {
				s.log.Warn("drift de reloj excesivo en venta",
					zap.Int("drift_seconds", driftSecs),
					zap.String("device_id", deviceID),
				)
			}
			clockDrift = &driftSecs
		}
		_ = clockDrift // usado al registrar sync_event

		// 7. Insertar venta (inmutable)
		origin := "online"
		if req.ClientTime != nil && time.Since(*req.ClientTime) > 30*time.Second {
			origin = "offline"
		}

		var devIDPtr, custIDPtr *string
		if deviceID != "" {
			devIDPtr = &deviceID
		}
		if req.CustomerID != "" {
			custIDPtr = &req.CustomerID
		}

		if err := tx.QueryRow(ctx, `
			INSERT INTO sales (
			    tenant_id, shift_id, device_id, cashier_id, customer_id,
			    ticket_number, subtotal, tax_amt, total, event_id, origin, client_time, notes
			) VALUES ($1, $2, $3, $4, $5, nextval('ticket_number_seq'), $6, $7, $8, $9, $10, $11, $12)
			RETURNING id::text, ticket_number
		`, tenantID, req.ShiftID, devIDPtr, cashierID, custIDPtr,
			subtotal, taxTotal, total, req.EventID, origin, req.ClientTime, req.Notes,
		).Scan(&saleID, &ticketNum); err != nil {
			return fmt.Errorf("insertar venta: %w", err)
		}

		// 8. Insertar ítems de la venta (snapshot de precios)
		for _, li := range calc.Lines {
			if _, err := tx.Exec(ctx, `
				INSERT INTO sale_items (sale_id, tenant_id, item_id, item_name, unit_price, quantity, discount_pct, tax_rate_pct, line_total)
				VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9)
			`, saleID, tenantID, li.ItemID, li.ItemName, li.UnitPrice, li.Quantity,
				li.DiscountPct, li.TaxRatePct, li.LineTotal,
			); err != nil {
				return fmt.Errorf("insertar ítem de venta: %w", err)
			}
		}

		// 9. Insertar pagos
		for _, p := range req.Payments {
			if _, err := tx.Exec(ctx, `
				INSERT INTO sale_payments (sale_id, tenant_id, method, amount, reference)
				VALUES ($1, $2, $3, $4, $5)
			`, saleID, tenantID, p.Method, p.Amount, p.Reference); err != nil {
				return fmt.Errorf("insertar pago: %w", err)
			}
		}

		// 10. Descontar existencias en la misma transacción (QA.3, QA.8). La venta no se frena si el
		// conteo del sistema está desfasado: la existencia queda en negativo y se avisa en la respuesta.
		for _, li := range calc.Lines {
			after, err := moveStock(ctx, tx, tenantID, li.ItemID, -li.Quantity, "sale", saleID, cashierID, "Venta")
			if err != nil {
				return fmt.Errorf("descontar existencias: %w", err)
			}
			if after != nil && *after < 0 {
				negatives = append(negatives, StockWarning{ItemID: li.ItemID, Name: li.ItemName, QtyAfter: *after})
			}
		}

		return nil
	})
	if err != nil {
		if salecalc.IsValidation(err) {
			return echo.NewHTTPError(http.StatusUnprocessableEntity, err.Error())
		}
		s.log.Error("crear venta", zap.Error(err), zap.String("tenant_id", tenantID))
		return echo.NewHTTPError(http.StatusInternalServerError, "no se pudo registrar la venta")
	}

	s.auditAsync(tenantID, cashierID, "sale.create", "sale", saleID,
		map[string]interface{}{"event_id": req.EventID}, "info")

	out := map[string]interface{}{
		"sale_id":       saleID,
		"ticket_number": ticketNum,
		"message":       "venta registrada",
	}
	if len(negatives) > 0 {
		out["stock_warnings"] = negatives
		s.log.Warn("venta con existencias en negativo", zap.String("tenant_id", tenantID), zap.Int("items", len(negatives)))
	}
	return c.JSON(http.StatusCreated, out)
}

func (s *Service) handleVoidSale(c *echo.Context) error {
	saleID := c.Param("id")
	var req VoidSaleRequest
	if err := c.Bind(&req); err != nil {
		return echo.NewHTTPError(http.StatusBadRequest, "request inválida")
	}

	tenantID := middleware.GetTenantID(c)
	actorID := middleware.GetUserID(c)
	ctx := c.Request().Context()

	if len([]rune(strings.TrimSpace(req.Reason))) < 10 {
		return echo.NewHTTPError(http.StatusBadRequest, "escribe el motivo de la anulación (mínimo 10 caracteres)")
	}

	err := s.db.WithTenant(ctx, tenantID, func(tx pgx.Tx) error {
		// FOR UPDATE: dos anulaciones simultáneas no devuelven dos veces las existencias.
		var status string
		if err := tx.QueryRow(ctx,
			"SELECT status FROM sales WHERE id = $1 AND tenant_id = $2 FOR UPDATE", saleID, tenantID,
		).Scan(&status); err != nil {
			return echo.NewHTTPError(http.StatusNotFound, "venta no encontrada")
		}
		if status == "voided" {
			return echo.NewHTTPError(http.StatusConflict, "la venta ya fue anulada")
		}

		// Insertar evento de anulación (la venta no se modifica)
		var authIDPtr *string
		if req.AuthorizerID != "" {
			authIDPtr = &req.AuthorizerID
		}
		if _, err := tx.Exec(ctx, `
			INSERT INTO sale_voids (sale_id, tenant_id, actor_id, authorizer_id, reason)
			VALUES ($1, $2, $3, $4, $5)
		`, saleID, tenantID, actorID, authIDPtr, strings.TrimSpace(req.Reason)); err != nil {
			return err
		}

		// Devolver las existencias de lo vendido (QA.2).
		rows, err := tx.Query(ctx, `
			SELECT item_id::text, quantity FROM sale_items WHERE sale_id = $1 AND tenant_id = $2
		`, saleID, tenantID)
		if err != nil {
			return err
		}
		type line struct {
			itemID string
			qty    float64
		}
		var lines []line
		for rows.Next() {
			var l line
			if err := rows.Scan(&l.itemID, &l.qty); err != nil {
				rows.Close()
				return err
			}
			lines = append(lines, l)
		}
		rows.Close()
		if err := rows.Err(); err != nil {
			return err
		}
		for _, l := range lines {
			if _, err := moveStock(ctx, tx, tenantID, l.itemID, l.qty, "return", saleID, actorID, "Anulación de venta"); err != nil {
				return err
			}
		}

		_, err = tx.Exec(ctx,
			"UPDATE sales SET status = 'voided' WHERE id = $1 AND tenant_id = $2", saleID, tenantID)
		return err
	})
	if err != nil {
		var he *echo.HTTPError
		if errors.As(err, &he) {
			return he
		}
		s.log.Error("anular venta", zap.Error(err), zap.String("tenant_id", tenantID))
		return echo.NewHTTPError(http.StatusInternalServerError, "no se pudo anular la venta")
	}

	s.auditAsync(tenantID, actorID, "sale.void", "sale", saleID,
		map[string]interface{}{"reason": req.Reason, "authorizer_id": req.AuthorizerID}, "warning")

	return c.JSON(http.StatusOK, map[string]string{
		"sale_id": saleID,
		"message": "venta anulada",
	})
}

func (s *Service) handleListSales(c *echo.Context) error {
	tenantID := middleware.GetTenantID(c)
	ctx := c.Request().Context()

	type SaleSummary struct {
		ID         string    `json:"id"`
		Total      float64   `json:"total"`
		Status     string    `json:"status"`
		Origin     string    `json:"origin"`
		ServerTime time.Time `json:"server_time"`
	}

	var sales []SaleSummary
	err := s.db.WithTenant(ctx, tenantID, func(tx pgx.Tx) error {
		rows, err := tx.Query(ctx, `
			SELECT id::text, total, status, origin, server_time
			FROM sales
			WHERE tenant_id = $1
			ORDER BY server_time DESC
			LIMIT 50
		`, tenantID)
		if err != nil {
			return err
		}
		defer rows.Close()

		for rows.Next() {
			var s SaleSummary
			if err := rows.Scan(&s.ID, &s.Total, &s.Status, &s.Origin, &s.ServerTime); err != nil {
				return err
			}
			sales = append(sales, s)
		}
		return rows.Err()
	})
	if err != nil {
		return err
	}

	return c.JSON(http.StatusOK, sales)
}

func (s *Service) handleGetSale(c *echo.Context) error {
	saleID := c.Param("id")
	tenantID := middleware.GetTenantID(c)
	ctx := c.Request().Context()

	var result map[string]interface{}
	err := s.db.WithTenant(ctx, tenantID, func(tx pgx.Tx) error {
		row := tx.QueryRow(ctx, `
			SELECT id::text, subtotal, tax_amt, total, status, origin, server_time, notes
			FROM sales WHERE id = $1 AND tenant_id = $2
		`, saleID, tenantID)
		var id, status, origin, notes string
		var subtotal, taxAmt, total float64
		var serverTime time.Time
		if err := row.Scan(&id, &subtotal, &taxAmt, &total, &status, &origin, &serverTime, &notes); err != nil {
			return err
		}
		result = map[string]interface{}{
			"id":          id,
			"subtotal":    subtotal,
			"tax_amt":     taxAmt,
			"total":       total,
			"status":      status,
			"origin":      origin,
			"server_time": serverTime,
			"notes":       notes,
		}
		return nil
	})
	if err == pgx.ErrNoRows {
		return echo.NewHTTPError(http.StatusNotFound, "venta no encontrada")
	}
	if err != nil {
		return err
	}

	return c.JSON(http.StatusOK, result)
}

func (s *Service) handleOpenDrawer(c *echo.Context) error {
	tenantID := middleware.GetTenantID(c)
	actorID := middleware.GetUserID(c)
	deviceID, _ := c.Get(string(middleware.CtxDeviceID)).(string)

	// El comando real de apertura del cajón lo ejecuta el POS local (Tauri).
	// Este endpoint solo registra el evento de auditoría en la nube.
	s.auditAsync(tenantID, actorID, "cash.drawer_open", "device", deviceID,
		map[string]interface{}{"ip": c.RealIP()}, "info")

	return c.JSON(http.StatusOK, map[string]string{
		"message": "apertura de cajón registrada",
	})
}

func (s *Service) auditAsync(tenantID, actorID, action, resourceType, resourceID string, metadata map[string]interface{}, severity string) {
	// Detección proactiva de anomalías y alertas de seguridad
	if severity == "warning" || severity == "critical" || action == "sale.void" || action == "cash.drawer_open" {
		s.log.Warn("SECURITY_AUDIT_ALERT: Evento de seguridad detectado",
			zap.String("action", action),
			zap.String("severity", severity),
			zap.String("tenant_id", tenantID),
			zap.String("actor_id", actorID),
			zap.String("resource_id", resourceID),
			zap.Any("metadata", metadata),
		)
	}

	go func() {
		// Con tenant: la fila se escribe bajo la RLS de ese negocio.
		// Sin tenant (superadmin/sistema): tenant_id NULL, permitido por la política de audit_logs.
		run := s.db.WithNoTenant
		if tenantID != "" {
			run = func(ctx context.Context, fn func(pgx.Tx) error) error { return s.db.WithTenant(ctx, tenantID, fn) }
		}
		_ = run(context.Background(), func(tx pgx.Tx) error {
			var tenIDPtr, actIDPtr, resIDPtr *string
			if tenantID != "" {
				tenIDPtr = &tenantID
			}
			if actorID != "" {
				actIDPtr = &actorID
			}
			if resourceID != "" {
				resIDPtr = &resourceID
			}
			_, err := tx.Exec(context.Background(), `
				INSERT INTO audit_logs (tenant_id, actor_id, actor_type, action, resource_type, resource_id, metadata, severity)
				VALUES ($1, $2, 'user', $3, $4, $5, $6, $7)
			`, tenIDPtr, actIDPtr, action, resourceType, resIDPtr, metadata, severity)
			return err
		})
	}()
}

// ─── Ticket Generation & Printing DTOs & Handlers ────────────────────────────

type TicketItemDTO struct {
	Name        string  `json:"name"`
	Quantity    float64 `json:"quantity"`
	UnitPrice   float64 `json:"unit_price"`
	DiscountPct float64 `json:"discount_pct"`
	LineTotal   float64 `json:"line_total"`
}

type TicketResponse struct {
	BusinessName string          `json:"business_name"`
	FiscalID     string          `json:"fiscal_id,omitempty"`
	TicketNumber string          `json:"ticket_number"`
	Date         time.Time       `json:"date"`
	CashierName  string          `json:"cashier_name"`
	CustomerName string          `json:"customer_name,omitempty"`
	Items        []TicketItemDTO `json:"items"`
	Subtotal     float64         `json:"subtotal"`
	DiscountAmt  float64         `json:"discount_amt"`
	TaxAmt       float64         `json:"tax_amt"`
	Total        float64         `json:"total"`
	PayMethod    string          `json:"pay_method"`
	PlainText    string          `json:"plain_text"`
	Status       string          `json:"status"`
}

func (s *Service) fetchTicketData(ctx context.Context, tenantID, saleID string) (*TicketResponse, error) {
	var t TicketResponse
	t.Items = []TicketItemDTO{}

	err := s.db.WithTenant(ctx, tenantID, func(tx pgx.Tx) error {
		// 1. Obtener datos de la empresa (tenant)
		var tenantName string
		if err := tx.QueryRow(ctx, `SELECT name FROM tenants WHERE id = $1`, tenantID).Scan(&tenantName); err == nil && tenantName != "" {
			t.BusinessName = tenantName
		} else {
			t.BusinessName = "OmniServ POS"
		}

		// 2. Obtener datos de la venta
		var ticketNum *int64
		var customerName *string
		var cashierName string
		var payMethod *string

		row := tx.QueryRow(ctx, `
			SELECT s.ticket_number, s.subtotal, s.discount_amt, s.tax_amt, s.total,
			       s.status, s.server_time, COALESCE(u.full_name, 'Cajero'), cu.full_name,
			       (SELECT sp.method FROM sale_payments sp WHERE sp.sale_id = s.id LIMIT 1)
			FROM sales s
			LEFT JOIN users u ON u.id = s.cashier_id
			LEFT JOIN customers cu ON cu.id = s.customer_id
			WHERE s.id = $1 AND s.tenant_id = $2
		`, saleID, tenantID)

		if err := row.Scan(
			&ticketNum, &t.Subtotal, &t.DiscountAmt, &t.TaxAmt, &t.Total,
			&t.Status, &t.Date, &cashierName, &customerName, &payMethod,
		); err != nil {
			return err
		}

		if ticketNum != nil {
			t.TicketNumber = fmt.Sprintf("%d", *ticketNum)
		} else {
			t.TicketNumber = saleID[:8]
		}
		t.CashierName = cashierName
		if customerName != nil {
			t.CustomerName = *customerName
		}
		if payMethod != nil {
			t.PayMethod = *payMethod
		} else {
			t.PayMethod = "cash"
		}

		// 3. Obtener ítems
		rows, err := tx.Query(ctx, `
			SELECT item_name, quantity, unit_price, discount_pct, line_total
			FROM sale_items
			WHERE sale_id = $1 AND tenant_id = $2
			ORDER BY id ASC
		`, saleID, tenantID)
		if err != nil {
			return err
		}
		defer rows.Close()

		for rows.Next() {
			var it TicketItemDTO
			if err := rows.Scan(&it.Name, &it.Quantity, &it.UnitPrice, &it.DiscountPct, &it.LineTotal); err != nil {
				return err
			}
			t.Items = append(t.Items, it)
		}
		return rows.Err()
	})

	if err != nil {
		return nil, err
	}

	t.PlainText = renderTicketPlainText(&t)
	return &t, nil
}

func renderTicketPlainText(t *TicketResponse) string {
	const width = 32
	var sb strings.Builder

	center := func(s string) string {
		if len(s) >= width {
			return s[:width]
		}
		pad := (width - len(s)) / 2
		return strings.Repeat(" ", pad) + s
	}

	divider := func(ch string) string {
		return strings.Repeat(ch, width)
	}

	row := func(left, right string) string {
		if len(left)+len(right) >= width {
			maxLeft := width - len(right) - 1
			if maxLeft > 0 && len(left) > maxLeft {
				left = left[:maxLeft]
			}
		}
		spaces := width - len(left) - len(right)
		if spaces < 1 {
			spaces = 1
		}
		return left + strings.Repeat(" ", spaces) + right
	}

	sb.WriteString(center(strings.ToUpper(t.BusinessName)) + "\n")
	if t.FiscalID != "" {
		sb.WriteString(center("RFC: "+t.FiscalID) + "\n")
	}
	sb.WriteString(divider("=") + "\n")
	sb.WriteString(row("TICKET #", t.TicketNumber) + "\n")
	sb.WriteString(row("FECHA:", t.Date.Format("2006-01-02")) + "\n")
	sb.WriteString(row("HORA:", t.Date.Format("15:04:05")) + "\n")
	sb.WriteString(row("CAJERO:", t.CashierName) + "\n")
	if t.CustomerName != "" {
		sb.WriteString(row("CLIENTE:", t.CustomerName) + "\n")
	}
	sb.WriteString(divider("-") + "\n")
	sb.WriteString(row("CANT DESCRIPCION", "TOTAL") + "\n")
	sb.WriteString(divider("-") + "\n")

	for _, item := range t.Items {
		desc := fmt.Sprintf("%.0fx %s", item.Quantity, item.Name)
		sb.WriteString(row(desc, fmt.Sprintf("$%.2f", item.LineTotal)) + "\n")
		if item.DiscountPct > 0 {
			discAmt := item.UnitPrice * item.Quantity * (item.DiscountPct / 100)
			sb.WriteString(row(fmt.Sprintf("  (Desc %.0f%%)", item.DiscountPct), fmt.Sprintf("-$%.2f", discAmt)) + "\n")
		}
	}

	sb.WriteString(divider("-") + "\n")
	sb.WriteString(row("SUBTOTAL:", fmt.Sprintf("$%.2f", t.Subtotal)) + "\n")
	if t.DiscountAmt > 0 {
		sb.WriteString(row("DESCUENTOS:", fmt.Sprintf("-$%.2f", t.DiscountAmt)) + "\n")
	}
	if t.TaxAmt > 0 {
		sb.WriteString(row("IVA INCLUIDO:", fmt.Sprintf("$%.2f", t.TaxAmt)) + "\n")
	}
	sb.WriteString(divider("=") + "\n")
	sb.WriteString(row("TOTAL A PAGAR:", fmt.Sprintf("$%.2f", t.Total)) + "\n")
	sb.WriteString(divider("=") + "\n")
	sb.WriteString(row("FORMA DE PAGO:", strings.ToUpper(t.PayMethod)) + "\n\n")
	sb.WriteString(center("¡Gracias por su preferencia!") + "\n")
	sb.WriteString(center("Conserve su comprobante") + "\n")
	sb.WriteString(divider("-") + "\n")
	sb.WriteString(center("OmniServ Cloud POS") + "\n")

	return sb.String()
}

func renderTicketEscPos(t *TicketResponse) []byte {
	var buf bytes.Buffer

	// ESC @ (Initialize)
	buf.Write([]byte{0x1B, 0x40})
	// Center alignment: ESC a 1
	buf.Write([]byte{0x1B, 0x61, 0x01})
	// Bold + Double height: ESC ! 0x20
	buf.Write([]byte{0x1B, 0x21, 0x20})
	buf.WriteString(t.BusinessName + "\n")
	// Normal text: ESC ! 0x00
	buf.Write([]byte{0x1B, 0x21, 0x00})
	if t.FiscalID != "" {
		buf.WriteString("RFC: " + t.FiscalID + "\n")
	}
	buf.WriteString("================================\n")
	// Left alignment: ESC a 0
	buf.Write([]byte{0x1B, 0x61, 0x00})
	buf.WriteString(fmt.Sprintf("Ticket: #%s\n", t.TicketNumber))
	buf.WriteString(fmt.Sprintf("Fecha:  %s\n", t.Date.Format("2006-01-02 15:04:05")))
	buf.WriteString(fmt.Sprintf("Cajero: %s\n", t.CashierName))
	if t.CustomerName != "" {
		buf.WriteString(fmt.Sprintf("Cliente:%s\n", t.CustomerName))
	}
	buf.WriteString("--------------------------------\n")

	for _, item := range t.Items {
		line := fmt.Sprintf("%.0fx %s", item.Quantity, item.Name)
		price := fmt.Sprintf("$%.2f", item.LineTotal)
		spaces := 32 - len(line) - len(price)
		if spaces < 1 {
			spaces = 1
		}
		buf.WriteString(line + strings.Repeat(" ", spaces) + price + "\n")
	}

	buf.WriteString("--------------------------------\n")
	// Bold total: ESC E 1
	buf.Write([]byte{0x1B, 0x45, 0x01})
	buf.WriteString(fmt.Sprintf("TOTAL: $%.2f\n", t.Total))
	buf.Write([]byte{0x1B, 0x45, 0x00})
	buf.WriteString(fmt.Sprintf("Pago:  %s\n", strings.ToUpper(t.PayMethod)))
	buf.WriteString("================================\n")
	// Center alignment: ESC a 1
	buf.Write([]byte{0x1B, 0x61, 0x01})
	buf.WriteString("¡Gracias por su compra!\n\n\n\n")
	// Paper cut: GS V 66 0
	buf.Write([]byte{0x1D, 0x56, 0x42, 0x00})

	return buf.Bytes()
}

func (s *Service) handleGetTicket(c *echo.Context) error {
	saleID := c.Param("id")
	tenantID := middleware.GetTenantID(c)
	ctx := c.Request().Context()

	ticket, err := s.fetchTicketData(ctx, tenantID, saleID)
	if err != nil {
		if err == pgx.ErrNoRows {
			return echo.NewHTTPError(http.StatusNotFound, "venta no encontrada")
		}
		s.log.Error("error generando ticket", zap.Error(err))
		return echo.NewHTTPError(http.StatusInternalServerError, "error al generar ticket")
	}

	return c.JSON(http.StatusOK, ticket)
}

func (s *Service) handleGetTicketEscPos(c *echo.Context) error {
	saleID := c.Param("id")
	tenantID := middleware.GetTenantID(c)
	ctx := c.Request().Context()

	ticket, err := s.fetchTicketData(ctx, tenantID, saleID)
	if err != nil {
		if err == pgx.ErrNoRows {
			return echo.NewHTTPError(http.StatusNotFound, "venta no encontrada")
		}
		s.log.Error("error generando ticket escpos", zap.Error(err))
		return echo.NewHTTPError(http.StatusInternalServerError, "error al generar ticket escpos")
	}

	bytes := renderTicketEscPos(ticket)
	return c.Blob(http.StatusOK, "application/octet-stream", bytes)
}


// StockWarning avisa que una venta dejó un artículo con existencia negativa.
type StockWarning struct {
	ItemID   string  `json:"item_id"`
	Name     string  `json:"name"`
	QtyAfter float64 `json:"qty_after"`
}

// moveStock suma delta a la existencia y deja el movimiento en el historial. Los artículos sin
// registro de inventario (servicios) no se controlan: devuelve nil sin error.
func moveStock(ctx context.Context, tx pgx.Tx, tenantID, itemID string, delta float64, kind, refID, actorID, note string) (*float64, error) {
	var after float64
	err := tx.QueryRow(ctx, `
		UPDATE inventory SET quantity = quantity + $1, updated_at = now()
		WHERE tenant_id = $2 AND item_id = $3
		RETURNING quantity
	`, delta, tenantID, itemID).Scan(&after)
	if errors.Is(err, pgx.ErrNoRows) {
		return nil, nil
	}
	if err != nil {
		return nil, err
	}
	var actor *string
	if actorID != "" {
		actor = &actorID
	}
	if _, err := tx.Exec(ctx, `
		INSERT INTO inventory_movements (tenant_id, item_id, type, delta, qty_after, reference_id, note, actor_id)
		VALUES ($1, $2, $3, $4, $5, $6, $7, $8)
	`, tenantID, itemID, kind, delta, after, refID, note, actor); err != nil {
		return nil, err
	}
	return &after, nil
}
