DROP FUNCTION IF EXISTS buyer_request_code_pw(text, text, text, int, text);
DROP FUNCTION IF EXISTS buyer_password_get(text);
DROP FUNCTION IF EXISTS buyer_password_failed(text);
DROP FUNCTION IF EXISTS buyer_password_login(text, text, int);
DROP FUNCTION IF EXISTS buyer_has_password(text);
DROP FUNCTION IF EXISTS billing_set_order_owner(uuid, text, text);
DROP FUNCTION IF EXISTS billing_owner_password(uuid);
-- buyer_orders y buyer_verify_code vuelven a las versiones de 024 y 023 (reaplicar esas migraciones).
DROP INDEX IF EXISTS idx_billing_orders_buyer;
ALTER TABLE billing_orders DROP COLUMN IF EXISTS buyer_email, DROP COLUMN IF EXISTS owner_password_hash;
ALTER TABLE buyer_login_codes DROP COLUMN IF EXISTS pending_password_hash;
ALTER TABLE buyer_accounts DROP COLUMN IF EXISTS password_hash, DROP COLUMN IF EXISTS failed_attempts, DROP COLUMN IF EXISTS locked_until;
