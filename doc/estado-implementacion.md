# OmniServ — Estado de implementación

Seguimiento frente a `doc/recomendacion-stack-y-seguridad.md`.  
Última actualización: 2026-09-12.

**Leyenda**

| Símbolo | Significado |
|---|---|
| ✅ | Hecho y usable |
| 🟡 | Parcial (esquema o API sí, producto incompleto) |
| ❌ | No empezado |

---

## Resumen

| Área | Estado |
|---|---|
| Arquitectura monolito Go + Postgres + RLS | ✅ |
| API de caja, citas, CRM, inventario, sync, audit | 🟡 |
| Web Svelte + TypeScript (nube) | 🟡 |
| POS Tauri + SQLite cifrada + offline | ❌ |
| App Flutter + mismo contrato de sync | 🟡 | Cascarón visual (`omniserv-mobile`); sin API ni offline |
| Seguridad de caja (recalcular, tickets, tenant) | 🟡 |
| Seguridad de runtime (TLS, MFA, CI, pinning) | 🟡 | MFA TOTP + login superadmin; falta TLS/CI |

Lo que ya se puede usar: panel web contra API local, cobro online, turno, agenda, clientes, stock, reportes, pairing de dispositivos.  
Lo que **no** está: operación sin red en terminal, móvil, cifrado de SQLite.

---

## 1. Stack y arquitectura

| Requisito | Estado | Notas |
|---|---|---|
| Monolito modular, no microservicios | ✅ | Un binario, paquetes `internal/modules/*` |
| Backend Go (Echo) + PostgreSQL | ✅ | `omniserv-api` |
| Flags de módulos por tenant | ✅ | API `RequireModule` + nav y ajustes de tenant |
| Web SvelteKit | 🟡 | **Svelte 5 + Vite + TypeScript** (mismo Svelte para Tauri). No hay SSR SvelteKit |
| POS Tauri 2 + Svelte + SQLite | ❌ | Solo POS en navegador |
| Móvil Flutter | 🟡 | Shell login + Hoy / Cobrar / Agenda / Más |
| Redis solo sesión / rate-limit | 🟡 | Redis en Docker; rate-limit en memoria, no Redis |
| pnpm en frontend | ✅ | `omniserv-web` |

---

## 2. Producto (superficies y módulos)

| Módulo / flujo | API | Web | POS local | Móvil |
|---|---|---|---|---|
| Login / logout / refresh | ✅ | ✅ | ❌ | ❌ |
| Turno abrir / cerrar | ✅ | ✅ | ❌ | ❌ |
| Cobro (efectivo, tarjeta, transferencia) | ✅ | ✅ | ❌ | ❌ |
| Cliente en ticket | ✅ | ✅ | ❌ | ❌ |
| Descuento por línea (tope en servidor) | ✅ | ✅ | ❌ | ❌ |
| Anulación = evento `sale_voids` | ✅ | ✅ | ❌ | ❌ |
| Cajón (audit, no hardware) | ✅ | ✅ | ❌ | ❌ |
| Agenda crear / confirmar / completar / cancelar | ✅ | ✅ | — | ❌ |
| CRM altas y listado | ✅ | ✅ | — | ❌ |
| CRM edición / historial de servicios | ✅ | ✅ | — | ❌ |
| Catálogo alta de ítems | ✅ | ✅ | — | — |
| Inventario + ajuste + proveedores | ✅ | ✅ | — | ❌ |
| Órdenes de compra | 🟡 | ❌ | — | — |
| Reportes del día / mes | ✅ | ✅ | — | ❌ |
| Dashboard operativo (caja, citas, alertas) | ✅ | ✅ | — | — |
| Enrolamiento / pairing de dispositivos | ✅ | ✅ | ❌ | ❌ |
| Sync outbox offline | 🟡 | ❌ | ❌ | ❌ |
| Impresión de tickets | ❌ | ❌ | ❌ | ❌ |

### Checklist producto web

- [x] Login (access en memoria, refresh HttpOnly)
- [x] Dashboard “Hoy” (turno, alertas, agenda, tickets)
- [x] POS mostrador (tiles grandes, ticket, pagos)
- [x] Cerrar turno con conteo de efectivo
- [x] Citas con cliente, staff y datetime
- [x] Clientes (alta + listado)
- [x] Editar ficha e historial (ventas / citas)
- [x] Inventario, alta de ítem, ajuste ±1, proveedores
- [x] Reportes + anular ticket
- [x] Pairing de dispositivos
- [ ] Editar / borrar ficha de cliente
- [ ] Historial del cliente (ventas y citas)
- [ ] UI de órdenes de compra
- [x] Ocultar módulos según `tenants.modules`
- [x] Configuración de tenant (marca, fiscal, tope de descuento)
- [x] Alta de usuarios / cambio de rol
- [x] MFA en login (TOTP)
- [ ] PWA / modo offline en web

---

## 3. Seguridad (del documento de decisión)

### 3.1 Multitenancy

