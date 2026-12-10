# Demo de OmniServ en un solo contenedor para Render (plan gratuito) — PWA.9
#
# Un solo servicio web con todo lo que la PWA necesita del servidor:
#   PostgreSQL 16 + Redis (solo dentro del contenedor) → API en Go → servidor Node que
#   publica la ficha SSR (C5), la PWA del POS y reenvía /api a la API (sincronización C8 y push C10).
#
# Los datos viven dentro del contenedor: cada vez que Render lo arranca (al desplegar o al
# despertar tras 15 min sin uso) la base vuelve a los datos demo con que se construyó la imagen.
# Así las migraciones y la RLS corren igual que en local (con superusuario propio), sin
# depender de los permisos de una base administrada.
#
# Se construye desde la RAÍZ del repositorio:
#   docker build -f deploy/render/Dockerfile -t omniserv-demo .

# ─── API, migraciones y utilidades (Go) ──────────────────────────────────────
FROM golang:1.27-alpine AS api
WORKDIR /src
COPY omniserv-api/go.mod omniserv-api/go.sum ./
RUN go mod download
COPY omniserv-api/ ./
RUN CGO_ENABLED=0 go build -ldflags="-s -w" -o /out/omniserv-api ./cmd/api \
 && CGO_ENABLED=0 go build -ldflags="-s -w" -o /out/seed ./cmd/seed \
 && CGO_ENABLED=0 go build -ldflags="-s -w" -o /out/provision ./cmd/provision \
 && CGO_ENABLED=0 go build -ldflags="-s -w" -o /out/vapid ./cmd/vapid

# ─── PWA del POS + ficha SSR (Node) ──────────────────────────────────────────
FROM node:24-alpine AS pos
WORKDIR /src
RUN corepack enable
COPY omniserv-pos/package.json omniserv-pos/pnpm-lock.yaml omniserv-pos/pnpm-workspace.yaml ./
RUN pnpm install --frozen-lockfile
COPY omniserv-pos/ ./
# Misma dirección que la API (/api/v1 relativo): la sesión usa la cookie HttpOnly.
RUN pnpm build && pnpm build:ssr && pnpm prune --prod

# ─── CLI de migraciones ──────────────────────────────────────────────────────
FROM migrate/migrate:v4.17.1 AS migrate

# ─── Imagen final ────────────────────────────────────────────────────────────
FROM postgres:16-alpine
RUN apk add --no-cache redis nodejs bash openssl
WORKDIR /app
COPY --from=migrate /usr/local/bin/migrate /app/migrate
COPY --from=api /out/ /app/
COPY omniserv-api/migrations /app/migrations
COPY --from=pos /src/dist /app/pos/dist
COPY --from=pos /src/dist-ssr /app/pos/dist-ssr
COPY --from=pos /src/server /app/pos/server
COPY --from=pos /src/package.json /app/pos/package.json
COPY --from=pos /src/node_modules /app/pos/node_modules
COPY deploy/render/arranque.sh deploy/render/preparar-base.sh deploy/render/sitio-demo.sql /app/
RUN sed -i 's/\r$//' /app/*.sh && chmod +x /app/*.sh
# Base de la demo ya migrada y con datos (el arranque en Render baja de ~2.5 min a segundos).
RUN /app/preparar-base.sh

# Render indica el puerto en $PORT (10000 por defecto).
ENV PORT=10000
EXPOSE 10000
ENTRYPOINT ["/app/arranque.sh"]
