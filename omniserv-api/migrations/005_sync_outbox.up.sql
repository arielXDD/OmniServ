-- ============================================================
-- 005 — Sync Outbox
-- Cola de sincronización para eventos offline del POS y app móvil
-- ============================================================

-- ─── Tabla: sync_events ───────────────────────────────────────────────────────
-- El POS/móvil envía batches de eventos cuando vuelve la red.
-- Cada evento tiene un event_id (UUIDv7 generado offline) — garantiza idempotencia.
CREATE TABLE sync_events (
    id              uuid        NOT NULL DEFAULT uuid_generate_v7() PRIMARY KEY,
    tenant_id       uuid        NOT NULL REFERENCES tenants(id),
    device_id       uuid        NOT NULL REFERENCES devices(id),
    actor_id        uuid        NOT NULL REFERENCES users(id),
    -- event_id generado por el cliente antes de estar online
    event_id        uuid        NOT NULL,
    event_type      text        NOT NULL,
                    -- Tipos válidos:
                    -- sale.create | sale.void | shift.open | shift.close
                    -- inventory.adjustment | customer.upsert
    payload         jsonb       NOT NULL,
    payload_hash    text        NOT NULL,    -- SHA-256 del payload JSON (verificación integridad)
    -- Reloj del cliente al momento del evento
    client_time     timestamptz NOT NULL,
    -- Estado en el servidor
    status          text        NOT NULL DEFAULT 'pending'
                    CHECK (status IN ('pending', 'processing', 'applied', 'rejected', 'quarantine')),
    reject_reason   text,
    -- Drift de reloj detectado (|server_time - client_time|) en segundos
    clock_drift_s   int,
    received_at     timestamptz NOT NULL DEFAULT now(),
    processed_at    timestamptz
);

-- Idempotencia global: el mismo event_id del mismo device nunca se procesa dos veces
CREATE UNIQUE INDEX idx_sync_events_idempotency ON sync_events (tenant_id, device_id, event_id);
CREATE INDEX idx_sync_events_status ON sync_events (tenant_id, status, received_at);
CREATE INDEX idx_sync_events_device ON sync_events (device_id, received_at DESC);

-- ─── Tabla: sync_batches ──────────────────────────────────────────────────────
-- Agrupa eventos de una misma llamada al endpoint de sync.
-- Útil para rastrear qué batch falló parcialmente.
CREATE TABLE sync_batches (
    id              uuid        NOT NULL DEFAULT uuid_generate_v7() PRIMARY KEY,
    tenant_id       uuid        NOT NULL REFERENCES tenants(id),
    device_id       uuid        NOT NULL REFERENCES devices(id),
    event_count     int         NOT NULL,
    applied_count   int         NOT NULL DEFAULT 0,
    rejected_count  int         NOT NULL DEFAULT 0,
    status          text        NOT NULL DEFAULT 'received'
                    CHECK (status IN ('received', 'processing', 'completed', 'partial')),
    received_at     timestamptz NOT NULL DEFAULT now(),
    completed_at    timestamptz
);

CREATE INDEX idx_sync_batches_device ON sync_batches (device_id, received_at DESC);

-- ─── Tabla: catalog_snapshots ─────────────────────────────────────────────────
-- Cada vez que cambia el catálogo se genera una nueva versión.
-- Los dispositivos descargan el snapshot más reciente al iniciar o al hacer sync.
-- Evita que el POS le pegue a la API en cada cobro.
CREATE TABLE catalog_snapshots (
    id              uuid        NOT NULL DEFAULT uuid_generate_v7() PRIMARY KEY,
    tenant_id       uuid        NOT NULL REFERENCES tenants(id),
    -- Versión más alta de catalog_version de todos los items activos al momento
    max_item_version bigint     NOT NULL,
    -- Hash del payload completo para verificación
    payload_hash    text        NOT NULL,
    -- El payload en sí (lista compacta de items con precio y estado)
    payload         jsonb       NOT NULL,
    created_at      timestamptz NOT NULL DEFAULT now()
);

-- El dispositivo consulta por la última snapshot de su tenant
CREATE INDEX idx_catalog_snapshots_tenant ON catalog_snapshots (tenant_id, created_at DESC);
