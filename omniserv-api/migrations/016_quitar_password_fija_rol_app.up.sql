-- Migración 016: quitar la contraseña fija del rol de la API (hallazgo H6, tarea F2.1).
-- Las migraciones 007 y 011 creaban omniserv_app con contraseñas escritas en el
-- repositorio. A partir de aquí la contraseña se asigna fuera de las migraciones:
--
--     go run ./cmd/provision     (lee DB_APP_PASSWORD)
--
-- Tras aplicar esta migración, el rol no puede autenticarse por contraseña hasta
-- ejecutar el aprovisionamiento.
ALTER ROLE omniserv_app WITH PASSWORD NULL;
