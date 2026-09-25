DROP INDEX IF EXISTS idx_refresh_families_token_hash_all;

DROP FUNCTION IF EXISTS platform_list_tenants();
DROP FUNCTION IF EXISTS auth_get_superadmin(uuid);
DROP FUNCTION IF EXISTS auth_lookup_superadmin(text);
DROP FUNCTION IF EXISTS auth_refresh_lookup(text);
DROP FUNCTION IF EXISTS auth_lookup_user(text);

GRANT SELECT, INSERT, UPDATE, DELETE ON superadmins TO omniserv_app;
GRANT SELECT, INSERT, UPDATE, DELETE ON schema_migrations TO omniserv_app;

ALTER VIEW alert_events RESET (security_invoker);

DROP POLICY IF EXISTS tenant_isolation ON tenants;
CREATE POLICY tenant_isolation ON tenants
    USING (id = current_tenant_id() OR current_tenant_id() IS NULL);
