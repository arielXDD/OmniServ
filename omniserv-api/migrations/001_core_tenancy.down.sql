-- 001 DOWN — Revertir Core Tenancy
DROP TRIGGER IF EXISTS trg_tenant_settings_updated_at ON tenant_settings;
DROP TRIGGER IF EXISTS trg_tenants_updated_at ON tenants;
DROP FUNCTION IF EXISTS set_updated_at();
DROP TABLE IF EXISTS tenant_settings;
DROP TABLE IF EXISTS tenants;
DROP FUNCTION IF EXISTS current_tenant_id();
DROP FUNCTION IF EXISTS uuid_generate_v7();
DROP EXTENSION IF EXISTS pg_trgm;
DROP EXTENSION IF EXISTS pgcrypto;
