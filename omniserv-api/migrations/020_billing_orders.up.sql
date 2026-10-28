-- Migración 020: pedidos de contratación (Mercado Pago) y alta del negocio.
--
-- El checkout es público: todavía no hay tenant. La tabla no tiene política para
-- omniserv_app; solo estas funciones SECURITY DEFINER (dueño: usuario de
-- migraciones) leen y escriben. El rol de la API no puede listar pedidos ajenos.

CREATE TABLE billing_orders (
    id               uuid        NOT NULL DEFAULT uuid_generate_v7() PRIMARY KEY,
    email            text        NOT NULL,
    owner_name       text        NOT NULL,
    business_name    text        NOT NULL,
    slug             text        NOT NULL,
    billing_period   text        NOT NULL CHECK (billing_period IN ('monthly', 'annual')),
    scale_tier       text        NOT NULL,
    users_count      int         NOT NULL CHECK (users_count BETWEEN 1 AND 200),
    branches_count   int         NOT NULL CHECK (branches_count BETWEEN 1 AND 50),
    service_ids      text[]      NOT NULL DEFAULT '{}',
    vertical_id      text,
    amount_cents     int         NOT NULL CHECK (amount_cents > 0),
    currency         char(3)     NOT NULL DEFAULT 'MXN',
    status           text        NOT NULL DEFAULT 'pending'
                     CHECK (status IN ('pending', 'provisioned', 'rejected')),
    mp_preference_id text,
    mp_payment_id    text,
    claim_hash       text        NOT NULL,
    secret_blob      bytea,
    tenant_id        uuid        REFERENCES tenants(id),
    created_at       timestamptz NOT NULL DEFAULT now(),
    paid_at          timestamptz,
    revealed_at      timestamptz
);

CREATE UNIQUE INDEX billing_orders_payment_uidx
    ON billing_orders (mp_payment_id)
    WHERE mp_payment_id IS NOT NULL;

ALTER TABLE billing_orders ENABLE ROW LEVEL SECURITY;
ALTER TABLE billing_orders FORCE ROW LEVEL SECURITY;
REVOKE ALL ON billing_orders FROM PUBLIC;
REVOKE ALL ON billing_orders FROM omniserv_app;

-- ─── Crear el pedido (el monto ya lo calculó el servidor) ────────────────────
CREATE OR REPLACE FUNCTION billing_create_order(
    p_email text,
    p_owner_name text,
    p_business_name text,
    p_slug text,
    p_billing_period text,
    p_scale_tier text,
    p_users int,
    p_branches int,
    p_service_ids text[],
    p_vertical_id text,
    p_amount_cents int,
    p_claim_hash text
) RETURNS uuid
LANGUAGE plpgsql VOLATILE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_id uuid;
BEGIN
    INSERT INTO billing_orders (
        email, owner_name, business_name, slug, billing_period, scale_tier,
        users_count, branches_count, service_ids, vertical_id, amount_cents, claim_hash
    ) VALUES (
        lower(btrim(p_email)), btrim(p_owner_name), btrim(p_business_name), p_slug,
        p_billing_period, p_scale_tier, p_users, p_branches,
        COALESCE(p_service_ids, '{}'), NULLIF(btrim(p_vertical_id), ''),
        p_amount_cents, p_claim_hash
    )
    RETURNING id INTO v_id;
    RETURN v_id;
END;
$$;

CREATE OR REPLACE FUNCTION billing_attach_preference(p_order_id uuid, p_preference text)
RETURNS void
LANGUAGE sql VOLATILE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
    UPDATE billing_orders
       SET mp_preference_id = p_preference
     WHERE id = p_order_id AND status = 'pending';
$$;

-- Alta del negocio. Idempotente: el mismo pago no crea dos tenants.
-- Si el monto no coincide con el pedido, lo rechaza y no crea nada.
CREATE OR REPLACE FUNCTION billing_provision(
    p_order_id uuid,
    p_payment_id text,
    p_amount_cents int,
    p_password_hash text,
    p_code_hash text,
    p_code_hint text,
    p_template text,
    p_modules text[],
    p_plan text,
    p_secret bytea
) RETURNS TABLE (tenant_id uuid, created boolean)
LANGUAGE plpgsql VOLATILE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
    o billing_orders%ROWTYPE;
    v_tenant uuid;
    v_slug text;
    i int;
