-- Migración 023: cuenta del cliente en la web pública ("Mi cuenta").
--
-- Entrar sin contraseña: correo + código de 6 dígitos que llega por correo.
-- Igual que billing_orders, omniserv_app no tiene permisos sobre estas tablas:
-- solo las funciones SECURITY DEFINER leen y escriben. Los códigos y las
-- sesiones se guardan como hash; nunca en claro.

CREATE TABLE buyer_accounts (
    email      text        PRIMARY KEY CHECK (email = lower(email) AND length(email) <= 120),
    name       text        NOT NULL CHECK (length(name) BETWEEN 2 AND 80),
    created_at timestamptz NOT NULL DEFAULT now(),
    updated_at timestamptz NOT NULL DEFAULT now()
);

-- Un solo código vigente por correo: pedir otro reemplaza al anterior.
CREATE TABLE buyer_login_codes (
    email        text        PRIMARY KEY CHECK (email = lower(email)),
    code_hash    text        NOT NULL,
    pending_name text,
    attempts     int         NOT NULL DEFAULT 0,
    expires_at   timestamptz NOT NULL,
    created_at   timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE buyer_sessions (
    token_hash   text        PRIMARY KEY,
    email        text        NOT NULL REFERENCES buyer_accounts(email) ON DELETE CASCADE,
    expires_at   timestamptz NOT NULL,
    created_at   timestamptz NOT NULL DEFAULT now(),
    last_seen_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX buyer_sessions_email_idx ON buyer_sessions (email);

DO $$
DECLARE t text;
BEGIN
    FOREACH t IN ARRAY ARRAY['buyer_accounts', 'buyer_login_codes', 'buyer_sessions'] LOOP
        EXECUTE format('ALTER TABLE %I ENABLE ROW LEVEL SECURITY', t);
        EXECUTE format('ALTER TABLE %I FORCE ROW LEVEL SECURITY', t);
        EXECUTE format('REVOKE ALL ON %I FROM PUBLIC', t);
        EXECUTE format('REVOKE ALL ON %I FROM omniserv_app', t);
    END LOOP;
END $$;

-- ─── Pedir código ─────────────────────────────────────────────────────────────
CREATE OR REPLACE FUNCTION buyer_request_code(p_email text, p_name text, p_code_hash text, p_ttl_seconds int)
RETURNS void
LANGUAGE sql VOLATILE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
    INSERT INTO buyer_login_codes (email, code_hash, pending_name, attempts, expires_at)
    VALUES (lower(btrim(p_email)), p_code_hash, NULLIF(btrim(p_name), ''), 0,
            now() + make_interval(secs => p_ttl_seconds))
    ON CONFLICT (email) DO UPDATE
       SET code_hash = EXCLUDED.code_hash,
           pending_name = EXCLUDED.pending_name,
           attempts = 0,
           expires_at = EXCLUDED.expires_at,
           created_at = now();
$$;

-- ─── Verificar código y abrir sesión ──────────────────────────────────────────
-- Devuelve 'ok', 'invalid' o 'locked'. Máximo 5 intentos por código; un código
-- usado, vencido o bloqueado se borra. Si la cuenta no existe, se crea con el
-- nombre que se escribió (o el del último pedido, o la parte local del correo).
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

    DELETE FROM buyer_sessions WHERE email = v_email AND expires_at < now();
    INSERT INTO buyer_sessions (token_hash, email, expires_at)
    VALUES (p_token_hash, v_email, now() + make_interval(secs => p_session_seconds));
    RETURN 'ok';
END;
$$;

-- ─── Sesión ───────────────────────────────────────────────────────────────────
CREATE OR REPLACE FUNCTION buyer_session(p_token_hash text)
RETURNS TABLE (email text, name text, created_at timestamptz)
LANGUAGE plpgsql VOLATILE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
BEGIN
    UPDATE buyer_sessions s SET last_seen_at = now()
     WHERE s.token_hash = p_token_hash AND s.expires_at > now();
    RETURN QUERY
        SELECT a.email, a.name, a.created_at
          FROM buyer_sessions s JOIN buyer_accounts a ON a.email = s.email
         WHERE s.token_hash = p_token_hash AND s.expires_at > now();
END;
$$;

CREATE OR REPLACE FUNCTION buyer_logout(p_token_hash text, p_all boolean)
RETURNS void
LANGUAGE plpgsql VOLATILE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE v_email text;
BEGIN
    SELECT email INTO v_email FROM buyer_sessions WHERE token_hash = p_token_hash;
    IF v_email IS NULL THEN RETURN; END IF;
    IF p_all THEN
        DELETE FROM buyer_sessions WHERE email = v_email;
    ELSE
        DELETE FROM buyer_sessions WHERE token_hash = p_token_hash;
    END IF;
END;
$$;

CREATE OR REPLACE FUNCTION buyer_update_name(p_token_hash text, p_name text)
RETURNS boolean
LANGUAGE sql VOLATILE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
    WITH s AS (
        SELECT email FROM buyer_sessions WHERE token_hash = p_token_hash AND expires_at > now()
    ), u AS (
        UPDATE buyer_accounts a SET name = btrim(p_name), updated_at = now()
          FROM s WHERE a.email = s.email
        RETURNING 1
    )
    SELECT EXISTS (SELECT 1 FROM u);
$$;

-- Pedidos del correo de la sesión: pagados y pendientes (sin secretos ni claims).
CREATE OR REPLACE FUNCTION buyer_orders(p_token_hash text)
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

GRANT EXECUTE ON FUNCTION buyer_request_code(text, text, text, int) TO omniserv_app;
GRANT EXECUTE ON FUNCTION buyer_verify_code(text, text, text, int) TO omniserv_app;
GRANT EXECUTE ON FUNCTION buyer_session(text) TO omniserv_app;
GRANT EXECUTE ON FUNCTION buyer_logout(text, boolean) TO omniserv_app;
GRANT EXECUTE ON FUNCTION buyer_update_name(text, text) TO omniserv_app;
GRANT EXECUTE ON FUNCTION buyer_orders(text) TO omniserv_app;
