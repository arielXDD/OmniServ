package main

import (
	"context"
	"fmt"
	"os"

	"github.com/jackc/pgx/v5"
	"github.com/joho/godotenv"
	"golang.org/x/crypto/bcrypt"

	"github.com/ariel/omniserv-api/internal/platform/config"
	"github.com/ariel/omniserv-api/internal/platform/db"
	"github.com/ariel/omniserv-api/internal/platform/logger"
)

func main() {
	for _, envFile := range []string{".env", "../.env", "../../.env"} {
		if err := godotenv.Load(envFile); err == nil {
			break
		}
	}

	cfg, err := config.Load()
	if err != nil {
		panic(err)
	}

	log, _ := logger.New(cfg.Log.Level, cfg.Log.Format)
	// El seed escribe en varios negocios y en superadmins: usa el usuario de migraciones.
	adminCfg := cfg.Database
	adminCfg.DSN = adminCfg.AdminDSN
	pool, err := db.New(context.Background(), &adminCfg, log)
	if err != nil {
		panic(err)
	}
	defer pool.Close()

	ctx := context.Background()

	// Seed Tenant Demo
	var tenantID string
	err = pool.WithNoTenant(ctx, func(tx pgx.Tx) error {
		// 1. Insert or get tenant
		err := tx.QueryRow(ctx, `SELECT id FROM tenants WHERE slug = 'demo-salon' AND deleted_at IS NULL`).Scan(&tenantID)
		if err != nil {
			err = tx.QueryRow(ctx, `
				INSERT INTO tenants (name, slug, status, plan, modules, timezone, country_code, currency_code)
				VALUES ('Demo Salon & Spa', 'demo-salon', 'active', 'pro', ARRAY['pos', 'citas', 'inventario', 'crm'], 'America/Mexico_City', 'MX', 'MXN')
				RETURNING id;
			`).Scan(&tenantID)
			if err != nil {
				return fmt.Errorf("tenant insert: %w", err)
			}
		}

		// 2. Insert Superadmin
		superPass, _ := bcrypt.GenerateFromPassword([]byte("SuperAdmin2026!"), 12)
		_, err = tx.Exec(ctx, `
			INSERT INTO superadmins (email, password_hash, full_name)
			VALUES ('admin@omniserv.internal', $1, 'OmniServ SuperAdmin')
			ON CONFLICT (email) DO NOTHING;
		`, string(superPass))
		if err != nil {
			return fmt.Errorf("superadmin insert: %w", err)
		}

		// 3. Insert Owner User
		var ownerID string
		err = tx.QueryRow(ctx, `SELECT id FROM users WHERE tenant_id = $1 AND email = 'admin@demo.com' AND deleted_at IS NULL`, tenantID).Scan(&ownerID)
		if err != nil {
			hashedPass, _ := bcrypt.GenerateFromPassword([]byte("OmniServ2026!"), 12)
			_, err = tx.Exec(ctx, `
				INSERT INTO users (tenant_id, email, password_hash, full_name, role, status)
				VALUES ($1, 'admin@demo.com', $2, 'Administrador Demo', 'owner', 'active');
			`, tenantID, string(hashedPass))
			if err != nil {
				return fmt.Errorf("owner user insert: %w", err)
			}
		}

		// 4. Insert Cajero User
		var cajeroID string
		err = tx.QueryRow(ctx, `SELECT id FROM users WHERE tenant_id = $1 AND email = 'cajero@demo.com' AND deleted_at IS NULL`, tenantID).Scan(&cajeroID)
		if err != nil {
			cajeroPass, _ := bcrypt.GenerateFromPassword([]byte("Cajero123!"), 12)
			_, err = tx.Exec(ctx, `
				INSERT INTO users (tenant_id, email, password_hash, full_name, role, status)
				VALUES ($1, 'cajero@demo.com', $2, 'Cajero Demo', 'cajero', 'active');
			`, tenantID, string(cajeroPass))
			if err != nil {
				return fmt.Errorf("cajero user insert: %w", err)
			}
		}

		// 5. Insert Category
		var catID string
		err = tx.QueryRow(ctx, `
			INSERT INTO categories (tenant_id, name, description)
			VALUES ($1, 'Cortes y Servicios', 'Servicios de peluquería y estética')
			RETURNING id;
		`, tenantID).Scan(&catID)
		if err != nil {
			_ = tx.QueryRow(ctx, `SELECT id FROM categories WHERE tenant_id = $1 LIMIT 1`, tenantID).Scan(&catID)
		}

		// 6. Insert Items
		if catID != "" {
			_, _ = tx.Exec(ctx, `
				INSERT INTO items (tenant_id, category_id, sku, barcode, name, description, type, unit, base_price, tax_rate_pct, cost_price, track_inventory, is_active)
				VALUES 
					($1, $2, 'SRV-001', '75010001', 'Corte de Cabello Premium', 'Corte con lavado y peinado profesional', 'service', 'srv', 250.00, 16.00, 50.00, false, true),
					($1, $2, 'PRD-001', '75010002', 'Shampoo Hidratante 250ml', 'Shampoo orgánico para cuidado capilar', 'product', 'pza', 180.00, 16.00, 90.00, true, true)
				ON CONFLICT DO NOTHING;
			`, tenantID, catID)
			_, _ = tx.Exec(ctx, `
				INSERT INTO inventory (tenant_id, item_id, quantity, min_stock)
				SELECT $1, id, 8, 5 FROM items
				WHERE tenant_id = $1 AND track_inventory = true
				ON CONFLICT (tenant_id, item_id) DO NOTHING
			`, tenantID)
		}

		return nil
	})

	if err != nil {
		fmt.Println("❌ Error al insertar datos seed:", err)
		os.Exit(1)
	}

	fmt.Println("==================================================")
	fmt.Println("✅ Base de datos inicializada exitosamente:")
	fmt.Println("   Tenant: 'Demo Salon & Spa' (slug: demo-salon)")
	fmt.Println("   Superadmin: admin@omniserv.internal / SuperAdmin2026!")
	fmt.Println("   Owner User: admin@demo.com / OmniServ2026!")
	fmt.Println("   Cajero User: cajero@demo.com / Cajero123!")
	fmt.Println("==================================================")
}
