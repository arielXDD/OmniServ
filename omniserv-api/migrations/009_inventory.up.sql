-- ============================================================
-- 009 — Suppliers and Purchase Orders
-- Proveedores y órdenes de compra
-- ============================================================

-- ─── Tabla: suppliers ─────────────────────────────────────────────────────────
CREATE TABLE suppliers (
    id          uuid        NOT NULL DEFAULT uuid_generate_v7() PRIMARY KEY,
    tenant_id   uuid        NOT NULL REFERENCES tenants(id) ON DELETE CASCADE,
    name        text        NOT NULL,
    contact_name text,
    email       text,
    phone       text,
    address     text,
    status      text        NOT NULL DEFAULT 'active' CHECK (status IN ('active', 'inactive')),
    created_at  timestamptz NOT NULL DEFAULT now(),
    updated_at  timestamptz NOT NULL DEFAULT now(),
    deleted_at  timestamptz
);

CREATE INDEX idx_suppliers_tenant ON suppliers (tenant_id) WHERE deleted_at IS NULL;

CREATE TRIGGER trg_suppliers_updated_at
    BEFORE UPDATE ON suppliers
    FOR EACH ROW EXECUTE FUNCTION set_updated_at();

-- ─── Tabla: purchase_orders ───────────────────────────────────────────────────
CREATE TABLE purchase_orders (
    id              uuid        NOT NULL DEFAULT uuid_generate_v7() PRIMARY KEY,
    tenant_id       uuid        NOT NULL REFERENCES tenants(id) ON DELETE CASCADE,
    supplier_id     uuid        NOT NULL REFERENCES suppliers(id),
    status          text        NOT NULL DEFAULT 'draft' CHECK (status IN ('draft', 'sent', 'received', 'cancelled')),
    total_amount    numeric(12,2) NOT NULL DEFAULT 0,
    created_at      timestamptz NOT NULL DEFAULT now(),
    updated_at      timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX idx_purchase_orders_tenant ON purchase_orders (tenant_id);

CREATE TRIGGER trg_purchase_orders_updated_at
    BEFORE UPDATE ON purchase_orders
    FOR EACH ROW EXECUTE FUNCTION set_updated_at();

-- ─── Tabla: purchase_order_items ──────────────────────────────────────────────
CREATE TABLE purchase_order_items (
    id              uuid        NOT NULL DEFAULT uuid_generate_v7() PRIMARY KEY,
    tenant_id       uuid        NOT NULL REFERENCES tenants(id) ON DELETE CASCADE,
    purchase_order_id uuid      NOT NULL REFERENCES purchase_orders(id) ON DELETE CASCADE,
    item_id         uuid        NOT NULL REFERENCES items(id),
    quantity        numeric(12,4) NOT NULL,
    unit_cost       numeric(12,2) NOT NULL,
    subtotal        numeric(12,2) NOT NULL,
    created_at      timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX idx_purchase_order_items_po ON purchase_order_items (purchase_order_id);

-- ─── RLS ──────────────────────────────────────────────────────────────────────
ALTER TABLE suppliers ENABLE ROW LEVEL SECURITY;
CREATE POLICY tenant_isolation ON suppliers USING (tenant_id = current_tenant_id());

ALTER TABLE purchase_orders ENABLE ROW LEVEL SECURITY;
CREATE POLICY tenant_isolation ON purchase_orders USING (tenant_id = current_tenant_id());

ALTER TABLE purchase_order_items ENABLE ROW LEVEL SECURITY;
CREATE POLICY tenant_isolation ON purchase_order_items USING (tenant_id = current_tenant_id());

GRANT SELECT, INSERT, UPDATE, DELETE ON suppliers, purchase_orders, purchase_order_items TO omniserv_app;
