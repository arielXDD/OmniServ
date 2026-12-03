package appointments

import (
	"errors"
	"fmt"
	"net/http"
	"time"

	"github.com/jackc/pgx/v5"
	"github.com/labstack/echo/v5"
	"go.uber.org/zap"

	"github.com/ariel/omniserv-api/internal/platform/db"
	"github.com/ariel/omniserv-api/internal/platform/middleware"
)

type Service struct {
	db  *db.Pool
	log *zap.Logger
}

func NewService(pool *db.Pool, log *zap.Logger) *Service {
	return &Service{db: pool, log: log}
}

func (s *Service) RegisterRoutes(g *echo.Group, authMW, tenantMW echo.MiddlewareFunc) {
	appts := g.Group("/appointments", authMW, tenantMW, middleware.RequireModule("agenda"))

	appts.GET("", s.handleListAppointments)
	appts.POST("", s.handleCreateAppointment, middleware.RBAC("owner", "admin", "solo_agenda", "cajero"))
	appts.PATCH("/:id", s.handleUpdateStatus, middleware.RBAC("owner", "admin", "solo_agenda", "cajero", "tecnico"))
	appts.PATCH("/:id/status", s.handleUpdateStatus, middleware.RBAC("owner", "admin", "solo_agenda", "cajero", "tecnico"))
}

// ─── DTOs ─────────────────────────────────────────────────────────────────────

type CreateAppointmentRequest struct {
	CustomerID     *string   `json:"customer_id"`
	StaffID        string    `json:"staff_id"`
	ScheduledStart time.Time `json:"scheduled_start" validate:"required"`
	ScheduledEnd   time.Time `json:"scheduled_end"`
	Notes          string    `json:"notes"`
	ItemIDs        []string  `json:"item_ids"`
}

type AppointmentResponse struct {
	ID             string    `json:"id"`
	CustomerID     *string   `json:"customer_id"`
	StaffID        string    `json:"staff_id"`
	StaffName      string    `json:"staff_name"`
	ScheduledStart time.Time `json:"scheduled_start"`
	ScheduledEnd   time.Time `json:"scheduled_end"`
	Status         string    `json:"status"`
	Notes          string    `json:"notes"`
	ItemsCount     int       `json:"items_count"`
}

type UpdateStatusRequest struct {
	Status             string `json:"status" validate:"required,oneof=scheduled confirmed in_progress completed cancelled no_show"`
	CancellationReason string `json:"cancellation_reason"`
}

// ─── Handlers ────────────────────────────────────────────────────────────────

func (s *Service) handleListAppointments(c *echo.Context) error {
	tenantID := middleware.GetTenantID(c)
	ctx := c.Request().Context()

	var appts []AppointmentResponse
	err := s.db.WithTenant(ctx, tenantID, func(tx pgx.Tx) error {
		rows, err := tx.Query(ctx, `
			SELECT a.id, a.customer_id, a.staff_id, u.full_name, a.scheduled_start, a.scheduled_end, a.status, COALESCE(a.notes, ''),
			       (SELECT COUNT(*) FROM appointment_items WHERE appointment_id = a.id) as items_count
			FROM appointments a
			JOIN users u ON u.id = a.staff_id
			WHERE a.tenant_id = $1
			ORDER BY a.scheduled_start ASC
			LIMIT 100
		`, tenantID)
		if err != nil {
			return err
		}
		defer rows.Close()

		for rows.Next() {
			var appt AppointmentResponse
			if err := rows.Scan(
				&appt.ID, &appt.CustomerID, &appt.StaffID, &appt.StaffName,
				&appt.ScheduledStart, &appt.ScheduledEnd, &appt.Status, &appt.Notes, &appt.ItemsCount,
			); err != nil {
				return err
			}
			appts = append(appts, appt)
		}
		return rows.Err()
	})

	if err != nil {
		return echo.NewHTTPError(http.StatusInternalServerError, err.Error())
	}

	if appts == nil {
		appts = []AppointmentResponse{}
	}

	return c.JSON(http.StatusOK, appts)
}

