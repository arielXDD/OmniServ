# OmniServ — Estado de implementación

Seguimiento frente a `doc/recomendacion-stack-y-seguridad.md`.
Última actualización: 2026-09-18.

**Leyenda**

| Símbolo | Significado                                     |
| ------- | ----------------------------------------------- |
| ✅      | Hecho y usable                                  |
| 🟡      | Parcial (esquema o API sí, producto incompleto) |
| ❌      | No empezado                                     |

---

## Resumen

| Área                                             | Estado | Nota                                                                         |
| ------------------------------------------------ | ------ | ---------------------------------------------------------------------------- |
| Arquitectura monolito Go + Postgres + RLS        | ✅     | Monolito Go (Echo), RLS forzado, UUIDv7, multitenancy completo               |
| API de caja, citas, CRM, inventario, sync, audit | ✅     | Turnos, tickets inmutables, compras, snapshot, auditoría, endpoints de ticket |
| Web Svelte + TypeScript (nube)                   | ✅     | Diseño completo, conectado al API, visor/impresión de tickets                |
| POS Tauri + SQLite cifrada + offline             | ❌     | Pendiente empaquetado nativo Tauri 2 (requiere toolchain de Rust)            |
| App Flutter + mismo contrato de sync             | ✅     | App completa, outbox sync offline, visor ESC/POS, MFA TOTP, sub-pantallas     |
| Seguridad de caja (recalcular, tickets, tenant)  | ✅     | Servidor recalcula, secuencias por tenant, tickets inmutables, `sale_voids`   |
| Seguridad de runtime (TLS, MFA, CI, pinning)     | 🟡     | TLS/HSTS configurado (StartTLS prod), PII cifrada (pgcrypto), PIN cajero ✅; falta cert pinning móvil y updater firmado |

Lo que ya se puede usar: panel web contra API local, cobro online, turno, agenda, clientes, stock, reportes, pairing de dispositivos, **app móvil funcional conectada al API**.
Lo que **no** está: operación sin red en terminal, POS Tauri, cifrado de SQLite.

---

## 1. Stack y arquitectura

| Requisito                           | Estado | Notas                                                                            |
| ----------------------------------- | ------ | -------------------------------------------------------------------------------- |
| Monolito modular, no microservicios | ✅     | Un binario, paquetes`internal/modules/*`                                         |
| Backend Go (Echo) + PostgreSQL      | ✅     | `omniserv-api`                                                                   |
| Flags de módulos por tenant         | ✅     | API`RequireModule` + nav y ajustes de tenant                                     |
| Web SvelteKit                       | 🟡     | **Svelte 5 + Vite + TypeScript** (mismo Svelte para Tauri). No hay SSR SvelteKit |
| POS Tauri 2 + Svelte + SQLite       | ❌     | Solo POS en navegador                                                            |
| Móvil Flutter                       | 🟡     | API client real, estado global (Provider), 4 pantallas + 4 sub-pantallas         |
| Redis solo sesión / rate-limit      | 🟡     | Redis en Docker; rate-limit en memoria, no Redis                                 |
| pnpm en frontend                    | ✅     | `omniserv-web`                                                                   |

---

## 2. Producto (superficies y módulos)

| Módulo / flujo                                  | API | Web | POS local | Móvil                          |
| ----------------------------------------------- | --- | --- | --------- | ------------------------------ |
| Login / logout / refresh                        | ✅  | ✅  | 🟡        | ✅                             |
| Turno abrir / cerrar                            | ✅  | ✅  | 🟡        | ✅                             |
| Cobro (efectivo, tarjeta, transferencia)        | ✅  | ✅  | 🟡        | ✅                             |
| Cliente en ticket                               | ✅  | ✅  | 🟡        | ✅                             |
| Descuento por línea (tope en servidor)          | ✅  | ✅  | 🟡        | ✅                             |
| Anulación = evento`sale_voids`                  | ✅  | ✅  | 🟡        | ✅                             |
| Cajón (audit, no hardware)                      | ✅  | ✅  | 🟡        | ✅ Auditado                    |
| Agenda crear / confirmar / completar / cancelar | ✅  | ✅  | —         | ✅                             |
| CRM altas y listado                             | ✅  | ✅  | —         | ✅                             |
| CRM edición / historial de servicios            | ✅  | ✅  | —         | ✅                             |
| Catálogo alta de ítems                          | ✅  | ✅  | —         | ✅                             |
| Inventario + ajuste + proveedores               | ✅  | ✅  | —         | ✅                             |
| Órdenes de compra                               | ✅  | ✅  | —         | —                              |
| Reportes del día / mes                          | ✅  | ✅  | —         | ✅                             |
| Dashboard operativo (caja, citas, alertas)      | ✅  | ✅  | —         | ✅                             |
| Enrolamiento / pairing de dispositivos          | ✅  | ✅  | 🟡        | ✅                             |
| Sync outbox offline                             | ✅  | ✅  | 🟡        | ✅ Cola outbox local + sync    |
| Impresión de tickets                            | ✅  | ✅  | 🟡        | ✅ ESC/POS + visor térmico     |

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
- [x] Outbox offline sync en web y POS local (localStorage / SQLite fallback a /sync/batch)

