# OmniServ — Recomendación de stack, arquitectura y seguridad

Documento de decisión técnica para el SaaS multitenant de gestión y POS para PyMEs de servicios (talleres, centros de estética, clínicas menores, etc.).

**Prioridades:** optimizar el sistema (RAM, latencia, hardware de terminales, sync) y construir seguridad de producto, no parches al final.

---

## 1. Qué es el producto

Solución SaaS con arquitectura multitenant, modular:

- **POS:** cobros y flujo de caja diario.
- **Citas y reservas:** agenda y turnos.
- **CRM básico:** historial, servicios, fichas.
- **Inventario:** insumos, piezas, stock.

Tres superficies de acceso:

1. **Web (nube):** panel y operación por navegador.
2. **Terminal POS local:** escritorio con modo offline, tickets y cola de sincronización.
3. **Móvil:** agenda, monitoreo y ventas rápidas, también offline.

El documento funcional pide:

- UI liviana (lógica de presentación en el cliente, menos carga de servidor).
- Continuidad operativa sin red.
- Módulos habilitables por giro del cliente.
- Optimizar consumo de hardware en terminales.

---

## 2. Decisión de arquitectura: monolito modular, no microservicios

**No arrancar con microservicios.**

Para este producto, muchos servicios empeoran CPU/RAM, latencia, fallos de red en el POS y costo operativo.

Lo óptimo:

- **Un solo binario / API** con módulos internos: POS, citas, CRM, inventario, auth, sync, audit.
- Flags por tenant: `pos`, `agenda`, `crm`, `inventory`.
- Extraer un proceso aparte **solo** si un módulo lo exige de verdad (pasarela de pagos, analítica pesada, workers de reportes).

Módulos = paquetes en el mismo proceso, no servicios HTTP entre sí.

---

## 3. Qué hay que optimizar de verdad

El mayor ahorro no es “el framework más rápido en un benchmark”, sino **un núcleo de dominio + clientes livianos + sync local**.

| Superficie | Cuello de botella |
|---|---|
| Terminal POS | RAM, disco, arranque, red inestable |
| Web | JS enviado, TTI, round-trips a la API |
| Móvil | Batería, storage, sync |
| Backend | Aislamiento de tenant, transacciones, colas de sync |
| Plataforma | Tres clientes distintos si no se comparte dominio |

---

## 4. Stack recomendado

### 4.1 Backend: Go (Fiber o Echo) + PostgreSQL

Por qué:

- Binario único, poca RAM, alto throughput (POS concurrente + sync).
- Ideal para outbox / colas de sincronización y transacciones de caja.
- Multitenancy con `tenant_id` + **Row Level Security (RLS)** en Postgres: aislamiento sin un schema por cliente al inicio.
- Analítica: jobs en el mismo proceso o un worker Go; más adelante read-replica, no un microservicio.

**Alternativas (peores para densidad de tenants, válidas según el equipo):**

- Equipo 100% TypeScript: NestJS + Fastify (aceptable, más RAM).
- Equipo Python: FastAPI + uvloop (peor densidad que Go).

### 4.2 Web (nube): SvelteKit

El documento pide que el render y la lógica de UI vivan en el cliente sin saturar el servidor.

- Compila a JS mínimo (mejor peso y CPU de navegador que React/Next).
- SSR para panel admin; POS web casi 100% cliente.
- PWA como fallback si el escritorio no está instalado.

SolidStart es similar en rendimiento; Svelte tiene ecosistema más maduro para un producto comercial.

### 4.3 POS local: Tauri 2 + el mismo Svelte

**No usar Electron.** Un POS Electron suele irse a 150–300 MB RAM.

Tauri:

- Shell nativo + WebView, núcleo en Rust.
- Típico: 30–80 MB.
- SQLite embebido + cola de sync (outbox) al volver la red.
- Impresión de tickets, cajón, lectores: plugins nativos.

Eso alinea el requisito de optimizar hardware en terminales.

### 4.4 Móvil: Flutter

- Un código Android/iOS, UI nativa.
- SQLite / Drift + la misma cola de sync que el POS.
- Más predecible offline que Cordova/Ionic.

Si el equipo no quiere Dart: Kotlin Multiplatform (más trabajo). React Native queda por debajo en consistencia offline y peso.

