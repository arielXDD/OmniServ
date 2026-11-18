package reports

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
	return &Service{db: pool, log: log.Named("reports")}
}

func (s *Service) RegisterRoutes(g *echo.Group, authMW, tenantMW echo.MiddlewareFunc) {
	grp := g.Group("/reports", authMW, tenantMW)
	grp.GET("/overview", s.getOverview, middleware.RBAC("owner", "admin", "cajero"))
	grp.GET("/sales", s.getSalesHistory, middleware.RBAC("owner", "admin", "cajero"))
}

type TopItem struct {
	ItemName     string  `json:"item_name"`
	QuantitySold float64 `json:"quantity_sold"`
	TotalRevenue float64 `json:"total_revenue"`
}

type RecentSale struct {
	ID           string    `json:"id"`
	TicketNumber int64     `json:"ticket_number"`
	Total        float64   `json:"total"`
	Status       string    `json:"status"`
	CashierName  string    `json:"cashier_name"`
	CustomerName string    `json:"customer_name"`
	ItemSummary  string    `json:"item_summary"`
	PayMethod    string    `json:"pay_method"`
	CreatedAt    time.Time `json:"created_at"`
}

type DailyPoint struct {
	Day   string  `json:"day"`
	Total float64 `json:"total"`
}

type PayMix struct {
	Method string  `json:"method"`
	Amount float64 `json:"amount"`
}

type LowStock struct {
	ItemID   string  `json:"item_id"`
	Name     string  `json:"name"`
	Quantity float64 `json:"quantity"`
	MinStock float64 `json:"min_stock"`
}

type ShiftSummary struct {
	Open           bool      `json:"open"`
	OpeningAmount  float64   `json:"opening_amount"`
	CashSales      float64   `json:"cash_sales"`
	DaySales       float64   `json:"day_sales"`
	ExpectedAmount float64   `json:"expected_amount"`
	OpenedAt       *time.Time `json:"opened_at,omitempty"`
}

type OverviewResponse struct {
	TodaySalesTotal        float64       `json:"today_sales_total"`
	TodaySalesCount        int64         `json:"today_sales_count"`
	YesterdaySalesTotal    float64       `json:"yesterday_sales_total"`
	YesterdaySalesCount    int64         `json:"yesterday_sales_count"`
	MonthSalesTotal        float64       `json:"month_sales_total"`
	MonthSalesCount        int64         `json:"month_sales_count"`
	TodayAppointmentsCount int64         `json:"today_appointments_count"`
	LowStockCount          int64         `json:"low_stock_count"`
	TopItems               []TopItem     `json:"top_items"`
	RecentSales            []RecentSale  `json:"recent_sales"`
	DailySales             []DailyPoint  `json:"daily_sales"`
	PaymentMix             []PayMix      `json:"payment_mix"`
	LowStockItems          []LowStock    `json:"low_stock_items"`
	Shift                  ShiftSummary  `json:"shift"`
}