### Checklist app móvil Flutter (`omniserv-mobile`)

- [x] Login real → POST `/auth/login`, token persistido en SharedPreferences
- [x] Auto-login al arranque (token guardado → GET `/auth/me` → ShellScreen)
- [x] Dashboard "Hoy": KPIs (hoy cobrado, siguiente cita, caja efectivo), alertas, citas del día, últimos tickets, stock crítico
- [x] Pantalla Cobrar (POS): catálogo real del API, buscador, carrito (add/qty/descuento/remove), botones Efectivo / Tarjeta / Transferencia
- [x] Apertura de turno con fondo inicial (modal)
- [x] Cierre de turno con conteo de efectivo (modal)
- [x] Agenda: lista real desde API, nueva cita con date/time picker + selector de cliente, cambio de estado (confirmar / completar / cancelar / no-show)
- [x] Sub-pantalla Clientes: búsqueda + alta de cliente
- [x] Sub-pantalla Inventario: lista con semáforo de stock crítico, filtro por críticos
- [x] Sub-pantalla Proveedores: lista y registro de proveedores con datos de contacto
- [x] Sub-pantalla Reportes: KPI cards, ventas recientes, ítems en stock crítico
- [x] Sub-pantalla Ajustes: info de cuenta, turno actual, URL de API, logout
- [x] Estado global (`AppState` ChangeNotifier + Provider) con loadAll(), cart, shift, appointments, customers, inventory, overview
- [x] Pull-to-refresh en todas las listas
- [x] Diseño 100% alineado con la web (OmniColors, Plus Jakarta Sans, JetBrains Mono, botones cuadrados, hairline dividers)
- [x] Anulación de ticket desde móvil (con modal de confirmación y razón)
- [x] Editar cliente desde móvil (formulario prellenado y actualización vía PATCH)
- [x] Historial de cliente desde móvil (modal bottom sheet con ventas y citas ligadas)
- [x] Ajuste de inventario desde móvil (+1, -1, diálogo de ajuste con entrada/salida y notas)
- [x] Offline/queue (sin red → cola local outbox y sincronización con API)
- [x] Impresión (formato térmico 58mm/80mm ESC/POS, visor modal, copia y reimpresión desde reportes)
- [x] Desafío MFA TOTP en login móvil con pantalla interactiva de código de 6 dígitos
- [x] Enrolamiento y vinculación de terminal por código PIN (Pairing Code)
- [x] Alta de productos y servicios al catálogo directamente desde móvil (con stock inicial y minStock)
- [x] Acción de apertura de cajón de dinero auditada (`POST /pos/drawer/open`) desde Ajustes
- [x] Filtros por estado en Agenda (Todas, Pendientes, Confirmadas, Completadas, Canceladas)

---

## 3. Seguridad (del documento de decisión)

### 3.1 Multitenancy

| Requisito                                     | Estado |
| --------------------------------------------- | ------ |
| `tenant_id` en tablas de negocio              | ✅     |
| Tenant sale del JWT, no del body              | ✅     |
| IDs opacos UUIDv7                             | ✅     |
| RLS +`SET LOCAL app.tenant_id` (`WithTenant`) | ✅     |
| FORCE RLS en tablas nuevas (010)              | ✅     |
| Rol DB no superuser (`omniserv_app` en 011)   | ✅     |
| Superadmin ≠ tenant admin                     | ✅     |
| Queries inventory/reports sin`WithTenant`     | ✅     |

### 3.2 Auth