### 4.5 Datos y sync

| Capa | Tecnología / patrón |
|---|---|
| Nube | PostgreSQL (transacciones, RLS, índices por tenant) |
| POS / móvil | SQLite local |
| Sync | Outbox: venta local → cola → réplica |
| Conflictos | Last-write-wins en catálogo/fichas; **ticket de venta inmutable** |
| Cobro | Cache local de catálogo/precios (no pegarle a la API en cada venta) |
| Redis | Solo sesiones y rate-limit, **no** base de negocio |

---

## 5. Por qué no otros stacks

| Opción | Problema para este producto |
|---|---|
| Microservicios (Nest + N APIs) | Más RAM, más latencia, más fallos de red en el POS |
| Next.js + Electron + React Native | Tres runtimes JS pesados; peor en terminal barata |
| Laravel / Django monolito clásico | Productivo, peor densidad de tenants y peores clientes nativos |
| Firebase / Supabase como núcleo | Offline POS + caja + tickets + fiscalidad se pelean con el modelo |

---

## 6. Arquitectura objetivo

```
                    ┌─────────────────────────┐
   Web (SvelteKit) ─┤                         │
   POS (Tauri+SQL) ─┤  API Go (módulos)       ├── PostgreSQL
   App (Flutter)   ─┤  Auth · POS · Citas     │      RLS por tenant
                    │  CRM · Stock · Sync     │
                    │  Audit                  │
                    └─────────────────────────┘
```

Flujo de request (estructura + seguridad en el mismo proceso):

```
Request
  → TLS / proxy
  → auth (token + device)
  → tenant bind (RLS)
  → RBAC
  → módulo (POS / citas / …)
  → validación de dominio (el servidor recalcula)
  → outbox / DB
  → audit log
```

No hace falta un microservicio de auth. Sí hace falta un paquete `auth` y un paquete `audit` usados por todos los módulos.

---

## 7. Orden de implementación

1. Dominio + API Go + Postgres (tenants, caja, tickets inmutables).
2. POS Tauri + SQLite + cola offline (el flujo que más duele en campo).
3. Web SvelteKit reutilizando componentes/API del POS.
4. Flutter copiando el **contrato de sync**, no reinventándolo.
5. Analítica asíncrona (agregados periódicos), no queries pesadas en el cobro.

---

## 8. Seguridad: modelo de amenaza

La seguridad en este producto es **aislamiento de tenant + integridad de caja + sync offline**. Si eso falla, el resto de la arquitectura no importa.

El POS **no es de confianza**. El servidor es la única fuente de verdad para precios, stock, permisos y totales.

| Amenaza | Ejemplo |
|---|---|
| Tenant cruzado | Un taller ve ventas de otro |
| Terminal robada / PC compartida | SQLite con tickets y clientes en disco |
| Empleado interno | Descuento fantasma, anulación de ticket, caja abierta |
| Red inestable / MITM | Sync de ventas por WiFi del local |
| App / POS adulterado | Cliente modificado que manda precios falsos |
| Token robado | Sesión de admin en el celular |
| Abuso de API | Enumeración de tenants, brute force, scraping |

---

## 9. Multitenancy (frontera más importante)

- Un `tenant_id` en casi todas las tablas. Nunca un `WHERE` sin tenant.
- **RLS en PostgreSQL** como red de seguridad, no como único control. Si el código se olvida el filtro, la DB igual bloquea.
- Conexión a Postgres con un rol que **no es superuser**. `SET LOCAL app.tenant_id = '...'` al inicio de cada transacción.
- IDs opacos (`ULID` / `UUIDv7`), no enteros secuenciales públicos.
- El tenant **nunca** viaja en query string editable. Sale del **token / sesión**, no del body.
- Separar **plataforma (superadmin)** de **tenant admin**. Cuentas internas con otro issuer o audience.

**Regla:** si un endpoint recibe `tenant_id` del cliente, está mal diseñado.

---

## 10. Autenticación y autorización

### Identidad

- Access token corto (5–15 min) + **refresh rotativo** (una familia por dispositivo).
- Si se reusa un refresh viejo: **revocar toda la familia**.
- Web: access en memoria; refresh en cookie **HttpOnly + Secure + SameSite=Lax/Strict**. No localStorage.
- POS / móvil: token en **keystore del OS** (Windows DPAPI, macOS Keychain, Android Keystore, iOS Keychain). No en SQLite plano.
- MFA **obligatorio** para owner/admin del tenant; opcional para cajero.
- PIN de cajero **no es login a la nube**. Es unlock de turno en el dispositivo.

