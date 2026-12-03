DROP FUNCTION IF EXISTS buyer_orders(text);
DROP FUNCTION IF EXISTS buyer_update_name(text, text);
DROP FUNCTION IF EXISTS buyer_logout(text, boolean);
DROP FUNCTION IF EXISTS buyer_session(text);
DROP FUNCTION IF EXISTS buyer_verify_code(text, text, text, int);
DROP FUNCTION IF EXISTS buyer_request_code(text, text, text, int);
DROP TABLE IF EXISTS buyer_sessions;
DROP TABLE IF EXISTS buyer_login_codes;
DROP TABLE IF EXISTS buyer_accounts;
