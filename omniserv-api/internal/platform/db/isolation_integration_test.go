package db_test

// Tests de integración de aislamiento entre negocios (tarea F1.4, hallazgo C1).
//
// Necesitan la base local con las migraciones aplicadas y DB_APP_USER configurado.
// Se ejecutan solo con OMNISERV_INTEGRATION=1:
//
//	OMNISERV_INTEGRATION=1 go test ./internal/platform/db/ -run Aislamiento -v
//
// Siembran dos negocios (A y B) con filas en TODAS las tablas con tenant_id usando el
// usuario de migraciones, y comprueban con el rol de la API que A no puede leer,
// modificar, borrar ni crear datos de B.

import (
	"context"
	"errors"
	"fmt"
	"os"
	"testing"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5"
	"github.com/joho/godotenv"
	"go.uber.org/zap"

	"github.com/ariel/omniserv-api/internal/platform/config"
	"github.com/ariel/omniserv-api/internal/platform/db"
)

type fixture struct {
	tenant, user, device, item, customer, sale, priceList, supplier, po, appt, activation, email string
}

var errRollback = errors.New("rollback de prueba")

func pools(t *testing.T) (app, admin *db.Pool) {
	t.Helper()
	if os.Getenv("OMNISERV_INTEGRATION") != "1" {
		t.Skip("tests de integración desactivados (OMNISERV_INTEGRATION=1 para activarlos)")
	}
	for _, f := range []string{".env", "../.env", "../../.env", "../../../.env", "../../../../.env"} {
		if godotenv.Load(f) == nil {
			break
		}
	}
	cfg, err := config.Load()
	if err != nil {
		t.Fatalf("config: %v", err)
	}
	if cfg.Database.AppUserFallback {
		t.Fatal("DB_APP_USER no está configurado: el test debe correr con el rol de la API")
	}
	ctx := context.Background()
	app, err = db.New(ctx, &cfg.Database, zap.NewNop())
	if err != nil {
		t.Fatalf("pool app: %v", err)
	}
	adminCfg := cfg.Database
	adminCfg.DSN = adminCfg.AdminDSN
	admin, err = db.New(ctx, &adminCfg, zap.NewNop())
	if err != nil {
		t.Fatalf("pool admin: %v", err)
	}
	role, err := app.CurrentRole(ctx)
	if err != nil || role.Superuser || role.BypassRLS {
		t.Fatalf("el rol de la API se salta la RLS: %+v %v", role, err)
	}
	return app, admin
}

