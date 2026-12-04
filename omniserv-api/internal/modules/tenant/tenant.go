package tenant

import (
	"context"
	"encoding/json"
	"fmt"
	"net/http"
	"strings"
	"unicode/utf8"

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
	return &Service{db: pool, log: log.Named("tenant")}
}

func (s *Service) RegisterRoutes(g *echo.Group, authMW, tenantMW echo.MiddlewareFunc) {
	grp := g.Group("/tenant", authMW, tenantMW)
	grp.GET("", s.get)
	grp.PATCH("", s.patch, middleware.RBAC("owner", "admin"))
}

type TenantInfo struct {
	ID               string   `json:"id"`
	Name             string   `json:"name"`
	Slug             string   `json:"slug"`
	Modules          []string `json:"modules"`
	Timezone         string   `json:"timezone"`
	CurrencyCode     string   `json:"currency_code"`
	MaxDiscountPct   float64  `json:"max_discount_pct"`
	RequireShiftOpen bool     `json:"require_shift_open"`
	FiscalRFC        string   `json:"fiscal_rfc"`
	FiscalName       string   `json:"fiscal_name"`
	BrandName        string   `json:"brand_name"`
	// Datos para cobrar por transferencia: se muestran como QR de texto en el POS y en la app.
	PaymentAccounts []PaymentAccount `json:"payment_accounts"`
}

// PaymentAccount es una cuenta para recibir transferencias (se guarda en tenant_settings.receipt).
type PaymentAccount struct {
	CLABE string `json:"clabe"`
	Name  string `json:"name"`
}

const maxPaymentAccounts = 10

// patchReq no incluye "modules": los módulos solo los cambia la facturación o el
// superadmin (hallazgo C4). Si el cliente los envía, se ignoran.
type patchReq struct {
	Name             *string           `json:"name"`
	Timezone         *string           `json:"timezone"`
	CurrencyCode     *string           `json:"currency_code"`
	MaxDiscountPct   *float64          `json:"max_discount_pct"`
	RequireShiftOpen *bool             `json:"require_shift_open"`
	FiscalRFC        *string           `json:"fiscal_rfc"`
	FiscalName       *string           `json:"fiscal_name"`
	BrandName        *string           `json:"brand_name"`
	PaymentAccounts  *[]PaymentAccount `json:"payment_accounts"`
}

func (s *Service) get(c *echo.Context) error {
	info, err := s.load(c)
	if err != nil {
		s.log.Error("get tenant", zap.Error(err))
		return echo.NewHTTPError(http.StatusInternalServerError, "error al leer tenant")
	}
	return c.JSON(http.StatusOK, info)
}

func (s *Service) patch(c *echo.Context) error {
	var req patchReq
	if err := c.Bind(&req); err != nil {
		return echo.NewHTTPError(http.StatusBadRequest, "request inválida")
	}
	tenantID := middleware.GetTenantID(c)
	ctx := c.Request().Context()
	err := s.db.WithTenant(ctx, tenantID, func(tx pgx.Tx) error {
		info, err := scanTenant(ctx, tx, tenantID)
		if err != nil {
			return err
		}
		name, tz, cur := info.Name, info.Timezone, info.CurrencyCode
		disc, reqShift := info.MaxDiscountPct, info.RequireShiftOpen
		if req.Name != nil && *req.Name != "" {
			name = *req.Name
		}
		if req.Timezone != nil && *req.Timezone != "" {
			tz = *req.Timezone
		}
		if req.CurrencyCode != nil && *req.CurrencyCode != "" {
			cur = *req.CurrencyCode
		}
		if req.MaxDiscountPct != nil {
			if *req.MaxDiscountPct < 0 || *req.MaxDiscountPct > 100 {
				return echo.NewHTTPError(http.StatusBadRequest, "max_discount_pct inválido")
			}
			disc = *req.MaxDiscountPct
		}
		if req.RequireShiftOpen != nil {
			reqShift = *req.RequireShiftOpen
		}
		if _, err := tx.Exec(ctx, `
			UPDATE tenants
			SET name = $1, timezone = $2, currency_code = $3, max_discount_pct = $4,
			    require_shift_open = $5
			WHERE id = $6
		`, name, tz, cur, disc, reqShift, tenantID); err != nil {
			return err
		}
		rfc, legal, brand := info.FiscalRFC, info.FiscalName, info.BrandName
		if req.FiscalRFC != nil {
			rfc = *req.FiscalRFC
		}
		if req.FiscalName != nil {
			legal = *req.FiscalName
		}
		if req.BrandName != nil {
			brand = *req.BrandName
		}
		if req.PaymentAccounts != nil {
			accounts, err := CleanAccounts(*req.PaymentAccounts)
			if err != nil {
				return echo.NewHTTPError(http.StatusBadRequest, err.Error())
			}
			raw, _ := json.Marshal(accounts)
			if _, err := tx.Exec(ctx, `
				INSERT INTO tenant_settings (tenant_id, receipt) VALUES ($1, jsonb_build_object('accounts', $2::jsonb))
				ON CONFLICT (tenant_id) DO UPDATE
				SET receipt = (tenant_settings.receipt - 'clabe' - 'clabe_name') || jsonb_build_object('accounts', $2::jsonb)
			`, tenantID, string(raw)); err != nil {
				return err
			}
		}
		_, err = tx.Exec(ctx, `
			INSERT INTO tenant_settings (tenant_id, fiscal, branding)
			VALUES ($1, jsonb_build_object('rfc', $2::text, 'legal_name', $3::text), jsonb_build_object('name', $4::text))
			ON CONFLICT (tenant_id) DO UPDATE
			SET fiscal = tenant_settings.fiscal || jsonb_build_object('rfc', $2::text, 'legal_name', $3::text),
			    branding = tenant_settings.branding || jsonb_build_object('name', $4::text)
		`, tenantID, rfc, legal, brand)
		return err
	})
	if err != nil {
		if he, ok := err.(*echo.HTTPError); ok {
			return he
		}
		s.log.Error("patch tenant", zap.Error(err))
		return echo.NewHTTPError(http.StatusInternalServerError, "no se pudo guardar")
	}
	info, _ := s.load(c)
	return c.JSON(http.StatusOK, info)
}

