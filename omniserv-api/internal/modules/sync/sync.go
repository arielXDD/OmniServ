package sync

import (
	"context"
	"crypto/sha256"
	"encoding/json"
	"errors"
	"fmt"
	"net/http"
	"strings"
	"time"

	"github.com/google/uuid"

	"github.com/jackc/pgx/v5"
	"github.com/labstack/echo/v5"
	"go.uber.org/zap"

	"github.com/ariel/omniserv-api/internal/platform/config"
	"github.com/ariel/omniserv-api/internal/platform/db"
	"github.com/ariel/omniserv-api/internal/platform/middleware"
	"github.com/ariel/omniserv-api/internal/platform/salecalc"
)

// Service gestiona la sincronización de eventos offline del POS y app móvil.
type Service struct {
	db  *db.Pool
	cfg *config.SyncConfig
	log *zap.Logger
}

func NewService(pool *db.Pool, cfg *config.SyncConfig, log *zap.Logger) *Service {
	return &Service{db: pool, cfg: cfg, log: log}
}

func (s *Service) RegisterRoutes(g *echo.Group, authMW, tenantMW echo.MiddlewareFunc) {
	sync := g.Group("/sync", authMW, tenantMW, middleware.RequireModule("pos", "inventory"))

	// Enviar un batch de eventos offline
	sync.POST("/batch", s.handleSyncBatch, middleware.RBAC("owner", "admin", "cajero"))
	// Descargar snapshot actual del catálogo
	sync.GET("/catalog", s.handleCatalogSnapshot)
	// Consultar estado de un batch previo
	sync.GET("/batch/:id", s.handleBatchStatus)
}

// ─── DTOs ─────────────────────────────────────────────────────────────────────

// SyncEvent representa un evento individual generado offline por el POS o la app móvil.
type SyncEvent struct {
	// EventID: UUIDv7 generado en el dispositivo al momento del evento.
	// Garantiza idempotencia: el mismo evento nunca se aplica dos veces.
	EventID   string          `json:"event_id"     validate:"required"`
	EventType string          `json:"event_type"   validate:"required"`
	Payload   json.RawMessage `json:"payload"      validate:"required"`
	// Hash SHA-256 del payload JSON para verificar integridad
	PayloadHash string    `json:"payload_hash" validate:"required"`
	ClientTime  time.Time `json:"client_time"  validate:"required"`
	// ActorID: solo en /device/sync/batch, el empleado que hizo la acción en el
	// teléfono (identificado con su PIN). En /sync/batch se ignora: el actor es el token.
	ActorID string `json:"actor_id,omitempty"`
}

type SyncBatchRequest struct {
	// DeviceID es opcional y solo se acepta si coincide con el claim "did" del token:
	// el dispositivo real siempre sale de la sesión (hallazgo H5).
	DeviceID string      `json:"device_id"`
	Events   []SyncEvent `json:"events"    validate:"required,min=1"`
}

type SyncBatchResponse struct {
	BatchID       string          `json:"batch_id"`
	Received      int             `json:"received"`
	Applied       int             `json:"applied"`
	Duplicates    int             `json:"duplicates"` // reenvíos ya aplicados antes (QA.7)
	Rejected      int             `json:"rejected"`
	RejectedItems []RejectedEvent `json:"rejected_items,omitempty"`
}

type RejectedEvent struct {
	EventID string `json:"event_id"`
	Reason  string `json:"reason"`
}

// ─── Handler principal de sync ────────────────────────────────────────────────