// seed crea un negocio con al menos una fila en cada tabla con tenant_id.
func seed(t *testing.T, admin *db.Pool, label string) fixture {
	t.Helper()
	ctx := context.Background()
	f := fixture{
		tenant: uuid.NewString(), user: uuid.NewString(), device: uuid.NewString(),
		item: uuid.NewString(), customer: uuid.NewString(), sale: uuid.NewString(),
		priceList: uuid.NewString(), supplier: uuid.NewString(), po: uuid.NewString(),
		appt: uuid.NewString(), activation: uuid.NewString(),
		email: fmt.Sprintf("iso-%s-%s@test.local", label, uuid.NewString()[:8]),
	}
	shift, catID := uuid.NewString(), uuid.NewString()
	stmts := []struct {
		sql  string
		args []interface{}
	}{
		{`INSERT INTO tenants (id, name, slug, status, modules) VALUES ($1, $2, $3, 'active', '{pos,crm,inventory,agenda}')`,
			[]interface{}{f.tenant, "Aislamiento " + label, "iso-" + f.tenant}},
		{`INSERT INTO tenant_settings (tenant_id) VALUES ($1)`, []interface{}{f.tenant}},
		{`INSERT INTO users (id, tenant_id, email, password_hash, full_name, role) VALUES ($1, $2, $3, 'x', 'Usuario', 'owner')`,
			[]interface{}{f.user, f.tenant, f.email}},
		{`INSERT INTO devices (id, tenant_id, name, type, status) VALUES ($1, $2, 'Terminal', 'pos', 'active')`, []interface{}{f.device, f.tenant}},
		{`INSERT INTO permissions_override (tenant_id, user_id, permission, granted) VALUES ($1, $2, 'x', true)`, []interface{}{f.tenant, f.user}},
		{`INSERT INTO refresh_token_families (user_id, tenant_id, token_hash, audience, expires_at) VALUES ($1, $2, $3, 'web', now() + interval '1 day')`,
			[]interface{}{f.user, f.tenant, uuid.NewString()}},
		{`INSERT INTO categories (id, tenant_id, name) VALUES ($1, $2, 'Cat')`, []interface{}{catID, f.tenant}},
		{`INSERT INTO items (id, tenant_id, name, base_price, tax_rate_pct) VALUES ($1, $2, 'Item', 10, 0)`, []interface{}{f.item, f.tenant}},
		{`INSERT INTO price_lists (id, tenant_id, name) VALUES ($1, $2, 'Lista')`, []interface{}{f.priceList, f.tenant}},
		{`INSERT INTO price_list_items (price_list_id, item_id, price) VALUES ($1, $2, 9)`, []interface{}{f.priceList, f.item}},
		{`INSERT INTO inventory (tenant_id, item_id, quantity) VALUES ($1, $2, 5)`, []interface{}{f.tenant, f.item}},
		{`INSERT INTO inventory_movements (tenant_id, item_id, type, delta, qty_after) VALUES ($1, $2, 'adjustment', 5, 5)`, []interface{}{f.tenant, f.item}},
		{`INSERT INTO customers (id, tenant_id, full_name) VALUES ($1, $2, 'Cliente')`, []interface{}{f.customer, f.tenant}},
		{`INSERT INTO sensitive_data (tenant_id, entity_type, entity_id, key, value_enc) VALUES ($1, 'customer', $2, 'phone', '\x00'::bytea)`, []interface{}{f.tenant, f.customer}},
		{`INSERT INTO cash_shifts (id, tenant_id, cashier_id) VALUES ($1, $2, $3)`, []interface{}{shift, f.tenant, f.user}},
		{`INSERT INTO sales (id, tenant_id, shift_id, cashier_id, subtotal, total, event_id) VALUES ($1, $2, $3, $4, 10, 10, $5)`,
			[]interface{}{f.sale, f.tenant, shift, f.user, uuid.NewString()}},
		{`INSERT INTO sale_items (sale_id, tenant_id, item_id, item_name, unit_price, quantity, tax_rate_pct, line_total) VALUES ($1, $2, $3, 'Item', 10, 1, 0, 10)`,
			[]interface{}{f.sale, f.tenant, f.item}},
		{`INSERT INTO sale_payments (sale_id, tenant_id, method, amount) VALUES ($1, $2, 'cash', 10)`, []interface{}{f.sale, f.tenant}},
		{`INSERT INTO sale_voids (sale_id, tenant_id, actor_id, reason) VALUES ($1, $2, $3, 'prueba de aislamiento')`, []interface{}{f.sale, f.tenant, f.user}},
		{`INSERT INTO sync_batches (tenant_id, device_id, event_count) VALUES ($1, $2, 1)`, []interface{}{f.tenant, f.device}},
		{`INSERT INTO sync_events (tenant_id, device_id, actor_id, event_id, event_type, payload, payload_hash, client_time) VALUES ($1, $2, $3, $4, 'sale.create', '{}', 'x', now())`,
			[]interface{}{f.tenant, f.device, f.user, uuid.NewString()}},
		{`INSERT INTO catalog_snapshots (tenant_id, max_item_version, payload_hash, payload) VALUES ($1, 1, 'x', '{}')`, []interface{}{f.tenant}},
		{`INSERT INTO audit_logs (tenant_id, action, severity) VALUES ($1, 'test.isolation', 'warning')`, []interface{}{f.tenant}},
		{`INSERT INTO suppliers (id, tenant_id, name) VALUES ($1, $2, 'Proveedor')`, []interface{}{f.supplier, f.tenant}},
		{`INSERT INTO purchase_orders (id, tenant_id, supplier_id) VALUES ($1, $2, $3)`, []interface{}{f.po, f.tenant, f.supplier}},
		{`INSERT INTO purchase_order_items (tenant_id, purchase_order_id, item_id, quantity, unit_cost, subtotal) VALUES ($1, $2, $3, 1, 1, 1)`,
			[]interface{}{f.tenant, f.po, f.item}},
		{`INSERT INTO staff_schedules (tenant_id, user_id, day_of_week, start_time, end_time) VALUES ($1, $2, 1, '09:00', '18:00')`, []interface{}{f.tenant, f.user}},
		{`INSERT INTO appointments (id, tenant_id, staff_id, scheduled_start, scheduled_end) VALUES ($1, $2, $3, now() + interval '1 day', now() + interval '1 day 1 hour')`,
			[]interface{}{f.appt, f.tenant, f.user}},
		{`INSERT INTO appointment_items (appointment_id, tenant_id, item_id) VALUES ($1, $2, $3)`, []interface{}{f.appt, f.tenant, f.item}},
		{`INSERT INTO activation_codes (id, tenant_id, code_hash, code_hint, template, modules, max_devices, expires_at) VALUES ($1, $2, $3, 'ABCD', 'pos', '{pos}', 2, now() + interval '7 days')`,
			[]interface{}{f.activation, f.tenant, "hash-" + f.activation}},
		{`INSERT INTO activation_redemptions (tenant_id, activation_code_id, device_id) VALUES ($1, $2, $3)`, []interface{}{f.tenant, f.activation, f.device}},
		{`INSERT INTO device_sessions (device_id, tenant_id, activation_code_id, modules, refresh_hash, expires_at) VALUES ($1, $2, $3, '{pos}', $4, now() + interval '1 day')`,
			[]interface{}{f.device, f.tenant, f.activation, "rh-" + f.device}},
	}
	err := admin.WithNoTenant(ctx, func(tx pgx.Tx) error {
		for _, st := range stmts {
			if _, err := tx.Exec(ctx, st.sql, st.args...); err != nil {
				return fmt.Errorf("%s: %w", st.sql[:40], err)
			}
		}
		return nil
	})
	if err != nil {
		t.Fatalf("sembrar negocio %s: %v", label, err)
	}
	t.Cleanup(func() { cleanup(admin, f.tenant) })
	return f
}

