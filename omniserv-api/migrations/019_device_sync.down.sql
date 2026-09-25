DROP INDEX IF EXISTS idx_users_tenant_updated;
DROP INDEX IF EXISTS idx_inventory_tenant_updated;
DROP INDEX IF EXISTS idx_items_tenant_updated;
DROP TRIGGER IF EXISTS trg_inventory_updated_at ON inventory;
ALTER TABLE users DROP COLUMN IF EXISTS pin_set_at;
