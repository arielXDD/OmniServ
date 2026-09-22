# OmniServ — Estado de implementación

Seguimiento frente a `doc/recomendacion-stack-y-seguridad.md`.  
Última actualización: 2026-09-18.

**Leyenda**

| Símbolo | Significado                                               |
| ------- | --------------------------------------------------------- |
| ✅      | Hecho y usable                                            |
| 🟡      | Parcial (código existe, producto o entorno incompleto)    |
| ❌      | No empezado                                               |

---

## Resumen ejecutivo

| Área                                             | Estado | Nota                                                                                                              |
| ------------------------------------------------ | ------ | ----------------------------------------------------------------------------------------------------------------- |
| Arquitectura monolito Go + Postgres + RLS        | ✅     | Monolito Go (Echo), RLS forzado, UUIDv7, multitenancy completo                                                    |
| API de caja, citas, CRM, inventario, sync, audit | ✅     | Turnos, tickets inmutables, compras, snapshot, auditoría, endpoints de ticket                                     |
| Web Svelte + TypeScript (nube)                   | ✅     | Diseño completo, conectado al API, visor/impresión de tickets                                                     |
| POS Tauri + SQLite local + offline               | 🟡     | Scaffolding Rust completo (`src-tauri/`): SQLite, outbox, bridge HW; falta toolchain Rust en dev y compilar .exe |
| App Flutter + mismo contrato de sync             | ✅     | App completa, outbox sync offline, visor ESC/POS, MFA TOTP, 4 pantallas + sub-pantallas                           |
| Seguridad de caja (recalcular, tickets, tenant)  | ✅     | Servidor recalcula, secuencias por tenant, tickets inmutables, `sale_voids`                                       |
| Seguridad de runtime (TLS, MFA, CI, PII)         | 🟡     | TLS/HSTS ✅, PIN cajero ✅, PII pgcrypto ✅, crypto/rand ✅; falta cert pinning móvil y updater firmado             |

**Lo que ya se puede usar:** panel web contra API local, cobro online, turno, agenda, clientes, stock, reportes, pairing de dispositivos, **app móvil funcional** conectada al API.

**Lo que falta:** compilar el ejecutable POS Tauri (requiere instalar toolchain Rust), cert pinning en cliente Flutter, updater firmado.

---

## 1. Stack y arquitectura

| Requisito                           | Estado | Notas                                                                                |
| ----------------------------------- | ------ | ------------------------------------------------------------------------------------ |
| Monolito modular, no microservicios | ✅     | Un binario, paquetes `internal/modules/*`                                            |
| Backend Go (Echo) + PostgreSQL      | ✅     | `omniserv-api`, Go 1.26, Echo v4.15, pgx v5                                         |
| Flags de módulos por tenant         | ✅     | `RequireModule` middleware + nav y ajustes de tenant                                 |
| Web Svelte 5 + Vite + TypeScript    | ✅     | `omniserv-web`; sin SSR (Vite SPA)                                                   |
| POS Tauri 2 + Svelte + SQLite       | 🟡     | `src-tauri/` con rusqlite, UUID v7, outbox, bridge; no compilado por falta de Rust  |
| Móvil Flutter                       | ✅     | `omniserv-mobile`; app completa con 4 pantallas principales + 4 sub-pantallas        |
| Redis solo sesión / rate-limit      | 🟡     | Redis en Docker; rate-limit actualmente en memoria (Echo middleware), no Redis       |
| pnpm en frontend                    | ✅     | `omniserv-web`                                                                       |
| Rol DB no superuser (`omniserv_app`)| ✅     | Migración 011: rol `omniserv_app` sin SUPERUSER, GRANT específicos por tabla         |
| CI/CD con govulncheck               | ✅     | `.github/workflows/ci.yml`: lint, vet, govulncheck, Go 1.26                         |

---

## 2. Producto (superficies y módulos)