// Orden de borrado respetando llaves foráneas.
var cleanupOrder = []string{
	"device_sessions", "activation_redemptions", "activation_codes", "appointment_items", "appointments", "staff_schedules", "purchase_order_items", "purchase_orders",
	"suppliers", "sale_voids", "sale_payments", "sale_items", "sales", "sync_events", "sync_batches",
	"cash_shifts", "inventory_movements", "inventory", "catalog_snapshots", "sensitive_data",
	"customers", "permissions_override", "refresh_token_families", "audit_logs", "devices",
	"items", "categories", "users", "tenant_settings",
}

func cleanup(admin *db.Pool, tenantID string) {
	ctx := context.Background()
	_ = admin.WithNoTenant(ctx, func(tx pgx.Tx) error {
		_, _ = tx.Exec(ctx, `DELETE FROM price_list_items WHERE price_list_id IN (SELECT id FROM price_lists WHERE tenant_id = $1)`, tenantID)
		_, _ = tx.Exec(ctx, `DELETE FROM price_lists WHERE tenant_id = $1`, tenantID)
		for _, tbl := range cleanupOrder {
			if _, err := tx.Exec(ctx, fmt.Sprintf(`DELETE FROM %s WHERE tenant_id = $1`, pgx.Identifier{tbl}.Sanitize()), tenantID); err != nil {
				return err
			}
		}
		_, err := tx.Exec(ctx, `DELETE FROM tenants WHERE id = $1`, tenantID)
		return err
	})
}

type relation struct {
	name   string
	isView bool
}

// tenantTables lista tablas y vistas con columna tenant_id (se consulta como admin).
func tenantTables(t *testing.T, admin *db.Pool) []relation {
	t.Helper()
	ctx := context.Background()
	var out []relation
	err := admin.WithNoTenant(ctx, func(tx pgx.Tx) error {
		rows, err := tx.Query(ctx, `
			SELECT c.table_name, t.table_type = 'VIEW'
			FROM information_schema.columns c
			JOIN information_schema.tables t ON t.table_schema = c.table_schema AND t.table_name = c.table_name
			WHERE c.table_schema = 'public' AND c.column_name = 'tenant_id'
			ORDER BY c.table_name`)
		if err != nil {
			return err
		}
		defer rows.Close()
		for rows.Next() {
			var r relation
			if err := rows.Scan(&r.name, &r.isView); err != nil {
				return err
			}
			out = append(out, r)
		}
		return rows.Err()
	})
	if err != nil || len(out) < 20 {
		t.Fatalf("listar tablas con tenant_id: %v (%d)", err, len(out))
	}
	return out
}

