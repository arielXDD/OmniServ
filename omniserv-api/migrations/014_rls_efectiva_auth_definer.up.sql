-- Migración 014: RLS efectiva (hallazgo C1, tareas F1.1 y F1.2).
--
-- A partir de aquí la API se conecta como omniserv_app (NOSUPERUSER NOBYPASSRLS),
-- así que la RLS se aplica de verdad. Las pocas operaciones que ocurren ANTES de
-- conocer el tenant (login, refresh por hash, superadmin) pasan por funciones
-- SECURITY DEFINER que devuelven solo lo necesario. Esas funciones pertenecen al
-- usuario de migraciones y fijan search_path para no poder ser secuestradas.

-- ─── 1. tenants: sin "ver todo" cuando no hay tenant en la sesión ────────────
-- Antes: USING (id = current_tenant_id() OR current_tenant_id() IS NULL), lo que
-- dejaba ver todos los negocios a cualquier transacción sin tenant.
DROP POLICY IF EXISTS tenant_isolation ON tenants;
CREATE POLICY tenant_isolation ON tenants
    USING (id = current_tenant_id());

-- ─── 1b. Vistas: que respeten la RLS de quien consulta ───────────────────────
-- Una vista se ejecuta con los permisos de su dueño (el superusuario de migraciones),
-- así que alert_events devolvía las alertas de TODOS los negocios al rol de la API.
ALTER VIEW alert_events SET (security_invoker = true);

-- ─── 2. Tablas que el rol de la app no debe tocar directamente ───────────────
REVOKE ALL ON superadmins FROM omniserv_app;
REVOKE ALL ON schema_migrations FROM omniserv_app;

-- ─── 3. Funciones SECURITY DEFINER ───────────────────────────────────────────

-- Login: busca un usuario activo de un negocio activo por email.
-- Devuelve el hash para que el backend compare con bcrypt (nunca se expone al cliente).
CREATE OR REPLACE FUNCTION auth_lookup_user(p_email text)
RETURNS TABLE (
    user_id       uuid,
    tenant_id     uuid,
    full_name     text,
    role          text,
    password_hash text,
    modules       text[],
    mfa_enabled   boolean
)
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
    SELECT u.id, u.tenant_id, u.full_name, u.role, u.password_hash,
           COALESCE(t.modules, '{}'), u.mfa_enabled
    FROM users u
    JOIN tenants t ON t.id = u.tenant_id
    WHERE u.email = p_email
      AND u.deleted_at IS NULL
      AND u.status = 'active'
      AND t.deleted_at IS NULL
      AND t.status = 'active'
    ORDER BY u.created_at
    LIMIT 1;
$$;

-- Refresh: busca la familia por el hash del token (el hash solo lo conoce quien
-- tiene el token). Devuelve también las revocadas para detectar reutilización.
CREATE OR REPLACE FUNCTION auth_refresh_lookup(p_token_hash text)
RETURNS TABLE (
    family_id  uuid,
    user_id    uuid,
    tenant_id  uuid,
    device_id  uuid,
    audience   text,
    generation int,
    expires_at timestamptz,
    revoked    boolean
)
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
    SELECT f.id, f.user_id, f.tenant_id, f.device_id, f.audience, f.generation,
           f.expires_at, f.revoked_at IS NOT NULL
    FROM refresh_token_families f
    WHERE f.token_hash = p_token_hash
    ORDER BY f.created_at DESC
    LIMIT 1;
$$;

-- Superadmin: login y /auth/me.
CREATE OR REPLACE FUNCTION auth_lookup_superadmin(p_email text)
RETURNS TABLE (id uuid, full_name text, password_hash text)
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
    SELECT s.id, s.full_name, s.password_hash FROM superadmins s WHERE s.email = p_email;
$$;

CREATE OR REPLACE FUNCTION auth_get_superadmin(p_id uuid)
RETURNS TABLE (id uuid, full_name text)
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
    SELECT s.id, s.full_name FROM superadmins s WHERE s.id = p_id;
$$;

-- Plataforma: listado de negocios para el superadmin (el rol se verifica en la API).
CREATE OR REPLACE FUNCTION platform_list_tenants()
RETURNS TABLE (id uuid, name text, slug text, status text, plan text, modules text[])
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
    SELECT t.id, t.name, t.slug, t.status, t.plan, COALESCE(t.modules, '{}')
    FROM tenants t
    WHERE t.deleted_at IS NULL
    ORDER BY t.name;
$$;

-- Solo la API puede ejecutarlas.
REVOKE ALL ON FUNCTION auth_lookup_user(text)        FROM PUBLIC;
REVOKE ALL ON FUNCTION auth_refresh_lookup(text)     FROM PUBLIC;
REVOKE ALL ON FUNCTION auth_lookup_superadmin(text)  FROM PUBLIC;
REVOKE ALL ON FUNCTION auth_get_superadmin(uuid)     FROM PUBLIC;
REVOKE ALL ON FUNCTION platform_list_tenants()       FROM PUBLIC;
GRANT EXECUTE ON FUNCTION auth_lookup_user(text)       TO omniserv_app;
GRANT EXECUTE ON FUNCTION auth_refresh_lookup(text)    TO omniserv_app;
GRANT EXECUTE ON FUNCTION auth_lookup_superadmin(text) TO omniserv_app;
GRANT EXECUTE ON FUNCTION auth_get_superadmin(uuid)    TO omniserv_app;
GRANT EXECUTE ON FUNCTION platform_list_tenants()      TO omniserv_app;

-- Índice para el lookup por hash incluyendo revocadas (detección de reuse).
CREATE INDEX IF NOT EXISTS idx_refresh_families_token_hash_all ON refresh_token_families (token_hash);