func (s *Service) load(c *echo.Context) (*TenantInfo, error) {
	tenantID := middleware.GetTenantID(c)
	var info *TenantInfo
	err := s.db.WithTenant(c.Request().Context(), tenantID, func(tx pgx.Tx) error {
		var e error
		info, e = scanTenant(c.Request().Context(), tx, tenantID)
		return e
	})
	return info, err
}

func scanTenant(ctx context.Context, tx pgx.Tx, tenantID string) (*TenantInfo, error) {
	info := &TenantInfo{Modules: []string{}}
	var rfc, legal, brand string
	err := tx.QueryRow(ctx, `
		SELECT t.id::text, t.name, t.slug, COALESCE(t.modules, '{}'), t.timezone, t.currency_code,
		       t.max_discount_pct, t.require_shift_open,
		       COALESCE(s.fiscal->>'rfc',''), COALESCE(s.fiscal->>'legal_name',''),
		       COALESCE(s.branding->>'name',''),
		       COALESCE(s.receipt->'accounts', '[]'::jsonb)
		FROM tenants t
		LEFT JOIN tenant_settings s ON s.tenant_id = t.id
		WHERE t.id = $1
	`, tenantID).Scan(
		&info.ID, &info.Name, &info.Slug, &info.Modules, &info.Timezone, &info.CurrencyCode,
		&info.MaxDiscountPct, &info.RequireShiftOpen, &rfc, &legal, &brand,
		&info.PaymentAccounts,
	)
	if err != nil {
		return nil, err
	}
	info.FiscalRFC, info.FiscalName, info.BrandName = rfc, legal, brand
	return info, nil
}

// CleanAccounts quita espacios y valida las cuentas: CLABE de 18 números (no se revisa el
// dígito verificador, a pedido del negocio) y titular opcional de hasta 80 caracteres.
func CleanAccounts(in []PaymentAccount) ([]PaymentAccount, error) {
	if len(in) > maxPaymentAccounts {
		return nil, fmt.Errorf("Se admiten hasta %d cuentas.", maxPaymentAccounts)
	}
	out := make([]PaymentAccount, 0, len(in))
	for i, a := range in {
		clabe := strings.Join(strings.Fields(a.CLABE), "")
		name := strings.TrimSpace(a.Name)
		if clabe == "" && name == "" {
			continue // renglón vacío
		}
		if len(clabe) != 18 || strings.Trim(clabe, "0123456789") != "" {
			return nil, fmt.Errorf("Cuenta %d: la CLABE debe tener 18 números.", i+1)
		}
		if utf8.RuneCountInString(name) > 80 {
			return nil, fmt.Errorf("Cuenta %d: el nombre del titular admite hasta 80 caracteres.", i+1)
		}
		out = append(out, PaymentAccount{CLABE: clabe, Name: name})
	}
	return out, nil
}

// PaymentAccounts lee las cuentas del negocio (para la app del teléfono activado).
func PaymentAccounts(ctx context.Context, tx pgx.Tx, tenantID string) ([]PaymentAccount, error) {
	accounts := []PaymentAccount{}
	err := tx.QueryRow(ctx, `
		SELECT COALESCE(receipt->'accounts', '[]'::jsonb) FROM tenant_settings WHERE tenant_id = $1
	`, tenantID).Scan(&accounts)
	if err == pgx.ErrNoRows {
		return accounts, nil
	}
	return accounts, err
}