func TestAislamiento_TodasLasTablas(t *testing.T) {
	app, admin := pools(t)
	defer app.Close()
	defer admin.Close()
	a := seed(t, admin, "a")
	b := seed(t, admin, "b")
	ctx := context.Background()

	for _, rel := range tenantTables(t, admin) {
		tbl := rel.name
		isView := rel.isView
		q := pgx.Identifier{tbl}.Sanitize()
		t.Run(tbl, func(t *testing.T) {
			// El admin ve las filas de B: el test no es trivial.
			var seededB int
			_ = admin.WithNoTenant(ctx, func(tx pgx.Tx) error {
				return tx.QueryRow(ctx, fmt.Sprintf(`SELECT count(*) FROM %s WHERE tenant_id = $1`, q), b.tenant).Scan(&seededB)
			})
			if seededB == 0 {
				t.Fatalf("no se sembraron filas de B en %s", tbl)
			}

			err := app.WithTenant(ctx, a.tenant, func(tx pgx.Tx) error {
				var ownA, visibleB int
				if err := tx.QueryRow(ctx, fmt.Sprintf(`SELECT count(*) FROM %s WHERE tenant_id = $1`, q), a.tenant).Scan(&ownA); err != nil {
					return err
				}
				if err := tx.QueryRow(ctx, fmt.Sprintf(`SELECT count(*) FROM %s WHERE tenant_id = $1`, q), b.tenant).Scan(&visibleB); err != nil {
					return err
				}
				if ownA == 0 {
					t.Errorf("A no ve sus propias filas en %s", tbl)
				}
				if visibleB != 0 {
					t.Errorf("A ve %d filas de B en %s", visibleB, tbl)
				}
				if isView {
					return errRollback // las vistas solo se leen
				}
				upd, err := tx.Exec(ctx, fmt.Sprintf(`UPDATE %s SET tenant_id = tenant_id WHERE tenant_id = $1`, q), b.tenant)
				if err != nil {
					return err
				}
				if upd.RowsAffected() != 0 {
					t.Errorf("A modificó %d filas de B en %s", upd.RowsAffected(), tbl)
				}
				del, err := tx.Exec(ctx, fmt.Sprintf(`DELETE FROM %s WHERE tenant_id = $1`, q), b.tenant)
				if err != nil {
					// Una FK que impide borrar también cuenta como "no borró"; nada que revisar.
					return errRollback
				}
				if del.RowsAffected() != 0 {
					t.Errorf("A borró %d filas de B en %s", del.RowsAffected(), tbl)
				}
				return errRollback // no confirmar nada
			})
			if err != nil && !errors.Is(err, errRollback) {
				t.Fatalf("consulta como A en %s: %v", tbl, err)
			}
		})
	}
}