// handleSyncBatch procesa un batch de eventos offline del POS o la app móvil.
// Cada evento se procesa de forma idempotente: si el event_id ya fue procesado,
// se ignora silenciosamente sin error.
func (s *Service) handleSyncBatch(c *echo.Context) error {
	var req SyncBatchRequest
	if err := c.Bind(&req); err != nil {
		return echo.NewHTTPError(http.StatusBadRequest, "request inválida")
	}

	// Validar tamaño máximo de batch (protección contra abuso)
	if len(req.Events) > s.cfg.MaxBatchSize {
		return echo.NewHTTPError(http.StatusRequestEntityTooLarge,
			fmt.Sprintf("batch excede el máximo de %d eventos", s.cfg.MaxBatchSize))
	}

	tenantID := middleware.GetTenantID(c)
	actorID := middleware.GetUserID(c)
	deviceID := middleware.GetDeviceID(c)
	ctx := c.Request().Context()

	if deviceID == "" {
		return echo.NewHTTPError(http.StatusForbidden, "la sesión no está ligada a un dispositivo enrolado")
	}
	if req.DeviceID != "" && req.DeviceID != deviceID {
		return echo.NewHTTPError(http.StatusForbidden, "device_id no coincide con la sesión")
	}

	// Crear registro de batch (solo si el dispositivo sigue activo en el tenant)
	var batchID string
	err := s.db.WithTenant(ctx, tenantID, func(tx pgx.Tx) error {
		if err := salecalc.VerifyDevice(ctx, tx, tenantID, deviceID); err != nil {
			return err
		}
		return tx.QueryRow(ctx, `
			INSERT INTO sync_batches (tenant_id, device_id, event_count)
			VALUES ($1, $2, $3)
			RETURNING id::text
		`, tenantID, deviceID, len(req.Events)).Scan(&batchID)
	})
	if err != nil {
		if salecalc.IsValidation(err) {
			return echo.NewHTTPError(http.StatusForbidden, err.Error())
		}
		s.log.Error("crear sync batch", zap.Error(err))
		return echo.NewHTTPError(http.StatusInternalServerError, "no se pudo registrar el lote")
	}

	applied, duplicates := 0, 0
	rejected := 0
	var rejectedItems []RejectedEvent

	// Procesar cada evento individualmente
	for _, evt := range req.Events {
		result, reason := s.processEvent(ctx, tenantID, deviceID, actorID, evt)
		switch result {
		case "applied":
			applied++
		case "duplicate":
			// Idempotente: no se vuelve a aplicar y se reporta aparte.
			duplicates++
		case "rejected":
			rejected++
			rejectedItems = append(rejectedItems, RejectedEvent{
				EventID: evt.EventID,
				Reason:  reason,
			})
		}
	}

	s.finishBatch(ctx, tenantID, batchID, applied+duplicates, rejected)

	s.log.Info("sync batch procesado",
		zap.String("batch_id", batchID),
		zap.String("tenant_id", tenantID),
		zap.String("device_id", deviceID),
		zap.Int("applied", applied),
		zap.Int("rejected", rejected),
	)

	return c.JSON(http.StatusOK, SyncBatchResponse{
		BatchID:       batchID,
		Received:      len(req.Events),
		Applied:       applied,
		Duplicates:    duplicates,
		Rejected:      rejected,
		RejectedItems: rejectedItems,
	})
}

// finishBatch guarda el resultado del lote.
func (s *Service) finishBatch(ctx context.Context, tenantID, batchID string, applied, rejected int) {
	_ = s.db.WithTenant(ctx, tenantID, func(tx pgx.Tx) error {
		status := "completed"
		if rejected > 0 {
			status = "partial"
		}
		_, err := tx.Exec(ctx, `
			UPDATE sync_batches
			SET applied_count = $1, rejected_count = $2, status = $3, completed_at = now()
			WHERE id = $4
		`, applied, rejected, status, batchID)
		return err
	})
}

