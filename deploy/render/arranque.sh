#!/bin/bash
# Arranque de la demo de OmniServ en Render (ver Dockerfile). La base ya viene migrada y con
# los datos demo desde la imagen (preparar-base.sh). Orden:
#   1. PostgreSQL y Redis locales   2. secretos de esta instancia   3. migraciones pendientes
#   y rol de la API   4. API   5. servidor Node (puerto público)
# Si la API o el servidor Node se caen, el contenedor termina y Render lo vuelve a arrancar.
set -euo pipefail

aleatorio() { head -c 36 /dev/urandom | base64 | tr -d '=+/\n'; }
paso() { echo "▶ $*"; }

PUERTO="${PORT:-10000}"
HOST_PUBLICO="${RENDER_EXTERNAL_HOSTNAME:-localhost}"
URL_PUBLICA="${RENDER_EXTERNAL_URL:-http://localhost:${PUERTO}}"
export PGDATA=/var/lib/postgresql/data

# ─── 1. PostgreSQL (solo en 127.0.0.1) y Redis ──────────────────────────────
DB_PASSWORD="$(aleatorio)"
paso "PostgreSQL"
mkdir -p /run/postgresql
chown -R postgres:postgres "$PGDATA" /run/postgresql
# Memoria del plan gratuito (512 MB): búferes chicos. Datos efímeros: sin fsync.
su-exec postgres pg_ctl -D "$PGDATA" -w -l /tmp/postgres.log start -o "\
  -c listen_addresses=127.0.0.1 -c max_connections=40 -c shared_buffers=24MB \
  -c work_mem=2MB -c maintenance_work_mem=16MB -c fsync=off -c synchronous_commit=off \
  -c full_page_writes=off" >/dev/null
# Contraseña nueva del usuario de migraciones en cada arranque (por el socket local).
psql -U omniserv -d omniserv -qc "ALTER ROLE omniserv PASSWORD '${DB_PASSWORD}'"

paso "Redis"
REDIS_PASSWORD="$(aleatorio)"
redis-server --bind 127.0.0.1 --port 6379 --save '' --appendonly no --maxmemory 32mb \
  --maxmemory-policy allkeys-lru --requirepass "$REDIS_PASSWORD" --daemonize yes >/dev/null

# ─── 2. Secretos de esta instancia ──────────────────────────────────────────
# Todo se genera al arrancar: la base también es nueva, así que no hay nada que conservar.
# Si se definen en Render (Environment), se usan esos.
mkdir -p /tmp/llaves && chmod 700 /tmp/llaves
openssl genrsa -traditional -out /tmp/llaves/private.pem 2048 2>/dev/null
openssl rsa -in /tmp/llaves/private.pem -pubout -out /tmp/llaves/public.pem 2>/dev/null
if [ -z "${VAPID_PRIVATE_KEY:-}" ]; then
  eval "$(/app/vapid | grep -E '^VAPID_(PUBLIC|PRIVATE)_KEY=' | sed 's/^/export /')"
fi

export APP_ENV=production APP_HOST=127.0.0.1 APP_PORT=8080 APP_DOMAIN="$HOST_PUBLICO"
export DB_HOST=127.0.0.1 DB_PORT=5432 DB_NAME=omniserv DB_USER=omniserv DB_PASSWORD
export DB_APP_USER=omniserv_app DB_APP_PASSWORD="$(aleatorio)" DB_MAX_CONNS=10 DB_MIN_CONNS=1
export REDIS_HOST=127.0.0.1 REDIS_PORT=6379 REDIS_PASSWORD
export JWT_PRIVATE_KEY_PATH=/tmp/llaves/private.pem JWT_PUBLIC_KEY_PATH=/tmp/llaves/public.pem
# La API solo recibe tráfico del servidor Node del mismo contenedor, que le pasa la IP real.
export TRUSTED_PROXIES=127.0.0.1
export ACTIVATION_PEPPER="${ACTIVATION_PEPPER:-$(aleatorio)}" APP_ENCRYPT_KEY="${APP_ENCRYPT_KEY:-$(aleatorio)}"
# Demo: sin MFA obligatorio para que el profesor entre con la cuenta demo (en producción real
# se quita esta variable y el dueño da de alta su autenticador).
export MFA_REQUIRED_ROLES="${MFA_REQUIRED_ROLES-}"
export CORS_EXTRA_ORIGINS="${CORS_EXTRA_ORIGINS:-https://arielxdd.github.io}"
export PWA_PUBLIC_URL="${PWA_PUBLIC_URL:-${URL_PUBLICA}/}"
export VAPID_SUBJECT="${VAPID_SUBJECT:-${URL_PUBLICA}}"
export LOG_LEVEL="${LOG_LEVEL:-info}"

# ─── 3. Migraciones pendientes y rol de la API ──────────────────────────────
paso "Migraciones (ya aplicadas en la imagen; solo corre lo nuevo)"
/app/migrate -path /app/migrations \
  -database "postgres://omniserv:${DB_PASSWORD}@127.0.0.1:5432/omniserv?sslmode=disable" up
paso "Rol de la API (omniserv_app, sin superusuario: la RLS aplica)"
/app/provision

# ─── 4. API ─────────────────────────────────────────────────────────────────
paso "API"
/app/omniserv-api &
for _ in $(seq 1 60); do
  wget -qO- http://127.0.0.1:8080/health >/dev/null 2>&1 && break
  sleep 1
done

# ─── 5. Servidor público: PWA, ficha SSR y /api ─────────────────────────────
paso "Servidor público en el puerto ${PUERTO}"
cd /app/pos
PORT="$PUERTO" API_URL=http://127.0.0.1:8080 PROXY_API=1 SERVIR_PWA=1 \
  PWA_URL="$PWA_PUBLIC_URL" node server/ssr.mjs &

echo "✅ Demo lista en ${URL_PUBLICA}  (POS: /  ·  ficha SSR: /ficha/demo-salon  ·  API: /api/v1)"
# La contraseña no se escribe en el código ni en el log (GitGuardian la marca como secreto).
echo "   Cuenta demo: admin@demo.com (contraseña en doc/pwa/DESPLEGAR_RENDER.md)"
wait -n
echo "Un proceso terminó; se reinicia el contenedor."
exit 1
