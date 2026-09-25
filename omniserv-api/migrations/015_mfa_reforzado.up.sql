-- Migración 015: MFA reforzado (hallazgo H3, tarea F1.7).
-- - El secreto TOTP se guarda cifrado con AES-GCM desde la API (formato "v1:...").
-- - Un secreto nuevo queda "pendiente" hasta confirmarlo con un código válido, así
--   reconfigurar el MFA nunca lo deja desactivado a medio camino.
-- - El superadmin también tiene MFA; como la API no puede leer "superadmins"
--   directamente (migración 014), se usa mediante funciones SECURITY DEFINER.

ALTER TABLE users       ADD COLUMN IF NOT EXISTS mfa_pending_secret text;
ALTER TABLE superadmins ADD COLUMN IF NOT EXISTS mfa_pending_secret text;

COMMENT ON COLUMN users.mfa_secret         IS 'Secreto TOTP cifrado con AES-GCM (v1:...) por la API.';
COMMENT ON COLUMN users.mfa_pending_secret IS 'Secreto TOTP cifrado pendiente de confirmar con un código.';

CREATE OR REPLACE FUNCTION auth_superadmin_mfa_state(p_id uuid)
RETURNS TABLE (mfa_enabled boolean, mfa_secret text, mfa_pending_secret text)
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
    SELECT s.mfa_enabled, s.mfa_secret, s.mfa_pending_secret FROM superadmins s WHERE s.id = p_id;
$$;

CREATE OR REPLACE FUNCTION auth_superadmin_set_pending_mfa(p_id uuid, p_secret text)
RETURNS void
LANGUAGE sql SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
    UPDATE superadmins SET mfa_pending_secret = p_secret WHERE id = p_id;
$$;

-- Pasa el secreto pendiente a activo (la API ya verificó el código).
CREATE OR REPLACE FUNCTION auth_superadmin_activate_mfa(p_id uuid)
RETURNS boolean
LANGUAGE sql SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
    UPDATE superadmins
    SET mfa_secret = mfa_pending_secret, mfa_pending_secret = NULL, mfa_enabled = true
    WHERE id = p_id AND mfa_pending_secret IS NOT NULL
    RETURNING true;
$$;

-- Migración perezosa de secretos en texto plano a cifrados.
CREATE OR REPLACE FUNCTION auth_superadmin_store_mfa_secret(p_id uuid, p_secret text)
RETURNS void
LANGUAGE sql SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
    UPDATE superadmins SET mfa_secret = p_secret WHERE id = p_id AND mfa_enabled;
$$;

REVOKE ALL ON FUNCTION auth_superadmin_mfa_state(uuid)              FROM PUBLIC;
REVOKE ALL ON FUNCTION auth_superadmin_set_pending_mfa(uuid, text)  FROM PUBLIC;
REVOKE ALL ON FUNCTION auth_superadmin_activate_mfa(uuid)           FROM PUBLIC;
REVOKE ALL ON FUNCTION auth_superadmin_store_mfa_secret(uuid, text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION auth_superadmin_mfa_state(uuid)              TO omniserv_app;
GRANT EXECUTE ON FUNCTION auth_superadmin_set_pending_mfa(uuid, text)  TO omniserv_app;
GRANT EXECUTE ON FUNCTION auth_superadmin_activate_mfa(uuid)           TO omniserv_app;
GRANT EXECUTE ON FUNCTION auth_superadmin_store_mfa_secret(uuid, text) TO omniserv_app;