// processEvent procesa un evento individual del batch de sync.
// Retorna "applied", "duplicate" o "rejected".
func (s *Service) processEvent(ctx context.Context, tenantID, deviceID, actorID string, evt SyncEvent) (string, string) {
	// 1. Verificar integridad del payload
	payloadHash := fmt.Sprintf("%x", sha256.Sum256(evt.Payload))
	if payloadHash != evt.PayloadHash {
		return "rejected", "hash de payload no coincide - datos corruptos"
	}

	// 2. Verificar drift de reloj
	driftSecs := int(time.Since(evt.ClientTime).Abs().Seconds())
	maxDriftSecs := s.cfg.MaxClockDriftMins * 60
	severity := "info"
	if driftSecs > maxDriftSecs {
		s.log.Warn("drift de reloj excesivo en sync",
			zap.String("event_id", evt.EventID),
			zap.String("device_id", deviceID),
			zap.Int("drift_seconds", driftSecs),
		)
		severity = "warning"
	}

	// 3. Registrar el sync_event (con idempotencia ON CONFLICT DO NOTHING)
	var syncEventID string
	err := s.db.WithTenant(ctx, tenantID, func(tx pgx.Tx) error {
		return tx.QueryRow(ctx, `
			INSERT INTO sync_events (
			    tenant_id, device_id, actor_id, event_id, event_type,
			    payload, payload_hash, client_time, status, clock_drift_s
			)
			VALUES ($1, $2, $3, $4, $5, $6, $7, $8, 'pending', $9)
			ON CONFLICT (tenant_id, device_id, event_id) DO NOTHING
			RETURNING id::text
		`, tenantID, deviceID, actorID, evt.EventID, evt.EventType,
			evt.Payload, payloadHash, evt.ClientTime, driftSecs,
		).Scan(&syncEventID)
	})
	if err != nil && err != pgx.ErrNoRows {
		s.log.Error("registrar sync_event", zap.Error(err), zap.String("event_id", evt.EventID))
		return "rejected", "error interno registrando el evento"
	}
	if syncEventID == "" {
		// ON CONFLICT: ya procesado
		return "duplicate", ""
	}

	// 4. Aplicar el evento según su tipo
	applyErr := s.applyEvent(ctx, tenantID, deviceID, actorID, evt, syncEventID, severity)
	if applyErr != nil {
		// Marcar como rechazado
		_ = s.db.WithTenant(ctx, tenantID, func(tx pgx.Tx) error {
			_, err := tx.Exec(ctx, `
				UPDATE sync_events
				SET status = 'rejected', reject_reason = $1, processed_at = now()
				WHERE id = $2
			`, applyErr.Error(), syncEventID)
			return err
		})

		s.log.Warn("evento sync rechazado",
			zap.String("event_id", evt.EventID),
			zap.String("event_type", evt.EventType),
			zap.Error(applyErr),
		)
		return "rejected", applyErr.Error()
	}

	// Marcar como aplicado
	_ = s.db.WithTenant(ctx, tenantID, func(tx pgx.Tx) error {
		_, err := tx.Exec(ctx,
			"UPDATE sync_events SET status = 'applied', processed_at = now() WHERE id = $1",
			syncEventID)
		return err
	})

	return "applied", ""
}

// applyEvent despacha el evento al handler correspondiente según su tipo.
func (s *Service) applyEvent(ctx context.Context, tenantID, deviceID, actorID string, evt SyncEvent, syncEventID, severity string) error {
	switch evt.EventType {
	case "sale.create":
		return s.applySaleCreate(ctx, tenantID, actorID, deviceID, evt.EventID, evt.Payload, evt.ClientTime)
	case "shift.open":
		return s.applyShiftOpen(ctx, tenantID, actorID, deviceID, evt.Payload, evt.ClientTime)
	case "shift.close":
		return s.applyShiftClose(ctx, tenantID, actorID, evt.Payload, evt.ClientTime)
	case "customer.upsert":
		return s.applyCustomerUpsert(ctx, tenantID, actorID, evt.Payload)
	default:
		return fmt.Errorf("tipo de evento desconocido: %s", evt.EventType)
	}
}