### Autorización

- RBAC por tenant: `owner`, `admin`, `cajero`, `tecnico`, `solo_agenda`.
- Permisos **en servidor** en cada comando (`sale.void`, `discount.apply`, `cash.drawer.open`).
- El POS puede cachear el rol; **cada sync revalida**. Un cajero no anula un ticket solo porque la UI lo muestra.

---

## 11. El POS miente: validar en el servidor

En cada venta sincronizada el API debe recalcular:

- Precios vigentes, impuestos, descuentos permitidos.
- Existencia de ítems / servicios.
- Que el cajero existía y tenía turno abierto.
- Que el total no viene “de confianza” del cliente.

Si hay drift: rechazar o poner en **cuarentena** (no aplicar stock). El ticket local puede imprimirse; el asiento en nube solo si pasa validación.

Tickets de venta: **inmutables**. Anulación = nuevo evento (`void`) con motivo, actor y timestamp. Nunca `UPDATE` del ticket original.

---

## 12. Sync offline (vector fácil de romper)

- Cola **outbox** firmada: cada evento con `device_id`, `actor_id`, `occurred_at`, `payload_hash`.
- **Idempotencia** por `event_id`: reintentos no duplican cobros.
- Reloj: guardar `client_time` y `server_time`; alertar drift > N minutos. No confiar 100% en el reloj del POS.
- Catálogo/precios: el dispositivo **baja** un snapshot versionado; no sube su lista de precios como verdad.
- Conflictos: LWW solo en ficha de cliente / notas. **Nunca** LWW en dinero ni stock.
- Rate limit y tamaño máximo de batch de sync por dispositivo.
- Dispositivo **enrolado** (pairing con código de un solo uso). Un instalador genérico no synca contra prod.

---

## 13. Datos en reposo (terminal robada)

- SQLite del POS **cifrada** (SQLCipher o equivalente) con clave en el keystore, no al lado del `.db`.
- Al logout / cierre de turno: wipe de cola ya sincronizada; retención mínima de PII.
- Autolock por inactividad (30–60 s en caja).
- Clientes (DNI, teléfono, historial clínico/taller): cifrar o tokenizar columnas sensibles. En clínicas: dato de salud, acceso auditado.
- Backups de Postgres: cifrados, retención definida, restore ensayado.
- Secretos de la API: nunca en el repo; env + secret manager.

---

## 14. Transporte y superficie HTTP

- TLS 1.2+ en todos lados; **HSTS** en web.
- POS/móvil: **certificate pinning** (o pinning a la CA). El WiFi del local es un ataque trivial si no.
- API: CORS estricto (orígenes de SvelteKit, no `*`).
- Headers web: CSP, `frame-ancestors 'none'`, `nosniff`, Referrer-Policy.
- Go: timeouts (`ReadHeader`, `Write`, `Idle`); body limit; no panic abierto al cliente.
- Rate limit por IP **y** por `tenant_id` + `device_id`.
- Reverse proxy (Caddy o Nginx) delante: TLS, bloqueo de paths raros. Postgres **no** expuesto a internet.

---

## 15. Hardware del POS

- Impresora, cajón, lector: solo el proceso Tauri (Rust) habla con el dispositivo. La UI web **no** abre puertos locales libres (`localhost:9100` abierto es un clásico).
- Apertura de cajón = comando autenticado + audit log.
- Actualizaciones del POS: **firmadas** (Tauri updater con minisign / ed25519). No “descargar el exe del Drive”.
- Instalar por tenant/dispositivo, no un binario genérico apuntando a la API de prod.

---

## 16. Auditoría (imprescindible en caja)

Log append-only, por tenant, de:

- Login, fallo de login, reuse de refresh.
- Apertura/cierre de turno y de cajón.
- Venta, descuento, anulación, devolución.
- Cambios de precio, de rol, de dispositivo enrolado.
- Sync rechazado.

Campos: quién / qué / cuándo / device / hash del payload.

Los logs de audit **no** se borran desde la UI del tenant.