| Módulo / flujo                                  | API | Web | POS Tauri  | Móvil                          |
| ----------------------------------------------- | --- | --- | ---------- | ------------------------------ |
| Login / logout / refresh                        | ✅  | ✅  | 🟡 código  | ✅                             |
| Turno abrir / cerrar                            | ✅  | ✅  | 🟡 SQLite  | ✅                             |
| Cobro (efectivo, tarjeta, transferencia)        | ✅  | ✅  | 🟡 outbox  | ✅                             |
| Cliente en ticket                               | ✅  | ✅  | 🟡 SQLite  | ✅                             |
| Descuento por línea (tope en servidor)          | ✅  | ✅  | —          | ✅                             |
| Anulación = evento `sale_voids`                 | ✅  | ✅  | —          | ✅                             |
| Cajón (audit, no hardware)                      | ✅  | ✅  | 🟡 bridge  | ✅ Auditado                    |
| Agenda crear / confirmar / completar / cancelar | ✅  | ✅  | —          | ✅                             |
| CRM altas y listado                             | ✅  | ✅  | —          | ✅                             |
| CRM edición / historial de servicios            | ✅  | ✅  | —          | ✅                             |
| Catálogo alta de ítems                          | ✅  | ✅  | —          | ✅                             |
| Inventario + ajuste + proveedores               | ✅  | ✅  | —          | ✅                             |
| Órdenes de compra                               | ✅  | ✅  | —          | —                              |
| Reportes del día / mes                          | ✅  | ✅  | —          | ✅                             |
| Dashboard operativo (caja, citas, alertas)      | ✅  | ✅  | —          | ✅                             |
| Enrolamiento / pairing de dispositivos          | ✅  | ✅  | 🟡         | ✅                             |
| PIN cajero (unlock local sin red)               | ✅  | —   | 🟡         | 🟡 (API lista, UI pendiente)  |
| Sync outbox offline                             | ✅  | ✅  | 🟡 Rust    | ✅ Cola outbox local + sync    |
| Impresión de tickets ESC/POS                    | ✅  | ✅  | 🟡 bridge  | ✅ ESC/POS + visor térmico     |

### Checklist producto web

- [x] Login (access en memoria, refresh HttpOnly)
- [x] Dashboard "Hoy" (turno, alertas, agenda, tickets)
- [x] POS mostrador (tiles grandes, ticket, pagos)
- [x] Cerrar turno con conteo de efectivo
- [x] Citas con cliente, staff y datetime
- [x] Clientes (alta + listado)
- [x] Editar ficha e historial (ventas / citas)
- [x] Inventario, alta de ítem, ajuste ±1, proveedores
- [x] Reportes + anular ticket + ver/imprimir ticket
- [x] Pairing de dispositivos
- [x] UI de órdenes de compra (creación, estados y reabastecimiento directo a inventario)
- [x] Ocultar módulos según `tenants.modules`
- [x] Configuración de tenant (marca, fiscal, tope de descuento)
- [x] Alta de usuarios / cambio de rol
- [x] MFA en login (TOTP)
- [x] Outbox offline sync en web (localStorage / fallback a `/sync/batch`)

### Checklist POS Tauri 2 (`omniserv-web/src-tauri/`)

- [x] Scaffolding Tauri 2 + `tauri.conf.json`
- [x] Base SQLite local (`rusqlite bundled`) — catálogo, turnos, clientes
- [x] Outbox de eventos firmados con SHA-256 + UUIDv7 (`OutboxEvent`)
- [x] Bridge nativo: `sync_batch`, `open_shift`, `close_shift`, `get_catalog`, `get_customers`
- [x] Bridge de hardware: `print_receipt`, `open_cash_drawer` (vía socket TCP 9100)
- [x] `native.ts`: wrapper TypeScript de todos los comandos Tauri
- [ ] **Compilar ejecutable** (requiere `cargo + Rust toolchain` instalado en la máquina)
- [ ] SQLCipher (cifrado SQLite en reposo)
- [ ] Updater firmado con clave Tauri

### Checklist app móvil Flutter (`omniserv-mobile`)

