-- 007 DOWN — Revertir RLS Policies
DO $$ DECLARE t text; BEGIN
    FOREACH t IN ARRAY ARRAY[
        'audit_logs','catalog_snapshots','sync_batches','sync_events',
        'sale_voids','sale_payments','sale_items','sales','cash_shifts',
        'customers','inventory_movements','inventory','price_lists',
        'items','categories','permissions_override','devices',
        'refresh_token_families','users','tenant_settings','tenants'
    ] LOOP
        EXECUTE format('DROP POLICY IF EXISTS tenant_isolation ON %I', t);
        EXECUTE format('ALTER TABLE %I DISABLE ROW LEVEL SECURITY', t);
        EXECUTE format('ALTER TABLE %I NO FORCE ROW LEVEL SECURITY', t);
    END LOOP;
END; $$;

REVOKE ALL ON ALL TABLES IN SCHEMA public FROM omniserv_app;
REVOKE ALL ON ALL SEQUENCES IN SCHEMA public FROM omniserv_app;
REVOKE USAGE ON SCHEMA public FROM omniserv_app;
REVOKE CONNECT ON DATABASE omniserv FROM omniserv_app;
DROP ROLE IF EXISTS omniserv_app;
