package inventory

import (
	"context"
	"net/http"

	"github.com/ariel/omniserv-api/internal/platform/db"
	"github.com/google/uuid"
	"github.com/labstack/echo/v4"
	"go.uber.org/zap"
)

// Service maneja las rutas de inventario.
type Service struct {
	db  *db.Pool
	log *zap.Logger
}

func NewService(pool *db.Pool, log *zap.Logger) *Service {
	return &Service{
		db:  pool,
		log: log.Named("inventory"),
	}
}

func (s *Service) RegisterRoutes(g *echo.Group, authMW, tenantMW echo.MiddlewareFunc) {
	grp := g.Group("/inventory", authMW, tenantMW)

	grp.GET("", s.listInventory)
	grp.POST("/suppliers", s.createSupplier)
	grp.GET("/suppliers", s.listSuppliers)
	grp.POST("/purchase-orders", s.createPurchaseOrder)
}

func (s *Service) listInventory(c echo.Context) error {
	tenantID, ok := c.Get("tenant_id").(string)
	if !ok {
		return echo.NewHTTPError(http.StatusUnauthorized, "no tenant context")
	}

	query := `
		SELECT item_id, quantity, reserved, min_stock, updated_at
		FROM inventory
		WHERE tenant_id = $1
	`
	rows, err := s.db.Query(c.Request().Context(), query, tenantID)
	if err != nil {
		s.log.Error("error al listar inventario", zap.Error(err))
		return echo.NewHTTPError(http.StatusInternalServerError, "error al consultar inventario")
	}
	defer rows.Close()

	type invItem struct {
		ItemID    string  `json:"item_id"`
		Quantity  float64 `json:"quantity"`
		Reserved  float64 `json:"reserved"`
		MinStock  float64 `json:"min_stock"`
		UpdatedAt string  `json:"updated_at"`
	}

	var results []invItem
	for rows.Next() {
		var i invItem
		if err := rows.Scan(&i.ItemID, &i.Quantity, &i.Reserved, &i.MinStock, &i.UpdatedAt); err != nil {
			s.log.Error("error escaneando inventario", zap.Error(err))
			continue
		}
		results = append(results, i)
	}

	return c.JSON(http.StatusOK, results)
}

func (s *Service) createSupplier(c echo.Context) error {
	tenantID, ok := c.Get("tenant_id").(string)
	if !ok {
		return echo.NewHTTPError(http.StatusUnauthorized, "no tenant context")
	}

	type req struct {
		Name        string `json:"name"`
		ContactName string `json:"contact_name"`
		Email       string `json:"email"`
		Phone       string `json:"phone"`
		Address     string `json:"address"`
	}

	var payload req
	if err := c.Bind(&payload); err != nil {
		return echo.NewHTTPError(http.StatusBadRequest, "invalid payload")
	}

	if payload.Name == "" {
		return echo.NewHTTPError(http.StatusBadRequest, "supplier name is required")
	}

	query := `
		INSERT INTO suppliers (tenant_id, name, contact_name, email, phone, address)
		VALUES ($1, $2, $3, $4, $5, $6)
		RETURNING id
	`
	var id string
	err := s.db.QueryRow(c.Request().Context(), query, tenantID, payload.Name, payload.ContactName, payload.Email, payload.Phone, payload.Address).Scan(&id)
	if err != nil {
		s.log.Error("error creando proveedor", zap.Error(err))
		return echo.NewHTTPError(http.StatusInternalServerError, "error al crear proveedor")
	}

	return c.JSON(http.StatusCreated, map[string]string{"id": id, "name": payload.Name})
}