func (s *Service) getOverview(c *echo.Context) error {
	tenantID := middleware.GetTenantID(c)
	cashierID := middleware.GetUserID(c)
	ctx := c.Request().Context()

	res := OverviewResponse{
		TopItems:      []TopItem{},
		RecentSales:   []RecentSale{},
		DailySales:    []DailyPoint{},
		PaymentMix:    []PayMix{},
		LowStockItems: []LowStock{},
	}

	err := s.db.WithTenant(ctx, tenantID, func(tx pgx.Tx) error {
		_ = tx.QueryRow(ctx, `
			SELECT COALESCE(SUM(total), 0), COUNT(id)
			FROM sales
			WHERE tenant_id = $1 AND status = 'confirmed' AND server_time >= CURRENT_DATE
		`, tenantID).Scan(&res.TodaySalesTotal, &res.TodaySalesCount)

		_ = tx.QueryRow(ctx, `
			SELECT COALESCE(SUM(total), 0), COUNT(id)
			FROM sales
			WHERE tenant_id = $1 AND status = 'confirmed'
			  AND server_time >= CURRENT_DATE - interval '1 day'
			  AND server_time < CURRENT_DATE
		`, tenantID).Scan(&res.YesterdaySalesTotal, &res.YesterdaySalesCount)

		_ = tx.QueryRow(ctx, `
			SELECT COALESCE(SUM(total), 0), COUNT(id)
			FROM sales
			WHERE tenant_id = $1 AND status = 'confirmed'
			  AND server_time >= DATE_TRUNC('month', CURRENT_DATE)
		`, tenantID).Scan(&res.MonthSalesTotal, &res.MonthSalesCount)

		_ = tx.QueryRow(ctx, `
			SELECT COUNT(id) FROM appointments
			WHERE tenant_id = $1 AND scheduled_start::date = CURRENT_DATE AND status != 'cancelled'
		`, tenantID).Scan(&res.TodayAppointmentsCount)

		_ = tx.QueryRow(ctx, `
			SELECT COUNT(*) FROM inventory
			WHERE tenant_id = $1 AND quantity <= min_stock
		`, tenantID).Scan(&res.LowStockCount)

		rows, err := tx.Query(ctx, `
			SELECT item_name, SUM(quantity), SUM(line_total)
			FROM sale_items
			WHERE tenant_id = $1
			GROUP BY item_name
			ORDER BY SUM(line_total) DESC
			LIMIT 5
		`, tenantID)
		if err != nil {
			return err
		}
		for rows.Next() {
			var ti TopItem
			if err := rows.Scan(&ti.ItemName, &ti.QuantitySold, &ti.TotalRevenue); err != nil {
				rows.Close()
				return err
			}
			res.TopItems = append(res.TopItems, ti)
		}
		rows.Close()

		rows, err = tx.Query(ctx, `
			SELECT s.id::text, COALESCE(s.ticket_number, 0), s.total, s.status,
			       COALESCE(u.full_name, 'Cajero'),
			       COALESCE(cu.full_name, 'Mostrador'),
			       COALESCE((SELECT si.item_name FROM sale_items si WHERE si.sale_id = s.id ORDER BY si.line_total DESC LIMIT 1), '—'),
			       COALESCE((SELECT sp.method FROM sale_payments sp WHERE sp.sale_id = s.id LIMIT 1), 'cash'),
			       s.server_time
			FROM sales s
			LEFT JOIN users u ON u.id = s.cashier_id
			LEFT JOIN customers cu ON cu.id = s.customer_id
			WHERE s.tenant_id = $1
			ORDER BY s.server_time DESC
			LIMIT 10
		`, tenantID)
		if err != nil {
			return err
		}
		for rows.Next() {
			var rs RecentSale
			if err := rows.Scan(&rs.ID, &rs.TicketNumber, &rs.Total, &rs.Status, &rs.CashierName, &rs.CustomerName, &rs.ItemSummary, &rs.PayMethod, &rs.CreatedAt); err != nil {
				rows.Close()
				return err
			}
			res.RecentSales = append(res.RecentSales, rs)
		}
		rows.Close()

		rows, err = tx.Query(ctx, `
			SELECT to_char(d::date, 'YYYY-MM-DD'), COALESCE(SUM(s.total), 0)
			FROM generate_series(CURRENT_DATE - interval '6 days', CURRENT_DATE, interval '1 day') d
			LEFT JOIN sales s ON s.tenant_id = $1 AND s.status = 'confirmed'
			  AND s.server_time::date = d::date
			GROUP BY d
			ORDER BY d
		`, tenantID)
		if err != nil {
			return err
		}
		for rows.Next() {
			var p DailyPoint
			if err := rows.Scan(&p.Day, &p.Total); err != nil {
				rows.Close()
				return err
			}
			res.DailySales = append(res.DailySales, p)
		}
		rows.Close()

		rows, err = tx.Query(ctx, `
			SELECT sp.method, COALESCE(SUM(sp.amount), 0)
			FROM sale_payments sp
			JOIN sales s ON s.id = sp.sale_id
			WHERE s.tenant_id = $1 AND s.status = 'confirmed' AND s.server_time >= CURRENT_DATE
			GROUP BY sp.method
		`, tenantID)
		if err != nil {
			return err
		}
		for rows.Next() {
			var p PayMix
			if err := rows.Scan(&p.Method, &p.Amount); err != nil {
				rows.Close()
				return err
			}
			res.PaymentMix = append(res.PaymentMix, p)
		}
		rows.Close()

		rows, err = tx.Query(ctx, `
			SELECT i.item_id::text, COALESCE(it.name, 'Ítem'), i.quantity, i.min_stock
			FROM inventory i
			LEFT JOIN items it ON it.id = i.item_id
			WHERE i.tenant_id = $1 AND i.quantity <= i.min_stock
			ORDER BY i.quantity ASC
			LIMIT 8
		`, tenantID)
		if err != nil {
			return err
		}
		for rows.Next() {
			var ls LowStock
			if err := rows.Scan(&ls.ItemID, &ls.Name, &ls.Quantity, &ls.MinStock); err != nil {
				rows.Close()
				return err
			}
			res.LowStockItems = append(res.LowStockItems, ls)
		}
		rows.Close()

		var openedAt time.Time
		err = tx.QueryRow(ctx, `
			SELECT opening_amount, opened_at
			FROM cash_shifts
			WHERE tenant_id = $1 AND cashier_id = $2 AND status = 'open'
			LIMIT 1
		`, tenantID, cashierID).Scan(&res.Shift.OpeningAmount, &openedAt)
		if err == nil {
			res.Shift.Open = true
			res.Shift.OpenedAt = &openedAt
			_ = tx.QueryRow(ctx, `
				SELECT COALESCE(SUM(sp.amount), 0)
				FROM sale_payments sp
				JOIN sales s ON s.id = sp.sale_id
				JOIN cash_shifts cs ON cs.id = s.shift_id
				WHERE cs.tenant_id = $1 AND cs.cashier_id = $2 AND cs.status = 'open'
				  AND s.status = 'confirmed' AND sp.method = 'cash'
			`, tenantID, cashierID).Scan(&res.Shift.CashSales)
			res.Shift.ExpectedAmount = res.Shift.OpeningAmount + res.Shift.CashSales
		}
		res.Shift.DaySales = res.TodaySalesTotal
		return nil
	})
	if err != nil {
		s.log.Error("overview", zap.Error(err))
		return echo.NewHTTPError(http.StatusInternalServerError, "error interno")
	}
	return c.JSON(http.StatusOK, res)
}

