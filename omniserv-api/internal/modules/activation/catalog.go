package activation

import (
	"net/http"
	"time"

	"github.com/jackc/pgx/v5"
	"github.com/labstack/echo/v5"
	"go.uber.org/zap"

	"github.com/ariel/omniserv-api/internal/platform/middleware"
)

// deviceCatalogItem es lo que el teléfono descarga para operar sin conexión (M1.6).
// Solo datos del catálogo; nada de costos ni proveedores.
type deviceCatalogItem struct {
	ID         string   `json:"id"`
	SKU        string   `json:"sku,omitempty"`
	Barcode    string   `json:"barcode,omitempty"`
	Name       string   `json:"name"`
	Type       string   `json:"type"`
	Unit       string   `json:"unit,omitempty"`
	BasePrice  float64  `json:"base_price"`
	TaxRatePct float64  `json:"tax_rate_pct"`
	Version    int64    `json:"catalog_version"`
	Stock      *float64 `json:"stock,omitempty"` // solo si la licencia incluye inventario
}

func hasModule(mods []string, m string) bool {
	for _, x := range mods {
		if x == m {
			return true
		}
	}
	return false
}

// handleDeviceCatalog: GET /device/catalog. Requiere inventario o punto de venta en
// la licencia vigente (módulos del código ∩ módulos del negocio).
func (s *Service) handleDeviceCatalog(c *echo.Context) error {
	tenantID, deviceID := middleware.GetTenantID(c), middleware.GetDeviceID(c)
	ctx := c.Request().Context()
	_, licensed, ts, err := s.loadDevice(ctx, tenantID, deviceID)
	if err != nil {
		return echo.NewHTTPError(http.StatusInternalServerError, "error interno")
	}
	mods := effectiveModules(licensed, ts.modules)
	withStock := hasModule(mods, "inventory")
	if !withStock && !hasModule(mods, "pos") {
		return echo.NewHTTPError(http.StatusForbidden, "la licencia de este dispositivo no incluye inventario ni punto de venta")
	}

	items := []deviceCatalogItem{}
	var maxVersion int64
	err = s.db.WithTenant(ctx, tenantID, func(tx pgx.Tx) error {
		rows, err := tx.Query(ctx, `
			SELECT i.id::text, COALESCE(i.sku,''), COALESCE(i.barcode,''), i.name, i.type,
			       COALESCE(i.unit,''), i.base_price, i.tax_rate_pct, i.catalog_version, inv.quantity
			FROM items i
			LEFT JOIN inventory inv ON inv.item_id = i.id AND inv.tenant_id = i.tenant_id
			WHERE i.tenant_id = $1 AND i.deleted_at IS NULL AND i.is_active
			ORDER BY i.name
		`, tenantID)
		if err != nil {
			return err
		}
		defer rows.Close()
		for rows.Next() {
			var it deviceCatalogItem
			var qty *float64
			if err := rows.Scan(&it.ID, &it.SKU, &it.Barcode, &it.Name, &it.Type, &it.Unit,
				&it.BasePrice, &it.TaxRatePct, &it.Version, &qty); err != nil {
				return err
			}
			if withStock {
				it.Stock = qty
			}
			if it.Version > maxVersion {
				maxVersion = it.Version
			}
			items = append(items, it)
		}
		return rows.Err()
	})
	if err != nil {
		s.log.Error("catálogo del dispositivo", zap.Error(err))
		return echo.NewHTTPError(http.StatusInternalServerError, "no se pudo descargar el catálogo")
	}
	return c.JSON(http.StatusOK, map[string]interface{}{
		"items":           items,
		"count":           len(items),
		"catalog_version": maxVersion,
		"with_stock":      withStock,
		"generated_at":    time.Now().UTC(),
	})
}