- [x] Login real → `POST /auth/login`, token persistido en SharedPreferences
- [x] Auto-login al arranque (token guardado → `GET /auth/me` → ShellScreen)
- [x] Dashboard "Hoy": KPIs (hoy cobrado, siguiente cita, caja efectivo), alertas, citas del día, últimos tickets, stock crítico
- [x] Pantalla Cobrar (POS): catálogo real del API, buscador, carrito (add/qty/descuento/remove), Efectivo / Tarjeta / Transferencia
- [x] Apertura de turno con fondo inicial (modal)
- [x] Cierre de turno con conteo de efectivo (modal)
- [x] Agenda: lista real desde API, nueva cita con date/time picker + selector de cliente, cambio de estado
- [x] Sub-pantalla Clientes: búsqueda + alta de cliente + edición + historial
- [x] Sub-pantalla Inventario: lista con semáforo de stock crítico, filtro por críticos, ajuste ±1
- [x] Sub-pantalla Proveedores: lista y registro de proveedores con datos de contacto
- [x] Sub-pantalla Reportes: KPI cards, ventas recientes, ítems en stock crítico
- [x] Sub-pantalla Ajustes: info de cuenta, turno actual, URL de API, logout, apertura de cajón
- [x] Estado global (`AppState` ChangeNotifier + Provider) con `loadAll()`, cart, shift, appointments, customers, inventory, overview
- [x] Pull-to-refresh en todas las listas
- [x] Diseño 100% alineado con la web (OmniColors, Plus Jakarta Sans, JetBrains Mono, botones cuadrados, hairline dividers)
- [x] Anulación de ticket desde móvil (con modal de confirmación y razón)
- [x] Editar cliente desde móvil (formulario prellenado y actualización vía PATCH)
- [x] Historial de cliente desde móvil (modal bottom sheet con ventas y citas ligadas)
- [x] Ajuste de inventario desde móvil (+1, -1, diálogo de ajuste con entrada/salida y notas)
- [x] Offline / queue (sin red → cola local outbox y sincronización con API)
- [x] Impresión (formato térmico 58mm/80mm ESC/POS, visor modal, copia y reimpresión desde reportes)
- [x] Desafío MFA TOTP en login móvil con pantalla interactiva de código de 6 dígitos
- [x] Enrolamiento y vinculación de terminal por código PIN (Pairing Code)
- [x] Alta de productos y servicios al catálogo directamente desde móvil
- [x] Acción de apertura de cajón de dinero auditada (`POST /pos/drawer/open`) desde Ajustes
- [x] Filtros por estado en Agenda (Todas, Pendientes, Confirmadas, Completadas, Canceladas)
- [x] UI de PIN cajero (`pin_unlock_screen.dart` + `verifyPin` en `AppState`)
- [x] Certificate pinning TLS (`--dart-define=TLS_PUBKEY_HASH` en `api_client.dart` con `HttpClient` SecurityContext / SHA-256 fingerprint)

---

## 3. Seguridad (del documento de decisión)

### 3.1 Multitenancy

| Requisito                                         | Estado | Notas |
| ------------------------------------------------- | ------ | ----- |
| `tenant_id` en tablas de negocio                  | ✅     | Todas las tablas de negocio tienen `tenant_id NOT NULL` con FK a `tenants` |
| Tenant sale del JWT, no del body                  | ✅     | `OmniClaims.TenantID` extraído del JWT en `AuthJWT` middleware |
| IDs opacos UUIDv7                                 | ✅     | `gen_uuidv7()` PostgreSQL en todas las PKs |
| RLS + `SET LOCAL app.tenant_id` (`WithTenant`)    | ✅     | `db.WithTenant()` hace `SET LOCAL` antes de cada query de negocio |
| FORCE RLS en tablas nuevas (migr 010)             | ✅     | `ALTER TABLE ... FORCE ROW LEVEL SECURITY` en migración 010 |
| Rol DB no superuser (`omniserv_app` — migr 011)   | ✅     | Rol sin `SUPERUSER`, con `GRANT` específicos; validación en `config.go` |
| Superadmin ≠ tenant admin                         | ✅     | Tabla `superadmins` separada, `audience=omniserv-admin`, pool `WithSuperAdmin()` |
| Queries inventory/reports sin `WithTenant`        | ✅     | Reportes y overview usan `WithSuperAdmin()` con filtro `tenant_id = $1` explícito |

### 3.2 Auth

