-- Migración 024: dominio propio para el sitio publicado del negocio.
--
-- Dos modos:
--   'administrado': OmniServ registra y administra el dominio (cobro extra). Queda 'solicitado'
--                   hasta que la plataforma lo compra y lo activa.
--   'propio':       el cliente ya tiene el dominio. Queda 'pendiente_dns' hasta que publica el
--                   registro TXT de verificación; al comprobarlo pasa a 'activo'.
-- Solo los dominios 'activo' reciben certificado (Caddy on-demand TLS pregunta a la API) y
-- muestran el sitio. Como en billing_orders, omniserv_app no toca la tabla: solo las funciones.

CREATE TABLE site_domains (
    id           uuid        NOT NULL DEFAULT uuid_generate_v7() PRIMARY KEY,
    order_id     uuid        NOT NULL REFERENCES billing_orders(id),
    tenant_id    uuid        NOT NULL REFERENCES tenants(id) ON DELETE CASCADE,
    email        text        NOT NULL,
    domain       text        NOT NULL CHECK (domain = lower(domain) AND length(domain) BETWEEN 4 AND 253),
    mode         text        NOT NULL CHECK (mode IN ('administrado', 'propio')),
    status       text        NOT NULL CHECK (status IN ('solicitado', 'pendiente_dns', 'activo', 'rechazado')),
    verify_token text        NOT NULL,
    holder_name  text,
    holder_phone text,
    years        int         CHECK (years BETWEEN 1 AND 5),
    price_cents  int         CHECK (price_cents >= 0),
    created_at   timestamptz NOT NULL DEFAULT now(),
    activated_at timestamptz
);
-- Un dominio solo puede estar en un negocio (salvo solicitudes rechazadas).
CREATE UNIQUE INDEX site_domains_domain_uidx ON site_domains (domain) WHERE status <> 'rechazado';
CREATE INDEX site_domains_email_idx ON site_domains (email);

ALTER TABLE site_domains ENABLE ROW LEVEL SECURITY;
ALTER TABLE site_domains FORCE ROW LEVEL SECURITY;
REVOKE ALL ON site_domains FROM PUBLIC;
REVOKE ALL ON site_domains FROM omniserv_app;

-- Correo de una sesión vigente de "Mi cuenta" (NULL si no hay).
CREATE OR REPLACE FUNCTION buyer_session_email(p_token_hash text)
RETURNS text
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
    SELECT email FROM buyer_sessions WHERE token_hash = p_token_hash AND expires_at > now();
$$;

-- Pide un dominio para un negocio pagado del dueño de la sesión.
-- Errores: 'no_session' (28000), 'order_not_found' (P0002), 'too_many' (54000), duplicado (23505).
CREATE OR REPLACE FUNCTION buyer_domain_create(
    p_token_hash text, p_order_id uuid, p_mode text, p_domain text, p_verify_token text,
    p_holder_name text, p_holder_phone text, p_years int, p_price_cents int
) RETURNS uuid
LANGUAGE plpgsql VOLATILE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_email text := buyer_session_email(p_token_hash);
    v_tenant uuid;
    v_id uuid;
BEGIN
    IF v_email IS NULL THEN
        RAISE EXCEPTION 'no_session' USING ERRCODE = '28000';
    END IF;
    SELECT tenant_id INTO v_tenant FROM billing_orders
     WHERE id = p_order_id AND email = v_email AND status = 'provisioned';
    IF v_tenant IS NULL THEN
        RAISE EXCEPTION 'order_not_found' USING ERRCODE = 'P0002';
    END IF;
    IF (SELECT count(*) FROM site_domains WHERE tenant_id = v_tenant AND status <> 'rechazado') >= 5 THEN
        RAISE EXCEPTION 'too_many' USING ERRCODE = '54000';
    END IF;
    INSERT INTO site_domains (order_id, tenant_id, email, domain, mode, status, verify_token,
                              holder_name, holder_phone, years, price_cents)
    VALUES (p_order_id, v_tenant, v_email, p_domain, p_mode,
            CASE p_mode WHEN 'administrado' THEN 'solicitado' ELSE 'pendiente_dns' END,
            p_verify_token, NULLIF(btrim(p_holder_name), ''), NULLIF(btrim(p_holder_phone), ''),
            p_years, p_price_cents)
    RETURNING id INTO v_id;
    RETURN v_id;
