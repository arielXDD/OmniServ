-- ============================================================
-- 011 — Rol de base de datos de aplicación (Principle of Least Privilege)
-- ============================================================

-- Crear el rol de base de datos 'omniserv_app' para la aplicación si no existe
DO $$
BEGIN
    IF NOT EXISTS (SELECT FROM pg_roles WHERE rolname = 'omniserv_app') THEN
        -- Sin contraseña: se asigna con `go run ./cmd/provision` desde DB_APP_PASSWORD (F2.1).
        CREATE ROLE omniserv_app WITH LOGIN;
    END IF;
END
$$;

-- Otorgar solo permisos DML en tablas existentes y futuras del esquema public
GRANT CONNECT ON DATABASE omniserv TO omniserv_app;
GRANT USAGE ON SCHEMA public TO omniserv_app;
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO omniserv_app;
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public TO omniserv_app;

-- Asegurar que las tablas creadas en el futuro hereden estos privilegios automáticamente
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT SELECT, INSERT, UPDATE, DELETE ON TABLES TO omniserv_app;
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT USAGE, SELECT ON SEQUENCES TO omniserv_app;

-- Restricción de seguridad: 'omniserv_app' NO es superuser y NO tiene BYPASSRLS
ALTER ROLE omniserv_app NOSUPERUSER NOBYPASSRLS NOCREATEDB NOCREATEROLE;
