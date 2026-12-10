#!/bin/bash
# Se ejecuta al CONSTRUIR la imagen (deploy/render/Dockerfile): deja la base de datos de la
# demo lista dentro de la imagen (migraciones, datos demo y sitio publicado). Así, al arrancar
# en Render (0.1 CPU) solo se enciende PostgreSQL en vez de correr 31 migraciones (~2 min).
set -euo pipefail
export PGDATA=/var/lib/postgresql/data
mkdir -p "$PGDATA" /run/postgresql
chown -R postgres:postgres "$PGDATA" /run/postgresql

# Contraseña temporal solo para esta construcción; arranque.sh pone una nueva en cada inicio.
TEMPORAL="$(head -c 24 /dev/urandom | base64 | tr -d '=+/\n')"
echo "$TEMPORAL" > /tmp/pw && chown postgres /tmp/pw
# Socket local sin contraseña (solo dentro del contenedor) y TCP con contraseña.
su-exec postgres initdb -U omniserv --pwfile=/tmp/pw --auth-local=trust --auth-host=scram-sha-256 -E UTF8 >/dev/null
rm -f /tmp/pw
su-exec postgres pg_ctl -D "$PGDATA" -w -l /tmp/postgres.log start -o "-c listen_addresses=127.0.0.1 -c fsync=off" >/dev/null
psql -U omniserv -d postgres -qc "CREATE DATABASE omniserv"

/app/migrate -path /app/migrations \
  -database "postgres://omniserv:${TEMPORAL}@127.0.0.1:5432/omniserv?sslmode=disable" up

# Datos demo (cuentas documentadas: admin@demo.com…). El seed solo corre en modo desarrollo;
# las rutas de llaves solo deben existir como variables (el seed no las lee).
APP_ENV=development DB_HOST=127.0.0.1 DB_PORT=5432 DB_NAME=omniserv DB_USER=omniserv \
  DB_PASSWORD="$TEMPORAL" JWT_PRIVATE_KEY_PATH=/dev/null JWT_PUBLIC_KEY_PATH=/dev/null \
  SUPERADMIN_EMAIL=superadmin@demo.invalid \
  /app/seed | grep -v -i "superadmin"
psql -U omniserv -d omniserv -q -v ON_ERROR_STOP=1 -f /app/sitio-demo.sql

su-exec postgres pg_ctl -D "$PGDATA" -w stop >/dev/null
echo "Base de la demo lista en la imagen."
