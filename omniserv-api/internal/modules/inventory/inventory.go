package inventory

import (
	"net/http"
	"time"

	"github.com/ariel/omniserv-api/internal/platform/db"
	"github.com/ariel/omniserv-api/internal/platform/middleware"
	"github.com/google/uuid"
	"github.com/jackc/pgx/v5"
	"github.com/labstack/echo/v5"
	"go.uber.org/zap"
)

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
	grp := g.Group("/inventory", authMW, tenantMW, middleware.RequireModule("inventory"))

	grp.GET("", s.listInventory, middleware.RBAC("owner", "admin", "cajero"))
	grp.POST("/adjust", s.adjustStock, middleware.RBAC("owner", "admin"))
	grp.POST("/suppliers", s.createSupplier, middleware.RBAC("owner", "admin"))
	grp.GET("/suppliers", s.listSuppliers, middleware.RBAC("owner", "admin", "cajero"))
	grp.POST("/purchase-orders", s.createPurchaseOrder, middleware.RBAC("owner", "admin"))
	grp.GET("/purchase-orders", s.listPurchaseOrders, middleware.RBAC("owner", "admin", "cajero"))
	grp.PATCH("/purchase-orders/:id/status", s.updatePurchaseOrderStatus, middleware.RBAC("owner", "admin"))
}

type invItem struct {
	ItemID    string    `json:"item_id"`
	Name      string    `json:"name"`
	SKU       string    `json:"sku"`
	Quantity  float64   `json:"quantity"`
	Reserved  float64   `json:"reserved"`
	MinStock  float64   `json:"min_stock"`
	UpdatedAt time.Time `json:"updated_at"`
}

type supplier struct {
	ID          string `json:"id"`
	Name        string `json:"name"`
	ContactName string `json:"contact_name"`
	Email       string `json:"email"`
	Phone       string `json:"phone"`
	Status      string `json:"status"`
}

func (s *Service) listInventory(c *echo.Context) error {
	tenantID := middleware.GetTenantID(c)
	ctx := c.Request().Context()

	var results []invItem
	err := s.db.WithTenant(ctx, tenantID, func(tx pgx.Tx) error {
		rows, err := tx.Query(ctx, `
			SELECT i.item_id::text, COALESCE(it.name, ''), COALESCE(it.sku, ''),
			       i.quantity, i.reserved, i.min_stock, i.updated_at
			FROM inventory i
			LEFT JOIN items it ON it.id = i.item_id
			WHERE i.tenant_id = $1
			ORDER BY it.name
		`, tenantID)
		if err != nil {
			return err
		}
		defer rows.Close()
		results = []invItem{}
		for rows.Next() {
			var row invItem
			if err := rows.Scan(&row.ItemID, &row.Name, &row.SKU, &row.Quantity, &row.Reserved, &row.MinStock, &row.UpdatedAt); err != nil {
				return err
			}
			results = append(results, row)
		}
		return rows.Err()
	})
	if err != nil {
		s.log.Error("error al listar inventario", zap.Error(err))
		return echo.NewHTTPError(http.StatusInternalServerError, "error al consultar inventario")
	}
	return c.JSON(http.StatusOK, results)
}

func (s *Service) adjustStock(c *echo.Context) error {
	tenantID := middleware.GetTenantID(c)
	actorID := middleware.GetUserID(c)
	type req struct {
		ItemID string  `json:"item_id"`
		Delta  float64 `json:"delta"`
		Note   string  `json:"note"`
	}
	var payload req
	if err := c.Bind(&payload); err != nil || payload.ItemID == "" || payload.Delta == 0 {
		return echo.NewHTTPError(http.StatusBadRequest, "item_id y delta requeridos")
	}
	ctx := c.Request().Context()
	var qtyAfter float64
	err := s.db.WithTenant(ctx, tenantID, func(tx pgx.Tx) error {
		if err := tx.QueryRow(ctx, `
			UPDATE inventory SET quantity = quantity + $1
			WHERE tenant_id = $2 AND item_id = $3
			RETURNING quantity
		`, payload.Delta, tenantID, payload.ItemID).Scan(&qtyAfter); err != nil {
			return err
		}
		movType := "adjustment"
		_, err := tx.Exec(ctx, `
			INSERT INTO inventory_movements (tenant_id, item_id, type, delta, qty_after, note, actor_id)
			VALUES ($1, $2, $3, $4, $5, $6, $7)
		`, tenantID, payload.ItemID, movType, payload.Delta, qtyAfter, payload.Note, actorID)
		return err
	})
	if err != nil {
		s.log.Error("adjust stock", zap.Error(err))
		return echo.NewHTTPError(http.StatusUnprocessableEntity, "no se pudo ajustar stock")
	}
	return c.JSON(http.StatusOK, map[string]float64{"quantity": qtyAfter})
}

