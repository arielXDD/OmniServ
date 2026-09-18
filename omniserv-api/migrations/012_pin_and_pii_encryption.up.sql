-- ─── 012: PIN cajero + PII cifrada con pgcrypto ───────────────────────────────
-- Requerimientos: 3.2 PIN cajero, 3.5 PII cifrada / SQLCipher

-- Habilitar la extensión pgcrypto (una vez por base de datos)
CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- ─── 1. PIN de cajero en dispositivos ────────────────────────────────────────
-- El PIN se guarda como bcrypt hash (desde el backend Go).
-- Nunca se almacena el PIN en texto plano.
ALTER TABLE devices
    ADD COLUMN IF NOT EXISTS pin_hash    TEXT        DEFAULT NULL,
    ADD COLUMN IF NOT EXISTS pin_set_at  TIMESTAMPTZ DEFAULT NULL;

COMMENT ON COLUMN devices.pin_hash   IS 'bcrypt hash del PIN de unlock local (4-8 dígitos). NULL = sin PIN.';
COMMENT ON COLUMN devices.pin_set_at IS 'Fecha en que se configuró o actualizó el PIN. Expira a los 90 días.';

-- ─── 2. PII cifrada: números de contacto y email extra en CRM ────────────────
-- Se cifra con la función pgcrypto.pgp_sym_encrypt usando una clave derivada
-- del secreto APP_ENCRYPT_KEY (se pasa como parámetro en el SET LOCAL de cada
-- transacción mediante app.encrypt_key).
--
-- Columnas: phone_enc, email_enc almacenan el cyphertext.
-- Las columnas originales phone, email se mantienen para índices y búsqueda parcial.
-- En producción se puede desactivar las columnas en texto plano una vez migrado.

ALTER TABLE customers
    ADD COLUMN IF NOT EXISTS phone_enc  BYTEA DEFAULT NULL,
    ADD COLUMN IF NOT EXISTS email_enc  BYTEA DEFAULT NULL;

COMMENT ON COLUMN customers.phone_enc IS 'Teléfono cifrado con pgp_sym_encrypt. Descifrar con pgp_sym_decrypt(phone_enc, current_setting(''app.encrypt_key'')).';
COMMENT ON COLUMN customers.email_enc IS 'Email cifrado con pgp_sym_encrypt. Clave vía SET LOCAL app.encrypt_key.';

-- ─── 3. Función helper: encrypt_pii / decrypt_pii ─────────────────────────────
-- Wrapper seguro que lee la clave del setting de sesión para no exponerla en logs.

CREATE OR REPLACE FUNCTION encrypt_pii(plaintext TEXT)
RETURNS BYTEA
LANGUAGE sql
SECURITY INVOKER
AS $$
    SELECT pgp_sym_encrypt(
        plaintext,
        current_setting('app.encrypt_key', true),
        'compress-algo=1, cipher-algo=aes256'
    )::BYTEA
$$;

CREATE OR REPLACE FUNCTION decrypt_pii(ciphertext BYTEA)
RETURNS TEXT
LANGUAGE sql
SECURITY INVOKER
AS $$
    SELECT pgp_sym_decrypt(
        ciphertext::BYTEA,
        current_setting('app.encrypt_key', true)
    )
$$;

COMMENT ON FUNCTION encrypt_pii IS 'Cifra PII con AES-256 via pgcrypto. Requiere SET LOCAL app.encrypt_key.';
COMMENT ON FUNCTION decrypt_pii IS 'Descifra PII. Requiere SET LOCAL app.encrypt_key con la clave correcta.';

-- ─── 4. Tabla sensitive_data: datos médicos / sensibles por tenant ────────────
-- Requerimiento 3.5: Permiso medical.read / sensitive
-- Datos sensibles de alto riesgo van a una tabla separada con:
--   a) RLS forzado
--   b) Todo cifrado a nivel columna
--   c) Acceso solo con rol DB específico o permiso en JWT (mods: medical)
CREATE TABLE IF NOT EXISTS sensitive_data (
    id          UUID        NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
    tenant_id   UUID        NOT NULL REFERENCES tenants(id) ON DELETE CASCADE,
    entity_type TEXT        NOT NULL,   -- 'customer', 'appointment', etc.
    entity_id   UUID        NOT NULL,
    key         TEXT        NOT NULL,   -- nombre del campo sensible
    value_enc   BYTEA       NOT NULL,   -- cifrado con encrypt_pii()
    created_by  UUID,
    created_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at  TIMESTAMPTZ NOT NULL DEFAULT now()
);

ALTER TABLE sensitive_data ENABLE ROW LEVEL SECURITY;
ALTER TABLE sensitive_data FORCE ROW LEVEL SECURITY;

-- Solo el tenant propietario puede ver sus datos sensibles
CREATE POLICY sensitive_data_tenant_isolation ON sensitive_data
    USING (tenant_id = (current_setting('app.tenant_id', true))::UUID);

-- Índice para búsqueda por entidad
CREATE INDEX IF NOT EXISTS idx_sensitive_data_entity
    ON sensitive_data (tenant_id, entity_type, entity_id);

COMMENT ON TABLE sensitive_data IS 'Almacén de PII sensible cifrada (medical.read). Todo value_enc usa encrypt_pii().';
