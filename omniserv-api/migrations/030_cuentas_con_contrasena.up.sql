-- Flujo del negocio (2026-12-07):
--   1. La persona crea su cuenta del sitio ("Mi cuenta") con correo y contraseña (verifica el
--      correo con un código una vez) y después entra con correo y contraseña.
--   2. Al pagar crea la cuenta del NEGOCIO: otro correo, nombre y contraseña que ella elige.
--      El pedido queda ligado a la cuenta del sitio que lo compró (buyer_email), aunque el
--      correo del negocio sea distinto.
--   3. La clave de activación arranca el punto de venta; luego se entra con PIN.

-- ─── Cuenta del sitio con contraseña ──────────────────────────────────────────
ALTER TABLE buyer_accounts
    ADD COLUMN IF NOT EXISTS password_hash   text,
    ADD COLUMN IF NOT EXISTS failed_attempts int NOT NULL DEFAULT 0,
    ADD COLUMN IF NOT EXISTS locked_until    timestamptz;

-- Contraseña elegida al registrarse o al recuperar el acceso: se aplica al verificar el código.
ALTER TABLE buyer_login_codes
    ADD COLUMN IF NOT EXISTS pending_password_hash text;

-- ─── Pedido: quién lo compró y la contraseña del negocio ──────────────────────
ALTER TABLE billing_orders
    ADD COLUMN IF NOT EXISTS buyer_email         text,
    ADD COLUMN IF NOT EXISTS owner_password_hash text;

UPDATE billing_orders SET buyer_email = email WHERE buyer_email IS NULL;
CREATE INDEX IF NOT EXISTS idx_billing_orders_buyer ON billing_orders (buyer_email, created_at DESC);

-- Pedir código (registro, recuperar contraseña o entrar con código). p_password_hash es NULL
-- cuando solo se quiere entrar.
CREATE OR REPLACE FUNCTION buyer_request_code_pw(p_email text, p_name text, p_code_hash text, p_ttl_seconds int, p_password_hash text)
RETURNS void
LANGUAGE plpgsql VOLATILE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
BEGIN
    PERFORM buyer_request_code(p_email, p_name, p_code_hash, p_ttl_seconds);
    UPDATE buyer_login_codes SET pending_password_hash = p_password_hash
     WHERE email = lower(btrim(p_email));
END;
$$;

-- Verificar el código: además de abrir la sesión, aplica la contraseña pendiente.
CREATE OR REPLACE FUNCTION buyer_verify_code(p_email text, p_code_hash text, p_token_hash text, p_session_seconds int)
RETURNS text
LANGUAGE plpgsql VOLATILE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_email text := lower(btrim(p_email));
    c buyer_login_codes%ROWTYPE;
    v_name text;
BEGIN
    SELECT * INTO c FROM buyer_login_codes WHERE email = v_email FOR UPDATE;
    IF NOT FOUND THEN
        RETURN 'invalid';
    END IF;
    IF c.expires_at < now() THEN
        DELETE FROM buyer_login_codes WHERE email = v_email;
        RETURN 'invalid';
    END IF;
    IF c.code_hash <> p_code_hash THEN
        IF c.attempts + 1 >= 5 THEN
            DELETE FROM buyer_login_codes WHERE email = v_email;
            RETURN 'locked';
        END IF;
        UPDATE buyer_login_codes SET attempts = attempts + 1 WHERE email = v_email;
        RETURN 'invalid';
    END IF;

    DELETE FROM buyer_login_codes WHERE email = v_email;
    v_name := COALESCE(
        c.pending_name,
        (SELECT owner_name FROM billing_orders WHERE email = v_email ORDER BY created_at DESC LIMIT 1),
        split_part(v_email, '@', 1)
    );
    IF length(v_name) < 2 THEN v_name := v_name || ' cliente'; END IF;
    INSERT INTO buyer_accounts (email, name) VALUES (v_email, left(v_name, 80))
    ON CONFLICT (email) DO NOTHING;

    IF c.pending_password_hash IS NOT NULL THEN
        UPDATE buyer_accounts
           SET password_hash = c.pending_password_hash, failed_attempts = 0, locked_until = NULL, updated_at = now()
         WHERE email = v_email;
        -- Contraseña nueva: se cierran las demás sesiones.
        DELETE FROM buyer_sessions WHERE email = v_email;
    END IF;

    DELETE FROM buyer_sessions WHERE email = v_email AND expires_at < now();
    INSERT INTO buyer_sessions (token_hash, email, expires_at)
    VALUES (p_token_hash, v_email, now() + make_interval(secs => p_session_seconds));
    RETURN 'ok';