func (s *Service) createSupplier(c *echo.Context) error {
	tenantID := middleware.GetTenantID(c)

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

	var id string
	err := s.db.WithTenant(c.Request().Context(), tenantID, func(tx pgx.Tx) error {
		return tx.QueryRow(c.Request().Context(), `
			INSERT INTO suppliers (tenant_id, name, contact_name, email, phone, address)
			VALUES ($1, $2, $3, $4, $5, $6)
			RETURNING id::text
		`, tenantID, payload.Name, payload.ContactName, payload.Email, payload.Phone, payload.Address).Scan(&id)
	})
	if err != nil {
		s.log.Error("error creando proveedor", zap.Error(err))
		return echo.NewHTTPError(http.StatusInternalServerError, "error al crear proveedor")
	}

	return c.JSON(http.StatusCreated, map[string]string{"id": id, "name": payload.Name})
}

func (s *Service) listSuppliers(c *echo.Context) error {
	tenantID := middleware.GetTenantID(c)
	ctx := c.Request().Context()

	var results []supplier
	err := s.db.WithTenant(ctx, tenantID, func(tx pgx.Tx) error {
		rows, err := tx.Query(ctx, `
			SELECT id::text, name, COALESCE(contact_name,''), COALESCE(email,''), COALESCE(phone,''), status
			FROM suppliers
			WHERE tenant_id = $1 AND deleted_at IS NULL
			ORDER BY name
		`, tenantID)
		if err != nil {
			return err
		}
		defer rows.Close()
		results = []supplier{}
		for rows.Next() {
			var supp supplier
			if err := rows.Scan(&supp.ID, &supp.Name, &supp.ContactName, &supp.Email, &supp.Phone, &supp.Status); err != nil {
				return err
			}
			results = append(results, supp)
		}
		return rows.Err()
	})
	if err != nil {
		s.log.Error("error listando proveedores", zap.Error(err))
		return echo.NewHTTPError(http.StatusInternalServerError, "error interno")
	}
	return c.JSON(http.StatusOK, results)
}

func (s *Service) createPurchaseOrder(c *echo.Context) error {
	tenantID := middleware.GetTenantID(c)
	ctx := c.Request().Context()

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

	var totalAmount float64
	for _, item := range payload.Items {
		totalAmount += item.Quantity * item.UnitCost
	}

	var poID string
	err := s.db.WithTenant(ctx, tenantID, func(tx pgx.Tx) error {
		if err := tx.QueryRow(ctx,
			`INSERT INTO purchase_orders (tenant_id, supplier_id, total_amount, status)
			 VALUES ($1, $2, $3, 'draft') RETURNING id::text`,
			tenantID, payload.SupplierID, totalAmount).Scan(&poID); err != nil {
			return err
		}
		for _, item := range payload.Items {
			subtotal := item.Quantity * item.UnitCost
			if _, err := tx.Exec(ctx,
				`INSERT INTO purchase_order_items (tenant_id, purchase_order_id, item_id, quantity, unit_cost, subtotal)
				 VALUES ($1, $2, $3, $4, $5, $6)`,
				tenantID, poID, item.ItemID, item.Quantity, item.UnitCost, subtotal); err != nil {
				return err
			}
		}
		return nil
	})
	if err != nil {
		s.log.Error("error creando PO", zap.Error(err))
		return echo.NewHTTPError(http.StatusInternalServerError, "error creando orden de compra")
	}

	return c.JSON(http.StatusCreated, map[string]interface{}{
		"id":           poID,
		"status":       "draft",
		"total_amount": totalAmount,
	})
}

type purchaseOrderRow struct {
	ID           string    `json:"id"`
	SupplierID   string    `json:"supplier_id"`
	SupplierName string    `json:"supplier_name"`
	Status       string    `json:"status"`
	TotalAmount  float64   `json:"total_amount"`
	ItemCount    int       `json:"item_count"`
	CreatedAt    time.Time `json:"created_at"`
	UpdatedAt    time.Time `json:"updated_at"`
}

