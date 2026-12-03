DROP FUNCTION IF EXISTS site_domain_lookup(text);
DROP FUNCTION IF EXISTS buyer_domain_cancel(text, uuid);
DROP FUNCTION IF EXISTS buyer_domain_activate(text, uuid);
DROP FUNCTION IF EXISTS buyer_domains(text);
DROP FUNCTION IF EXISTS buyer_domain_create(text, uuid, text, text, text, text, text, int, int);
DROP FUNCTION IF EXISTS buyer_session_email(text);
DROP TABLE IF EXISTS site_domains;
-- Vuelve buyer_orders a la forma de la 023 (sin slug).
DROP FUNCTION IF EXISTS buyer_orders(text);
CREATE FUNCTION buyer_orders(p_token_hash text)
RETURNS TABLE (
    id uuid, business_name text, billing_period text, scale_tier text,
    users_count int, branches_count int, service_ids text[], vertical_id text,
    amount_cents int, status text, created_at timestamptz, paid_at timestamptz
)
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
    SELECT o.id, o.business_name, o.billing_period, o.scale_tier,
           o.users_count, o.branches_count, o.service_ids, o.vertical_id,
           o.amount_cents, o.status, o.created_at, o.paid_at
      FROM billing_orders o
      JOIN buyer_sessions s ON s.email = o.email
     WHERE s.token_hash = p_token_hash AND s.expires_at > now()
       AND o.status IN ('provisioned', 'pending')
     ORDER BY o.created_at DESC
     LIMIT 50;
$$;
GRANT EXECUTE ON FUNCTION buyer_orders(text) TO omniserv_app;
