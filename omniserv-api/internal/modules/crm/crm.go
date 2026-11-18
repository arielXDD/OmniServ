package crm

import (
	"net/http"
	"time"

	"github.com/ariel/omniserv-api/internal/platform/db"
	"github.com/ariel/omniserv-api/internal/platform/middleware"
	"github.com/jackc/pgx/v5"
	"github.com/labstack/echo/v5"
	"go.uber.org/zap"
)

type Service struct {
	db  *db.Pool
	log *zap.Logger
}

func NewService(pool *db.Pool, log *zap.Logger) *Service {
	return &Service{db: pool, log: log.Named("crm")}
}

func (s *Service) RegisterRoutes(g *echo.Group, authMW, tenantMW echo.MiddlewareFunc) {
	grp := g.Group("/customers", authMW, tenantMW, middleware.RequireModule("crm"))
	grp.GET("", s.list, middleware.RBAC("owner", "admin", "cajero", "tecnico", "solo_agenda"))
	grp.POST("", s.create, middleware.RBAC("owner", "admin", "cajero", "solo_agenda"))
	grp.PATCH("/:id", s.update, middleware.RBAC("owner", "admin", "cajero", "solo_agenda"))
	grp.GET("/:id/history", s.history, middleware.RBAC("owner", "admin", "cajero", "tecnico", "solo_agenda"))
	grp.GET("/:id/export", s.exportData, middleware.RBAC("owner", "admin"))
	grp.DELETE("/:id", s.deleteCustomer, middleware.RBAC("owner", "admin"))
}

type Customer struct {
	ID        string    `json:"id"`
	FullName  string    `json:"full_name"`
	Phone     string    `json:"phone"`
	Email     string    `json:"email"`
	Notes     string    `json:"notes"`
	CreatedAt time.Time `json:"created_at"`
}

type createReq struct {
	FullName string `json:"full_name"`
	Phone    string `json:"phone"`
	Email    string `json:"email"`
	Notes    string `json:"notes"`
}

func (s *Service) list(c *echo.Context) error {
	tenantID := middleware.GetTenantID(c)
	ctx := c.Request().Context()
	q := c.QueryParam("q")

	var results []Customer
	err := s.db.WithTenant(ctx, tenantID, func(tx pgx.Tx) error {
		rows, err := tx.Query(ctx, `
			SELECT id::text, full_name, COALESCE(phone,''), COALESCE(email,''), COALESCE(notes,''), created_at
			FROM customers
			WHERE tenant_id = $1 AND deleted_at IS NULL
			  AND ($2 = '' OR full_name ILIKE '%' || $2 || '%' OR phone ILIKE '%' || $2 || '%')
			ORDER BY updated_at DESC
			LIMIT 200
		`, tenantID, q)
		if err != nil {
			return err
		}
		defer rows.Close()
		results = []Customer{}
		for rows.Next() {
			var row Customer
			if err := rows.Scan(&row.ID, &row.FullName, &row.Phone, &row.Email, &row.Notes, &row.CreatedAt); err != nil {
				return err
			}
			results = append(results, row)
		}
		return rows.Err()
	})
	if err != nil {
		s.log.Error("list customers", zap.Error(err))
		return echo.NewHTTPError(http.StatusInternalServerError, "error al listar clientes")
	}
	return c.JSON(http.StatusOK, results)
}

func (s *Service) create(c *echo.Context) error {
	tenantID := middleware.GetTenantID(c)
	var payload createReq
	if err := c.Bind(&payload); err != nil {
		return echo.NewHTTPError(http.StatusBadRequest, "request inválida")
	}
	if payload.FullName == "" {
		return echo.NewHTTPError(http.StatusBadRequest, "full_name requerido")
	}

	var created Customer
	err := s.db.WithTenant(c.Request().Context(), tenantID, func(tx pgx.Tx) error {
		return tx.QueryRow(c.Request().Context(), `
			INSERT INTO customers (tenant_id, full_name, phone, email, notes)
			VALUES ($1, $2, NULLIF($3,''), NULLIF($4,''), NULLIF($5,''))
			RETURNING id::text, full_name, COALESCE(phone,''), COALESCE(email,''), COALESCE(notes,''), created_at
		`, tenantID, payload.FullName, payload.Phone, payload.Email, payload.Notes).
			Scan(&created.ID, &created.FullName, &created.Phone, &created.Email, &created.Notes, &created.CreatedAt)
	})
	if err != nil {
		s.log.Error("create customer", zap.Error(err))
		return echo.NewHTTPError(http.StatusInternalServerError, "error al crear cliente")
	}
	return c.JSON(http.StatusCreated, created)
}

func (s *Service) update(c *echo.Context) error {
	tenantID := middleware.GetTenantID(c)
	id := c.Param("id")
	var payload createReq
	if err := c.Bind(&payload); err != nil {
		return echo.NewHTTPError(http.StatusBadRequest, "request inválida")
	}
	if payload.FullName == "" {
		return echo.NewHTTPError(http.StatusBadRequest, "full_name requerido")
	}
	var updated Customer
	err := s.db.WithTenant(c.Request().Context(), tenantID, func(tx pgx.Tx) error {
		return tx.QueryRow(c.Request().Context(), `
			UPDATE customers
			SET full_name = $1, phone = NULLIF($2,''), email = NULLIF($3,''), notes = NULLIF($4,'')
			WHERE id = $5 AND tenant_id = $6 AND deleted_at IS NULL
			RETURNING id::text, full_name, COALESCE(phone,''), COALESCE(email,''), COALESCE(notes,''), created_at
		`, payload.FullName, payload.Phone, payload.Email, payload.Notes, id, tenantID).
			Scan(&updated.ID, &updated.FullName, &updated.Phone, &updated.Email, &updated.Notes, &updated.CreatedAt)
	})
	if err != nil {
		return echo.NewHTTPError(http.StatusNotFound, "cliente no encontrado")
	}
	return c.JSON(http.StatusOK, updated)
}

