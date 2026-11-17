-- Migración 021: panel de administración de la plataforma (PA.1).
--
-- El superadmin necesita ver todos los negocios con su plan y sus compras.
-- omniserv_app no puede leer entre negocios (RLS) ni tocar billing_orders,
-- así que solo estas dos funciones SECURITY DEFINER lo hacen, y la API las
-- llama únicamente desde rutas con token de superadmin.
-- La edición del plan de un negocio no necesita funciones: la API usa
-- WithTenant(id) y la RLS la limita a ese negocio.

CREATE OR REPLACE FUNCTION platform_list_subscriptions()
RETURNS TABLE (
    id              uuid,
    name            text,
    slug            text,
    status          text,
    plan            text,
    modules         text[],
    created_at      timestamptz,
    owner_name      text,
    owner_email     text,
    branding        jsonb,
    active_users    int,
    active_devices  int,
    paid_orders     int,
    last_paid_at    timestamptz,
    last_amount_cents int
)
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
    SELECT t.id, t.name, t.slug, t.status, t.plan, COALESCE(t.modules, '{}'), t.created_at,
           o.full_name, o.email,
           COALESCE(ts.branding, '{}'::jsonb),
           (SELECT count(*)::int FROM users u
             WHERE u.tenant_id = t.id AND u.deleted_at IS NULL AND u.status = 'active'),
           (SELECT count(*)::int FROM devices d
             WHERE d.tenant_id = t.id AND d.status = 'active'),
           (SELECT count(*)::int FROM billing_orders b
             WHERE b.tenant_id = t.id AND b.status = 'provisioned'),
           lp.paid_at, lp.amount_cents
    FROM tenants t
    LEFT JOIN tenant_settings ts ON ts.tenant_id = t.id
    LEFT JOIN LATERAL (
        SELECT u.full_name, u.email FROM users u
         WHERE u.tenant_id = t.id AND u.role = 'owner' AND u.deleted_at IS NULL
         ORDER BY u.created_at LIMIT 1
    ) o ON true
    LEFT JOIN LATERAL (
        SELECT b.paid_at, b.amount_cents FROM billing_orders b
         WHERE b.tenant_id = t.id AND b.status = 'provisioned'
         ORDER BY b.paid_at DESC NULLS LAST LIMIT 1
    ) lp ON true
    WHERE t.deleted_at IS NULL
    ORDER BY t.created_at DESC;
$$;

-- Compras de un negocio (sin secretos, claim ni hashes).
CREATE OR REPLACE FUNCTION platform_tenant_orders(p_tenant uuid)
RETURNS TABLE (
    id             uuid,
    status         text,
    billing_period text,
    scale_tier     text,
    users_count    int,
    branches_count int,
    service_ids    text[],
    vertical_id    text,
    amount_cents   int,
    currency       char(3),
    mp_payment_id  text,
    created_at     timestamptz,
    paid_at        timestamptz
)
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
    SELECT b.id, b.status, b.billing_period, b.scale_tier, b.users_count, b.branches_count,
           b.service_ids, b.vertical_id, b.amount_cents, b.currency, b.mp_payment_id,
           b.created_at, b.paid_at
    FROM billing_orders b
    WHERE b.tenant_id = p_tenant
    ORDER BY b.created_at DESC;
$$;

REVOKE ALL ON FUNCTION platform_list_subscriptions() FROM PUBLIC;
REVOKE ALL ON FUNCTION platform_tenant_orders(uuid) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION platform_list_subscriptions() TO omniserv_app;
GRANT EXECUTE ON FUNCTION platform_tenant_orders(uuid) TO omniserv_app;
