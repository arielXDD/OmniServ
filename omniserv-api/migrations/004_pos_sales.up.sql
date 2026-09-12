-- ============================================================
-- 004 — POS / Ventas
-- Turnos de caja, ventas inmutables, pagos y anulaciones
-- ============================================================

-- ─── Tabla: customers ────────────────────────────────────────────────────────
-- CRM básico — historial de cliente
CREATE TABLE customers (
    id              uuid    NOT NULL DEFAULT uuid_generate_v7() PRIMARY KEY,
    tenant_id       uuid    NOT NULL REFERENCES tenants(id),
    full_name       text    NOT NULL,
    phone           text,
    email           text,
    -- Campos sensibles (PII): en producción considerar cifrado a nivel columna
    id_number       text,                        -- DNI/RFC/RUT según país
    notes           text,
    tags            text[]  NOT NULL DEFAULT '{}',
    -- Para clínicas: bandera de acceso médico
    has_medical_data boolean NOT NULL DEFAULT FALSE,
    created_at      timestamptz NOT NULL DEFAULT now(),
    updated_at      timestamptz NOT NULL DEFAULT now(),
    deleted_at      timestamptz
);

CREATE INDEX idx_customers_tenant ON customers (tenant_id) WHERE deleted_at IS NULL;
CREATE INDEX idx_customers_phone ON customers (tenant_id, phone) WHERE phone IS NOT NULL AND deleted_at IS NULL;

CREATE TRIGGER trg_customers_updated_at
    BEFORE UPDATE ON customers
    FOR EACH ROW EXECUTE FUNCTION set_updated_at();

-- ─── Tabla: cash_shifts ───────────────────────────────────────────────────────
-- Turno de caja: desde apertura hasta cierre
CREATE TABLE cash_shifts (
    id              uuid        NOT NULL DEFAULT uuid_generate_v7() PRIMARY KEY,
    tenant_id       uuid        NOT NULL REFERENCES tenants(id),
    device_id       uuid        REFERENCES devices(id),
    cashier_id      uuid        NOT NULL REFERENCES users(id),
    -- Efectivo
    opening_amount  numeric(12,2) NOT NULL DEFAULT 0,   -- fondo inicial
    closing_amount  numeric(12,2),                       -- NULL si aún abierto
    expected_amount numeric(12,2),                       -- calculado al cierre
    difference      numeric(12,2),                       -- closing - expected
    -- Horario
    opened_at       timestamptz NOT NULL DEFAULT now(),
    closed_at       timestamptz,
    status          text NOT NULL DEFAULT 'open' CHECK (status IN ('open', 'closed', 'reconciled')),
    notes           text
);

CREATE INDEX idx_cash_shifts_tenant ON cash_shifts (tenant_id, status);
CREATE INDEX idx_cash_shifts_cashier ON cash_shifts (cashier_id, opened_at DESC);
-- Solo un turno abierto por cajero/dispositivo a la vez
CREATE UNIQUE INDEX idx_cash_shifts_one_open
    ON cash_shifts (tenant_id, cashier_id)
    WHERE status = 'open';

-- ─── Tabla: sales ─────────────────────────────────────────────────────────────
-- INMUTABLES: nunca se hace UPDATE de una venta registrada.
-- Una anulación es un evento separado (sale_voids).
CREATE TABLE sales (
    id              uuid        NOT NULL DEFAULT uuid_generate_v7() PRIMARY KEY,
    tenant_id       uuid        NOT NULL REFERENCES tenants(id),
    shift_id        uuid        REFERENCES cash_shifts(id),
    device_id       uuid        REFERENCES devices(id),
    cashier_id      uuid        NOT NULL REFERENCES users(id),
    customer_id     uuid        REFERENCES customers(id),
    -- Ticket número (legible para el cliente, generado en el servidor)
    ticket_number   bigint,                       -- secuencia por tenant, asignada al confirmar
    -- Totales (calculados y revalidados en el servidor — nunca del cliente)
    subtotal        numeric(12,2) NOT NULL,
    discount_amt    numeric(12,2) NOT NULL DEFAULT 0,
    tax_amt         numeric(12,2) NOT NULL DEFAULT 0,
    total           numeric(12,2) NOT NULL,
    -- Estado
    status          text NOT NULL DEFAULT 'confirmed'
                    CHECK (status IN ('confirmed', 'voided', 'quarantine')),
    -- Sync offline
    -- La venta puede originarse en el POS (offline) y llegar luego al servidor
    origin          text NOT NULL DEFAULT 'online' CHECK (origin IN ('online', 'offline')),
    client_time     timestamptz,                  -- Hora del POS al moment de cobrar
    server_time     timestamptz NOT NULL DEFAULT now(),
    -- event_id único del POS (UUIDv7 generado offline) para idempotencia
    event_id        uuid        NOT NULL,
    notes           text,
    created_at      timestamptz NOT NULL DEFAULT now()
    -- Sin updated_at: las ventas son inmutables
);