Alertas: pico de anulaciones, descuentos > X%, muchos sync rechazados, login desde país nuevo.

---

## 17. Cadena de suministro y runtime

- Dependencias pinneadas; en CI: `govulncheck`, audit de npm/pnpm, `cargo audit`.
- Imagen distroless / scratch para el binario Go.
- Migraciones de DB solo hacia adelante, revisadas.
- Prod y staging separados; datos reales nunca en staging sin anonimizar.
- Least privilege en el VPS: proceso Go no corre como root.
- Secrets rotables; keys JWT con `kid` y rotación.

---

## 18. Privacidad y cumplimiento

- Minimización: no guardar DNI si el giro no lo pide.
- Export / borrado por titular (aunque no sea GDPR, evita dolores y es vendible).
- Clínicas: historial con permiso extra (`medical.read`), no el mismo que el cajero.
- Retención: tickets fiscales N años; fichas inactivas se anonimizan.

---

## 19. Orden práctico de seguridad (junto al producto)

1. Tenant bind + RLS + IDs opacos (si esto no está, no abrir el POS).
2. Auth con refresh rotativo + enrolamiento de dispositivos.
3. Recálculo de ventas en servidor + tickets inmutables.
4. SQLite cifrada + tokens en keystore.
5. Audit log de caja.
6. Pinning TLS + updater firmado.
7. MFA para owners, backups cifrados, vulns en CI.

La buena estructura (monolito modular) **ayuda** a la seguridad: un solo lugar aplica tenant, permisos y recálculo.

---

## 20. Resumen ejecutivo y estado de implementación

| Tema | Decisión de Arquitectura | Estado Actual en Repositorio |
|---|---|---|
| **Arquitectura** | Monolito modular (Echo), paquetes internos independientes | ✅ **Implementado** (`omniserv-api/internal/modules/*`) |
| **Backend & DB** | Go + PostgreSQL con RLS y UUIDv7 | ✅ **Implementado** (Migraciones 001-010, `WithTenant`) |
| **Web App** | Svelte 5 + TypeScript + Vite | ✅ **Implementado** (`omniserv-web`, panel, POS, compras) |
| **POS Local** | Tauri 2 + Svelte + SQLite outbox sync | 🟡 **Código listo**, pendiente toolchain Rust para .exe |
| **App Móvil** | Flutter con outbox sync offline + visor térmico | ✅ **Implementado** (`omniserv-mobile` funcional) |
| **Principio de Caja** | El cliente no es de confianza; el servidor recalcula precios e IVA | ✅ **Implementado** (`handleCreateSale` valida catálogo y tenant) |
| **Tickets** | Inmutables; anulación = evento auditado `sale_voids` | ✅ **Implementado** (Secuencia tenant, inmutable) |
| **Identidad & MFA** | Token corto + refresh rotativo + MFA TOTP + `kid` | ✅ **Implementado** (Cookie HttpOnly + cabecera `kid`) |
| **Auditoría & Privacidad** | Audit log append-only + Exportación/Supresión ARCO/GDPR | ✅ **Implementado** (`audit_logs`, `GET /export`, `DELETE`) |
| **Seguridad Runtime** | CI automatizado con `govulncheck` + Contenedor Distroless | ✅ **Implementado** (`.github/workflows/ci.yml`, `Dockerfile`) |

---

## 21. Resumen de Invariantes de Seguridad Garantizadas

1. **Multitenancy Estricto**: Ningún endpoint acepta `tenant_id` en el body o query string. Todo tenant proviene exclusivamente de las claims validadas del JWT y se inyecta a nivel de sesión transaccional con `SET LOCAL app.tenant_id` y `FORCE ROW LEVEL SECURITY`.
2. **Caja Blindada**: Precios, impuestos y descuentos máximos son calculados en el backend. Los tickets son inmutables y la anulación genera un evento enlazado en `sale_voids`.
3. **Privacidad y ARCO/GDPR**: Endpoints nativos para la exportación de fichas (`GET /customers/:id/export`) y anonimización irreversible de datos personales (`DELETE /customers/:id`).
4. **Cadena de Suministro y Ejecución**: Pipeline de CI con análisis de vulnerabilidades `govulncheck`, auditoría de dependencias NPM y generación de imágenes distroless no privilegiadas (`USER nonroot:nonroot`).