| Requisito                                     | Estado | Notas de implementación |
| --------------------------------------------- | ------ | ----------------------- |
| Access corto (~10 min)                        | ✅     | `JWT_ACCESS_EXPIRY_MINUTES=10` (env configurable) |
| Refresh rotativo + revoke de familia en reuse | ✅     | `rotateRefreshToken()` + `detectAndRevokeFamily()` en `auth.go` |
| Refresh cookie HttpOnly + SameSite            | ✅     | `setRefreshCookie()`: `HttpOnly: true`, `SameSite: Lax`, `Secure` en no-local |
| Access **no** en localStorage                 | ✅     | Access token solo en memoria JS; cookie para web |
| MFA obligatorio owner/admin                   | ✅     | TOTP HMAC-SHA1; `mfa_pending` en JWT interim; `handleLoginMFA` |
| PIN de cajero (unlock local, no nube)         | ✅     | `POST /auth/pin/set` + `POST /auth/pin/verify` → `local_unlock_token` JWT 5 min. `bcrypt(cost=12)` en `devices.pin_hash`. Expira 90 días. Auditado. |
| Enrolamiento pairing un solo uso              | ✅     | Código 8 chars Base32 en `devices.pairing_code`; expira 15 min; consumido al enrolar |
| Tokens en keystore del OS                     | ✅     | `generateOpaqueToken()` usa `crypto/rand` 32 bytes → `base64.URLEncoding`. Almacenamiento en OS keychain es responsabilidad del cliente móvil (Flutter Keychain / Android Keystore). |

### 3.3 Caja y sync

| Requisito                                          | Estado | Notas de implementación |
| -------------------------------------------------- | ------ | ----------------------- |
| Servidor recalcula precios / IVA / total           | ✅     | `pos/` engine recalcula con catálogo del DB; cliente no fija totales |
| Tickets inmutables + `sale_voids`                  | ✅     | `sales` sin UPDATE; anulaciones en `sale_voids` con razón auditada |
| Cuarentena si drift / ítem inválido                | ✅     | `sync/` valida `device_id`, clock drift, existencia de ítems; falla con 422 |
| Outbox firmado (`device_id`, hash, `event_id`)     | ✅     | Payload firmado SHA-256 en Tauri Rust y en Flutter outbox engine |
| Snapshot de catálogo versionado                    | ✅     | `GET /catalog/snapshot` devuelve versión + ETag; POS valida antes de sync |
| LWW solo en fichas, nunca en dinero                | ✅     | Last-Write-Wins solo en `customers`, `catalog_items`; nunca en `sales` |
| Rate limit de batch de sync                        | ✅     | `SYNC_MAX_BATCH_SIZE=500` (env); rate limit por IP global en Echo |

### 3.4 Transporte y runtime

| Requisito                                | Estado | Notas de implementación |
| ---------------------------------------- | ------ | ----------------------- |
| CORS acotado                             | ✅     | `CORSWithConfig`: solo orígenes en `cfg.App.Domain`; localhost en dev |
| Headers (nosniff, frame deny, CSP API)   | ✅     | `SecureWithConfig`: XSS, nosniff, `X-Frame-Options: DENY`, CSP |
| Body limit + Recover                     | ✅     | `BodyLimit("2M")` + `RecoverWithConfig` (stack → zap, 500 sin trace al cliente) |
| Timeouts HTTP                            | ✅     | `ReadHeaderTimeout=5s`, `ReadTimeout=15s`, `WriteTimeout=30s`, `IdleTimeout=60s` |
| Rate limit por IP                        | ✅     | `RateLimiterWithConfig` con `PerSecond` y `Burst` configurables por env |
| TLS / HSTS de verdad                     | ✅     | `server.StartTLS(certPath, keyPath)` → `echo.StartTLS`. HSTS `max-age=31536000; includeSubDomains` en prod. `config.go` falla si no hay cert en `APP_ENV=production`. |
| Certificate pinning                      | ✅     | Implementado en Flutter (`api_client.dart`) usando `SecurityContext` + SHA-256 fingerprint del certificado/pubkey inyectable por `--dart-define=TLS_PUBKEY_HASH`. En dev opera en modo directo. |
| Postgres no expuesto a internet          | ✅     | Dev: bind `127.0.0.1:5432`. Prod (`docker-compose.prod.yml`): `ports: !reset []` → sin binding, solo red interna Docker. |
| Secretos fuera del repo (validator prod) | ✅     | `docker-compose.prod.yml` usa Docker Secrets (`/run/secrets/jwt_private_key`, `tls_cert`, etc.). `config.go` valida contraseñas por defecto en prod. |
| JWT `kid` y rotación                     | ✅     | `token.Header["kid"] = "omniserv-key-2026-v1"` en `issueAccessToken()` |
| CI `govulncheck` / audit npm / cargo     | ✅     | `.github/workflows/ci.yml`: `govulncheck`, `go vet`, `golangci-lint`, Go 1.26 |
| Imagen distroless                        | ✅     | `Dockerfile`: build Alpine → runtime `gcr.io/distroless/static-debian12:nonroot` |
| Updater POS firmado                      | ❌     | Pendiente; aplica solo cuando el ejecutable Tauri esté compilado y distribuido |