func TestAislamiento_EscriturasCruzadas(t *testing.T) {
	app, admin := pools(t)
	defer app.Close()
	defer admin.Close()
	a := seed(t, admin, "a")
	b := seed(t, admin, "b")
	ctx := context.Background()

	expectErr := func(name string, fn func(tx pgx.Tx) error) {
		t.Helper()
		err := app.WithTenant(ctx, a.tenant, func(tx pgx.Tx) error {
			if err := fn(tx); err != nil {
				return err
			}
			return errRollback
		})
		if err == nil || errors.Is(err, errRollback) {
			t.Errorf("%s: se esperaba un error de RLS", name)
		}
	}

	expectErr("insertar cliente con tenant_id de B", func(tx pgx.Tx) error {
		_, err := tx.Exec(ctx, `INSERT INTO customers (tenant_id, full_name) VALUES ($1, 'intruso')`, b.tenant)
		return err
	})
	expectErr("mover un cliente propio al tenant B", func(tx pgx.Tx) error {
		_, err := tx.Exec(ctx, `UPDATE customers SET tenant_id = $1 WHERE id = $2`, b.tenant, a.customer)
		return err
	})
	expectErr("venta de A con ítem de B", func(tx pgx.Tx) error {
		_, err := tx.Exec(ctx, `INSERT INTO sale_items (sale_id, tenant_id, item_id, item_name, unit_price, quantity, tax_rate_pct, line_total)
			VALUES ($1, $2, $3, 'x', 1, 1, 0, 1)`, b.sale, b.tenant, b.item)
		return err
	})

	// customer.upsert de sync (F1.3): un id de cliente de B no se sobrescribe.
	var affected int64 = -1
	err := app.WithTenant(ctx, a.tenant, func(tx pgx.Tx) error {
		tag, err := tx.Exec(ctx, `
			INSERT INTO customers (id, tenant_id, full_name) VALUES ($1, $2, 'Sobrescrito por A')
			ON CONFLICT (id) DO UPDATE SET full_name = EXCLUDED.full_name, updated_at = now()
			WHERE customers.tenant_id = EXCLUDED.tenant_id`, b.customer, a.tenant)
		if err == nil {
			affected = tag.RowsAffected()
		}
		return err
	})
	if err == nil && affected != 0 {
		t.Errorf("customer.upsert con id de B afectó %d filas", affected)
	}
	var nameB string
	_ = admin.WithNoTenant(ctx, func(tx pgx.Tx) error {
		return tx.QueryRow(ctx, `SELECT full_name FROM customers WHERE id = $1`, b.customer).Scan(&nameB)
	})
	if nameB != "Cliente" {
		t.Errorf("el cliente de B fue modificado: %q", nameB)
	}

	// price_list_items no tiene tenant_id: su política va por la lista de precios.
	var visible int
	_ = app.WithTenant(ctx, a.tenant, func(tx pgx.Tx) error {
		return tx.QueryRow(ctx, `SELECT count(*) FROM price_list_items WHERE price_list_id = $1`, b.priceList).Scan(&visible)
	})
	if visible != 0 {
		t.Errorf("A ve %d precios de la lista de B", visible)
	}
}

func TestAislamiento_SinTenantYFunciones(t *testing.T) {
	app, admin := pools(t)
	defer app.Close()
	defer admin.Close()
	b := seed(t, admin, "b")
	ctx := context.Background()

	if err := app.WithTenant(ctx, "", func(tx pgx.Tx) error { return nil }); !errors.Is(err, db.ErrNoTenant) {
		t.Errorf("WithTenant sin tenant debe fallar, obtuvo %v", err)
	}

	// Sin tenant en la sesión no se ve ningún negocio (antes tenants lo permitía).
	for _, tbl := range []string{"tenants", "users", "customers", "sales", "refresh_token_families", "devices"} {
		var n int
		err := app.WithNoTenant(ctx, func(tx pgx.Tx) error {
			return tx.QueryRow(ctx, fmt.Sprintf(`SELECT count(*) FROM %s`, pgx.Identifier{tbl}.Sanitize())).Scan(&n)
		})
		if err != nil || n != 0 {
			t.Errorf("sin tenant se ven %d filas de %s (err=%v)", n, tbl, err)
		}
	}

	// superadmins y schema_migrations no son accesibles para la API.
	for _, tbl := range []string{"superadmins", "schema_migrations"} {
		err := app.WithNoTenant(ctx, func(tx pgx.Tx) error {
			var n int
			return tx.QueryRow(ctx, fmt.Sprintf(`SELECT count(*) FROM %s`, tbl)).Scan(&n)
		})
		if err == nil {
			t.Errorf("la API puede leer %s", tbl)
		}
	}

	// Las funciones SECURITY DEFINER sí funcionan con el rol de la API.
	var tid string
	err := app.WithNoTenant(ctx, func(tx pgx.Tx) error {
		return tx.QueryRow(ctx, `SELECT tenant_id::text FROM auth_lookup_user($1)`, b.email).Scan(&tid)
	})
	if err != nil || tid != b.tenant {
		t.Errorf("auth_lookup_user: tenant=%q err=%v", tid, err)
	}
	var n int
	err = app.WithNoTenant(ctx, func(tx pgx.Tx) error {
		return tx.QueryRow(ctx, `SELECT count(*) FROM platform_list_tenants() WHERE id = $1`, b.tenant).Scan(&n)
	})
	if err != nil || n != 1 {
		t.Errorf("platform_list_tenants: n=%d err=%v", n, err)
	}
}

