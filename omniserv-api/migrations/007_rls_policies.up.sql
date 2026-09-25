-- ============================================================
-- 007 — Row Level Security (RLS)
-- Aislamiento multitenant en todas las tablas de negocio.
-- El código de aplicación DEBE ejecutar:
--   SET LOCAL app.tenant_id = '<uuid>';
-- al inicio de cada transacción. La RLS es la red de seguridad.
-- ============================================================

-- ─── Rol de aplicación (sin superuser) ───────────────────────────────────────
-- Crear el rol si no existe (idempotente)
DO $$
BEGIN
    IF NOT EXISTS (SELECT FROM pg_roles WHERE rolname = 'omniserv_app') THEN
        -- Sin contraseña: se asigna con `go run ./cmd/provision` desde DB_APP_PASSWORD (F2.1).
        CREATE ROLE omniserv_app WITH LOGIN;
    END IF;
END;
$$;

GRANT CONNECT ON DATABASE omniserv TO omniserv_app;
GRANT USAGE ON SCHEMA public TO omniserv_app;

-- Permisos de tabla: SELECT/INSERT/UPDATE/DELETE pero NO TRUNCATE/DROP
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO omniserv_app;
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public TO omniserv_app;

-- Asegurar que futuras tablas también tengan los permisos
ALTER DEFAULT PRIVILEGES IN SCHEMA public
    GRANT SELECT, INSERT, UPDATE, DELETE ON TABLES TO omniserv_app;
ALTER DEFAULT PRIVILEGES IN SCHEMA public
    GRANT USAGE, SELECT ON SEQUENCES TO omniserv_app;

-- ─── Habilitar RLS ────────────────────────────────────────────────────────────

-- tenants (el superadmin ve todos; el rol de app solo su propio tenant)
ALTER TABLE tenants ENABLE ROW LEVEL SECURITY;
CREATE POLICY tenant_isolation ON tenants
    USING (id = current_tenant_id() OR current_tenant_id() IS NULL);

-- tenant_settings
ALTER TABLE tenant_settings ENABLE ROW LEVEL SECURITY;
CREATE POLICY tenant_isolation ON tenant_settings
    USING (tenant_id = current_tenant_id());

-- users
ALTER TABLE users ENABLE ROW LEVEL SECURITY;
CREATE POLICY tenant_isolation ON users
    USING (tenant_id = current_tenant_id());

-- refresh_token_families
ALTER TABLE refresh_token_families ENABLE ROW LEVEL SECURITY;
CREATE POLICY tenant_isolation ON refresh_token_families
    USING (tenant_id = current_tenant_id());

-- devices
ALTER TABLE devices ENABLE ROW LEVEL SECURITY;
CREATE POLICY tenant_isolation ON devices
    USING (tenant_id = current_tenant_id());

-- permissions_override
ALTER TABLE permissions_override ENABLE ROW LEVEL SECURITY;
CREATE POLICY tenant_isolation ON permissions_override
    USING (tenant_id = current_tenant_id());

-- categories
ALTER TABLE categories ENABLE ROW LEVEL SECURITY;
CREATE POLICY tenant_isolation ON categories
    USING (tenant_id = current_tenant_id());

-- items
ALTER TABLE items ENABLE ROW LEVEL SECURITY;
CREATE POLICY tenant_isolation ON items
    USING (tenant_id = current_tenant_id());

-- price_lists
ALTER TABLE price_lists ENABLE ROW LEVEL SECURITY;
CREATE POLICY tenant_isolation ON price_lists
    USING (tenant_id = current_tenant_id());

-- price_list_items (sin tenant_id directo; se accede vía join con price_lists)
-- No aplica RLS directo; la seguridad viene del JOIN controlado desde la app.

-- inventory
ALTER TABLE inventory ENABLE ROW LEVEL SECURITY;
CREATE POLICY tenant_isolation ON inventory
    USING (tenant_id = current_tenant_id());

-- inventory_movements
ALTER TABLE inventory_movements ENABLE ROW LEVEL SECURITY;
CREATE POLICY tenant_isolation ON inventory_movements
    USING (tenant_id = current_tenant_id());