| Requisito | Estado |
|---|---|
| `tenant_id` en tablas de negocio | ✅ |
| Tenant sale del JWT, no del body | ✅ |
| IDs opacos UUIDv7 | ✅ |
| RLS + `SET LOCAL app.tenant_id` (`WithTenant`) | ✅ |
| FORCE RLS en tablas nuevas (010) | ✅ |
| Rol DB no superuser (`omniserv_app`) | 🟡 | Definido en migración; compose usa user de desarrollo |
| Superadmin ≠ tenant admin | ✅ | `/auth/platform/login` + listado de tenants |
| Queries inventory/reports sin `WithTenant` | ✅ | Corregido |

### 3.2 Auth

| Requisito | Estado |
|---|---|
| Access corto (~10 min) | ✅ |
| Refresh rotativo + revoke de familia en reuse | ✅ |
| Refresh cookie HttpOnly + SameSite | ✅ |
| Access **no** en localStorage | ✅ |
| MFA obligatorio owner/admin | 🟡 | TOTP opcional; si está activo, el login lo exige. No se fuerza aún en todas las cuentas |
| PIN de cajero (unlock local, no nube) | 🟡 | Columna `pin_hash`; no hay flujo |
| Enrolamiento pairing un solo uso | ✅ | API + UI; falta cliente Tauri que lo use |
| Tokens en keystore del OS | ❌ | Aplica a POS/móvil |

### 3.3 Caja y sync

| Requisito | Estado |
|---|---|
| Servidor recalcula precios / IVA / total | ✅ |
| Tickets inmutables + `sale_voids` | 🟡 | Hay evento void; también `UPDATE status` |
| Cuarentena si drift / ítem inválido | 🟡 | En sync; venta online rechaza o registra drift |
| Outbox firmado (`device_id`, hash, `event_id`) | 🟡 | Tablas + endpoint `/sync/batch`; ningún cliente lo usa |
| Snapshot de catálogo versionado | ✅ | `GET /sync/catalog` |
| LWW solo en fichas, nunca en dinero | 🟡 | Código de sync; no hay cliente offline |
| Rate limit de batch de sync | 🟡 | `SYNC_MAX_BATCH_SIZE` en config |

### 3.4 Transporte y runtime

| Requisito | Estado |
|---|---|
| CORS acotado | ✅ | `localhost:5173` en dev |
| Headers (nosniff, frame deny, CSP API) | ✅ |
| Body limit + Recover | ✅ |
| Timeouts HTTP | ✅ |
| Rate limit por IP | 🟡 | Memoria; falta tenant + device |
| TLS / HSTS de verdad | ❌ | HTTP local; `sslmode=disable` |
| Certificate pinning | ❌ |
| Postgres no expuesto a internet | 🟡 | Puerto 5432 publicado en Docker, `trust` en dev |
| Secretos fuera del repo | 🟡 | `private.pem` en gitignore; claves en disco local |
| JWT `kid` y rotación | ❌ |
| CI `govulncheck` / audit npm / cargo | ❌ |
| Imagen distroless | ❌ |
| Updater POS firmado | ❌ |

### 3.5 Auditoría y privacidad

| Requisito | Estado |
|---|---|
| Audit log append-only | ✅ | Tabla + llamadas en login, venta, void, cajón, pairing |
| No borrar audit desde UI tenant | ✅ | No hay endpoint de delete |
| Alertas (pico de voids, descuentos, país) | 🟡 | Vista SQL `alert_events`; no hay UI |
| Export / borrado por titular | ❌ |
| Permiso `medical.read` | ❌ | Solo flag `has_medical_data` |
| PII cifrada / SQLCipher | ❌ |

---

## 4. Orden del documento vs realidad

| Paso (sección 7 y 19) | Estado |
|---|---|
| 1. Dominio + API Go + Postgres (tenants, caja, tickets) | ✅ |
| 1b. Tenant bind + RLS + IDs opacos | ✅ |
| 2. Auth refresh + enrolamiento | 🟡 |
| 3. Recálculo de ventas + tickets inmutables | 🟡 |
| 4. POS Tauri + SQLite + cola offline | ❌ |
| 5. Web Svelte reutilizando POS | 🟡 | Web existe; no comparte paquete con Tauri |
| 6. Flutter mismo contrato de sync | ❌ |
| 7. SQLite cifrada + tokens en keystore | ❌ |
| 8. Pinning TLS + updater firmado | ❌ |
| 9. MFA, backups cifrados, vulns en CI | ❌ |
| 10. Analítica asíncrona | ❌ | Reportes síncronos en el mismo proceso |

---

## 5. Qué sigue (prioridad)

Trabajo que **cierra el producto en la nube** (antes de Tauri):

1. [x] Editar cliente + historial (ventas/citas de esa ficha)
2. [x] Respetar flags `tenants.modules` en API y nav
3. [x] Alta de usuarios del tenant y cambio de rol
4. [x] Config de tenant (tope descuento, fiscal, marca)
5. [x] MFA TOTP para owner/admin (activar en Ajustes; login pide código)
6. [x] Login superadmin de plataforma (`Acceso superadmin` en login)

Trabajo que **el documento marca como el dolor de campo**:

7. [ ] App Tauri 2 con el mismo Svelte
8. [ ] SQLite + outbox local + SQLCipher + keystore
9. [ ] Impresión / cajón vía Rust (no `localhost:9100`)
10. [ ] Flutter con el mismo `/sync/batch`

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
