package catalog

import (
	"net/http"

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
	return &Service{db: pool, log: log.Named("catalog")}
}

func (s *Service) RegisterRoutes(g *echo.Group, authMW, tenantMW echo.MiddlewareFunc) {
	grp := g.Group("/catalog", authMW, tenantMW, middleware.RequireModule("inventory", "pos"))
	grp.POST("/items", s.createItem, middleware.RBAC("owner", "admin"))
}

type createItemReq struct {
	Name           string  `json:"name"`
	Type           string  `json:"type"`
	SKU            string  `json:"sku"`
	BasePrice      float64 `json:"base_price"`
	TaxRatePct     float64 `json:"tax_rate_pct"`
	TrackInventory bool    `json:"track_inventory"`
	MinStock       float64 `json:"min_stock"`
	InitialQty     float64 `json:"initial_qty"`
}

func (s *Service) createItem(c *echo.Context) error {
	tenantID := middleware.GetTenantID(c)
	var req createItemReq
	if err := c.Bind(&req); err != nil {
		return echo.NewHTTPError(http.StatusBadRequest, "request inválida")
	}
	if req.Name == "" {
		return echo.NewHTTPError(http.StatusBadRequest, "name requerido")
	}
	if req.Type == "" {
		req.Type = "service"
	}
	if req.Type != "service" && req.Type != "product" && req.Type != "combo" {
		return echo.NewHTTPError(http.StatusBadRequest, "type inválido")
	}
	if req.TaxRatePct == 0 {
		req.TaxRatePct = 16
	}
	unit := "srv"
	if req.Type == "product" {
		unit = "pza"
		req.TrackInventory = true
	}

	var id string
	err := s.db.WithTenant(c.Request().Context(), tenantID, func(tx pgx.Tx) error {
		sku := req.SKU
		var skuPtr *string
		if sku != "" {
			skuPtr = &sku
		}
		if err := tx.QueryRow(c.Request().Context(), `
			INSERT INTO items (tenant_id, sku, name, type, unit, base_price, tax_rate_pct, track_inventory, is_active)
			VALUES ($1, $2, $3, $4, $5, $6, $7, $8, true)
			RETURNING id::text
		`, tenantID, skuPtr, req.Name, req.Type, unit, req.BasePrice, req.TaxRatePct, req.TrackInventory).Scan(&id); err != nil {
			return err
		}
		if req.TrackInventory {
			_, err := tx.Exec(c.Request().Context(), `
				INSERT INTO inventory (tenant_id, item_id, quantity, min_stock)
				VALUES ($1, $2, $3, $4)
			`, tenantID, id, req.InitialQty, req.MinStock)
			return err
		}
		return nil
	})
	if err != nil {
		s.log.Error("create item", zap.Error(err))
		return echo.NewHTTPError(http.StatusInternalServerError, "no se pudo crear el ítem")
	}
	return c.JSON(http.StatusCreated, map[string]string{"id": id, "name": req.Name})
}