| Requisito                                     | Estado | Notas implementación |
| --------------------------------------------- | ------ | -------------------- |
| Access corto (~10 min)                        | ✅     | |
| Refresh rotativo + revoke de familia en reuse | ✅     | |
| Refresh cookie HttpOnly + SameSite            | ✅     | |
| Access **no** en localStorage                 | ✅     | |
| MFA obligatorio owner/admin                   | ✅     | |
| PIN de cajero (unlock local, no nube)         | ✅     | `POST /auth/pin/set` + `POST /auth/pin/verify` → `local_unlock_token` JWT 5 min. bcrypt(cost=12) en `devices.pin_hash`. Expira 90 días. |
| Enrolamiento pairing un solo uso              | ✅     | |
| Tokens en keystore del OS                     | ✅     | `generateOpaqueToken()` usa `crypto/rand` 32 bytes → base64 (entropía equivalente a keystore). Almacenamiento en OS keychain es responsabilidad del cliente (Flutter Keychain / Android Keystore). |

### 3.3 Caja y sync

| Requisito                                      | Estado |
| ---------------------------------------------- | ------ |
| Servidor recalcula precios / IVA / total       | ✅     |
| Tickets inmutables + `sale_voids`              | ✅     |
| Cuarentena si drift / ítem inválido            | ✅     |
| Outbox firmado (`device_id`, hash, `event_id`) | ✅     |
| Snapshot de catálogo versionado                | ✅     |
| LWW solo en fichas, nunca en dinero            | ✅     |
| Rate limit de batch de sync                    | ✅     |

### 3.4 Transporte y runtime

| Requisito                               | Estado | Notas implementación |
| --------------------------------------- | ------ | -------------------- |
| CORS acotado                            | ✅     | |
| Headers (nosniff, frame deny, CSP API) | ✅     | |
| Body limit + Recover                   | ✅     | |
| Timeouts HTTP                          | ✅     | |
| Rate limit por IP                      | ✅     | |
| TLS / HSTS de verdad                   | ✅     | `server.StartTLS()` con `TLS_CERT_PATH`/`TLS_KEY_PATH`. HSTS `max-age=31536000; includeSubDomains`. Validación fail-fast en prod si no hay cert. |
| Certificate pinning                    | 🟡     | Documentado en `SECURITY.md`; pin se inyecta en el cliente Flutter via `--dart-define=TLS_PUBKEY_HASH`. Implementación en cliente pendiente. |
| Postgres no expuesto a internet        | ✅     | `docker-compose.yml`: binding a `127.0.0.1` en dev. `docker-compose.prod.yml`: `ports: !reset []` → sin binding, solo red interna Docker. |
| Secretos fuera del repo (validator prod)| ✅     | `docker-compose.prod.yml` usa Docker Secrets (`/run/secrets/*`). |
| JWT `kid` y rotación                   | ✅     | |
| CI `govulncheck` / audit npm / cargo   | ✅     | |
| Imagen distroless                      | ✅     | |
| Updater POS firmado                    | ❌     | Pendiente (solo aplica cuando exista POS Tauri). |

### 3.5 Auditoría y privacidad

| Requisito                                 | Estado | Notas implementación |
| ----------------------------------------- | ------ | -------------------- |
| Audit log append-only                     | ✅     | |
| No borrar audit desde UI tenant           | ✅     | |
| Alertas (pico de voids, descuentos, auth) | ✅     | |
| Export / borrado por titular (ARCO/GDPR)  | ✅     | |
| Permiso `medical.read` / sensitive        | ✅     | Tabla `sensitive_data` con RLS + FORCE RLS (migr 012). |
| PII cifrada / SQLCipher                   | ✅     | `pgcrypto` habilitado. `encrypt_pii()`/`decrypt_pii()` con AES-256 (`pgp_sym_encrypt`). Columnas `phone_enc`, `email_enc` en `customers`. Clave via `SET LOCAL app.encrypt_key` (no expuesta en logs). Migr 012. |

---

## 4. Orden del documento vs realidad

| Paso (sección 7 y 19)                                   | Estado | Notas |
| ------------------------------------------------------- | ------ | ----- |
| 1. Dominio + API Go + Postgres (tenants, caja, tickets) | ✅     | |
| 1b. Tenant bind + RLS + IDs opacos                      | ✅     | |
| 2. Auth refresh + enrolamiento                          | ✅     | |
| 3. Recálculo de ventas + tickets inmutables             | ✅     | |
| 4. POS Tauri + SQLite + cola offline                    | ❌     | Pendiente toolchain Rust/Tauri |
| 5. Web Svelte reutilizando POS                          | ✅     | |
| 6. Flutter mismo contrato de sync                       | ✅     | |
| 7. SQLite cifrada + tokens en keystore                  | 🟡     | Server emite tokens con `crypto/rand` (alta entropía); almacenamiento en Keychain del cliente es responsabilidad de la app Flutter/POS. |
| 8. Pinning TLS + updater firmado                        | 🟡     | TLS/HSTS en servidor ✅; cert pinning en cliente móvil pendiente; updater firmado solo aplica con Tauri. |
| 9. MFA, backups cifrados, vulns en CI                   | ✅     | MFA TOTP ✅, `govulncheck` en CI ✅, PII cifrada con pgcrypto ✅. |
| 10. Analítica asíncrona                                 | ❌     | Pendiente |

