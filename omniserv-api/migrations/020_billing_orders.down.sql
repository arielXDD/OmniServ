DROP FUNCTION IF EXISTS billing_load_order(uuid);
DROP FUNCTION IF EXISTS billing_reveal(uuid, text);
DROP FUNCTION IF EXISTS billing_provision(uuid, text, int, text, text, text, text, text[], text, bytea);
DROP FUNCTION IF EXISTS billing_attach_preference(uuid, text);
DROP FUNCTION IF EXISTS billing_create_order(text, text, text, text, text, text, int, int, text[], text, int, text);
DROP TABLE IF EXISTS billing_orders;