BEGIN
    SELECT * INTO o FROM billing_orders WHERE id = p_order_id FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'order_not_found' USING ERRCODE = 'P0002';
    END IF;

    IF o.status = 'provisioned' THEN
        tenant_id := o.tenant_id;
        created := false;
        RETURN NEXT;
        RETURN;
    END IF;

    IF o.status = 'rejected' THEN
        RAISE EXCEPTION 'order_rejected' USING ERRCODE = '22023';
    END IF;

    IF o.amount_cents <> p_amount_cents THEN
        UPDATE billing_orders SET status = 'rejected' WHERE id = o.id;
        RAISE EXCEPTION 'amount_mismatch' USING ERRCODE = '22023';
    END IF;

    IF p_payment_id IS NULL OR btrim(p_payment_id) = '' THEN
        RAISE EXCEPTION 'payment_required' USING ERRCODE = '22023';
    END IF;

    v_slug := o.slug;
    FOR i IN 0..30 LOOP
        BEGIN
            INSERT INTO tenants (slug, name, plan, modules, status)
            VALUES (v_slug, o.business_name, p_plan, p_modules, 'active')
            RETURNING id INTO v_tenant;
            EXIT;
        EXCEPTION WHEN unique_violation THEN
            v_slug := left(o.slug, 36) || '-' || (i + 2);
            v_tenant := NULL;
        END;
    END LOOP;

    IF v_tenant IS NULL THEN
        RAISE EXCEPTION 'slug_agotado' USING ERRCODE = '23505';
    END IF;

    INSERT INTO tenant_settings (tenant_id, branding)
    VALUES (
        v_tenant,
        jsonb_build_object(
            'brand_name', o.business_name,
            'services', to_jsonb(o.service_ids),
            'scale', o.scale_tier,
            'users', o.users_count,
            'branches', o.branches_count,
            'vertical', o.vertical_id,
            'billing', o.billing_period
        )
    );

    INSERT INTO users (tenant_id, email, password_hash, full_name, role, status, email_verified)
    VALUES (v_tenant, o.email, p_password_hash, o.owner_name, 'owner', 'active', false);

    INSERT INTO activation_codes (
        tenant_id, code_hash, code_hint, template, modules, max_devices, expires_at
    ) VALUES (
        v_tenant, p_code_hash, p_code_hint, p_template, p_modules,
        LEAST(GREATEST(o.users_count, 1), 50),
        now() + interval '365 days'
    );

    UPDATE billing_orders
       SET status = 'provisioned',
           mp_payment_id = p_payment_id,
           tenant_id = v_tenant,
           slug = v_slug,
           secret_blob = p_secret,
           paid_at = now()
     WHERE id = o.id;

    tenant_id := v_tenant;
    created := true;
    RETURN NEXT;
END;
$$;

-- Devuelve el estado si el claim coincide. El secreto sale una sola vez.
CREATE OR REPLACE FUNCTION billing_reveal(p_order_id uuid, p_claim_hash text)
RETURNS TABLE (
    status text,
    business_name text,
    email text,
    amount_cents int,
    secret_blob bytea,
    fresh boolean
)
LANGUAGE plpgsql VOLATILE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
    o billing_orders%ROWTYPE;
BEGIN
    SELECT * INTO o FROM billing_orders WHERE id = p_order_id FOR UPDATE;
    IF NOT FOUND OR o.claim_hash IS DISTINCT FROM p_claim_hash THEN
        RETURN;
    END IF;

    status := o.status;
    business_name := o.business_name;
    email := o.email;
    amount_cents := o.amount_cents;
    fresh := false;
    secret_blob := NULL;

    IF o.status = 'provisioned' AND o.revealed_at IS NULL AND o.secret_blob IS NOT NULL THEN
        secret_blob := o.secret_blob;
        fresh := true;
        UPDATE billing_orders
           SET revealed_at = now(), secret_blob = NULL
         WHERE id = o.id;
    END IF;

    RETURN NEXT;
END;
$$;

REVOKE ALL ON FUNCTION billing_create_order(text, text, text, text, text, text, int, int, text[], text, int, text) FROM PUBLIC;
REVOKE ALL ON FUNCTION billing_attach_preference(uuid, text) FROM PUBLIC;
REVOKE ALL ON FUNCTION billing_provision(uuid, text, int, text, text, text, text, text[], text, bytea) FROM PUBLIC;
-- Lectura del pedido para el webhook (sin secreto ni claim).
CREATE OR REPLACE FUNCTION billing_load_order(p_order_id uuid)
RETURNS TABLE (
    email text,
    owner_name text,
    business_name text,
    billing_period text,
    scale_tier text,
    users_count int,
    branches_count int,
    service_ids text[],
    vertical_id text,
    amount_cents int,
    status text,
    claim_hash text
)
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
    SELECT email, owner_name, business_name, billing_period, scale_tier,
           users_count, branches_count, service_ids, vertical_id, amount_cents, status, claim_hash
    FROM billing_orders
    WHERE id = p_order_id;
$$;

REVOKE ALL ON FUNCTION billing_reveal(uuid, text) FROM PUBLIC;
REVOKE ALL ON FUNCTION billing_load_order(uuid) FROM PUBLIC;

GRANT EXECUTE ON FUNCTION billing_create_order(text, text, text, text, text, text, int, int, text[], text, int, text) TO omniserv_app;
GRANT EXECUTE ON FUNCTION billing_attach_preference(uuid, text) TO omniserv_app;
GRANT EXECUTE ON FUNCTION billing_provision(uuid, text, int, text, text, text, text, text[], text, bytea) TO omniserv_app;
GRANT EXECUTE ON FUNCTION billing_reveal(uuid, text) TO omniserv_app;
GRANT EXECUTE ON FUNCTION billing_load_order(uuid) TO omniserv_app;