func (s *Service) getSalesHistory(c *echo.Context) error {
	tenantID := middleware.GetTenantID(c)
	ctx := c.Request().Context()

	var sales []RecentSale
	err := s.db.WithTenant(ctx, tenantID, func(tx pgx.Tx) error {
		rows, err := tx.Query(ctx, `
			SELECT s.id::text, COALESCE(s.ticket_number, 0), s.total, s.status,
			       COALESCE(u.full_name, 'Cajero'),
			       COALESCE(cu.full_name, 'Mostrador'),
			       COALESCE((SELECT si.item_name FROM sale_items si WHERE si.sale_id = s.id ORDER BY si.line_total DESC LIMIT 1), '—'),
			       COALESCE((SELECT sp.method FROM sale_payments sp WHERE sp.sale_id = s.id LIMIT 1), 'cash'),
			       s.server_time
			FROM sales s
			LEFT JOIN users u ON u.id = s.cashier_id
			LEFT JOIN customers cu ON cu.id = s.customer_id
			WHERE s.tenant_id = $1
			ORDER BY s.server_time DESC
			LIMIT 50
		`, tenantID)
		if err != nil {
			return err
		}
		defer rows.Close()
		sales = []RecentSale{}
		for rows.Next() {
			var rs RecentSale
			if err := rows.Scan(&rs.ID, &rs.TicketNumber, &rs.Total, &rs.Status, &rs.CashierName, &rs.CustomerName, &rs.ItemSummary, &rs.PayMethod, &rs.CreatedAt); err != nil {
				return err
			}
			sales = append(sales, rs)
		}
		return rows.Err()
	})
	if err != nil {
		s.log.Error("historial", zap.Error(err))
		return echo.NewHTTPError(http.StatusInternalServerError, "error interno")
	}
	return c.JSON(http.StatusOK, sales)
}