// applySaleCreate procesa un evento de venta generado offline.
// Aplica las mismas validaciones que el endpoint POST /pos/sales.
func (s *Service) applySaleCreate(ctx context.Context, tenantID, actorID, deviceID, eventID string, payload json.RawMessage, clientTime time.Time) error {
	// Deserializar payload de venta
	type SalePayload struct {
		ShiftID    string `json:"shift_id"`
		CustomerID string `json:"customer_id"`
		Items      []struct {
			ItemID      string  `json:"item_id"`
			Quantity    float64 `json:"quantity"`
			DiscountPct float64 `json:"discount_pct"`
		} `json:"items"`
		Payments []struct {
			Method    string  `json:"method"`
			Amount    float64 `json:"amount"`
			Reference string  `json:"reference"`
		} `json:"payments"`
		Notes string `json:"notes"`
	}

	var sp SalePayload
	if err := json.Unmarshal(payload, &sp); err != nil {
		return fmt.Errorf("payload de venta inválido")
	}

	// Mismas reglas que la venta online (salecalc): cantidades, descuentos, pagos.
	itemsIn := make([]salecalc.ItemInput, len(sp.Items))
	for i, it := range sp.Items {
		itemsIn[i] = salecalc.ItemInput{ItemID: it.ItemID, Quantity: it.Quantity, DiscountPct: it.DiscountPct}
	}
	paymentsIn := make([]salecalc.PaymentInput, len(sp.Payments))
	for i, p := range sp.Payments {
		paymentsIn[i] = salecalc.PaymentInput{Method: p.Method, Amount: p.Amount, Reference: p.Reference}
	}
	if err := salecalc.ValidateInput(itemsIn, paymentsIn); err != nil {
		return err
	}

	return s.db.WithTenant(ctx, tenantID, func(tx pgx.Tx) error {
		// Verificar idempotencia
		var exists bool
		if err := tx.QueryRow(ctx,
			"SELECT EXISTS(SELECT 1 FROM sales WHERE tenant_id = $1 AND event_id = $2)",
			tenantID, eventID,
		).Scan(&exists); err != nil {
			return err
		}
		if exists {
			return nil // ya aplicado
		}

		// El turno debe ser del tenant y del cajero (puede estar ya cerrado: venta offline).
		if err := salecalc.VerifyShift(ctx, tx, tenantID, sp.ShiftID, actorID, false); err != nil {
			return err
		}

		// Recalcular en servidor (igual que el endpoint online, con tope de descuento)
		calc, err := salecalc.Compute(ctx, tx, tenantID, itemsIn)
		if err != nil {
			var nf *salecalc.ItemNotFoundError
			if errors.As(err, &nf) {
				// Ítem inactivo o eliminado: poner venta en quarantine, no rechazar
				// (el POS lo vendió con catálogo anterior válido)
				s.log.Warn("ítem de sync no encontrado, poniendo venta en quarantine",
					zap.String("item_id", nf.ItemID),
				)
				return s.quarantineSale(ctx, tx, tenantID, actorID, deviceID, eventID, sp.ShiftID, nf.Error(), clientTime)
			}
			return err
		}
		if err := salecalc.CheckPayments(calc.Total, paymentsIn); err != nil {
			return err
		}

		var saleID string
		if err := tx.QueryRow(ctx, `
			INSERT INTO sales (
			    tenant_id, shift_id, device_id, cashier_id, customer_id,
			    ticket_number, subtotal, tax_amt, total, event_id, origin, client_time, notes
			) VALUES ($1, $2, $3, $4, $5, nextval('ticket_number_seq'), $6, $7, $8, $9, 'offline', $10, $11)
			RETURNING id::text
		`, tenantID, sp.ShiftID, deviceID, actorID, nilIfEmpty(sp.CustomerID),
			calc.Subtotal, calc.TaxTotal, calc.Total, eventID, clientTime, sp.Notes,
		).Scan(&saleID); err != nil {
			return err
		}

		for _, li := range calc.Lines {
			if _, err := tx.Exec(ctx, `
				INSERT INTO sale_items (sale_id, tenant_id, item_id, item_name, unit_price, quantity, discount_pct, tax_rate_pct, line_total)
				VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9)
			`, saleID, tenantID, li.ItemID, li.ItemName, li.UnitPrice, li.Quantity, li.DiscountPct, li.TaxRatePct, li.LineTotal); err != nil {
				return err
			}
		}

		for _, p := range sp.Payments {
			if _, err := tx.Exec(ctx, `
				INSERT INTO sale_payments (sale_id, tenant_id, method, amount, reference)
				VALUES ($1, $2, $3, $4, $5)
			`, saleID, tenantID, p.Method, p.Amount, p.Reference); err != nil {
				return err
			}
		}

		return nil
	})
}

