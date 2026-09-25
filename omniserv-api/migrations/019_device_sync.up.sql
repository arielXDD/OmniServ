-- Migración 019: sincronización de la app móvil activada con código (M2.3, M2.4).
--
-- 1. PIN por empleado para usar un teléfono activado sin red (M2.4). El hash (bcrypt,
--    costo 10) se descarga a los teléfonos del negocio para verificarlo offline; la
--    base local del teléfono está cifrada con SQLCipher (M2.1).
-- 2. `updated_at` confiable en inventory para los deltas de GET /device/sync/pull (M2.3).

ALTER TABLE users ADD COLUMN IF NOT EXISTS pin_set_at timestamptz;
COMMENT ON COLUMN users.pin_hash IS
    'bcrypt (costo 10) del PIN del empleado para teléfonos activados (M2.4). Se descarga a los dispositivos activos del negocio. NULL = sin PIN.';

-- inventory no tenía trigger: varias rutas cambiaban quantity sin tocar updated_at.
DROP TRIGGER IF EXISTS trg_inventory_updated_at ON inventory;
CREATE TRIGGER trg_inventory_updated_at
    BEFORE UPDATE ON inventory
    FOR EACH ROW EXECUTE FUNCTION set_updated_at();

CREATE INDEX IF NOT EXISTS idx_items_tenant_updated ON items (tenant_id, updated_at);
CREATE INDEX IF NOT EXISTS idx_inventory_tenant_updated ON inventory (tenant_id, updated_at);
CREATE INDEX IF NOT EXISTS idx_users_tenant_updated ON users (tenant_id, updated_at);
