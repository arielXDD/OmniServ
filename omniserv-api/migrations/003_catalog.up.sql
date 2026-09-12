-- ============================================================
-- 003 — Catalog
-- Categorías, productos/servicios, precios y stock
-- ============================================================

-- ─── Tabla: categories ───────────────────────────────────────────────────────
CREATE TABLE categories (
    id          uuid    NOT NULL DEFAULT uuid_generate_v7() PRIMARY KEY,
    tenant_id   uuid    NOT NULL REFERENCES tenants(id),
    name        text    NOT NULL,
    description text,
    parent_id   uuid    REFERENCES categories(id),  -- jerarquía opcional
    sort_order  int     NOT NULL DEFAULT 0,
    created_at  timestamptz NOT NULL DEFAULT now(),
    updated_at  timestamptz NOT NULL DEFAULT now(),
    deleted_at  timestamptz
);

CREATE INDEX idx_categories_tenant ON categories (tenant_id) WHERE deleted_at IS NULL;

CREATE TRIGGER trg_categories_updated_at
    BEFORE UPDATE ON categories
    FOR EACH ROW EXECUTE FUNCTION set_updated_at();

-- ─── Tabla: items ─────────────────────────────────────────────────────────────
-- Unificada: puede ser producto (bien) o servicio (mano de obra).
CREATE TABLE items (
    id              uuid        NOT NULL DEFAULT uuid_generate_v7() PRIMARY KEY,
    tenant_id       uuid        NOT NULL REFERENCES tenants(id),
    category_id     uuid        REFERENCES categories(id),
    sku             text,                        -- código propio del negocio
    barcode         text,                        -- EAN-13 / QR / etc.
    name            text        NOT NULL,
    description     text,
    type            text        NOT NULL DEFAULT 'product'
                    CHECK (type IN ('product', 'service', 'combo')),
    unit            text        NOT NULL DEFAULT 'pza'
                    CHECK (unit IN ('pza', 'kg', 'lt', 'mts', 'hr', 'srv')),
    -- Precio base (vigente por defecto; precio_list puede sobreescribir por tier)
    base_price      numeric(12,4) NOT NULL DEFAULT 0,
    tax_rate_pct    numeric(5,2)  NOT NULL DEFAULT 16.00, -- IVA en %
    cost_price      numeric(12,4),               -- costo de adquisición (confidencial)
    -- Inventario (solo aplica a products)
    track_inventory boolean      NOT NULL DEFAULT FALSE,
    -- Catálogo versión: se incrementa al editar precio/nombre
    -- Los dispositivos bajan un snapshot por versión
    catalog_version bigint       NOT NULL DEFAULT 1,
    -- Estado
    is_active       boolean      NOT NULL DEFAULT TRUE,
    created_at      timestamptz  NOT NULL DEFAULT now(),
    updated_at      timestamptz  NOT NULL DEFAULT now(),
    deleted_at      timestamptz
);

CREATE UNIQUE INDEX idx_items_sku_tenant ON items (tenant_id, sku) WHERE sku IS NOT NULL AND deleted_at IS NULL;
CREATE UNIQUE INDEX idx_items_barcode_tenant ON items (tenant_id, barcode) WHERE barcode IS NOT NULL AND deleted_at IS NULL;
CREATE INDEX idx_items_tenant ON items (tenant_id) WHERE deleted_at IS NULL;
CREATE INDEX idx_items_catalog_version ON items (tenant_id, catalog_version);
-- Búsqueda de texto por nombre
CREATE INDEX idx_items_name_trgm ON items USING gin (name gin_trgm_ops);

CREATE TRIGGER trg_items_updated_at
    BEFORE UPDATE ON items
    FOR EACH ROW EXECUTE FUNCTION set_updated_at();

-- Incrementar catalog_version en cada update de precio/nombre
CREATE OR REPLACE FUNCTION bump_catalog_version()
RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
    IF (OLD.base_price <> NEW.base_price OR OLD.name <> NEW.name OR OLD.is_active <> NEW.is_active) THEN
        NEW.catalog_version = OLD.catalog_version + 1;
    END IF;
    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_items_catalog_version
    BEFORE UPDATE ON items
    FOR EACH ROW EXECUTE FUNCTION bump_catalog_version();

-- ─── Tabla: price_lists ───────────────────────────────────────────────────────
-- Precios alternativos por tier (mayoreo, empleados, VIP, etc.)
CREATE TABLE price_lists (
    id          uuid    NOT NULL DEFAULT uuid_generate_v7() PRIMARY KEY,
    tenant_id   uuid    NOT NULL REFERENCES tenants(id),
    name        text    NOT NULL,
    is_default  boolean NOT NULL DEFAULT FALSE,
    created_at  timestamptz NOT NULL DEFAULT now(),
    updated_at  timestamptz NOT NULL DEFAULT now(),
    deleted_at  timestamptz
);

CREATE INDEX idx_price_lists_tenant ON price_lists (tenant_id) WHERE deleted_at IS NULL;

-- ─── Tabla: price_list_items ──────────────────────────────────────────────────
CREATE TABLE price_list_items (
    price_list_id   uuid        NOT NULL REFERENCES price_lists(id) ON DELETE CASCADE,
    item_id         uuid        NOT NULL REFERENCES items(id) ON DELETE CASCADE,
    price           numeric(12,4) NOT NULL,
    PRIMARY KEY (price_list_id, item_id)
);

-- ─── Tabla: inventory ────────────────────────────────────────────────────────
-- Stock actual por tenant (solo items con track_inventory=true)
CREATE TABLE inventory (
    id              uuid        NOT NULL DEFAULT uuid_generate_v7() PRIMARY KEY,
    tenant_id       uuid        NOT NULL REFERENCES tenants(id),
    item_id         uuid        NOT NULL REFERENCES items(id),
    quantity        numeric(12,4) NOT NULL DEFAULT 0,
    reserved        numeric(12,4) NOT NULL DEFAULT 0,  -- reservado en pedidos abiertos
    min_stock       numeric(12,4) NOT NULL DEFAULT 0,
    updated_at      timestamptz NOT NULL DEFAULT now()
);

CREATE UNIQUE INDEX idx_inventory_tenant_item ON inventory (tenant_id, item_id);

-- ─── Tabla: inventory_movements ───────────────────────────────────────────────
-- Historial append-only de movimientos de stock
CREATE TABLE inventory_movements (
    id          uuid    NOT NULL DEFAULT uuid_generate_v7() PRIMARY KEY,
    tenant_id   uuid    NOT NULL REFERENCES tenants(id),
    item_id     uuid    NOT NULL REFERENCES items(id),
    type        text    NOT NULL CHECK (type IN ('sale', 'return', 'adjustment', 'purchase', 'waste')),
    delta       numeric(12,4) NOT NULL,          -- positivo = entrada, negativo = salida
    qty_after   numeric(12,4) NOT NULL,
    reference_id uuid,                           -- sale_id, purchase_id, etc.
    note        text,
    actor_id    uuid    REFERENCES users(id),
    occurred_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX idx_inv_movements_tenant_item ON inventory_movements (tenant_id, item_id, occurred_at DESC);