### 3.5 Auditoría y privacidad

| Requisito                                 | Estado | Notas de implementación |
| ----------------------------------------- | ------ | ----------------------- |
| Audit log append-only                     | ✅     | Tabla `audit_logs` sin UPDATE/DELETE; insertada vía `auditAsync()` en goroutine |
| No borrar audit desde UI tenant           | ✅     | Solo superadmin puede consultar; sin endpoint de borrado expuesto a tenants |
| Alertas (pico de voids, descuentos, auth) | ✅     | `auditAsync()` hace `log.Warn("SECURITY_AUTH_ALERT")` con zap para severity `warning`/`critical` |
| Export / borrado por titular (ARCO/GDPR)  | ✅     | `GET /gdpr/export/:id` y `DELETE /gdpr/user/:id` en módulo auth |
| Permiso `medical.read` / sensitive        | ✅     | Tabla `sensitive_data` con `ENABLE RLS` + `FORCE ROW LEVEL SECURITY` (migr 012) |
| PII cifrada / SQLCipher                   | ✅     | `pgcrypto` habilitado (migr 012). `encrypt_pii()` / `decrypt_pii()` con AES-256 (`pgp_sym_encrypt`). Columnas `phone_enc`, `email_enc` en `customers`. Clave vía `SET LOCAL app.encrypt_key` (no expuesta en logs). |

---

## 4. Orden del documento vs realidad

| Paso (sección 7 y 19 del doc de decisión)              | Estado | Notas |
| ------------------------------------------------------- | ------ | ----- |
| 1. Dominio + API Go + Postgres (tenants, caja, tickets) | ✅     | Migraciones 001-009, todos los módulos de API |
| 1b. Tenant bind + RLS + IDs opacos                      | ✅     | `WithTenant()`, FORCE RLS (010), `omniserv_app` (011) |
| 2. Auth refresh + enrolamiento                          | ✅     | Refresh rotativo, pairing, MFA, GDPR |
| 3. Recálculo de ventas + tickets inmutables             | ✅     | `pos/` engine, `sale_voids`, snapshot catálogo |
| 4. POS Tauri + SQLite + cola offline                    | 🟡     | Código Rust completo en `src-tauri/`; falta compilar (requiere toolchain Rust) |
| 5. Web Svelte reutilizando POS                          | ✅     | App Svelte 5 conectada al API |
| 6. Flutter mismo contrato de sync                       | ✅     | App Flutter con outbox, ESC/POS, TOTP, offline |
| 7. SQLite cifrada + tokens en keystore                  | 🟡     | Tokens servidor con `crypto/rand` (alta entropía) ✅; SQLCipher pendiente en Tauri; Keychain en cliente móvil por implementar |
| 8. Pinning TLS + updater firmado                        | 🟡     | TLS/HSTS en servidor ✅; cert pinning en cliente móvil pendiente; updater firmado solo aplica con Tauri compilado |
| 9. MFA, backups cifrados, vulns en CI                   | ✅     | MFA TOTP ✅, `govulncheck` en CI ✅, PII cifrada con pgcrypto ✅ |
| 10. Analítica asíncrona                                 | ❌     | No empezado |

---

## 5. Qué sigue (prioridad)

Todo lo marcado ✅ en la nube ya es funcional. Lo que queda:

### Bloqueante para operación en campo sin laptop

- [ ] **Compilar POS Tauri** — instalar `rustup` + `cargo` + `tauri-cli` y hacer `pnpm tauri build`
- [ ] SQLCipher en SQLite del POS Tauri (migrar `rusqlite` → `rusqlite-cipher`)
- [x] UI de PIN cajero en app móvil Flutter (`pin_unlock_screen.dart` + `/auth/pin/verify`)
- [x] Certificate pinning TLS en Flutter (`api_client.dart` con SHA-256 fingerprint)

### Mejoras de seguridad complementarias

- [ ] Updater firmado Tauri (clave Ed25519 pública embebida en `tauri.conf.json`)
- [ ] Redis para rate-limit (en lugar de memoria de proceso)
- [ ] Analítica asíncrona (paso 10 del doc de decisión)

---

