-- Migración 022: sitios web del negocio hechos con el editor por bloques.
--
-- 1. tenant_sites: un sitio por negocio. `draft` es lo que guarda el editor; `published` es la copia
--    que ven los clientes (se copia al publicar). Ambos son el JSON del editor (tema + bloques).
-- 2. site_assets: imágenes subidas por el negocio (WebP, JPEG o PNG, máximo 2 MB) para no guardarlas
--    dentro del JSON.
-- 3. site_requests: lo que mandan los clientes desde los formularios del sitio (contacto, pedido,
--    apartado, cotización, reserva). El negocio las revisa desde el panel.
--
-- Las lecturas públicas (sin sesión) pasan por funciones SECURITY DEFINER que solo responden si el
-- negocio está activo y tiene un sitio publicado; nunca exponen el borrador ni datos de otros negocios.

CREATE TABLE tenant_sites (
    tenant_id     uuid        NOT NULL PRIMARY KEY REFERENCES tenants(id) ON DELETE CASCADE,
    draft         jsonb       NOT NULL,
    published     jsonb,
    published_at  timestamptz,
    updated_at    timestamptz NOT NULL DEFAULT now(),
    updated_by    uuid        REFERENCES users(id),
    CONSTRAINT tenant_sites_draft_size CHECK (pg_column_size(draft) <= 524288),
    CONSTRAINT tenant_sites_pub_size CHECK (published IS NULL OR pg_column_size(published) <= 524288)
);
ALTER TABLE tenant_sites ENABLE ROW LEVEL SECURITY;
ALTER TABLE tenant_sites FORCE ROW LEVEL SECURITY;
CREATE POLICY tenant_isolation ON tenant_sites USING (tenant_id = current_tenant_id());
GRANT SELECT, INSERT, UPDATE, DELETE ON tenant_sites TO omniserv_app;

CREATE TABLE site_assets (
    id            uuid        NOT NULL PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id     uuid        NOT NULL REFERENCES tenants(id) ON DELETE CASCADE,
    content_type  text        NOT NULL CHECK (content_type IN ('image/webp', 'image/jpeg', 'image/png')),
    bytes         bytea       NOT NULL CHECK (octet_length(bytes) BETWEEN 1 AND 2097152),
    created_at    timestamptz NOT NULL DEFAULT now(),
    created_by    uuid        REFERENCES users(id)
);
CREATE INDEX idx_site_assets_tenant ON site_assets (tenant_id, created_at);
ALTER TABLE site_assets ENABLE ROW LEVEL SECURITY;
ALTER TABLE site_assets FORCE ROW LEVEL SECURITY;
CREATE POLICY tenant_isolation ON site_assets USING (tenant_id = current_tenant_id());
GRANT SELECT, INSERT, DELETE ON site_assets TO omniserv_app;

CREATE TABLE site_requests (
    id          uuid        NOT NULL PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id   uuid        NOT NULL REFERENCES tenants(id) ON DELETE CASCADE,
    kind        text        NOT NULL CHECK (kind IN ('contacto', 'pedido', 'apartado', 'cotizacion', 'reserva')),
    name        text        NOT NULL CHECK (char_length(name) BETWEEN 1 AND 80),
    contact     text        NOT NULL CHECK (char_length(contact) BETWEEN 3 AND 120),
    message     text        NOT NULL DEFAULT '' CHECK (char_length(message) <= 2000),
    payload     jsonb       NOT NULL DEFAULT '{}'::jsonb CHECK (pg_column_size(payload) <= 16384),
    status      text        NOT NULL DEFAULT 'nueva' CHECK (status IN ('nueva', 'atendida', 'descartada')),
    created_at  timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX idx_site_requests_tenant ON site_requests (tenant_id, created_at DESC);
ALTER TABLE site_requests ENABLE ROW LEVEL SECURITY;
ALTER TABLE site_requests FORCE ROW LEVEL SECURITY;
CREATE POLICY tenant_isolation ON site_requests USING (tenant_id = current_tenant_id());
GRANT SELECT, UPDATE ON site_requests TO omniserv_app;

-- ─── Lecturas y altas públicas (sin sesión) ─────────────────────────────────

-- Sitio publicado por slug del negocio.
CREATE OR REPLACE FUNCTION site_public_get(p_slug text)
RETURNS TABLE (published jsonb, published_at timestamptz)
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
    SELECT s.published, s.published_at
    FROM tenants t
    JOIN tenant_sites s ON s.tenant_id = t.id
    WHERE t.slug = p_slug AND t.status = 'active' AND t.deleted_at IS NULL AND s.published IS NOT NULL;
$$;

-- Imagen de un sitio publicado (el id es un UUID aleatorio, no enumerable).
CREATE OR REPLACE FUNCTION site_public_asset(p_id uuid)
RETURNS TABLE (content_type text, bytes bytea)
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
    SELECT a.content_type, a.bytes
    FROM site_assets a
    JOIN tenants t ON t.id = a.tenant_id
    JOIN tenant_sites s ON s.tenant_id = a.tenant_id
    WHERE a.id = p_id AND t.status = 'active' AND t.deleted_at IS NULL AND s.published IS NOT NULL;
$$;

-- Alta de una solicitud desde el formulario de un sitio publicado. Devuelve NULL si el sitio no existe.
CREATE OR REPLACE FUNCTION site_public_request(p_slug text, p_kind text, p_name text, p_contact text, p_message text, p_payload jsonb)
RETURNS uuid
LANGUAGE plpgsql VOLATILE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_tenant uuid;
    v_id     uuid;
BEGIN
    SELECT t.id INTO v_tenant
    FROM tenants t JOIN tenant_sites s ON s.tenant_id = t.id
    WHERE t.slug = p_slug AND t.status = 'active' AND t.deleted_at IS NULL AND s.published IS NOT NULL;
    IF v_tenant IS NULL THEN
        RETURN NULL;
    END IF;
    INSERT INTO site_requests (tenant_id, kind, name, contact, message, payload)
    VALUES (v_tenant, p_kind, p_name, p_contact, COALESCE(p_message, ''), COALESCE(p_payload, '{}'::jsonb))
    RETURNING id INTO v_id;
    RETURN v_id;
END;
$$;

REVOKE ALL ON FUNCTION site_public_get(text) FROM PUBLIC;
REVOKE ALL ON FUNCTION site_public_asset(uuid) FROM PUBLIC;
REVOKE ALL ON FUNCTION site_public_request(text, text, text, text, text, jsonb) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION site_public_get(text) TO omniserv_app;
GRANT EXECUTE ON FUNCTION site_public_asset(uuid) TO omniserv_app;
GRANT EXECUTE ON FUNCTION site_public_request(text, text, text, text, text, jsonb) TO omniserv_app;
