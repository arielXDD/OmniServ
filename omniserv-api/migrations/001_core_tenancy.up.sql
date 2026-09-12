-- ============================================================
-- 001 — Core Tenancy
-- Tenants, extensions y función de contexto RLS
-- ============================================================

-- Extensiones necesarias
CREATE EXTENSION IF NOT EXISTS "pgcrypto";   -- gen_random_uuid, crypt
CREATE EXTENSION IF NOT EXISTS "pg_trgm";    -- búsqueda por texto difuso

-- ─── Función de utilidad: UUIDv7 ─────────────────────────────────────────────
-- Genera UUIDs ordenados por tiempo (compatible con UUIDv7 RFC 9562).
-- Usado en todos los IDs de negocio para generación descentralizada en POS.
CREATE OR REPLACE FUNCTION uuid_generate_v7()
RETURNS uuid
LANGUAGE sql
AS $$
SELECT encode(
    set_bit(
        set_bit(
            overlay(
                uuid_send(gen_random_uuid())
                placing substring(int8send(floor(extract(epoch FROM clock_timestamp()) * 1000)::bigint) FROM 3)
                FROM 1 FOR 6
            ),
            52, 1
        ),
        53, 1
    ),
    'hex'
)::uuid;
$$;

-- ─── Función RLS: extrae tenant_id del contexto de sesión ───────────────────
-- Cada conexión al DB debe ejecutar:
--   SET LOCAL app.tenant_id = '<tenant-uuid>';
-- Antes de cualquier query de negocio.
CREATE OR REPLACE FUNCTION current_tenant_id()
RETURNS uuid
LANGUAGE sql STABLE
AS $$
    SELECT nullif(current_setting('app.tenant_id', TRUE), '')::uuid;
$$;

-- ─── Tabla: tenants ───────────────────────────────────────────────────────────
CREATE TABLE tenants (
    id              uuid        NOT NULL DEFAULT uuid_generate_v7() PRIMARY KEY,
    slug            text        NOT NULL,   -- subdominio / identificador legible: "taller-garcia"
    name            text        NOT NULL,
    plan            text        NOT NULL DEFAULT 'starter' CHECK (plan IN ('starter', 'pro', 'enterprise')),
    -- Módulos habilitados para este tenant (flags)
    modules         text[]      NOT NULL DEFAULT '{pos}',
    status          text        NOT NULL DEFAULT 'active' CHECK (status IN ('active', 'suspended', 'cancelled')),
    timezone        text        NOT NULL DEFAULT 'America/Mexico_City',
    country_code    char(2)     NOT NULL DEFAULT 'MX',
    currency_code   char(3)     NOT NULL DEFAULT 'MXN',
    -- Configuración de caja
    require_shift_open  boolean NOT NULL DEFAULT TRUE,
    max_discount_pct    numeric(5,2) NOT NULL DEFAULT 10.00,
    -- Metadatos
    created_at      timestamptz NOT NULL DEFAULT now(),
    updated_at      timestamptz NOT NULL DEFAULT now(),
    deleted_at      timestamptz                          -- soft delete para compliance fiscal
);

CREATE UNIQUE INDEX idx_tenants_slug ON tenants (slug) WHERE deleted_at IS NULL;
CREATE INDEX idx_tenants_status ON tenants (status);

-- ─── Tabla: tenant_settings ───────────────────────────────────────────────────
-- Configuración extendida por tenant (JSONB para flexibilidad)
CREATE TABLE tenant_settings (
    tenant_id   uuid    NOT NULL REFERENCES tenants(id) ON DELETE CASCADE PRIMARY KEY,
    receipt     jsonb   NOT NULL DEFAULT '{}',   -- encabezado de tickets, logo, etc.
    fiscal      jsonb   NOT NULL DEFAULT '{}',   -- datos fiscales (RFC, razón social)
    branding    jsonb   NOT NULL DEFAULT '{}',   -- color de marca, nombre visible
    updated_at  timestamptz NOT NULL DEFAULT now()
);

-- ─── Trigger: updated_at automático ─────────────────────────────────────────
CREATE OR REPLACE FUNCTION set_updated_at()
RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
    NEW.updated_at = now();
    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_tenants_updated_at
    BEFORE UPDATE ON tenants
    FOR EACH ROW EXECUTE FUNCTION set_updated_at();

CREATE TRIGGER trg_tenant_settings_updated_at
    BEFORE UPDATE ON tenant_settings
    FOR EACH ROW EXECUTE FUNCTION set_updated_at();