-- customers
ALTER TABLE customers ENABLE ROW LEVEL SECURITY;
CREATE POLICY tenant_isolation ON customers
    USING (tenant_id = current_tenant_id());

-- cash_shifts
ALTER TABLE cash_shifts ENABLE ROW LEVEL SECURITY;
CREATE POLICY tenant_isolation ON cash_shifts
    USING (tenant_id = current_tenant_id());

-- sales
ALTER TABLE sales ENABLE ROW LEVEL SECURITY;
CREATE POLICY tenant_isolation ON sales
    USING (tenant_id = current_tenant_id());

-- sale_items
ALTER TABLE sale_items ENABLE ROW LEVEL SECURITY;
CREATE POLICY tenant_isolation ON sale_items
    USING (tenant_id = current_tenant_id());

-- sale_payments
ALTER TABLE sale_payments ENABLE ROW LEVEL SECURITY;
CREATE POLICY tenant_isolation ON sale_payments
    USING (tenant_id = current_tenant_id());

-- sale_voids
ALTER TABLE sale_voids ENABLE ROW LEVEL SECURITY;
CREATE POLICY tenant_isolation ON sale_voids
    USING (tenant_id = current_tenant_id());

-- sync_events
ALTER TABLE sync_events ENABLE ROW LEVEL SECURITY;
CREATE POLICY tenant_isolation ON sync_events
    USING (tenant_id = current_tenant_id());

-- sync_batches
ALTER TABLE sync_batches ENABLE ROW LEVEL SECURITY;
CREATE POLICY tenant_isolation ON sync_batches
    USING (tenant_id = current_tenant_id());

-- catalog_snapshots
ALTER TABLE catalog_snapshots ENABLE ROW LEVEL SECURITY;
CREATE POLICY tenant_isolation ON catalog_snapshots
    USING (tenant_id = current_tenant_id());

-- audit_logs
ALTER TABLE audit_logs ENABLE ROW LEVEL SECURITY;
CREATE POLICY tenant_isolation ON audit_logs
    USING (tenant_id = current_tenant_id() OR (tenant_id IS NULL AND current_tenant_id() IS NULL));

-- superadmins: sin RLS — solo son accesibles con conexión de superadmin
-- No exponer al rol omniserv_app

-- ─── Forzar RLS también para el propietario de la tabla ──────────────────────
-- (Por defecto el table owner bypassea RLS)
ALTER TABLE tenants FORCE ROW LEVEL SECURITY;
ALTER TABLE tenant_settings FORCE ROW LEVEL SECURITY;
ALTER TABLE users FORCE ROW LEVEL SECURITY;
ALTER TABLE refresh_token_families FORCE ROW LEVEL SECURITY;
ALTER TABLE devices FORCE ROW LEVEL SECURITY;
ALTER TABLE permissions_override FORCE ROW LEVEL SECURITY;
ALTER TABLE categories FORCE ROW LEVEL SECURITY;
ALTER TABLE items FORCE ROW LEVEL SECURITY;
ALTER TABLE price_lists FORCE ROW LEVEL SECURITY;
ALTER TABLE inventory FORCE ROW LEVEL SECURITY;
ALTER TABLE inventory_movements FORCE ROW LEVEL SECURITY;
ALTER TABLE customers FORCE ROW LEVEL SECURITY;
ALTER TABLE cash_shifts FORCE ROW LEVEL SECURITY;
ALTER TABLE sales FORCE ROW LEVEL SECURITY;
ALTER TABLE sale_items FORCE ROW LEVEL SECURITY;
ALTER TABLE sale_payments FORCE ROW LEVEL SECURITY;
ALTER TABLE sale_voids FORCE ROW LEVEL SECURITY;
ALTER TABLE sync_events FORCE ROW LEVEL SECURITY;
ALTER TABLE sync_batches FORCE ROW LEVEL SECURITY;
ALTER TABLE catalog_snapshots FORCE ROW LEVEL SECURITY;
ALTER TABLE audit_logs FORCE ROW LEVEL SECURITY;