func (s *Service) listSuppliers(c echo.Context) error {
	tenantID, ok := c.Get("tenant_id").(string)
	if !ok {
		return echo.NewHTTPError(http.StatusUnauthorized, "no tenant context")
	}

	query := `
		SELECT id, name, contact_name, email, phone, status
		FROM suppliers
		WHERE tenant_id = $1 AND deleted_at IS NULL
	`
	rows, err := s.db.Query(c.Request().Context(), query, tenantID)
	if err != nil {
		s.log.Error("error listando proveedores", zap.Error(err))
		return echo.NewHTTPError(http.StatusInternalServerError, "error interno")
	}
	defer rows.Close()

	type supplier struct {
		ID          string `json:"id"`
		Name        string `json:"name"`
		ContactName string `json:"contact_name"`
		Email       string `json:"email"`
		Phone       string `json:"phone"`
		Status      string `json:"status"`
	}

	var results []supplier
	for rows.Next() {
		var supp supplier
		if err := rows.Scan(&supp.ID, &supp.Name, &supp.ContactName, &supp.Email, &supp.Phone, &supp.Status); err != nil {
			s.log.Error("error escaneando proveedor", zap.Error(err))
			continue
		}
		results = append(results, supp)
	}

	if results == nil {
		results = []supplier{}
	}

	return c.JSON(http.StatusOK, results)
}

func (s *Service) createPurchaseOrder(c echo.Context) error {
	tenantID, ok := c.Get("tenant_id").(string)
	if !ok {
		return echo.NewHTTPError(http.StatusUnauthorized, "no tenant context")
	}

	type poItem struct {
		ItemID   string  `json:"item_id"`
		Quantity float64 `json:"quantity"`
		UnitCost float64 `json:"unit_cost"`
	}

	type req struct {
		SupplierID string   `json:"supplier_id"`
		Items      []poItem `json:"items"`
	}

	var payload req
	if err := c.Bind(&payload); err != nil {
		return echo.NewHTTPError(http.StatusBadRequest, "invalid payload")
	}

	if _, err := uuid.Parse(payload.SupplierID); err != nil {
		return echo.NewHTTPError(http.StatusBadRequest, "invalid supplier_id format")
	}
	if len(payload.Items) == 0 {
		return echo.NewHTTPError(http.StatusBadRequest, "purchase order must have items")
	}

	// Calculate total amount
	var totalAmount float64
	for _, item := range payload.Items {
		totalAmount += item.Quantity * item.UnitCost
	}

	// Start transaction
	tx, err := s.db.Begin(c.Request().Context())
	if err != nil {
		s.log.Error("error iniciando tx", zap.Error(err))
		return echo.NewHTTPError(http.StatusInternalServerError, "error interno")
	}
	defer tx.Rollback(context.Background())

	// Setting tenant context in RLS
	_, err = tx.Exec(c.Request().Context(), "SET LOCAL app.current_tenant = $1", tenantID)
	if err != nil {
		return echo.NewHTTPError(http.StatusInternalServerError, "error configurando contexto RLS")
	}

	// Insert PO
	var poID string
	err = tx.QueryRow(c.Request().Context(), 
		"INSERT INTO purchase_orders (tenant_id, supplier_id, total_amount, status) VALUES ($1, $2, $3, 'draft') RETURNING id",
		tenantID, payload.SupplierID, totalAmount).Scan(&poID)
	
	if err != nil {
		s.log.Error("error insertando purchase_order", zap.Error(err))
		return echo.NewHTTPError(http.StatusInternalServerError, "error creando PO")
	}

	// Insert PO items
	for _, item := range payload.Items {
		subtotal := item.Quantity * item.UnitCost
		_, err = tx.Exec(c.Request().Context(),
			"INSERT INTO purchase_order_items (tenant_id, purchase_order_id, item_id, quantity, unit_cost, subtotal) VALUES ($1, $2, $3, $4, $5, $6)",
			tenantID, poID, item.ItemID, item.Quantity, item.UnitCost, subtotal)
		if err != nil {
			s.log.Error("error insertando po_item", zap.Error(err))
			return echo.NewHTTPError(http.StatusInternalServerError, "error insertando items de la PO")
		}
	}

	if err := tx.Commit(c.Request().Context()); err != nil {
		return echo.NewHTTPError(http.StatusInternalServerError, "error al confirmar transaccion")
	}

	return c.JSON(http.StatusCreated, map[string]interface{}{
		"id": poID,
		"status": "draft",
		"total_amount": totalAmount,
	})
}
