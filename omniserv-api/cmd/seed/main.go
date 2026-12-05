package main

import (
	"context"
	"fmt"
	"os"

	"github.com/jackc/pgx/v5"
	"github.com/joho/godotenv"
	"golang.org/x/crypto/bcrypt"

	"github.com/ariel/omniserv-api/internal/platform/bootstrap"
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
	// Datos demo con contraseñas conocidas: jamás fuera de desarrollo (hallazgo H6).
	// Para producción use cmd/provision (rol de la API y superadmin).
	if !cfg.App.IsDevelopment() {
		fmt.Fprintln(os.Stderr, "❌ El seed de datos demo solo corre con APP_ENV=development. En producción use: go run ./cmd/provision")
		os.Exit(1)
	}

	// Contraseñas desde el entorno. Las cuentas demo conservan su contraseña documentada
	// para desarrollo si no se define otra; el superadmin nunca tiene una fija.
	ownerPass := envOr("SEED_OWNER_PASSWORD", "OmniServ2026!")
	cajeroPass := envOr("SEED_CAJERO_PASSWORD", "Cajero123!")
	superEmail := envOr("SUPERADMIN_EMAIL", "admin@omniserv.internal")
	superPass := cfg.SuperAdmin.Password
	generated := false
	if superPass == "" {
		superPass = bootstrap.RandomPassword()
		generated = true
	} else if err := bootstrap.ValidatePassword(superPass, 12); err != nil {
		fmt.Fprintln(os.Stderr, "❌ SUPERADMIN_PASSWORD:", err)
		os.Exit(1)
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

		// 3. Insert Owner User
		var ownerID string
		err = tx.QueryRow(ctx, `SELECT id FROM users WHERE tenant_id = $1 AND email = 'admin@demo.com' AND deleted_at IS NULL`, tenantID).Scan(&ownerID)
		if err != nil {
			hashedPass, _ := bcrypt.GenerateFromPassword([]byte(ownerPass), 12)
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
			cajeroHash, _ := bcrypt.GenerateFromPassword([]byte(cajeroPass), 12)
			_, err = tx.Exec(ctx, `
				INSERT INTO users (tenant_id, email, password_hash, full_name, role, status)
				VALUES ($1, 'cajero@demo.com', $2, 'Cajero Demo', 'cajero', 'active');
			`, tenantID, string(cajeroHash))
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

	// Un negocio de prueba por plantilla de la app (D.16): cada APK entra al suyo y se ve
	// con sus propias funciones y productos.
	for _, d := range demoPlantillas {
		if err := pool.WithNoTenant(ctx, func(tx pgx.Tx) error { return seedPlantilla(ctx, tx, d, ownerPass) }); err != nil {
			fmt.Println("❌ Error al crear el negocio de prueba", d.slug+":", err)
			os.Exit(1)
		}
	}

	// Superadmin: se crea solo si no existe; nunca con una contraseña fija.
	created, err := bootstrap.EnsureSuperAdmin(ctx, pool, superEmail, superPass, "OmniServ SuperAdmin", false)
	if err != nil {
		fmt.Println("❌ Error al crear el superadmin:", err)
		os.Exit(1)
	}

	fmt.Println("==================================================")
	fmt.Println("✅ Base de datos de desarrollo inicializada:")
	fmt.Println("   Tenant: 'Demo Salon & Spa' (slug: demo-salon)")
	fmt.Println("   Owner:  admin@demo.com  (SEED_OWNER_PASSWORD o la contraseña demo de CLAUDE.md)")
	fmt.Println("   Cajero: cajero@demo.com (SEED_CAJERO_PASSWORD o la contraseña demo)")
	for _, d := range demoPlantillas {
		fmt.Printf("   App %-11s %s → '%s' (misma contraseña que el owner)\n", d.app+":", d.email, d.name)
	}
	switch {
	case created && generated:
		// Única vez que se muestra: no queda guardada en ningún lado.
		fmt.Printf("   Superadmin: %s / %s  (generada; guárdela ahora)\n", superEmail, superPass)
	case created:
		fmt.Printf("   Superadmin: %s (contraseña de SUPERADMIN_PASSWORD)\n", superEmail)
	default:
		fmt.Printf("   Superadmin: %s ya existía; no se modificó\n", superEmail)
	}
	fmt.Println("==================================================")
}

func envOr(key, def string) string {
	if v := os.Getenv(key); v != "" {
		return v
	}
	return def
}

type demoItem struct {
	sku, name, kind, unit string
	price, cost           float64
	stock, min            int
}

type demoPlantilla struct {
	app, slug, name, email, category string
	modules                          []string
	items                            []demoItem
	staff                            []string // empleados que atienden citas (rol tecnico)
	customers                        []string
	citas                            bool // citas de ejemplo para hoy y los próximos 30 días
}

// Negocios de prueba por plantilla (D.16). Las funciones son las de cada app en
// omniserv-mobile/lib/core/plantilla.dart.
var demoPlantillas = []demoPlantilla{
	{app: "salon", slug: "demo-estetica", name: "Estética Bella", email: "salon@demo.com", category: "Servicios de salón",
		modules:   []string{"agenda", "pos", "crm"},
		staff:     []string{"Valeria Ortiz", "Renata Soto"},
		customers: []string{"Fernanda Olvera", "Carmen Ríos", "Sofía Bermúdez", "Paola Huerta", "Mónica Treviño", "Ximena Galván"},
		citas:     true,
		items: []demoItem{
			{"SAL-001", "Corte de dama", "service", "srv", 280, 40, 0, 0},
			{"SAL-002", "Tinte completo", "service", "srv", 650, 180, 0, 0},
			{"SAL-003", "Manicure gelish", "service", "srv", 220, 60, 0, 0},
			{"SAL-004", "Peinado de evento", "service", "srv", 350, 50, 0, 0},
			{"SAL-005", "Tratamiento de keratina", "service", "srv", 900, 250, 0, 0},
			{"SAL-006", "Shampoo profesional 1L", "product", "pza", 320, 160, 6, 3},
		}},
	{app: "mostrador", slug: "demo-abarrotes", name: "Abarrotes Don Pepe", email: "mostrador@demo.com", category: "Abarrotes",
		modules:   []string{"pos", "inventory", "crm"},
		customers: []string{"Doña Lupita", "Don Ramiro", "Taquería El Güero", "Martha Sánchez"},
		items: []demoItem{
			{"ABA-001", "Refresco de cola 600 ml", "product", "pza", 22, 14, 48, 12},
			{"ABA-002", "Pan de caja grande", "product", "pza", 48, 36, 10, 4},
			{"ABA-003", "Leche entera 1 L", "product", "pza", 29, 22, 24, 10},
			{"ABA-004", "Huevo blanco 12 pzas", "product", "pza", 52, 40, 3, 6},
			{"ABA-005", "Papas fritas 45 g", "product", "pza", 20, 13, 30, 10},
			{"ABA-006", "Café soluble 120 g", "product", "pza", 89, 65, 2, 4},
		}},
	{app: "restaurante", slug: "demo-cocina", name: "La Cocina de Mamá", email: "restaurante@demo.com", category: "Menú",
		modules: []string{"pos"},
		items: []demoItem{
			{"RES-001", "Tacos al pastor (orden de 4)", "service", "srv", 85, 30, 0, 0},
			{"RES-002", "Enchiladas verdes", "service", "srv", 120, 40, 0, 0},
			{"RES-003", "Pozole rojo", "service", "srv", 115, 38, 0, 0},
			{"RES-004", "Chilaquiles con pollo", "service", "srv", 105, 35, 0, 0},
			{"RES-005", "Agua de horchata 1 L", "service", "srv", 40, 10, 0, 0},
			{"RES-006", "Café de olla", "service", "srv", 30, 8, 0, 0},
		}},
	{app: "inventario", slug: "demo-ferreteria", name: "Ferretería El Tornillo", email: "inventario@demo.com", category: "Ferretería",
		modules: []string{"inventory"},
		items: []demoItem{
			{"FER-001", "Martillo de uña 16 oz", "product", "pza", 180, 110, 12, 4},
			{"FER-002", "Desarmador de cruz", "product", "pza", 65, 35, 25, 8},
			{"FER-003", "Cinta métrica 5 m", "product", "pza", 95, 55, 3, 5},
			{"FER-004", "Caja de tornillos 100 pzas", "product", "pza", 45, 25, 40, 10},
			{"FER-005", "Pintura vinílica 1 L", "product", "pza", 160, 100, 2, 6},
			{"FER-006", "Taladro inalámbrico", "product", "pza", 1450, 980, 4, 2},
		}},
}

// seedPlantilla crea (o deja como está) el negocio, su dueño y sus productos.
func seedPlantilla(ctx context.Context, tx pgx.Tx, d demoPlantilla, ownerPass string) error {
	var tenantID string
	if err := tx.QueryRow(ctx, `SELECT id FROM tenants WHERE slug = $1 AND deleted_at IS NULL`, d.slug).Scan(&tenantID); err != nil {
		if err := tx.QueryRow(ctx, `
			INSERT INTO tenants (name, slug, status, plan, modules, timezone, country_code, currency_code)
			VALUES ($1, $2, 'active', 'pro', $3, 'America/Mexico_City', 'MX', 'MXN')
			RETURNING id
		`, d.name, d.slug, d.modules).Scan(&tenantID); err != nil {
			return fmt.Errorf("negocio: %w", err)
		}
	}
	var ownerID string
	if err := tx.QueryRow(ctx, `SELECT id FROM users WHERE tenant_id = $1 AND email = $2 AND deleted_at IS NULL`, tenantID, d.email).Scan(&ownerID); err != nil {
		hash, _ := bcrypt.GenerateFromPassword([]byte(ownerPass), 12)
		if _, err := tx.Exec(ctx, `
			INSERT INTO users (tenant_id, email, password_hash, full_name, role, status)
			VALUES ($1, $2, $3, $4, 'owner', 'active')
		`, tenantID, d.email, string(hash), "Dueño de "+d.name); err != nil {
			return fmt.Errorf("dueño: %w", err)
		}
	}
	var catID string
	if err := tx.QueryRow(ctx, `SELECT id FROM categories WHERE tenant_id = $1 AND name = $2`, tenantID, d.category).Scan(&catID); err != nil {
		if err := tx.QueryRow(ctx, `
			INSERT INTO categories (tenant_id, name, description) VALUES ($1, $2, $3) RETURNING id
		`, tenantID, d.category, "Datos de prueba de "+d.name).Scan(&catID); err != nil {
			return fmt.Errorf("categoría: %w", err)
		}
	}
	for _, it := range d.items {
		track := it.kind == "product"
		if _, err := tx.Exec(ctx, `
			INSERT INTO items (tenant_id, category_id, sku, name, description, type, unit, base_price, tax_rate_pct, cost_price, track_inventory, is_active)
			VALUES ($1, $2, $3, $4, '', $5, $6, $7, 16.00, $8, $9, true)
			ON CONFLICT DO NOTHING
		`, tenantID, catID, it.sku, it.name, it.kind, it.unit, it.price, it.cost, track); err != nil {
			return fmt.Errorf("producto %s: %w", it.sku, err)
		}
		if track {
			if _, err := tx.Exec(ctx, `
				INSERT INTO inventory (tenant_id, item_id, quantity, min_stock)
				SELECT $1, id, $3, $4 FROM items WHERE tenant_id = $1 AND sku = $2
				ON CONFLICT (tenant_id, item_id) DO NOTHING
			`, tenantID, it.sku, it.stock, it.min); err != nil {
				return fmt.Errorf("existencias %s: %w", it.sku, err)
			}
		}
	}
	return seedAgenda(ctx, tx, tenantID, d)
}

// seedAgenda agrega empleados, clientes y citas de ejemplo. Es idempotente: no duplica
// empleados ni clientes, y solo llena los días que todavía no tienen citas.
func seedAgenda(ctx context.Context, tx pgx.Tx, tenantID string, d demoPlantilla) error {
	for i, name := range d.staff {
		email := fmt.Sprintf("empleado%d.%s@demo.com", i+1, d.app)
		var id string
		if err := tx.QueryRow(ctx, `SELECT id FROM users WHERE tenant_id = $1 AND email = $2`, tenantID, email).Scan(&id); err != nil {
			// Sin acceso: la contraseña es aleatoria y nadie la conoce.
			hash, _ := bcrypt.GenerateFromPassword([]byte(bootstrap.RandomPassword()), 12)
			if _, err := tx.Exec(ctx, `
				INSERT INTO users (tenant_id, email, password_hash, full_name, role, status)
				VALUES ($1, $2, $3, $4, 'tecnico', 'active')
			`, tenantID, email, string(hash), name); err != nil {
				return fmt.Errorf("empleado %s: %w", name, err)
			}
		}
	}
	for _, name := range d.customers {
		if _, err := tx.Exec(ctx, `
			INSERT INTO customers (tenant_id, full_name, notes)
			SELECT $1, $2, 'Cliente de ejemplo'
			WHERE NOT EXISTS (SELECT 1 FROM customers WHERE tenant_id = $1 AND full_name = $2 AND deleted_at IS NULL)
		`, tenantID, name); err != nil {
			return fmt.Errorf("cliente %s: %w", name, err)
		}
	}
	if !d.citas || len(d.staff) == 0 {
		return nil
	}
	horas := []string{"10:00", "11:30", "13:00", "16:00", "17:30"}
	for day := 0; day <= 30; day++ {
		var n int
		if err := tx.QueryRow(ctx, `
			SELECT count(*) FROM appointments
			WHERE tenant_id = $1 AND (scheduled_start AT TIME ZONE 'America/Mexico_City')::date
			      = (now() AT TIME ZONE 'America/Mexico_City')::date + $2::int
		`, tenantID, day).Scan(&n); err != nil {
			return fmt.Errorf("citas: %w", err)
		}
		if n > 0 {
			continue
		}
		// La nota es lo que la app muestra como título: "Servicio · Clienta".
		for i, h := range horas {
			status := "scheduled"
			if i%2 == 0 {
				status = "confirmed"
			}
			// Empleado, clienta y servicio rotan por día y por hora.
			if _, err := tx.Exec(ctx, `
				WITH st AS (SELECT id FROM users WHERE tenant_id = $1 AND role = 'tecnico' ORDER BY email OFFSET $4 LIMIT 1),
				     cu AS (SELECT id FROM customers WHERE tenant_id = $1 AND deleted_at IS NULL ORDER BY full_name OFFSET $5 LIMIT 1),
				     it AS (SELECT id, name, base_price FROM items WHERE tenant_id = $1 AND type = 'service' ORDER BY sku OFFSET $6 LIMIT 1),
				     ap AS (
				       INSERT INTO appointments (tenant_id, customer_id, staff_id, scheduled_start, scheduled_end, status, notes)
				       SELECT $1, (SELECT id FROM cu), (SELECT id FROM st),
				              (((now() AT TIME ZONE 'America/Mexico_City')::date + $2::int) + $3::time) AT TIME ZONE 'America/Mexico_City',
				              (((now() AT TIME ZONE 'America/Mexico_City')::date + $2::int) + $3::time + interval '1 hour') AT TIME ZONE 'America/Mexico_City',
				              $7, (SELECT name FROM it) || ' · ' || (SELECT full_name FROM customers WHERE id = (SELECT id FROM cu))
				       RETURNING id)
				INSERT INTO appointment_items (appointment_id, tenant_id, item_id, duration_minutes, price)
				SELECT (SELECT id FROM ap), $1, it.id, 60, it.base_price FROM it
			`, tenantID, day, h, i%len(d.staff), (day+i)%len(d.customers), (day+i)%5, status); err != nil {
				return fmt.Errorf("cita: %w", err)
			}
		}
	}
	return nil
}