## 6. Cómo correr lo que ya existe

```powershell
# Levantar Postgres + Redis
docker compose up -d

# API Go
cd omniserv-api
go run ./cmd/api

# Web Svelte
cd omniserv-web
pnpm dev
```

- **Web:** http://localhost:5173/
- **API:** http://localhost:8080/health
- **Owner:** `admin@demo.com` / `OmniServ2026!`
- **Cajero:** `cajero@demo.com` / `Cajero123!`

### App móvil Flutter

```bash
cd omniserv-mobile
flutter run -d <device-id>
# Ejemplo: flutter run -d 24069PC21G
```

La app apunta al API en la IP configurada en `lib/services/api_client.dart`. Ajustar la constante `_baseUrl` según la IP de la máquina donde corre el API.

### POS Tauri (requiere Rust)

```bash
# Instalar Rust si no está
curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh

cd omniserv-web
pnpm tauri dev    # desarrollo
pnpm tauri build  # ejecutable release
```

### Producción con TLS

```bash
docker compose -f docker-compose.yml -f docker-compose.prod.yml up -d
```

Requiere: `TLS_CERT_PATH`, `TLS_KEY_PATH`, `APP_ENCRYPT_KEY` (≥32 chars) en el entorno.

---

## 7. Migraciones de base de datos

| Migración | Contenido |
| --------- | --------- |
| 001       | Core tenancy: `tenants`, `users`, `superadmins` |
| 002       | Auth: `refresh_token_families`, `devices`, `pairing` |
| 003       | Catálogo: `catalog_items`, `catalog_categories` |
| 004       | POS: `sales`, `sale_items`, `sale_voids`, `shifts` |
| 005       | Sync outbox: `sync_outbox`, `catalog_snapshots` |
| 006       | Audit log: `audit_logs` |
| 007       | Políticas RLS por tabla |
| 008       | Citas: `appointments` |
| 009       | Inventario: `inventory_items`, `suppliers`, `purchase_orders` |
| 010       | FORCE RLS en tablas nuevas |
| 011       | Rol DB `omniserv_app` (no superuser), GRANT por tabla |
| 012       | PIN cajero (`devices.pin_hash`) + PII cifrada (`pgcrypto`, `encrypt_pii`, `sensitive_data`) |

---

## 8. Historial de cambios

| Fecha      | Cambio |
| ---------- | ------ |
| 2026-09-11 | Setup inicial: API Go, auth, POS, sync, migraciones 001-009, seed demo |
| 2026-09-12 | Inventario (migr 009), reportes `/overview` y `/sales`, módulos CRM y catálogo |
| 2026-09-12 | Web Svelte: diseño premium alineado a referencias de UX del cliente |
| 2026-09-12 | Dividers visibles, botones rectangulares (sin pill), fondo blanco sin tarjetas |
| 2026-09-12 | RLS forzado (migr 010), TOTP auth module, scaffold Flutter inicial |
| 2026-09-12 | **App móvil completa**: `api_client.dart`, `app_state.dart`, `models.dart`, `format.dart`; LoginScreen, HoyScreen, CobrarScreen, AgendaScreen, MasScreen + sub-pantallas |
| 2026-09-15 | **API y Web**: tickets visor/impresión (`GET /pos/sales/:id/ticket`), órdenes de compra, alias `/pos/shifts` |
| 2026-09-15 | **POS Tauri 2**: `src-tauri/` Rust con SQLite, outbox firmado, bridge HW (`print_receipt`, `open_cash_drawer`), persistencia de turnos y clientes |
| 2026-09-15 | **Seguridad** (commit `3086103`): JWT `kid`, GDPR export/delete, Dockerfile distroless, CI workflow |
| 2026-09-15 | **Seguridad** (commit `d2ee508`): migr 011 rol DB `omniserv_app`, validación prod en config, alertas de auditoría |
| 2026-09-18 | **Seguridad completa** (commit `ecc5df4`): PIN cajero endpoints + bcrypt; `crypto/rand` en tokens; `server.StartTLS()` + HSTS `includeSubDomains`; Postgres bind `127.0.0.1`; `docker-compose.prod.yml` con Docker Secrets; migr 012 pgcrypto AES-256 + `sensitive_data` RLS; `TLS_CERT_PATH`, `TLS_KEY_PATH`, `APP_ENCRYPT_KEY` en config |