func (s *Service) handleCreateAppointment(c *echo.Context) error {
	var req CreateAppointmentRequest
	if err := c.Bind(&req); err != nil {
		return echo.NewHTTPError(http.StatusBadRequest, "request inválida")
	}

	tenantID := middleware.GetTenantID(c)
	actorID := middleware.GetUserID(c)
	ctx := c.Request().Context()

	if req.StaffID == "" {
		req.StaffID = actorID
	}

	if req.ScheduledStart.IsZero() {
		return echo.NewHTTPError(http.StatusBadRequest, "scheduled_start es requerido")
	}

	if req.ScheduledEnd.IsZero() || !req.ScheduledEnd.After(req.ScheduledStart) {
		req.ScheduledEnd = req.ScheduledStart.Add(30 * time.Minute)
	}

	var apptID string
	err := s.db.WithTenant(ctx, tenantID, func(tx pgx.Tx) error {
		// 1. Validar si hay solapamiento para el mismo profesional
		var hasOverlap bool
		if err := tx.QueryRow(ctx, `
			SELECT EXISTS(
			    SELECT 1 FROM appointments
			    WHERE tenant_id = $1 AND staff_id = $2
			      AND status NOT IN ('cancelled', 'no_show')
			      AND (scheduled_start, scheduled_end) OVERLAPS ($3, $4)
			)
		`, tenantID, req.StaffID, req.ScheduledStart, req.ScheduledEnd).Scan(&hasOverlap); err != nil {
			return err
		}

		if hasOverlap {
			return fmt.Errorf("el profesional ya tiene una cita agendada en ese rango de horario")
		}

		// 2. Insertar cita
		if err := tx.QueryRow(ctx, `
			INSERT INTO appointments (tenant_id, customer_id, staff_id, scheduled_start, scheduled_end, notes)
			VALUES ($1, $2, $3, $4, $5, $6)
			RETURNING id::text
		`, tenantID, req.CustomerID, req.StaffID, req.ScheduledStart, req.ScheduledEnd, req.Notes).Scan(&apptID); err != nil {
			return err
		}

		// 3. Insertar items
		for _, itemID := range req.ItemIDs {
			var price float64
			var duration int
			if err := tx.QueryRow(ctx, `
				SELECT base_price, COALESCE(NULLIF(0, 0), 30) FROM items WHERE id = $1 AND tenant_id = $2
			`, itemID, tenantID).Scan(&price, &duration); err != nil {
				return fmt.Errorf("ítem %s no encontrado", itemID)
			}

			if _, err := tx.Exec(ctx, `
				INSERT INTO appointment_items (appointment_id, tenant_id, item_id, duration_minutes, price)
				VALUES ($1, $2, $3, $4, $5)
			`, apptID, tenantID, itemID, duration, price); err != nil {
				return err
			}
		}

		return nil
	})

	if err != nil {
		return echo.NewHTTPError(http.StatusConflict, err.Error())
	}

	return c.JSON(http.StatusCreated, map[string]interface{}{
		"message":        "cita agendada exitosamente",
		"appointment_id": apptID,
	})
}

func (s *Service) handleUpdateStatus(c *echo.Context) error {
	id := c.Param("id")
	var req UpdateStatusRequest
	if err := c.Bind(&req); err != nil {
		return echo.NewHTTPError(http.StatusBadRequest, "request inválida")
	}

	// QA.5: se valida antes de tocar la base; el error de PostgreSQL nunca llega al cliente.
	switch req.Status {
	case "scheduled", "confirmed", "in_progress", "completed", "cancelled", "no_show":
	default:
		return echo.NewHTTPError(http.StatusBadRequest, "estado inválido (scheduled, confirmed, in_progress, completed, cancelled, no_show)")
	}

	tenantID := middleware.GetTenantID(c)
	ctx := c.Request().Context()

	errNotFound := errors.New("cita no encontrada")
	err := s.db.WithTenant(ctx, tenantID, func(tx pgx.Tx) error {
		res, err := tx.Exec(ctx, `
			UPDATE appointments
			SET status = $1, cancellation_reason = $2
			WHERE id = $3 AND tenant_id = $4
		`, req.Status, req.CancellationReason, id, tenantID)
		if err != nil {
			return err
		}
		if res.RowsAffected() == 0 {
			return errNotFound
		}
		return nil
	})

	if errors.Is(err, errNotFound) {
		return echo.NewHTTPError(http.StatusNotFound, "cita no encontrada")
	}
	if err != nil {
		s.log.Error("cambiar estado de cita", zap.Error(err))
		return echo.NewHTTPError(http.StatusInternalServerError, "no se pudo actualizar la cita")
	}

	return c.JSON(http.StatusOK, map[string]string{
		"message": "estado de cita actualizado",
	})
}