func (s *Service) quarantineSale(ctx context.Context, tx pgx.Tx, tenantID, actorID, deviceID, eventID, shiftID, reason string, clientTime time.Time) error {
	_, err := tx.Exec(ctx, `
		INSERT INTO sales (tenant_id, shift_id, device_id, cashier_id, subtotal, tax_amt, total, event_id, origin, client_time, status, notes)
		VALUES ($1, $2, $3, $4, 0, 0, 0, $5, 'offline', $6, 'quarantine', $7)
		ON CONFLICT DO NOTHING
	`, tenantID, shiftID, deviceID, actorID, eventID, clientTime, reason)
	return err
}

func (s *Service) applyShiftOpen(ctx context.Context, tenantID, actorID, deviceID string, payload json.RawMessage, clientTime time.Time) error {
	var p struct {
		OpeningAmount float64 `json:"opening_amount"`
	}
	if err := json.Unmarshal(payload, &p); err != nil {
		return fmt.Errorf("payload de turno inválido")
	}

	return s.db.WithTenant(ctx, tenantID, func(tx pgx.Tx) error {
		_, err := tx.Exec(ctx, `
			INSERT INTO cash_shifts (tenant_id, cashier_id, device_id, opening_amount, opened_at, status)
			VALUES ($1, $2, $3, $4, $5, 'open')
			ON CONFLICT DO NOTHING
		`, tenantID, actorID, deviceID, p.OpeningAmount, clientTime)
		return err
	})
}

func (s *Service) applyShiftClose(ctx context.Context, tenantID, actorID string, payload json.RawMessage, clientTime time.Time) error {
	var p struct {
		ShiftID       string  `json:"shift_id"`
		ClosingAmount float64 `json:"closing_amount"`
	}
	if err := json.Unmarshal(payload, &p); err != nil {
		return fmt.Errorf("payload de cierre inválido")
	}

	return s.db.WithTenant(ctx, tenantID, func(tx pgx.Tx) error {
		_, err := tx.Exec(ctx, `
			UPDATE cash_shifts
			SET status = 'closed', closed_at = $1, closing_amount = $2
			WHERE id = $3 AND cashier_id = $4 AND status = 'open'
		`, clientTime, p.ClosingAmount, p.ShiftID, actorID)
		return err
	})
}

func (s *Service) applyCustomerUpsert(ctx context.Context, tenantID, actorID string, payload json.RawMessage) error {
	var p struct {
		ID       string `json:"id"`
		FullName string `json:"full_name"`
		Phone    string `json:"phone"`
		Email    string `json:"email"`
		Notes    string `json:"notes"`
	}
	if err := json.Unmarshal(payload, &p); err != nil {
		return fmt.Errorf("payload de cliente inválido")
	}

	if _, err := uuid.Parse(p.ID); err != nil {
		return fmt.Errorf("id de cliente inválido")
	}
	if strings.TrimSpace(p.FullName) == "" {
		return fmt.Errorf("nombre de cliente requerido")
	}

	return s.db.WithTenant(ctx, tenantID, func(tx pgx.Tx) error {
		// El UPDATE solo aplica si el cliente existente es del mismo negocio (hallazgo C1):
		// un id de otro tenant no se sobrescribe (además la RLS lo impediría).
		tag, err := tx.Exec(ctx, `
			INSERT INTO customers (id, tenant_id, full_name, phone, email, notes)
			VALUES ($1, $2, $3, $4, $5, $6)
			ON CONFLICT (id) DO UPDATE SET
			    full_name = EXCLUDED.full_name,
			    phone     = EXCLUDED.phone,
			    email     = EXCLUDED.email,
			    notes     = EXCLUDED.notes,
			    updated_at = now()
			WHERE customers.tenant_id = EXCLUDED.tenant_id
		`, p.ID, tenantID, p.FullName, nilIfEmpty(p.Phone), nilIfEmpty(p.Email), p.Notes)
		if err != nil {
			return err
		}
		if tag.RowsAffected() == 0 {
			return fmt.Errorf("id de cliente en uso")
		}
		return nil
	})
}