END;
$$;

CREATE OR REPLACE FUNCTION buyer_domains(p_token_hash text)
RETURNS TABLE (id uuid, order_id uuid, domain text, mode text, status text, verify_token text,
               years int, price_cents int, created_at timestamptz, activated_at timestamptz)
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
    SELECT d.id, d.order_id, d.domain, d.mode, d.status, d.verify_token,
           d.years, d.price_cents, d.created_at, d.activated_at
      FROM site_domains d
     WHERE d.email = buyer_session_email(p_token_hash)
     ORDER BY d.created_at DESC;
$$;

-- Activa un dominio propio ya verificado por DNS (la API comprobó el TXT antes de llamar).
CREATE OR REPLACE FUNCTION buyer_domain_activate(p_token_hash text, p_id uuid)
RETURNS boolean
LANGUAGE sql VOLATILE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
    WITH u AS (
        UPDATE site_domains SET status = 'activo', activated_at = now()
         WHERE id = p_id AND email = buyer_session_email(p_token_hash)
           AND mode = 'propio' AND status = 'pendiente_dns'
        RETURNING 1
    )
    SELECT EXISTS (SELECT 1 FROM u);
$$;

CREATE OR REPLACE FUNCTION buyer_domain_cancel(p_token_hash text, p_id uuid)
RETURNS boolean
LANGUAGE sql VOLATILE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
    WITH d AS (
        DELETE FROM site_domains
         WHERE id = p_id AND email = buyer_session_email(p_token_hash)
           AND status IN ('solicitado', 'pendiente_dns')
        RETURNING 1
    )
    SELECT EXISTS (SELECT 1 FROM d);
$$;

-- Público: qué sitio se muestra en un host (dominio o www.dominio activo).
-- Lo usan Caddy (para emitir el certificado) y la web (para montar el sitio).
CREATE OR REPLACE FUNCTION site_domain_lookup(p_host text)
RETURNS TABLE (slug text)
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
    SELECT t.slug
      FROM site_domains d JOIN tenants t ON t.id = d.tenant_id
     WHERE d.status = 'activo' AND t.deleted_at IS NULL AND t.status = 'active'
       AND (d.domain = lower(p_host) OR 'www.' || d.domain = lower(p_host))
     LIMIT 1;
$$;

-- El perfil ahora trae el slug del negocio para abrir su sitio publicado.
DROP FUNCTION buyer_orders(text);
CREATE FUNCTION buyer_orders(p_token_hash text)
RETURNS TABLE (
    id uuid, business_name text, billing_period text, scale_tier text,
    users_count int, branches_count int, service_ids text[], vertical_id text,
    amount_cents int, status text, created_at timestamptz, paid_at timestamptz, slug text
)
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
    SELECT o.id, o.business_name, o.billing_period, o.scale_tier,
           o.users_count, o.branches_count, o.service_ids, o.vertical_id,
           o.amount_cents, o.status, o.created_at, o.paid_at, t.slug
      FROM billing_orders o
      JOIN buyer_sessions s ON s.email = o.email
      LEFT JOIN tenants t ON t.id = o.tenant_id
     WHERE s.token_hash = p_token_hash AND s.expires_at > now()
       AND o.status IN ('provisioned', 'pending')
     ORDER BY o.created_at DESC
     LIMIT 50;
$$;
GRANT EXECUTE ON FUNCTION buyer_orders(text) TO omniserv_app;

GRANT EXECUTE ON FUNCTION buyer_session_email(text) TO omniserv_app;
GRANT EXECUTE ON FUNCTION buyer_domain_create(text, uuid, text, text, text, text, text, int, int) TO omniserv_app;
GRANT EXECUTE ON FUNCTION buyer_domains(text) TO omniserv_app;
GRANT EXECUTE ON FUNCTION buyer_domain_activate(text, uuid) TO omniserv_app;
GRANT EXECUTE ON FUNCTION buyer_domain_cancel(text, uuid) TO omniserv_app;
GRANT EXECUTE ON FUNCTION site_domain_lookup(text) TO omniserv_app;
