-- ─── 012 DOWN: revertir PIN cajero + PII encryption ──────────────────────────
DROP TABLE IF EXISTS sensitive_data;
DROP FUNCTION IF EXISTS decrypt_pii(BYTEA);
DROP FUNCTION IF EXISTS encrypt_pii(TEXT);

ALTER TABLE customers
    DROP COLUMN IF EXISTS email_enc,
    DROP COLUMN IF EXISTS phone_enc;

ALTER TABLE devices
    DROP COLUMN IF EXISTS pin_set_at,
    DROP COLUMN IF EXISTS pin_hash;