// activation_claim (M1.1): canje atómico sin tenant, con cupo, vencimiento y revocación.
func TestActivationClaim(t *testing.T) {
	app, admin := pools(t)
	defer app.Close()
	defer admin.Close()
	a := seed(t, admin, "a")
	ctx := context.Background()

	mk := func(max int, expires string, revoked bool) string {
		h := "hash-" + uuid.NewString()
		q := `INSERT INTO activation_codes (tenant_id, code_hash, code_hint, template, modules, max_devices, expires_at, revoked_at)
		      VALUES ($1, $2, 'WXYZ', 'inventario', '{inventory,pos}', $3, now() + $4::interval, CASE WHEN $5 THEN now() END)`
		if err := admin.WithNoTenant(ctx, func(tx pgx.Tx) error {
			_, err := tx.Exec(ctx, q, a.tenant, h, max, expires, revoked)
			return err
		}); err != nil {
			t.Fatalf("crear código: %v", err)
		}
		return h
	}
	claim := func(h string) (tenant string, ok bool) {
		err := app.WithNoTenant(ctx, func(tx pgx.Tx) error {
			return tx.QueryRow(ctx, `SELECT tenant_id::text FROM activation_claim($1)`, h).Scan(&tenant)
		})
		return tenant, err == nil
	}

	h := mk(2, "7 days", false)
	if tid, ok := claim(h); !ok || tid != a.tenant {
		t.Fatalf("1.er canje: ok=%v tenant=%s", ok, tid)
	}
	if _, ok := claim(h); !ok {
		t.Fatal("2.º canje (cupo 2) rechazado")
	}
	if _, ok := claim(h); ok {
		t.Fatal("3.er canje aceptado con cupo 2")
	}
	if _, ok := claim("hash-que-no-existe"); ok {
		t.Fatal("código inexistente aceptado")
	}
	if _, ok := claim(mk(1, "7 days", true)); ok {
		t.Fatal("código revocado aceptado")
	}
	// Vencido: se crea válido y se envejece como admin (el CHECK exige expires_at > created_at).
	vencido := mk(1, "1 day", false)
	_ = admin.WithNoTenant(ctx, func(tx pgx.Tx) error {
		_, err := tx.Exec(ctx, `UPDATE activation_codes SET created_at = now() - interval '10 days', expires_at = now() - interval '1 day' WHERE code_hash = $1`, vencido)
		return err
	})
	if _, ok := claim(vencido); ok {
		t.Fatal("código vencido aceptado")
	}
	// Negocio suspendido: sus códigos no sirven.
	susp := mk(1, "7 days", false)
	_ = admin.WithNoTenant(ctx, func(tx pgx.Tx) error {
		_, err := tx.Exec(ctx, `UPDATE tenants SET status = 'suspended' WHERE id = $1`, a.tenant)
		return err
	})
	if _, ok := claim(susp); ok {
		t.Fatal("código de un negocio suspendido aceptado")
	}
	_ = admin.WithNoTenant(ctx, func(tx pgx.Tx) error {
		_, err := tx.Exec(ctx, `UPDATE tenants SET status = 'active' WHERE id = $1`, a.tenant)
		return err
	})

	// Concurrencia: 10 canjes simultáneos sobre un código de 3 lugares → exactamente 3.
	conc := mk(3, "7 days", false)
	results := make(chan bool, 10)
	for i := 0; i < 10; i++ {
		go func() { _, ok := claim(conc); results <- ok }()
	}
	won := 0
	for i := 0; i < 10; i++ {
		if <-results {
			won++
		}
	}
	if won != 3 {
		t.Fatalf("canjes concurrentes exitosos = %d, se esperaban 3", won)
	}

	// Módulos fuera de la lista permitida: el CHECK los rechaza.
	err := admin.WithNoTenant(ctx, func(tx pgx.Tx) error {
		_, err := tx.Exec(ctx, `INSERT INTO activation_codes (tenant_id, code_hash, code_hint, template, modules, expires_at)
			VALUES ($1, $2, 'AAAA', 'full', '{pos,superpoderes}', now() + interval '1 day')`, a.tenant, "hash-"+uuid.NewString())
		return err
	})
	if err == nil {
		t.Fatal("se aceptó un módulo inexistente")
	}
}