END;
$$;

-- Leer el hash para comparar con bcrypt en la API (no se compara en SQL).
CREATE OR REPLACE FUNCTION buyer_password_get(p_email text)
RETURNS TABLE (password_hash text, locked_until timestamptz)
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
    SELECT a.password_hash, a.locked_until FROM buyer_accounts a WHERE a.email = lower(btrim(p_email));
$$;

-- Contraseña equivocada: al 5.º intento la cuenta se bloquea 15 minutos.
CREATE OR REPLACE FUNCTION buyer_password_failed(p_email text)
RETURNS void
LANGUAGE sql VOLATILE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
    UPDATE buyer_accounts
       SET failed_attempts = CASE WHEN failed_attempts + 1 >= 5 THEN 0 ELSE failed_attempts + 1 END,
           locked_until    = CASE WHEN failed_attempts + 1 >= 5 THEN now() + interval '15 minutes' ELSE locked_until END
     WHERE email = lower(btrim(p_email));
$$;

-- Contraseña correcta (ya comparada en la API): abre la sesión.
CREATE OR REPLACE FUNCTION buyer_password_login(p_email text, p_token_hash text, p_session_seconds int)
RETURNS void
LANGUAGE plpgsql VOLATILE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_email text := lower(btrim(p_email));
BEGIN
    UPDATE buyer_accounts SET failed_attempts = 0, locked_until = NULL WHERE email = v_email;
    DELETE FROM buyer_sessions WHERE email = v_email AND expires_at < now();
    INSERT INTO buyer_sessions (token_hash, email, expires_at)
    VALUES (p_token_hash, v_email, now() + make_interval(secs => p_session_seconds));
END;
$$;

-- ¿La cuenta de la sesión ya tiene contraseña? (las cuentas viejas entraban solo con código)
CREATE OR REPLACE FUNCTION buyer_has_password(p_token_hash text)
RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
    SELECT a.password_hash IS NOT NULL
      FROM buyer_sessions s JOIN buyer_accounts a ON a.email = s.email
     WHERE s.token_hash = p_token_hash AND s.expires_at > now();
$$;

-- Pedido pagado desde "Mi cuenta": liga la cuenta del sitio y guarda la contraseña del negocio.
CREATE OR REPLACE FUNCTION billing_set_order_owner(p_order_id uuid, p_buyer_email text, p_owner_password_hash text)
RETURNS void
LANGUAGE sql VOLATILE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
    UPDATE billing_orders
       SET buyer_email = lower(btrim(p_buyer_email)), owner_password_hash = p_owner_password_hash
     WHERE id = p_order_id AND status = 'pending';
$$;

-- Contraseña elegida para el dueño del negocio (NULL si el pedido es de antes).
CREATE OR REPLACE FUNCTION billing_owner_password(p_order_id uuid)
RETURNS text
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
    SELECT owner_password_hash FROM billing_orders WHERE id = p_order_id;
$$;

-- "Mi cuenta" lista los negocios que compró la cuenta (aunque el correo del negocio sea otro).
DROP FUNCTION buyer_orders(text);
CREATE FUNCTION buyer_orders(p_token_hash text)
RETURNS TABLE (
    id uuid, business_name text, billing_period text, scale_tier text,
    users_count int, branches_count int, service_ids text[], vertical_id text,
    amount_cents int, status text, created_at timestamptz, paid_at timestamptz, slug text,
    owner_email text
)
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
    SELECT o.id, o.business_name, o.billing_period, o.scale_tier,
           o.users_count, o.branches_count, o.service_ids, o.vertical_id,
           o.amount_cents, o.status, o.created_at, o.paid_at, t.slug, o.email
      FROM billing_orders o
      JOIN buyer_sessions s ON s.email = COALESCE(o.buyer_email, o.email)
      LEFT JOIN tenants t ON t.id = o.tenant_id
     WHERE s.token_hash = p_token_hash AND s.expires_at > now()
       AND o.status IN ('provisioned', 'pending')
     ORDER BY o.created_at DESC
     LIMIT 50;