// handleCatalogSnapshot devuelve el snapshot más reciente del catálogo.
// El POS lo descarga al iniciar o al sincronizar para evitar pegar a la API en cada cobro.
func (s *Service) handleCatalogSnapshot(c *echo.Context) error {
	tenantID := middleware.GetTenantID(c)
	ctx := c.Request().Context()

	type CatalogItem struct {
		ID         string  `json:"id"`
		SKU        string  `json:"sku,omitempty"`
		Barcode    string  `json:"barcode,omitempty"`
		Name       string  `json:"name"`
		Type       string  `json:"type"`
		BasePrice  float64 `json:"base_price"`
		TaxRatePct float64 `json:"tax_rate_pct"`
		IsActive   bool    `json:"is_active"`
		CatalogVer int64   `json:"catalog_version"`
	}

	var items []CatalogItem
	err := s.db.WithTenant(ctx, tenantID, func(tx pgx.Tx) error {
		rows, err := tx.Query(ctx, `
			SELECT id::text, COALESCE(sku,''), COALESCE(barcode,''),
			       name, type, base_price, tax_rate_pct, is_active, catalog_version
			FROM items
			WHERE tenant_id = $1 AND deleted_at IS NULL
			ORDER BY name
		`, tenantID)
		if err != nil {
			return err
		}
		defer rows.Close()
		for rows.Next() {
			var item CatalogItem
			if err := rows.Scan(&item.ID, &item.SKU, &item.Barcode, &item.Name, &item.Type,
				&item.BasePrice, &item.TaxRatePct, &item.IsActive, &item.CatalogVer); err != nil {
				return err
			}
			items = append(items, item)
		}
		return rows.Err()
	})
	if err != nil {
		return err
	}

	return c.JSON(http.StatusOK, map[string]interface{}{
		"tenant_id":    tenantID,
		"items":        items,
		"count":        len(items),
		"generated_at": time.Now().UTC(),
	})
}

func (s *Service) handleBatchStatus(c *echo.Context) error {
	batchID := c.Param("id")
	tenantID := middleware.GetTenantID(c)
	ctx := c.Request().Context()

	var result map[string]interface{}
	err := s.db.WithTenant(ctx, tenantID, func(tx pgx.Tx) error {
		row := tx.QueryRow(ctx, `
			SELECT id::text, event_count, applied_count, rejected_count, status, received_at
			FROM sync_batches WHERE id = $1 AND tenant_id = $2
		`, batchID, tenantID)
		var id, status string
		var eventCount, applied, rejected int
		var receivedAt time.Time
		if err := row.Scan(&id, &eventCount, &applied, &rejected, &status, &receivedAt); err != nil {
			return err
		}
		result = map[string]interface{}{
			"batch_id":       id,
			"event_count":    eventCount,
			"applied_count":  applied,
			"rejected_count": rejected,
			"status":         status,
			"received_at":    receivedAt,
		}
		return nil
	})
	if err == pgx.ErrNoRows {
		return echo.NewHTTPError(http.StatusNotFound, "batch no encontrado")
	}
	if err != nil {
		return err
	}
	return c.JSON(http.StatusOK, result)
}

func nilIfEmpty(s string) *string {
	if s == "" {
		return nil
	}
	return &s
}
