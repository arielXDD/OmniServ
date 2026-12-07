-- Migración 027: entrar al punto de venta con un código al correo (D.35).
--
-- La contraseña temporal del dueño se muestra una sola vez al pagar; si se pierde, no había
-- forma de entrar. Ahora el POS (navegador y .exe) y "¿Olvidaste tu contraseña?" mandan un
-- código de 6 dígitos al correo del usuario. Es una tabla distinta a la de "Mi cuenta"
-- (buyer_login_codes): un código de un acceso no sirve en el otro.
--
-- Mismas reglas que "Mi cuenta": vence en 10 minutos, sirve una vez y se borra al quinto
-- intento fallido. Solo se guarda el HMAC del código (con la llave de la API).

CREATE TABLE auth_login_codes (
    email      text        PRIMARY KEY CHECK (email = lower(email)),
    code_hash  text        NOT NULL,
    attempts   int         NOT NULL DEFAULT 0,
    expires_at timestamptz NOT NULL,
    created_at timestamptz NOT NULL DEFAULT now()
);

-- Solo se usa por las funciones de abajo (SECURITY DEFINER), nunca directo desde la API.
ALTER TABLE auth_login_codes ENABLE ROW LEVEL SECURITY;
ALTER TABLE auth_login_codes FORCE ROW LEVEL SECURITY;
REVOKE ALL ON auth_login_codes FROM PUBLIC;
REVOKE ALL ON auth_login_codes FROM omniserv_app;

CREATE OR REPLACE FUNCTION auth_request_code(p_email text, p_code_hash text, p_ttl_seconds int)
RETURNS void
LANGUAGE sql VOLATILE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
    DELETE FROM auth_login_codes WHERE expires_at < now();
    INSERT INTO auth_login_codes (email, code_hash, attempts, expires_at)
    VALUES (lower(btrim(p_email)), p_code_hash, 0, now() + make_interval(secs => p_ttl_seconds))
    ON CONFLICT (email) DO UPDATE
       SET code_hash = EXCLUDED.code_hash, attempts = 0,
           expires_at = EXCLUDED.expires_at, created_at = now();
$$;

-- 'ok' (y el código se borra), 'invalid' o 'locked' (quinto intento fallido).
CREATE OR REPLACE FUNCTION auth_consume_code(p_email text, p_code_hash text)
RETURNS text
LANGUAGE plpgsql VOLATILE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_email text := lower(btrim(p_email));
    c auth_login_codes%ROWTYPE;
BEGIN
    SELECT * INTO c FROM auth_login_codes WHERE email = v_email FOR UPDATE;
    IF NOT FOUND THEN
        RETURN 'invalid';
    END IF;
    IF c.expires_at < now() THEN
        DELETE FROM auth_login_codes WHERE email = v_email;
        RETURN 'invalid';
    END IF;
    IF c.code_hash <> p_code_hash THEN
        IF c.attempts + 1 >= 5 THEN
            DELETE FROM auth_login_codes WHERE email = v_email;
            RETURN 'locked';
        END IF;
        UPDATE auth_login_codes SET attempts = attempts + 1 WHERE email = v_email;
        RETURN 'invalid';
    END IF;
    DELETE FROM auth_login_codes WHERE email = v_email;
    RETURN 'ok';
END;
$$;

REVOKE ALL ON FUNCTION auth_request_code(text, text, int) FROM PUBLIC;
REVOKE ALL ON FUNCTION auth_consume_code(text, text)      FROM PUBLIC;
GRANT EXECUTE ON FUNCTION auth_request_code(text, text, int) TO omniserv_app;
GRANT EXECUTE ON FUNCTION auth_consume_code(text, text)      TO omniserv_app;
