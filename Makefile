# OmniServ — Makefile de Desarrollo
# Uso: make <comando>

# ─── Variables ───────────────────────────────────────────────────────────────
APP_DIR     := omniserv-api
BINARY      := bin/omniserv-api
MIGRATE_URL := postgres://$(DB_USER):$(DB_PASSWORD)@localhost:$(DB_PORT)/$(DB_NAME)?sslmode=disable

# Cargar .env si existe
ifneq (,$(wildcard ./.env))
    include .env
    export
endif

.PHONY: help up down logs db-shell redis-shell migrate migrate-down \
        migrate-create provision build run dev test test-integration mobile-release lint keys clean

## ─── Ayuda ──────────────────────────────────────────────────────────────────
help: ## Muestra esta ayuda
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | \
		awk 'BEGIN {FS = ":.*?## "}; {printf "\033[36m%-20s\033[0m %s\n", $$1, $$2}'

## ─── Docker ─────────────────────────────────────────────────────────────────
up: ## Levantar PostgreSQL + Redis + migraciones
	docker compose up -d
	@echo "✅ Servicios levantados. Esperando PostgreSQL..."

down: ## Detener todos los servicios
	docker compose down

logs: ## Ver logs de los contenedores
	docker compose logs -f

db-shell: ## Abrir psql en el contenedor
	docker compose exec postgres psql -U $(DB_USER) -d $(DB_NAME)

redis-shell: ## Abrir redis-cli en el contenedor
	docker compose exec redis redis-cli -a $(REDIS_PASSWORD)

## ─── Migraciones ─────────────────────────────────────────────────────────────
migrate: ## Aplicar migraciones pendientes
	docker compose run --rm migrate

provision: ## Asignar la contraseña del rol de la API y crear el superadmin (desde .env; apto para producción)
	cd $(APP_DIR) && go run ./cmd/provision

migrate-down: ## Revertir la última migración
	docker run --rm --network omniserv_omniserv_net \
		-v "$(CURDIR)/$(APP_DIR)/migrations:/migrations" \
		migrate/migrate:v4.17.1 \
		-path=/migrations \
		-database "postgres://$(DB_USER):$(DB_PASSWORD)@postgres:5432/$(DB_NAME)?sslmode=disable" \
		down 1

migrate-create: ## Crear nueva migración: make migrate-create NAME=nombre_migracion
	@if [ -z "$(NAME)" ]; then echo "❌ Falta NAME. Uso: make migrate-create NAME=mi_tabla"; exit 1; fi
	@next=$$(ls $(APP_DIR)/migrations/*.up.sql 2>/dev/null | wc -l); \
	next=$$((next + 1)); \
	printf -v seq '%03d' $$next; \
	touch "$(APP_DIR)/migrations/$${seq}_$(NAME).up.sql" \
	      "$(APP_DIR)/migrations/$${seq}_$(NAME).down.sql"; \
	echo "✅ Creados: $${seq}_$(NAME).up.sql y $${seq}_$(NAME).down.sql"

## ─── Backend Go ──────────────────────────────────────────────────────────────
build: ## Compilar el binario
	cd $(APP_DIR) && go build -o ../$(BINARY) ./cmd/api

run: build ## Compilar y ejecutar
	./$(BINARY)

dev: ## Ejecutar con recarga automática (requiere: go install github.com/air-verse/air@latest)
	cd $(APP_DIR) && air

test: ## Correr tests
	cd $(APP_DIR) && go test ./... -v -race -count=1

mobile-release: ## APK de release firmado y endurecido: make mobile-release API_BASE_URL=https://... LICENSE_PUBKEY_FILE=public.pem
	API_BASE_URL="$(API_BASE_URL)" LICENSE_PUBKEY_FILE="$(LICENSE_PUBKEY_FILE)" bash omniserv-mobile/scripts/build-release.sh apk

test-integration: ## Tests de aislamiento entre negocios (requiere Postgres local y DB_APP_USER)
	cd $(APP_DIR) && OMNISERV_INTEGRATION=1 go test ./internal/platform/db/ -run Aislamiento -v -count=1

lint: ## Lint (requiere: go install github.com/golangci/golangci-lint/cmd/golangci-lint@latest)
	cd $(APP_DIR) && golangci-lint run ./...

## ─── Seguridad ───────────────────────────────────────────────────────────────
keys: ## Generar par de claves RSA para JWT (requiere OpenSSL)
	@mkdir -p $(APP_DIR)/keys
	openssl genrsa -out $(APP_DIR)/keys/private.pem 2048
	openssl rsa -in $(APP_DIR)/keys/private.pem -pubout -out $(APP_DIR)/keys/public.pem
	@echo "✅ Claves generadas en $(APP_DIR)/keys/"
	@echo "⚠️  Nunca subas private.pem al repositorio."

## ─── Limpieza ────────────────────────────────────────────────────────────────
clean: ## Eliminar binarios y artefactos de build
	rm -rf bin/
	cd $(APP_DIR) && go clean -testcache