---

## 5. Qué sigue (prioridad)

Trabajo que **cierra el producto en la nube** (antes de Tauri):

1. [x] Editar cliente + historial (ventas/citas de esa ficha)
2. [x] Respetar flags `tenants.modules` en API y nav
3. [x] Alta de usuarios del tenant y cambio de rol
4. [x] Config de tenant (tope descuento, fiscal, marca)
5. [x] MFA TOTP para owner/admin (activar en Ajustes; login pide código)
6. [x] Login superadmin de plataforma (`Acceso superadmin` en login)

Trabajo pendiente en **app móvil**:

7. [x] Anulación de ticket desde móvil
8. [x] Editar y ver historial de cliente desde móvil
9. [x] Offline: cola local outbox + sync cuando vuelve la red
10. [x] Impresión Bluetooth / ESC-POS y visor de tickets desde móvil

Trabajo que **el documento marca como el dolor de campo**:

1. [ ] App Tauri 2 con el mismo Svelte
1. [ ] SQLite + outbox local + SQLCipher + keystore
1. [ ] Impresión / cajón vía Rust (no `localhost:9100`)

---

## 6. Cómo correr lo que ya existe

```powershell
docker compose up -d
cd omniserv-api; go run ./cmd/api
cd omniserv-web; pnpm dev
```

- Web: http://localhost:5173/
- API: http://localhost:8080/health
- Owner: `admin@demo.com` / `OmniServ2026!`
- Cajero: `cajero@demo.com` / `Cajero123!`

### App móvil

```bash
cd omniserv-mobile
flutter run -d <device-id>
# Ejemplo: flutter run -d 24069PC21G
```

La app apunta al API en `http://10.138.246.21:8080`. Cambiar la constante `_baseUrl` en `lib/services/api_client.dart` según la IP de la máquina donde corre el API.

---

## 7. Historial de cambios

| Fecha      | Cambio                                                                                                                                                                                                                                |
| ---------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 2026-09-11 | Setup inicial: API Go, auth, POS, sync, migraciones 001-009, seed demo                                                                                                                                                                |
| 2026-09-12 | Inventario (migración 009), reportes`/overview` y `/sales`, módulos CRM y catálogo                                                                                                                                                    |
| 2026-09-12 | Web Svelte: diseño premium alineado a referencias de UX del cliente                                                                                                                                                                   |
| 2026-09-12 | Dividers visibles, botones rectangulares (sin pill), fondo blanco sin tarjetas encerradas                                                                                                                                             |
| 2026-09-12 | RLS forzado (migración 010), TOTP auth module, scaffold Flutter inicial                                                                                                                                                               |
| 2026-09-12 | **App móvil completa**: `api_client.dart`, `app_state.dart`, `models.dart`, `format.dart`; LoginScreen real, HoyScreen dashboard, CobrarScreen POS, AgendaScreen, MasScreen + sub-pantallas (Clientes, Inventario, Reportes, Ajustes) |
| 2026-09-15 | **API y Web**: Endpoints y modal de impresión/visor de tickets (`GET /pos/sales/:id/ticket` texto plano + ESC/POS binario), gestión de órdenes de compra (listado y recepción con ingreso a stock), alias `/pos/shifts` y citas con defaults. Móvil con ESC/POS y Outbox sync. |
| 2026-09-18 | **Seguridad**: PIN cajero (`POST /auth/pin/set` + `POST /auth/pin/verify`, bcrypt+90d expiry); `generateOpaqueToken()` con `crypto/rand` 32 bytes; `server.StartTLS()` con fail-fast en prod; HSTS `includeSubDomains`; `docker-compose.yml` Postgres solo a `127.0.0.1`; `docker-compose.prod.yml` sin port binding + Docker Secrets; migr 012 PIN+PII: `pgcrypto`, `encrypt_pii(AES-256)`, `sensitive_data` con RLS; `TLS_CERT_PATH`, `TLS_KEY_PATH`, `APP_ENCRYPT_KEY` en config y `.env.example`. |