$$;

-- Clave nueva desde "Mi cuenta": el pedido se busca por quien lo compró.
CREATE OR REPLACE FUNCTION buyer_new_activation_code(
    p_token_hash text,
    p_order_id   uuid,
    p_code_hash  text,
    p_code_hint  text
) RETURNS TABLE (status text, seats int, used int)
LANGUAGE plpgsql VOLATILE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_tenant uuid;
    c        record;
    v_free   int;
BEGIN
    SELECT o.tenant_id INTO v_tenant
      FROM billing_orders o
      JOIN buyer_sessions s ON s.email = COALESCE(o.buyer_email, o.email)
     WHERE s.token_hash = p_token_hash AND s.expires_at > now()
       AND o.id = p_order_id AND o.status = 'provisioned' AND o.tenant_id IS NOT NULL;
    IF v_tenant IS NULL THEN
        status := 'not_found'; seats := 0; used := 0;
        RETURN NEXT; RETURN;
    END IF;

    SELECT ac.id, ac.template, ac.modules, ac.max_devices, ac.used_devices INTO c
      FROM activation_codes ac
     WHERE ac.tenant_id = v_tenant AND ac.created_by IS NULL AND ac.revoked_at IS NULL
     ORDER BY ac.created_at DESC
     LIMIT 1
     FOR UPDATE;
    IF c.id IS NULL THEN
        status := 'not_found'; seats := 0; used := 0;
        RETURN NEXT; RETURN;
    END IF;

    v_free := c.max_devices - c.used_devices;
    IF v_free <= 0 THEN
        status := 'full'; seats := c.max_devices; used := c.used_devices;
        RETURN NEXT; RETURN;
    END IF;

    UPDATE activation_codes SET revoked_at = now() WHERE id = c.id;
    INSERT INTO activation_codes (tenant_id, code_hash, code_hint, template, modules, max_devices, expires_at)
    VALUES (v_tenant, p_code_hash, p_code_hint, c.template, c.modules, v_free, now() + interval '365 days');

    INSERT INTO audit_logs (tenant_id, actor_type, action, resource_type, metadata, severity)
    VALUES (v_tenant, 'system', 'activation.code_reissued_from_account', 'activation_code',
            jsonb_build_object('free_seats', v_free), 'warning');

    status := 'ok'; seats := v_free; used := 0;
    RETURN NEXT;
END;
$$;

REVOKE ALL ON FUNCTION buyer_request_code_pw(text, text, text, int, text) FROM PUBLIC;
REVOKE ALL ON FUNCTION buyer_password_get(text) FROM PUBLIC;
REVOKE ALL ON FUNCTION buyer_password_failed(text) FROM PUBLIC;
REVOKE ALL ON FUNCTION buyer_password_login(text, text, int) FROM PUBLIC;
REVOKE ALL ON FUNCTION buyer_has_password(text) FROM PUBLIC;
REVOKE ALL ON FUNCTION billing_set_order_owner(uuid, text, text) FROM PUBLIC;
REVOKE ALL ON FUNCTION billing_owner_password(uuid) FROM PUBLIC;
REVOKE ALL ON FUNCTION buyer_orders(text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION buyer_request_code_pw(text, text, text, int, text) TO omniserv_app;
GRANT EXECUTE ON FUNCTION buyer_password_get(text) TO omniserv_app;
GRANT EXECUTE ON FUNCTION buyer_password_failed(text) TO omniserv_app;
GRANT EXECUTE ON FUNCTION buyer_password_login(text, text, int) TO omniserv_app;
GRANT EXECUTE ON FUNCTION buyer_has_password(text) TO omniserv_app;
GRANT EXECUTE ON FUNCTION billing_set_order_owner(uuid, text, text) TO omniserv_app;
GRANT EXECUTE ON FUNCTION billing_owner_password(uuid) TO omniserv_app;
GRANT EXECUTE ON FUNCTION buyer_orders(text) TO omniserv_app;