func (s *Service) listPurchaseOrders(c *echo.Context) error {
	tenantID := middleware.GetTenantID(c)
	ctx := c.Request().Context()

	var results []purchaseOrderRow
	err := s.db.WithTenant(ctx, tenantID, func(tx pgx.Tx) error {
		rows, err := tx.Query(ctx, `
			SELECT po.id::text, po.supplier_id::text, COALESCE(s.name, ''),
			       po.status, po.total_amount,
			       (SELECT COUNT(*) FROM purchase_order_items poi WHERE poi.purchase_order_id = po.id),
			       po.created_at, po.updated_at
			FROM purchase_orders po
			LEFT JOIN suppliers s ON s.id = po.supplier_id
			WHERE po.tenant_id = $1
			ORDER BY po.created_at DESC
			LIMIT 100
		`, tenantID)
		if err != nil {
			return err
		}
		defer rows.Close()
		results = []purchaseOrderRow{}
		for rows.Next() {
			var r purchaseOrderRow
			if err := rows.Scan(&r.ID, &r.SupplierID, &r.SupplierName, &r.Status, &r.TotalAmount, &r.ItemCount, &r.CreatedAt, &r.UpdatedAt); err != nil {
				return err
			}
			results = append(results, r)
		}
		return rows.Err()
	})
	if err != nil {
		s.log.Error("error listando órdenes de compra", zap.Error(err))
		return echo.NewHTTPError(http.StatusInternalServerError, "error al consultar órdenes de compra")
	}
	return c.JSON(http.StatusOK, results)
}

func (s *Service) updatePurchaseOrderStatus(c *echo.Context) error {
	id := c.Param("id")
	tenantID := middleware.GetTenantID(c)
	actorID := middleware.GetUserID(c)
	ctx := c.Request().Context()

	type req struct {
		Status string `json:"status" validate:"required,oneof=draft sent received cancelled"`
	}
	var payload req
	if err := c.Bind(&payload); err != nil || payload.Status == "" {
		return echo.NewHTTPError(http.StatusBadRequest, "status inválido (draft, sent, received, cancelled)")
	}

	err := s.db.WithTenant(ctx, tenantID, func(tx pgx.Tx) error {
		var currentStatus string
		if err := tx.QueryRow(ctx, `
			SELECT status FROM purchase_orders WHERE id = $1 AND tenant_id = $2
		`, id, tenantID).Scan(&currentStatus); err != nil {
			return echo.NewHTTPError(http.StatusNotFound, "orden de compra no encontrada")
		}

		if currentStatus == "received" && payload.Status != "received" {
			return echo.NewHTTPError(http.StatusBadRequest, "una orden ya recibida no puede cambiar de estado")
		}

		// Si pasa a 'received', sumamos el stock a inventario
		if payload.Status == "received" && currentStatus != "received" {
			rows, err := tx.Query(ctx, `
				SELECT item_id::text, quantity FROM purchase_order_items WHERE purchase_order_id = $1 AND tenant_id = $2
			`, id, tenantID)
			if err != nil {
				return err
			}
			defer rows.Close()

			type itemQty struct {
				itemID string
				qty    float64
			}
			var items []itemQty
			for rows.Next() {
				var it itemQty
				if err := rows.Scan(&it.itemID, &it.qty); err != nil {
					return err
				}
				items = append(items, it)
			}
			rows.Close()

			for _, it := range items {
				var qtyAfter float64
				if err := tx.QueryRow(ctx, `
					UPDATE inventory SET quantity = quantity + $1, updated_at = now()
					WHERE tenant_id = $2 AND item_id = $3
					RETURNING quantity
				`, it.qty, tenantID, it.itemID).Scan(&qtyAfter); err != nil {
					// Si el registro de inventario no existía, lo insertamos
					qtyAfter = it.qty
					_, _ = tx.Exec(ctx, `
						INSERT INTO inventory (tenant_id, item_id, quantity, min_stock)
						VALUES ($1, $2, $3, 0)
						ON CONFLICT (tenant_id, item_id) DO UPDATE SET quantity = inventory.quantity + EXCLUDED.quantity
					`, tenantID, it.itemID, it.qty)
				}

				_, _ = tx.Exec(ctx, `
					INSERT INTO inventory_movements (tenant_id, item_id, type, delta, qty_after, note, actor_id)
					VALUES ($1, $2, 'purchase_receive', $3, $4, $5, $6)
				`, tenantID, it.itemID, it.qty, qtyAfter, "Recepción OC "+id, actorID)
			}
		}

		_, err := tx.Exec(ctx, `
			UPDATE purchase_orders SET status = $1, updated_at = now()
			WHERE id = $2 AND tenant_id = $3
		`, payload.Status, id, tenantID)
		return err
	})

	if err != nil {
		s.log.Error("error actualizando estado de PO", zap.Error(err))
		return err
	}

	return c.JSON(http.StatusOK, map[string]string{
		"message": "estado de orden de compra actualizado",
		"status":  payload.Status,
	})
}
