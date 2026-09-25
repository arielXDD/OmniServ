-- Migración 017: códigos de activación de la app móvil por plantilla (tarea M1.1).
-- Reemplaza las claves fijas OMNI-*-2026 escritas en el frontend (hallazgo C4).
--
-- - El código se genera en el servidor al confirmar el pago (M1.2) y solo se guarda
--   su HMAC-SHA256 con pepper (code_hash); el código en claro no se almacena nunca.
-- - Cada código habilita N dispositivos (max_devices) y caduca si no se usa.
-- - POST /activation/redeem (M1.3) es público: aún no conoce el tenant, así que
--   consume el código con activation_claim(), SECURITY DEFINER y atómica.

CREATE TABLE activation_codes (
    id            uuid        NOT NULL DEFAULT uuid_generate_v7() PRIMARY KEY,
    tenant_id     uuid        NOT NULL REFERENCES tenants(id),
    code_hash     text        NOT NULL UNIQUE,
    -- Últimos 4 caracteres para identificarlo en el panel sin exponer el código.
    code_hint     text        NOT NULL CHECK (char_length(code_hint) = 4),
    template      text        NOT NULL CHECK (template ~ '^[a-z0-9_-]{2,40}$'),
    modules       text[]      NOT NULL
                  CHECK (cardinality(modules) > 0 AND modules <@ ARRAY['pos','agenda','crm','inventory']::text[]),
    max_devices   int         NOT NULL DEFAULT 1 CHECK (max_devices BETWEEN 1 AND 50),
    used_devices  int         NOT NULL DEFAULT 0 CHECK (used_devices >= 0 AND used_devices <= max_devices),
    expires_at    timestamptz NOT NULL,
    created_by    uuid,          -- usuario owner/superadmin o NULL si lo creó el sistema de pagos
    created_at    timestamptz NOT NULL DEFAULT now(),
    revoked_at    timestamptz,
    CHECK (expires_at > created_at)
);

CREATE INDEX idx_activation_codes_tenant ON activation_codes (tenant_id, created_at DESC);

-- Qué dispositivo se activó con qué código (auditoría y desvinculación, M1.8).
CREATE TABLE activation_redemptions (
    id                 uuid        NOT NULL DEFAULT uuid_generate_v7() PRIMARY KEY,
    tenant_id          uuid        NOT NULL REFERENCES tenants(id),
    activation_code_id uuid        NOT NULL REFERENCES activation_codes(id),
    device_id          uuid        NOT NULL REFERENCES devices(id),
    redeemed_at        timestamptz NOT NULL DEFAULT now(),
    UNIQUE (activation_code_id, device_id)
);

CREATE INDEX idx_activation_redemptions_tenant ON activation_redemptions (tenant_id, redeemed_at DESC);

-- ─── RLS ──────────────────────────────────────────────────────────────────────
ALTER TABLE activation_codes ENABLE ROW LEVEL SECURITY;
ALTER TABLE activation_codes FORCE ROW LEVEL SECURITY;
CREATE POLICY tenant_isolation ON activation_codes
    USING (tenant_id = current_tenant_id());

ALTER TABLE activation_redemptions ENABLE ROW LEVEL SECURITY;
ALTER TABLE activation_redemptions FORCE ROW LEVEL SECURITY;
CREATE POLICY tenant_isolation ON activation_redemptions
    USING (tenant_id = current_tenant_id());

GRANT SELECT, INSERT, UPDATE, DELETE ON activation_codes, activation_redemptions TO omniserv_app;

-- ─── Canje atómico sin tenant ─────────────────────────────────────────────────
-- Consume un lugar del código si es válido (no revocado, no vencido, con cupo y de
-- un negocio activo). Todo en un único UPDATE: dos teléfonos canjeando a la vez el
-- último lugar no pueden pasar los dos. No devuelve filas si el código no sirve,
-- sin distinguir el motivo (no da pistas a quien prueba códigos).
CREATE OR REPLACE FUNCTION activation_claim(p_code_hash text)
RETURNS TABLE (
    activation_code_id uuid,
    tenant_id          uuid,
    template           text,
    modules            text[],
    max_devices        int,
    used_devices       int
)
LANGUAGE sql VOLATILE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
    UPDATE activation_codes ac
    SET used_devices = ac.used_devices + 1
    FROM tenants t
    WHERE ac.code_hash = p_code_hash
      AND t.id = ac.tenant_id
      AND t.status = 'active'
      AND t.deleted_at IS NULL
      AND ac.revoked_at IS NULL
      AND ac.expires_at > now()
      AND ac.used_devices < ac.max_devices
    RETURNING ac.id, ac.tenant_id, ac.template, ac.modules, ac.max_devices, ac.used_devices;
$$;

REVOKE ALL ON FUNCTION activation_claim(text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION activation_claim(text) TO omniserv_app;
