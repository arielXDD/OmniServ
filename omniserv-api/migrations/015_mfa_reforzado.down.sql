DROP FUNCTION IF EXISTS auth_superadmin_store_mfa_secret(uuid, text);
DROP FUNCTION IF EXISTS auth_superadmin_activate_mfa(uuid);
DROP FUNCTION IF EXISTS auth_superadmin_set_pending_mfa(uuid, text);
DROP FUNCTION IF EXISTS auth_superadmin_mfa_state(uuid);

ALTER TABLE superadmins DROP COLUMN IF EXISTS mfa_pending_secret;
ALTER TABLE users       DROP COLUMN IF EXISTS mfa_pending_secret;