-- event_id único globalmente: reintento del POS no duplica ventas
CREATE UNIQUE INDEX idx_sales_event_id ON sales (tenant_id, event_id);
CREATE INDEX idx_sales_tenant_date ON sales (tenant_id, server_time DESC);
CREATE INDEX idx_sales_shift ON sales (shift_id);
CREATE INDEX idx_sales_cashier ON sales (cashier_id, server_time DESC);

-- Secuencia de número de ticket por tenant
-- Se llama desde el trigger al insertar
CREATE SEQUENCE IF NOT EXISTS ticket_number_seq START 1;

-- ─── Tabla: sale_items ────────────────────────────────────────────────────────
CREATE TABLE sale_items (
    id          uuid    NOT NULL DEFAULT uuid_generate_v7() PRIMARY KEY,
    sale_id     uuid    NOT NULL REFERENCES sales(id) ON DELETE CASCADE,
    tenant_id   uuid    NOT NULL REFERENCES tenants(id),
    item_id     uuid    NOT NULL REFERENCES items(id),
    -- Snapshot del precio al momento de la venta (no la referencia actual)
    item_name   text    NOT NULL,
    unit_price  numeric(12,4) NOT NULL,
    quantity    numeric(12,4) NOT NULL,
    discount_pct numeric(5,2) NOT NULL DEFAULT 0,
    tax_rate_pct numeric(5,2) NOT NULL,
    line_total  numeric(12,2) NOT NULL
);

CREATE INDEX idx_sale_items_sale ON sale_items (sale_id);
CREATE INDEX idx_sale_items_item ON sale_items (tenant_id, item_id);

-- ─── Tabla: sale_payments ─────────────────────────────────────────────────────
CREATE TABLE sale_payments (
    id          uuid    NOT NULL DEFAULT uuid_generate_v7() PRIMARY KEY,
    sale_id     uuid    NOT NULL REFERENCES sales(id) ON DELETE CASCADE,
    tenant_id   uuid    NOT NULL REFERENCES tenants(id),
    method      text    NOT NULL CHECK (method IN ('cash', 'card', 'transfer', 'voucher', 'mixed')),
    amount      numeric(12,2) NOT NULL,
    reference   text,       -- últimos 4 de tarjeta, referencia transferencia, etc.
    created_at  timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX idx_sale_payments_sale ON sale_payments (sale_id);

-- ─── Tabla: sale_voids ────────────────────────────────────────────────────────
-- Anulación de venta: evento nuevo, NUNCA modifica sales.
CREATE TABLE sale_voids (
    id          uuid    NOT NULL DEFAULT uuid_generate_v7() PRIMARY KEY,
    sale_id     uuid    NOT NULL REFERENCES sales(id),
    tenant_id   uuid    NOT NULL REFERENCES tenants(id),
    actor_id    uuid    NOT NULL REFERENCES users(id),   -- quién anuló
    authorizer_id uuid  REFERENCES users(id),            -- supervisor que autorizó
    reason      text    NOT NULL,
    voided_at   timestamptz NOT NULL DEFAULT now()
);

CREATE UNIQUE INDEX idx_sale_voids_sale ON sale_voids (sale_id); -- solo una anulación por venta
CREATE INDEX idx_sale_voids_actor ON sale_voids (tenant_id, actor_id, voided_at DESC);