func (s *Service) history(c *echo.Context) error {
	tenantID := middleware.GetTenantID(c)
	id := c.Param("id")
	type saleRow struct {
		ID        string    `json:"id"`
		Total     float64   `json:"total"`
		Status    string    `json:"status"`
		CreatedAt time.Time `json:"created_at"`
	}
	type apptRow struct {
		ID             string    `json:"id"`
		ScheduledStart time.Time `json:"scheduled_start"`
		Status         string    `json:"status"`
		Notes          string    `json:"notes"`
	}
	type hist struct {
		Sales        []saleRow `json:"sales"`
		Appointments []apptRow `json:"appointments"`
	}
	out := hist{Sales: []saleRow{}, Appointments: []apptRow{}}
	err := s.db.WithTenant(c.Request().Context(), tenantID, func(tx pgx.Tx) error {
		rows, err := tx.Query(c.Request().Context(), `
			SELECT id::text, total, status, server_time FROM sales
			WHERE tenant_id = $1 AND customer_id = $2
			ORDER BY server_time DESC LIMIT 50
		`, tenantID, id)
		if err != nil {
			return err
		}
		for rows.Next() {
			var r saleRow
			if err := rows.Scan(&r.ID, &r.Total, &r.Status, &r.CreatedAt); err != nil {
				rows.Close()
				return err
			}
			out.Sales = append(out.Sales, r)
		}
		rows.Close()
		rows, err = tx.Query(c.Request().Context(), `
			SELECT id::text, scheduled_start, status, COALESCE(notes,'')
			FROM appointments WHERE tenant_id = $1 AND customer_id = $2
			ORDER BY scheduled_start DESC LIMIT 50
		`, tenantID, id)
		if err != nil {
			return err
		}
		defer rows.Close()
		for rows.Next() {
			var r apptRow
			if err := rows.Scan(&r.ID, &r.ScheduledStart, &r.Status, &r.Notes); err != nil {
				return err
			}
			out.Appointments = append(out.Appointments, r)
		}
		return rows.Err()
	})
	if err != nil {
		return echo.NewHTTPError(http.StatusInternalServerError, "error al cargar historial")
	}
	return c.JSON(http.StatusOK, out)
}

func (s *Service) exportData(c *echo.Context) error {
	tenantID := middleware.GetTenantID(c)
	id := c.Param("id")
	ctx := c.Request().Context()

	var cust Customer
	var hasMedical bool
	err := s.db.WithTenant(ctx, tenantID, func(tx pgx.Tx) error {
		return tx.QueryRow(ctx, `
			SELECT id::text, full_name, COALESCE(phone,''), COALESCE(email,''), COALESCE(notes,''), created_at, COALESCE(has_medical_data, false)
			FROM customers WHERE id = $1 AND tenant_id = $2 AND deleted_at IS NULL
		`, id, tenantID).Scan(&cust.ID, &cust.FullName, &cust.Phone, &cust.Email, &cust.Notes, &cust.CreatedAt, &hasMedical)
	})
	if err != nil {
		return echo.NewHTTPError(http.StatusNotFound, "cliente no encontrado")
	}

	type ExportResponse struct {
		Customer       Customer    `json:"customer"`
		HasMedicalData bool        `json:"has_medical_data"`
		ExportedAt     time.Time   `json:"exported_at"`
		Note           string      `json:"note"`
	}

	return c.JSON(http.StatusOK, ExportResponse{
		Customer:       cust,
		HasMedicalData: hasMedical,
		ExportedAt:     time.Now(),
		Note:           "Exportación oficial de datos conforme a derechos ARCO / GDPR",
	})
}

func (s *Service) deleteCustomer(c *echo.Context) error {
	tenantID := middleware.GetTenantID(c)
	id := c.Param("id")
	ctx := c.Request().Context()

	err := s.db.WithTenant(ctx, tenantID, func(tx pgx.Tx) error {
		// Soft delete y anonimización de PII
		_, err := tx.Exec(ctx, `
			UPDATE customers
			SET deleted_at = now(),
			    full_name = 'ANÓNIMO (DERECHO SUPRESIÓN)',
			    phone = NULL,
			    email = NULL,
			    notes = 'Datos eliminados a solicitud del titular'
			WHERE id = $1 AND tenant_id = $2 AND deleted_at IS NULL
		`, id, tenantID)
		return err
	})
	if err != nil {
		return echo.NewHTTPError(http.StatusInternalServerError, "error al eliminar cliente")
	}

	return c.JSON(http.StatusOK, map[string]string{
		"message": "Datos de cliente anonimizados y eliminados correctamente conforme a regulación de privacidad",
	})
}
