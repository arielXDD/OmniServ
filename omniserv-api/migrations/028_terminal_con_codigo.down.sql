ALTER TABLE devices
    DROP COLUMN IF EXISTS activation_code_id,
    DROP COLUMN IF EXISTS terminal_secret_hash;
