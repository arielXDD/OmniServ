-- Migración 018: sesiones de dispositivo para la app móvil activada con código (M1.3, M1.4).
--
-- Un teléfono activado NO es un usuario: tiene su propia identidad (rol "device",
-- audiencia "omniserv-device") y su propio refresh token opaco y rotativo, ligado
-- al device_id. Los empleados se identifican después con PIN local (M2.4).

CREATE TABLE device_sessions (
    device_id          uuid        NOT NULL PRIMARY KEY REFERENCES devices(id) ON DELETE CASCADE,
    tenant_id          uuid        NOT NULL REFERENCES tenants(id),
    activation_code_id uuid        REFERENCES activation_codes(id),
    -- Módulos que compró el código; la licencia usa su intersección con tenants.modules.
    modules            text[]      NOT NULL,
    refresh_hash       text        NOT NULL UNIQUE,
    -- Hash anterior: si alguien lo vuelve a presentar, el token fue copiado → se revoca.
    prev_refresh_hash  text,
    generation         int         NOT NULL DEFAULT 1,
    -- Clave pública EC P-256 del dispositivo (SPKI, base64) para prueba de posesión futura.
    public_key         text,
    expires_at         timestamptz NOT NULL,
    last_refresh_at    timestamptz,
    revoked_at         timestamptz,
    revoke_reason      text,
    created_at         timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX idx_device_sessions_prev_hash ON device_sessions (prev_refresh_hash) WHERE prev_refresh_hash IS NOT NULL;
CREATE INDEX idx_device_sessions_tenant ON device_sessions (tenant_id);

ALTER TABLE device_sessions ENABLE ROW LEVEL SECURITY;
ALTER TABLE device_sessions FORCE ROW LEVEL SECURITY;
CREATE POLICY tenant_isolation ON device_sessions
    USING (tenant_id = current_tenant_id());
GRANT SELECT, INSERT, UPDATE, DELETE ON device_sessions TO omniserv_app;

-- El refresh llega sin tenant: busca por hash actual o anterior (para detectar reuso).
CREATE OR REPLACE FUNCTION device_session_lookup(p_hash text)
RETURNS TABLE (device_id uuid, tenant_id uuid, is_previous boolean)
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
    SELECT s.device_id, s.tenant_id, s.refresh_hash <> p_hash
    FROM device_sessions s
    WHERE s.refresh_hash = p_hash OR s.prev_refresh_hash = p_hash
    LIMIT 1;
$$;

REVOKE ALL ON FUNCTION device_session_lookup(text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION device_session_lookup(text) TO omniserv_app;
