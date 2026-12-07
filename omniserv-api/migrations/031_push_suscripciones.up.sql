-- Migración 031: suscripciones a notificaciones push de la PWA (PWA.7, C10).
--
-- Cada navegador o PWA instalada que acepta notificaciones guarda aquí su suscripción
-- (endpoint del servicio push del navegador y sus llaves p256dh y auth). Una suscripción
-- pertenece a un usuario de un negocio; la RLS impide que un negocio vea las de otro.
-- Se borra sola si el servicio push responde 404/410 (el navegador la canceló).

CREATE TABLE push_subscriptions (
    id          uuid        NOT NULL PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id   uuid        NOT NULL REFERENCES tenants(id) ON DELETE CASCADE,
    user_id     uuid        NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    endpoint    text        NOT NULL CHECK (endpoint LIKE 'https://%' AND length(endpoint) <= 1024),
    p256dh      text        NOT NULL CHECK (length(p256dh) BETWEEN 80 AND 120),
    auth        text        NOT NULL CHECK (length(auth) BETWEEN 16 AND 32),
    user_agent  text        NOT NULL DEFAULT '',
    created_at  timestamptz NOT NULL DEFAULT now(),
    UNIQUE (endpoint)
);

CREATE INDEX push_subscriptions_tenant_user_idx ON push_subscriptions (tenant_id, user_id);

ALTER TABLE push_subscriptions ENABLE ROW LEVEL SECURITY;
ALTER TABLE push_subscriptions FORCE ROW LEVEL SECURITY;
CREATE POLICY tenant_isolation ON push_subscriptions
    USING (tenant_id = current_tenant_id())
    WITH CHECK (tenant_id = current_tenant_id());

GRANT SELECT, INSERT, UPDATE, DELETE ON push_subscriptions TO omniserv_app;

-- Negocio dueño de un sitio publicado (para avisar al recibir una solicitud del sitio,
-- que llega sin sesión). Devuelve NULL si el sitio no existe o no está publicado.
CREATE FUNCTION push_tenant_por_sitio(p_slug text) RETURNS uuid
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
    SELECT t.id
    FROM tenants t
    JOIN tenant_sites s ON s.tenant_id = t.id
    WHERE t.slug = p_slug AND t.status = 'active' AND t.deleted_at IS NULL AND s.published IS NOT NULL;
$$;

REVOKE ALL ON FUNCTION push_tenant_por_sitio(text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION push_tenant_por_sitio(text) TO omniserv_app;
