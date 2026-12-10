# OmniServ — PROCESO DE RECONSTRUCCIÓN

Plan de trabajo y bitácora de la reconstrucción de seguridad del sistema y de la nueva app móvil por plantillas.
Base: `doc/auditoria-seguridad-y-plan-movil.md` (auditoría del 2026-09-24, commit `0d37a1c`).
Última actualización: 2026-12-10 (PWA publicada: https://arielxdd.github.io/OmniServ/ + servidor https://omniserv-wyag.onrender.com, evidencia C1–C12 en línea y reporte final H15; PWA.2, PWA.3, PWA.7, PWA.8 y PWA.9 ✅; antes, servidor de la demo en Render, plan gratuito, como pidió el profesor: PWA.9 🟡 probada en local con los límites de Render, PWA.8 vuelve a 🟡; falta que el equipo cree el servicio en Render y el dueño active Pages; antes, justificación de por qué la PWA requiere VPS y no solo GitHub Pages, H14; PWA.8 ⏸️; antes, PWA del POS para la rúbrica C1–C12: PWA.1, PWA.4 y PWA.6 ✅, PWA.2, PWA.3, PWA.5, PWA.7 y PWA.8 🟡, listo para que el dueño active GitHub Pages; antes, manuales de usuario con el flujo de clave y PIN D.40 ✅; antes, flujo del negocio con cuenta del sitio, cuenta del negocio, clave y PIN D.39 ✅; antes, iniciar sesión antes de pagar D.38 ✅, código de activación + PIN en POS web, PWA y `.exe` D.37 ✅, el POS muestra el plan contratado D.36 ✅; antes, entrar al POS y al `.exe` con un código al correo D.35 ✅, ensayo como cliente nuevo con el `.exe` descargado, nueva D.36; antes, `.exe` instalado abre el negocio D.29 ✅, folio por negocio QA.6 ✅, página de descargas y primeros pasos D.8 ✅, sin tarjeta de prueba 4242, D.1 🟡 en Chrome de la PC; antes, ensayo como cliente: POS sin internet D.20 ✅, descargas en la PC D.28 ✅, modo presentación y túnel D.30 ✅, escaparate pagado D.31 ✅, POS en el celular D.32 ✅, D.29 🟡, nuevas D.33 y D.34; antes, base local en la carpeta de datos D.17 ✅, CSP en Tauri F2.6 ✅, PWA en iPhone D.27 🟡; antes, diseño de las apps por plantilla en la computadora, D.26 ✅; antes, sin app general: cada cliente recibe la app de su plantilla, D.25 ✅; antes, Más funciones en el POS: D.23 ✅; un `.exe` por plantilla: D.24 ✅; antes, QR de transferencia en las apps por plantilla: D.22 ✅; antes, manual de usuario del POS: D.21 ✅, nueva D.22; antes, PWA sin internet: D.18 y D.19 ✅, nueva D.20; antes, primer `.exe` compilado: D.4 y F2.11 ✅ probadas en la app de escritorio, D.3 🟡, nueva D.17; antes, QA.16 resuelta, F2.11 y D.4 en 🟡: API real en la app de escritorio y terminal vinculada; D.3 ⏸️ por el Control de aplicaciones de Windows; antes, QA.16 registrada; antes, apps por plantilla como producto terminado: salón tipo gestor de tareas, restaurante con cuadro de mesas, sin barra inferior y con "Mi plan" arriba; activación por código probada en el teléfono y D.16 terminada; manual de las apps y videos de "Arma tu plan" para la presentación; diseño de la web dentro de cada app D.16; APK por plantilla sin VPS D.14 y "Más funciones" con precios en la membresía D.15; antes, QR de cobro por transferencia con varias cuentas, manual de usuario, apps de plantillas en el móvil y demostración en vivo; antes, reporte final de Desarrollo Móvil Integral con hallazgos QA.10–QA.12 y evaluación comparativa con QA.13–QA.15).

**Regla de este documento:** cada vez que se empieza una sesión de trabajo se agrega una entrada en la [Bitácora](#6-bitácora-de-sesiones) con qué se va a hacer. Al terminar se anota qué se hizo, qué quedó pendiente y el commit. Las tablas de tareas se actualizan en la misma sesión.

**Leyenda**

| Símbolo | Significado                                   |
| ------- | --------------------------------------------- |
| ✅      | Hecho y verificado (compila / probado)        |
| 🔧      | En progreso                                   |
| 🟡      | Parcial (falta prueba o una parte)            |
| ❌      | No empezado                                   |
| ⏸️      | Pausado / bloqueado (ver nota)                |

---

## Resumen ejecutivo

| Fase | Objetivo | Estado | Avance |
| ---- | -------- | ------ | ------ |
| **Fase 0** | Cerrar los agujeros críticos y altos que se corrigen con pocos cambios | ✅ | 9 / 9 |
| **Fase 1** | Aislamiento real entre negocios (RLS efectiva), TLS y límites de intentos | 🟡 | 6 / 7 (F1.5 🟡) |
| **Fase 2** | Endurecimiento: móvil seguro, PII, CI, infraestructura, respaldos y monitoreo | 🔧 | 5 / 14 (F2.2 🟡) |
| **M1** | Activación de la app móvil por código de plantilla | 🟡 | 4 / 8 (M1.2 ⏸️ pagos; M1.5–M1.7 falta teléfono físico) |
| **M2** | Núcleo offline de la app (base local cifrada, sync) | 🟡 | 2 / 7 (M2.1, M2.2, M2.4, M2.5 🟡: falta teléfono físico; M2.7 ❌) |
| **M3** | Módulo Inventario local | 🔧 | 0 / 5 (M3.1 🟡) |
| **M4** | Módulo Punto de venta móvil | ❌ | 0 / 5 |
| **M5** | Módulo Receptor de reservas (peluquería) | ❌ | 0 / 7 |
| **M6** | Piloto con negocios reales | ❌ | 0 / 3 |
| **PA** | Panel de administración de la plataforma (planes por negocio) | 🔧 | 3 / 5 |
| **QA** | Errores encontrados en el ensayo con datos de práctica y en la prueba de la app | 🔧 | 8 / 16 (faltan QA.4, QA.9, QA.10–QA.15) |
| **D** | Distribución e instalables (web instalable, Windows, Android) | 🔧 | 29 / 40 (D.1, D.3, D.6, D.12, D.14, D.15, D.27 🟡; D.33 ⏸️) |
| **PWA** | PWA del POS para la rúbrica C1–C12 (GitHub Pages + servidor) | 🟡 | 8 / 9 (publicada en Pages + Render; falta PWA.5 con la cámara de un teléfono; reporte `doc/H15_Reporte_Final_PWA.pdf`) |

**Orden de trabajo:** Fase 0 → Fase 1 → (Fase 2 en paralelo con M1 y M2) → M5 → M3 → M4 → M6.

---

## 1. Fase 0: agujeros críticos (antes de cualquier cliente real)

| ID | Tarea | Hallazgo | Archivos | Estado |
| -- | ----- | -------- | -------- | ------ |
| F0.1 | Validar `aud`, `iss` y `alg` en `AuthJWT`; rechazar tokens `local_unlock` y `admin` en rutas normales; validar algoritmo también en `handleLoginMFA` | C3 | `internal/platform/middleware/middleware.go`, `internal/modules/auth/auth.go` | ✅ |
| F0.2 | `/auth/pin/verify` deja de emitir tokens de red (o exige credencial de dispositivo) + bloqueo tras 5 intentos | C2 | `auth.go` | ✅ |
| F0.3 | Quitar `modules` de `PATCH /tenant`; `RequireModule` pasa a *fail-closed* | C4 | `internal/modules/tenant/tenant.go`, `middleware.go` | ✅ |
| F0.4 | `PATCH /users/:id`: solo un owner asigna o modifica owners; un admin no puede tocar a un owner | H1 | `auth.go` | ✅ |
| F0.5 | Refresh: revisar `status` del usuario y del tenant; revocar sesiones al suspender o cambiar rol; no ignorar errores | H2 | `auth.go` | ✅ |
| F0.6 | Móvil: eliminar el fallback `pin.length == 4` y las credenciales demo precargadas en release | H4, H6 | `omniserv-mobile/lib/state/app_state.dart`, `lib/screens/login_screen.dart` | ✅ |
| F0.7 | Validar `quantity > 0`, `0 ≤ discount ≤ max_discount_pct`, pagos y `shift_id` en POS y sync (una función compartida) | H5 | `internal/modules/pos/pos.go`, `internal/modules/sync/sync.go` | ✅ |
| F0.8 | Migración 013: `CHECK` de cantidad y descuento en `sale_items` (+ pagos > 0 y columnas de bloqueo de PIN para F0.2) | H5 | `migrations/013_fase0_checks_y_bloqueo_pin.*.sql` | ✅ |
| F0.9 | Hash bcrypt dummy válido (anti-enumeración) y no registrar emails en logs | H8 | `auth.go` | ✅ |

---

## 2. Fase 1: aislamiento real, TLS y límites

| ID | Tarea | Hallazgo | Archivos | Estado |
| -- | ----- | -------- | -------- | ------ |
| F1.1 | La API se conecta como `omniserv_app` (sin superusuario) y el superusuario queda solo para migraciones | C1 | `.env.example`, `docker-compose*.yml`, `config.go` | ✅ |
| F1.2 | Función `SECURITY DEFINER` (o rol `omniserv_auth`) para login, refresh, PIN y auditoría sin tenant (+ vista `alert_events` con `security_invoker`) | C1 | `migrations/014_rls_efectiva_auth_definer.*.sql`, `auth.go` | ✅ |
| F1.3 | `customer.upsert` sin escritura entre tenants (`WHERE customers.tenant_id = EXCLUDED.tenant_id`) | C1 | `sync.go` | ✅ |
| F1.4 | Tests de integración "tenant A no ve ni modifica datos de tenant B" en cada módulo | C1 | `omniserv-api/internal/**/..._test.go` | ✅ |
| F1.5 | TLS real: Caddy delante con Let's Encrypt, o `StartTLS()` en `main.go`; `IPExtractor` con proxy de confianza (falta probar Let's Encrypt con un dominio real → M6.1) | C5, M1 | `cmd/api/main.go`, `server.go`, `docker-compose.prod.yml`, `Caddyfile` | 🟡 |
| F1.6 | Rate limit en Redis por cuenta, dispositivo e IP para login, MFA, PIN, pairing y activación | M1 | `server.go`, nuevo `internal/platform/ratelimit` | ✅ |
| F1.7 | MFA: reautenticación para setup y disable, secreto cifrado, 5 intentos máximo y MFA obligatorio para superadmin y owners | H3 | `auth.go`, `totp.go` | ✅ |

---

## 3. Fase 2: endurecimiento

| ID | Tarea | Hallazgo | Estado |
| -- | ----- | -------- | ------ |
| F2.1 | Seed lee contraseñas del entorno y se niega a correr en producción; contraseñas de roles fuera de las migraciones 007 y 011 | H6 | ✅ |
| F2.2 | Móvil: `flutter_secure_storage` para tokens; refresh token en el body para `mobile`/`pos` | H7 | 🟡 |
| F2.3 | Móvil: sin cleartext ni CAs de usuario en release; URL por flavor; keystore de release propio; `allowBackup=false`; inyectar `LICENSE_PUBKEY_B64` en el build de release (sin ella ninguna licencia es válida) | H7 | ✅ |
| F2.4 | Pinning SPKI correcto con pin de respaldo | M3 | ✅ |
| F2.5 | PII: cifrado real de `phone`/`email` (+ HMAC para búsqueda) o eliminar la promesa | M4 | ❌ |
| F2.6 | CSP en Tauri: `tauri.conf.json` con `default-src 'self'`, scripts solo propios, estilos propios y de Google Fonts, imágenes `data:`/`blob:`/`https:`, `connect-src` con la IPC y la API (el script de instaladores pone la API de cada compilación), `object-src 'none'` y `frame-ancestors 'none'`; `dangerousDisableAssetCspModification` solo para `style-src` (Svelte usa atributos `style`). Probado en el `.exe` de Salón: plantilla, POS, renovación de sesión e IPC sin ninguna violación; un `fetch` a otro dominio y un script inyectado quedan bloqueados | M5 | ✅ |
| F2.7 | Mensajes de error genéricos al cliente; corregir nil pointer en `AuthJWT`; `FOR UPDATE` en rotación de refresh (el nil pointer y los errores de venta/sync ya se corrigieron en F0.1/F0.7; faltan el resto de módulos y el `FOR UPDATE`) | M6, M7, M8 | ❌ |
| F2.8 | `.dockerignore` + healthcheck que funcione en distroless; `sslmode` configurable | M2, M10 | ❌ |
| F2.9 | CI: `gosec`, `gitleaks`, `go test -race`, `flutter analyze`/`test`; quitar `\|\| true` del audit (gitleaks debe ignorar `omniserv-mobile/test/fixtures/*.pem`, claves solo de tests) | M11 | ❌ |
| F2.10 | Auditoría transaccional y *append-only*, backups cifrados y alertas de seguridad | Bajos | ❌ |
| F2.12 | MFA: impedir reutilizar el mismo código TOTP dentro de su ventana (guardar el último contador usado) | H3 | ❌ |
| F2.13 | Respaldos automáticos: `pg_dump` diario cifrado, copiado **fuera de la VPS** (Backblaze B2 / Cloudflare R2), retención 7 diarios + 4 semanales + 12 mensuales, y **restauración probada** en una base limpia (separa de F2.10 la parte de backups) | Bajos | ❌ |
| F2.14 | Monitoreo: aviso si `/health` deja de responder (UptimeRobot o similar), alerta de disco > 80 %, de certificado TLS por vencer y de respaldo que no corrió | Bajos | ❌ |
| F2.11 | POS web/Tauri: iniciar sesión con un `device_id` enrolado, porque `/sync/batch` exige el claim `did` — "Esta terminal" en Ajustes vincula con el código de pairing y el login manda el `device_id` (si fue revocado, entra sin él); probado en el navegador y en la app de escritorio compilada (2026-12-06) | H5 | ✅ |

---

## 4. App móvil por plantillas (M1 a M6)

### M1: Activación por código de plantilla

| ID | Tarea | Estado |
| -- | ----- | ------ |
| M1.1 | Migración: tabla `activation_codes` (hash, módulos, máximo de dispositivos, expiración) con RLS | ✅ |
| M1.2 | Generación del código en el servidor al confirmar el pago (reemplaza `OMNI-*-2026` fijos en `ArmaTuPlan.svelte` y `GestorInventarioMovil.svelte`) — falta el disparo automático desde el cobro (⏸️ proveedor de pagos) | 🟡 |
| M1.3 | `POST /activation/redeem` público con rate limit: enrola el dispositivo y devuelve credencial + licencia JWS + manifiesto | ✅ |
| M1.4 | Licencia JWS firmada (tenant, device, módulos, expiración) + renovación en cada sync + periodo de gracia offline (servidor; la verificación en la app es M1.7) | ✅ |
| M1.5 | Flutter: pantalla única de código / QR al abrir la app vacía | 🟡 |
| M1.6 | Flutter: pantalla de descarga con progreso (config → datos → empleados) | 🟡 |
| M1.7 | Flutter: módulos visibles solo según la licencia verificada con clave pública embebida | 🟡 |
| M1.8 | Panel web: listar y desvincular dispositivos (borrado remoto) | ✅ |

### M2: Núcleo offline

| ID | Tarea | Estado |
| -- | ----- | ------ |
| M2.1 | Drift + SQLCipher; clave de la base de datos en secure storage — falta prueba en teléfono físico | 🟡 |
| M2.2 | Outbox genérico (reemplaza la cola en `SharedPreferences`) → `POST /device/sync/batch` (teléfono) y `/pos/sales` (modo dueño) — falta prueba en teléfono físico | 🟡 |
| M2.3 | `GET /device/sync/pull?since=` en la API (deltas de catálogo, existencias y empleados) | ✅ |
| M2.4 | Empleados + PIN local (hash descargado, bloqueo por intentos, bloqueo por inactividad) — falta prueba en teléfono físico | 🟡 |
| M2.5 | Sync en segundo plano (`workmanager`) — solo Android; falta prueba en teléfono físico y configurar iOS (BGTaskScheduler) cuando haya firma de Apple | 🟡 |
| M2.6 | Reorganizar `omniserv-mobile/lib` en carpetas por módulo | ✅ |
| M2.7 | Modo dueño: las ventas sin red se envían con el token de quien tenga la sesión al sincronizar (si cambia el usuario, se atribuyen al nuevo). Ligar cada venta pendiente a su usuario o migrar el modo dueño al outbox por dispositivo | ❌ |

### M3: Inventario local

| ID | Tarea | Estado |
| -- | ----- | ------ |
| M3.1 | Escáner de códigos de barras (`mobile_scanner`) — escaneo y búsqueda local en el catálogo; falta probarlo en teléfono y usarlo en el conteo (M3.2) | 🟡 |
| M3.2 | Conteo cíclico con diferencia contra el sistema | ❌ |
| M3.3 | Ajustes con motivo obligatorio enviados como deltas (evento `inventory.adjust`) | ❌ |
| M3.4 | Recepción de órdenes de compra | ❌ |
| M3.5 | Alta rápida de producto con foto (owner/admin) | ❌ |

### M4: Punto de venta móvil

| ID | Tarea | Estado |
| -- | ----- | ------ |
| M4.1 | Carrito offline sobre la base local | ❌ |
| M4.2 | Turno de caja y arqueo sobre la base local | ❌ |
| M4.3 | Impresión Bluetooth ESC/POS | ❌ |
| M4.4 | Compartir ticket como imagen/PDF | ❌ |
| M4.5 | Límite de descuento aplicado en el teléfono y en el servidor | ❌ |

### M5: Receptor de reservas (peluquería)

| ID | Tarea | Estado |
| -- | ----- | ------ |
| M5.1 | `POST /public/{slug}/bookings` con captcha, rate limit y validación de horario | ❌ |
| M5.2 | Tabla `device_push_tokens` + registro de FCM desde la app | ❌ |
| M5.3 | Envío de push sin datos personales al crear una reserva | ❌ |
| M5.4 | Bandeja de reservas en Flutter (pendientes / confirmadas / hoy) | ❌ |
| M5.5 | Aceptar / reprogramar / rechazar, también desde la notificación | ❌ |
| M5.6 | Conectar `AgendarCliente.svelte` al endpoint público | ❌ |
| M5.7 | Enlace de un solo uso para que el cliente vea o cancele su reserva | ❌ |

### M6: Piloto

| ID | Tarea | Estado |
| -- | ----- | ------ |
| M6.1 | Preparar entorno de staging con TLS | ❌ |
| M6.2 | Piloto con 1 o 2 negocios reales | ❌ |
| M6.3 | Repetir la auditoría con pruebas dinámicas (OWASP ZAP, MobSF) | ❌ |

### PA: Panel de administración de la plataforma (superadmin)

| ID | Tarea | Estado |
| -- | ----- | ------ |
| PA.1 | API: listar negocios que compraron con su plan completo, ver el detalle (usuarios, compras) y editar el plan de cada negocio (nivel, servicios, usuarios, sucursales, periodo, estado), con auditoría | ✅ |
| PA.2 | Panel web `/plataforma`: login del superadmin y pantalla para administrar los planes por negocio; responsivo para celular y tablet (revisado en Chrome a 390, 820, 1180 y 1366 px) | ✅ |
| PA.3 | Hacer cumplir el número de usuarios y sucursales del plan (hoy solo se registra; ninguna ruta lo limita) | ❌ |
| PA.4 | Corte inmediato al quitar módulos o suspender: hoy aplica al renovar el token de acceso (hasta `JWT_ACCESS_EXPIRY_MINUTES`, 10 min) | ❌ |
| PA.5 | Servir el panel web en producción: `Caddyfile` y `docker-compose.prod.yml` solo publican la API (resuelto con D.2) | ✅ |

### QA: Hallazgos del ensayo con datos de práctica (2026-11-17)

Detalle y evidencia en `doc/academico/PRUEBA_MAGO_DE_OZ_Y_SISTEMA_OMNISERV.docx` (casos P01–P37).

| ID | Tarea | Gravedad | Estado |
| -- | ----- | -------- | ------ |
| QA.1 | Recibir una orden de compra falla con 500: `inventory.go` usa el tipo `purchase_receive` (la tabla solo acepta `purchase`) e ignora el error con `_, _ =` | Alta — upsert con `RETURNING` y tipo `purchase`; los errores ya no se ignoran (P14) | ✅ |
| QA.2 | Anular una venta no devuelve las existencias (`handleVoidSale`) | Alta — la anulación devuelve las existencias con movimiento `return` y bloquea la venta (`FOR UPDATE`) para no devolver dos veces (P25) | ✅ |
| QA.3 | Vender más de lo que hay: la venta pasa y la existencia no cambia ni avisa (`pos.go`, `quantity >= $1`) | Media — la venta descuenta siempre; si queda en negativo responde `stock_warnings` y se registra en el log (P22) | ✅ |
| QA.4 | Las 28 etiquetas `validate:"..."` no se ejecutan (no hay validador en Echo); p. ej. anular con motivo de 1 letra | Media | ❌ |
| QA.5 | Estado de cita inválido responde 404 con el mensaje de PostgreSQL (`appointments.go:215`; parte de F2.7) | Media — se valida el estado antes de la base: 400 con los valores permitidos (P17) | ✅ |
| QA.6 | `ticket_number_seq` es global: los folios saltan entre negocios y revelan su volumen | Media — Hecho (2026-12-06): migración 026, contador `tenant_ticket_counters` por negocio con RLS y `next_ticket_number()` en `pos.go` y `sync.go`; los folios emitidos no cambian. Verificado: negocio nuevo 1, 2; negocio con ventas sigue en 9, 10; venta sin red sincronizada con 11; la 026 baja y sube en una transacción | ✅ |
| QA.7 | `/device/sync/batch` cuenta los duplicados como `applied` | Baja — los reenvíos salen en `duplicates`, no en `applied` (P33); las apps solo usan `rejected_items` | ✅ |
| QA.8 | Las ventas no registran movimiento en `inventory_movements` (sin historial de salidas) | Baja — cada venta deja un movimiento `sale` con su `reference_id` | ✅ |
| QA.9 | Mago de Oz con clientes reales: la página pública de reservas debe enviar la reserva al equipo, mostrar servicios y personal reales y no prometer un WhatsApp que no envía | — | ❌ |
| QA.10 | Móvil, modo dueño: al abrir turno la API responde `shift_id` y `Shift.fromJson` lee `id`; la primera venta sale con `shift_id` vacío y la API la rechaza con 422 (visto el 2026-11-27) | Alta | ❌ |
| QA.11 | Móvil, modo dueño: `AppState.checkout` encola la venta ante **cualquier** error (también 4xx): muestra ticket `OFF-…` de una venta rechazada y la reintenta para siempre. Encolar solo errores de red/5xx | Alta | ❌ |
| QA.12 | Móvil, Ajustes/Más: "Efectivo esperado $0.00" con ventas en efectivo (Reportes sí calcula $1,207.60) y Ajustes no muestra nombre ni correo del usuario | Baja | ❌ |
| QA.13 | `coreModules()` en `quote.go` activa siempre `pos`: con cualquier compra se obtiene el punto de venta sin pagar el servicio "caja" | Media | ❌ |
| QA.14 | El cotizador no tiene paquete para el nicho piloto (estética/barbería) y Emprendedor ($249) da lo mismo que A la Carta ($0); decidir precios antes de probar H2 | Media | ❌ |
| QA.15 | Las citas no funcionan sin internet: `applyEvent` en `sync.go` no tiene evento de cita y H1 lo promete. Construirlo o ajustar la promesa | Media | ❌ |
| QA.16 | POS en navegador: las ventas hechas sin internet no llegan al servidor. `WebOutbox.sync()` (`omniserv-pos/src/lib/outbox.ts`) no envía `payload_hash` ni `client_time`, y `processEvent` (`sync.go`) rechaza el evento porque el hash no coincide; además espera `processed` y la API responde `applied`, así que la cola nunca se vacía y reenvía las mismas ventas. Resolver junto con F2.11 (mandar el `device_id` enrolado). La app de escritorio Tauri usa otro camino (no revisado) | Media — `outbox.ts` envía `payload_hash` y `client_time`, lee `applied`/`duplicates`/`rejected_items` y solo encola cuando no hay red (un 4xx ya no se guarda); probado en el navegador | ✅ |

### D: Distribución e instalables

Plan y razones en `doc/distribucion-y-datos.md`. Una app por plataforma; el código de activación decide los módulos. Las plantillas de sitio (lado consumidor) no se instalan: se publican en la web.

| ID | Tarea | Estado |
| -- | ----- | ------ |
| D.1 | POS web instalable (PWA): manifest, íconos 192/512 y maskable, `theme-color` — en Chromium el manifest no da errores de instalación (2026-12-06, con el service worker de D.19); falta confirmarlo en Android — 2026-12-06: Chrome 158 de la PC (perfil normal) da 0 errores de instalación en `/negocio/` ("Mi negocio · punto de venta") y en las apps `?app=salon` y `?app=mostrador`. Falta verlo en Chrome de Android (por el túnel) | 🟡 |
| D.2 | Producción sirve la web pública y el POS (con `/plataforma`) por Caddy, con `/api` al mismo dominio y fallback de SPA (cubre PA.5) | ✅ |
| D.3 | Instalador de Windows (Tauri): solo NSIS, en español, sin pedir administrador, íconos generados, CLI de Tauri en el proyecto — primer instalador compilado (`OmniServ POS_1.0.0_x64-setup.exe`, 3.6 MB) tras desactivar el usuario el Control inteligente de aplicaciones; se corrigió que los comandos `pub` de `lib.rs` chocaban con la macro de Tauri. Falta: ejecutar el instalador en una PC limpia y compilarlo con la URL de producción (`VITE_API_URL`) cuando haya dominio | 🟡 |
| D.4 | Tauri: la app empaquetada llama a la API real y su sesión no depende de la cookie — `VITE_API_URL` al compilar, audiencia `pos` con refresh en el body (guardado local), CORS para `tauri.localhost`/`tauri://localhost`; la cola de Rust envía el payload tal cual (`RawValue`), al `API_BASE` real y con el `device_id` vinculado. Probado en el `.exe` compilado: login contra `localhost:8080`, la sesión sobrevive a recargar, venta sin red guardada en SQLite y sincronizada por Rust (`applied`, ligada a la terminal) | ✅ |
| D.5 | Tauri: firma de código (certificado o Microsoft Store) y auto-actualización (`tauri-plugin-updater` + clave de firma + URL de descargas) | ❌ |
| D.6 | Android: `applicationId` definitivo, keystore de release, dominio https y AAB para Google Play (prueba cerrada) con `scripts/build-release.sh` — hecho: `applicationId` y `namespace` = `com.omniserv.app` (decisión del usuario); primera entrega por APK desde la web, no Google Play. Faltan la keystore (la crea el dueño, ver `doc/salida-a-produccion.md`) y el dominio https | 🟡 |
| D.7 | Activación por QR / enlace: `omniserv://activar?codigo=…` + App Links; QR en la pantalla final de `Contratar.svelte` y en el correo de bienvenida | ❌ |
| D.8 | Página "Descargas" en la web pública (Windows, Android, abrir en el navegador) y "Primeros pasos" por plan | — hecho: instalables y plantillas por plan en la pantalla final del pago y en "Mi cuenta"; `build-release.sh` deja `descargas/omniserv.apk` con su SHA-256 y Caddy lo sirve en `/descargas/` como descarga. Faltan publicar el APK real (`VITE_ANDROID_URL`), el instalador de Windows, la página pública de Descargas y "Primeros pasos" Hecho (2026-12-06): página pública `/primeros-pasos` (`views/Descargas.svelte`) con el negocio en el navegador, las 4 apps por plantilla (Windows; Android cuando el equipo móvil publique las APK, D.6/D.14) y seis primeros pasos; enlazada en el pie de la galería y en la entrega del plan. Verificado: los 4 `.exe` descargan (200, `attachment`) | ✅ |
| D.9 | iOS (App Store) cuando haya demanda | ❌ |
| D.10 | "Mi cuenta" en la web pública: entrar sin contraseña (correo + código de 6 dígitos), perfil con nombre editable, negocios contratados con sus instalables y plantillas, cerrar sesión en todos los dispositivos | ✅ |
| D.11 | Ícono del usuario (iniciales) en la barra con sesión y filtro "Tuyas" en el catálogo, con abrir o descargar cada plantilla (web, Android, Windows) | ✅ |
| D.12 | Dominio propio del sitio: búsqueda en tiempo real (RDAP + WHOIS de NIC México), solicitud de dominio administrado (cobro extra) o conexión de uno propio con verificación TXT, y on-demand TLS en Caddy — faltan el cobro del dominio administrado, que la plataforma registre y active los administrados desde `/plataforma`, y probar el certificado con un dominio real | 🟡 |
| D.13 | `docker-compose.prod.yml` no pasa a la API `MP_ACCESS_TOKEN`, `MP_WEBHOOK_SECRET`, `APP_PUBLIC_URL`, `ACTIVATION_PEPPER` ni `SMTP_*`: en producción el cobro, el correo y "Mi cuenta" no funcionarían (y sin pepper la API no arranca) — agregadas; `ACTIVATION_PEPPER`, `WEB_DOMAIN`, `SMTP_HOST` y `SMTP_FROM` son obligatorias (compose falla con mensaje) | ✅ |
| D.14 | APK por plantilla para probar sin VPS (Salón, Mostrador, Restaurante, Inventario): mismo código, nombre e `applicationId` propios por plantilla, compilado en modo profile para la red local — hecho: 5 APK (general, salón, mostrador, restaurante, inventario) con `scripts/build-plantillas.sh`, paquete y nombre propios revisados con `aapt`; la web descarga la de cada plantilla (`VITE_ANDROID_PLANTILLAS_URL`). Falta instalarlas en un teléfono físico | 🟡 |
| D.15 | Funciones separadas por módulo en la app (se muestran solo las contratadas) y sección "Más funciones" con el precio a sumar a la membresía y la solicitud de compra — hecho: API `/tenant/membership` (migración 025) probada con curl y casos de ataque; la app oculta las funciones no contratadas y muestra "Más funciones" con precio. Falta el cobro real con Mercado Pago (hoy pago simulado en desarrollo o activación manual) y probar la pantalla en un teléfono | 🟡 |
| D.16 | Diseño de la web dentro de cada app (presentación): la app de cada plantilla abre su plantilla web empaquetada (WebView con servidor local, sin internet), con "Arma tu plan" y la pestaña "Mi negocio" con las funciones reales — hecho: 5 APK con la web adentro (156 archivos, revisado en el APK), negocios de prueba por plantilla. Probada en teléfono físico (Redmi Note 10S) el 2026-12-05, incluida la activación por código y la entrada del empleado con PIN | ✅ |
| D.17 | Tauri: la base SQLite local (`omniserv_local.db`) se abre en la carpeta de datos de cada app (`app_data_dir`, p. ej. `%APPDATA%\com.omniserv.salon`), no en el directorio de trabajo; si hay una antigua en el directorio de trabajo, se copia la primera vez para no perder ventas pendientes. Probado abriendo el `.exe` de Salón desde otra carpeta: la base quedó en `%APPDATA%\com.omniserv.salon` y nada en la carpeta de origen | ✅ |
| D.18 | PWA sin internet de las apps por plantilla (`/?app=salon`, `restaurante`, `mostrador`, `inventario`): `public/apps/<plantilla>.webmanifest` con nombre, colores e `id` propios (cada una se instala aparte), íconos normal y maskable generados por `omniserv-mobile/scripts/iconos/generar_iconos.py --solo-web`, y `scripts/sw.mjs` genera `dist/sw.js` al compilar. Solo se registran en modo app (no en la galería ni dentro de la APK). Probado: las 4 sin errores de instalación, el service worker controla la página y sin red abren completas | ✅ |
| D.19 | POS web sin internet: `scripts/sw.mjs` genera el service worker (guarda la app; la API nunca se guarda), registrado solo en producción y fuera de Tauri; al intentar entrar sin red avisa que se necesita internet. Probado: sin errores de instalación y sin red abre en la pantalla de inicio de sesión con el aviso. Abrir sesión sin red queda en D.20 | ✅ |
| D.20 | POS sin internet desde cero: hoy, si se recarga o se abre sin red, la sesión no se puede renovar (la da el servidor) y pide login. Falta decidir cómo abrir una sesión local limitada (p. ej. con el PIN del empleado en una terminal vinculada) y guardar catálogo y turno en el dispositivo (en Tauri el catálogo ya se guarda en SQLite, pero nunca se lee) — decisión del usuario (2026-12-06): si el equipo ya inició sesión, abrir sin red con la sesión y los datos guardados; cerrar sesión los borra — Hecho: `src/lib/sinConexion.ts` guarda la última sesión y los datos (catálogo, turno, clientes, citas, inventario) al cargar; sin red el POS abre con ellos y un aviso, vende a la cola y al volver la red renueva la sesión y sincroniza. Probado con Playwright en `/negocio/` (computadora y celular por el túnel): abre sin red, venta a la cola, cola vacía al reconectar. En el `.exe` es la misma lógica, sin ensayo propio | ✅ |
| D.21 | Manual de usuario en el POS (Windows y web): "Ayuda y manual" en la barra lateral para todos los roles (`views/Ayuda.svelte`), 12 secciones según el rol (instalación, sesión, vincular terminal, caja, cobro, transferencia con QR, cuentas, sin internet, agenda, gestión, ajustes, problemas comunes) con opción de ver todas; "Imprimir o guardar en PDF" imprime solo el manual. PDF en `doc/Manual_de_usuario_OmniServ_POS.pdf`. Probado en el navegador y en el `.exe` | ✅ |
| D.22 | Apps por plantilla que cobran (Salón, Restaurante, Mostrador): al elegir "Transferencia" muestran el QR con la CLABE y el titular (mismo texto que el POS y la APK), "Copiar CLABE", selector si hay varias cuentas y "Editar cuentas" para agregar, editar y quitar hasta 10 (CLABE de 18 números, titular opcional de 80). Se guardan en el dispositivo (`localStorage`, compartidas entre plantillas) porque estas apps no tienen servidor; arrancan con una cuenta de ejemplo marcada como tal. Funciona sin internet. Probado en las tres | ✅ |
| D.23 | POS (Windows y web): "Más funciones" en Gestión, como en el teléfono (D.15) y con la misma API (`/tenant/membership`): membresía actual y precio de cada función, marcar las que se agregan con el nuevo total, pago simulado en desarrollo ("Pendiente de pago" si no se aprueba, con cancelar), y "Quitar" con confirmación. Tras cada cambio renueva la sesión y las secciones del menú se recalculan; sección nueva en el manual. Probado: quitar Inventario ($946 → $647, la sección desaparece) y volver a agregarlo con pago simulado | ✅ |
| D.24 | Un `.exe` por plantilla como la APK de Android: `omniserv-pos/scripts/build-plantillas-windows.mjs` genera `descargas/windows/OmniServ-<plantilla>-setup.exe` (salón, restaurante, mostrador, inventario; el general se quitó en D.25), cada uno con nombre, identificador, ícono y título propios. Adentro: la app de la plantilla en `/` (web con `VITE_APP_FIJA`, sin internet) y el POS real en `/negocio/` (Vite `base`); "Mi plan" lleva al POS (con "Más funciones") y el POS tiene "Volver a …". La web enlaza el instalador de cada plantilla con `VITE_WINDOWS_PLANTILLAS_URL`. Probado dentro del `.exe` de Salón (plantilla → Mi plan → login → Más funciones → volver) y de Inventario. Instalados los cinco juntos en la PC del usuario (2026-12-06): cada uno con su entrada en Aplicaciones instaladas y su acceso en el menú Inicio. Para clientes, recompilar con el dominio real (`--api`, `--web`) | ✅ |
| D.25 | Sin app "OmniServ POS" general: el sitio solo vende y entrega las apps de cada plantilla. Se quita el `.exe` general del script; el plan personalizado se liga a la plantilla más cercana según sus servicios (agenda → Salón, mesas → Restaurante, solo inventario → Inventario, si no Mostrador) y descarga ese instalador; el POS en el navegador muestra el nombre del negocio en lugar de "OmniServ" — Verificado en el ensayo del 2026-12-06: plan Boutique → "OmniServ Mostrador para Windows", sin instalador general, POS con el nombre del negocio | ✅ |
| D.26 | Diseño de las apps por plantilla en la computadora (`.exe` y web): barra lateral con el negocio y las secciones en pantallas anchas, contenido alineado, hojas como ventanas centradas, efectos al pasar el mouse; en Mostrador, ticket siempre a la vista a la derecha e íconos por categoría en lugar de iniciales. En el teléfono se conserva el diseño actual. Probado a 1280 px en las cuatro apps (Mostrador: dos productos al ticket lateral y cobro en ventana centrada) y a 390 px sin cambios en el teléfono | ✅ |
| D.27 | PWA en iPhone y iPad: ícono `apple-180` por plantilla (cuadrado y sin transparencia; `generar_iconos.py` lo genera), etiquetas de Safari (`apple-mobile-web-app-capable`, título corto, barra de estado y `theme-color`), `viewport-fit=cover` solo en las apps y márgenes `safe-area` en el armazón; el POS se instala como "Mi negocio" con ícono sobre blanco (el negro transparente se veía como un cuadro negro). Revisado en el navegador de la computadora (etiquetas, ícono y caché sin internet); falta instalarla en un iPhone real | 🟡 |
| D.28 | Descargas en desarrollo: el servidor de la web de la PC sirve `descargas/` en `/descargas` (como Caddy en producción) y la pantalla de entrega ofrece el `.exe` de la plantilla — Verificado: `vite.config.ts` sirve `/descargas/*` en `pnpm dev` y `pnpm preview` (`../.env` con `--path-as-is` → 403); el `.exe` de la plantilla descarga con 200 en localhost y por el túnel | ✅ |
| D.29 | El `.exe` abre directo el negocio: con sesión guardada entra al POS; sin sesión, inicio de sesión con "Ver demostración" de la plantilla como opción secundaria — Hecho en `omniserv-web/src/main.ts` (con `VITE_APP_FIJA` en el escritorio, `/` pasa a `/negocio/` salvo `?demo`) y en el login del POS ("Ver la demostración"); los 4 `.exe` recompilados el 2026-12-06. Falta abrir un `.exe` instalado para confirmarlo Verificado (2026-12-06): instalado `OmniServ-mostrador-setup.exe` en silencio y abierto; arranca en `http://tauri.localhost/negocio/` con el login "OmniServ Mostrador" y "Ver la demostración"; `?demo` muestra la plantilla y `/` vuelve al negocio | ✅ |
| D.30 | Modo presentación: web, POS y API compilados y servidos como en producción en la PC (instalación y sin internet reales) y túnel HTTPS temporal (cloudflared) para instalar la PWA en el celular — Hecho: `omniserv-web/scripts/presentacion.mjs` + `pnpm preview --host` (o `demo.ps1 -Presentacion`, con `-Tunel` hacia 5173). Verificado: contratación, POS, sitio publicado, descarga y POS sin red en localhost y por `https://…trycloudflare.com` (cloudflared portátil; winget se quedó esperando permisos de administrador) | ✅ |
| D.31 | El escaparate pagado no se activaba: al contratar, `coreModules` solo traducía agenda, clientes e inventario, así que un plan con "escaparate" (Boutique, Ferretería, Refaccionaria) no podía editar ni publicar su sitio (`/site` exige el módulo). Ahora `Quote.WebModules` lo suma a `tenants.modules` al aprovisionar (y en el cambio de plan del panel), sin tocar el código de activación de la app móvil. Test `TestWebModulesEscaparate`; verificado con una contratación nueva: token con `escaparate`, "Sitio web" en el POS, sitio publicado en `/?sitio=boutique-sitio` | ✅ |
| D.32 | POS en el celular (PWA en `/negocio/`): el menú lateral ocupaba media pantalla. En pantallas de hasta 760 px pasa a una barra superior que se desliza y Cobrar apila productos y ticket. Verificado con Playwright (iPhone 13, sin desbordar 390 px) | ✅ |
| D.33 | Precio e IVA: el producto muestra $199 y se cobra $230.84 porque `salecalc` suma el IVA encima del precio, mientras la tienda en línea dice "IVA incluido" y el ticket imprime "IVA INCLUIDO". Decidir si el precio del catálogo incluye IVA (lo normal en México) y unificar cálculo, ticket (API y móvil) y tienda — decisión del usuario (2026-12-06): se deja como está, sin cambios | ⏸️ |
| D.34 | El folio del ticket sale de una secuencia global (`ticket_number_seq`): un negocio nuevo empieza en #7. Debe ser consecutivo por negocio — Es la misma tarea que QA.6, resuelta ahí | ✅ |
| D.35 | Entrar al negocio sin la contraseña temporal: hoy solo se muestra una vez al pagar y no hay cómo recuperarla, así que quien la pierde no puede entrar al POS ni al `.exe` ("Mi cuenta" entra con código, pero es otro acceso). Entrar con un código al correo en el POS y el `.exe` (misma verificación en dos pasos y terminal), "¿Olvidaste tu contraseña?" y "Cambiar mi contraseña" con código — Hecho (2026-12-07): migración 027 (`auth_login_codes`: HMAC del código, 10 min, un uso, se borra al 5.º intento) y rutas `/auth/login/codigo/pedir`, `/auth/login/codigo`, `/auth/password/codigo` con límites por IP y correo; el login del POS y del `.exe` entra por defecto con el código (contraseña como alternativa), "¿Olvidaste tu contraseña?" y Ajustes → "Mi contraseña"; "Entrar a mi negocio" abre el POS con el correo escrito (`#correo=`). Verificado: tests de Go, en el navegador (código malo rechazado, entrar, cambiar contraseña, olvidé mi contraseña) y en el `.exe` de Mostrador descargado del sitio por un cliente nuevo. También se comprobó que el código de activación de Android **no** sirve como contraseña del POS ("credenciales inválidas"): son dos claves distintas desde `95fc168` | ✅ |
| D.36 | Lo que dice el POS de la membresía no coincide con lo contratado: un plan Estándar ($499) + Caja, Inventario, Clientes y Reportes ($1,395 + IVA) muestra en "Más funciones" "Membresía actual: $797.00/mes" (solo Caja, Clientes e Inventario; faltan la escala y Reportes). Además "Hoy" muestra "Agenda de hoy / Agendar" aunque el plan no incluye agenda — Hecho (2026-12-07): `/tenant/membership` devuelve el plan contratado (`plan_name`, `plan_monthly_cents`, `plan_billing`, recalculado con `billing.PlanQuote` desde lo guardado al pagar) y "Más funciones" lo muestra; "Hoy" oculta la agenda si el plan no la tiene. Verificado en el navegador: plan Estándar + Mostrador muestra "Tu plan Estándar: $1,171.30/mes + IVA" y "Hoy" sin agenda | ✅ |
| D.37 | El código de activación (OMNI-…) solo servía en la app de Android: en el POS web, la PWA y el `.exe` había que entrar con correo. Activar la computadora con el código y entrar con un PIN de 4 dígitos por persona, como en las APK — Hecho (2026-12-07): migración 028 (`devices.terminal_secret_hash`, `activation_code_id`) y rutas `/auth/terminal/activar`, `/personas`, `/entrar` (límites por IP y terminal; 5 PIN malos bloquean la terminal 5 min; el dueño de un código pagado crea su PIN la primera vez). Pantallas "Tengo un código de activación" y "¿Quién eres?" + PIN en el POS. Verificado: tests de API (lugares del código, PIN débil, bloqueo), navegador (activar, crear PIN, cerrar sesión, PIN malo rechazado, PIN bueno entra) y el `.exe` instalado | ✅ |
| D.38 | Al pagar te dan la contraseña, pero se podía pagar sin cuenta: el sitio debe pedir iniciar sesión en "Mi cuenta" antes de pagar el plan — Hecho (2026-12-07): `/billing/checkout` responde 401 si no se usa la sesión; el pago va por `POST /cuenta/pagar` con el correo de la sesión (no editable). "Arma tu plan" → "Continuar al pago" pide el correo y el código de 6 dígitos y luego los datos del negocio. Verificado en el navegador con un cliente nuevo | ✅ |
| D.39 | Flujo del negocio de punta a punta, igual en web, PWA, `.exe` y teléfono (pedido del usuario): cuenta del sitio con correo y contraseña antes de armar el plan; al pagar se crea la cuenta del negocio (otro correo y contraseña elegidos); la clave de activación arranca cada equipo una vez y queda guardada; luego "¿Quién eres?" + PIN — Hecho (2026-12-07): migraciones 029 (clave nueva desde "Mi cuenta") y 030 (contraseñas: `buyer_accounts.password_hash` con bloqueo a los 5 intentos, `billing_orders.buyer_email` y `owner_password_hash`), rutas `/cuenta/login`, `/cuenta/clave`, `/device/owner-pin`; componente `AccesoCuenta` (entrar, crear cuenta, olvidé mi contraseña); el POS abre pidiendo la clave; en el teléfono el dueño crea su PIN si nadie tiene. Verificado en el navegador con un cliente nuevo (cuenta, plan, cuenta del negocio, pago, clave, "Mi cuenta" con contraseña mala y buena, clave nueva, POS con clave + PIN, recarga sin pedir la clave, dueño con correo y contraseña del negocio), `go test`, `flutter test` de la pantalla de PIN y el `.exe` instalado | ✅ |
| D.40 | Manuales de usuario al día con el flujo de D.39 (pedido del usuario) — Hecho (2026-12-07): "Ayuda" del POS (web, PWA y `.exe`) con secciones nuevas "Contratar tu plan y recibir tu clave", "Activar esta computadora con tu clave", "Entrar: ¿Quién eres? y tu PIN", instaladores por plantilla y problemas comunes de clave, PIN y contraseñas; guía de la app del teléfono con "Activa el teléfono con tu clave" y "Entra con tu PIN"; texto de la pantalla de activación del teléfono; `doc/Manual_de_usuario_OmniServ_POS.pdf` regenerado desde la Ayuda. Verificado: `pnpm check` sin errores, `flutter analyze` sin errores, el PDF muestra las 15 secciones | ✅ |

---

### PWA: Aplicación Web Progresiva del POS (rúbrica C1–C12)

Producto de la materia de PWA: el POS (`omniserv-pos`) como PWA publicada en GitHub Pages, con la API (sincronización y push) y el servidor SSR en el servidor. Guía para el dueño del repositorio en `doc/pwa/PUBLICAR_PWA.md`.

| ID | Tarea | Rúbrica | Estado |
| -- | ----- | ------- | ------ |
| PWA.1 | Splash propio con el color del manifiesto y botón "Instalar app" (`beforeinstallprompt`, instrucciones en iPhone) en el inicio de sesión y en Inicio — Verificado (2026-12-07): Chrome headless en `/OmniServ/` sin errores de instalación y con el botón visible; prueba automática del color del splash | C2, C6 | ✅ |
| PWA.2 | Cola de ventas sin internet en IndexedDB (migra la de localStorage) y Background Sync (`sync` en el service worker) sin duplicados — Hecho: `idb.ts`, `outbox.ts`, `sync` en el SW con `event_id` fijo; prueba automática del evento `sync`. Falta: venta real sin red → pestaña cerrada → llega una vez a la API (necesita la API publicada). Verificado en línea (2026-12-10): venta sin red en la PWA de Pages → cola en IndexedDB → evento `sync` del service worker → cola en 0 y una sola venta en el servidor de Render; reenvío a `/sync/batch` = `duplicates: 1` | C7, C8 | ✅ |
| PWA.3 | Network First para datos de la API de solo lectura (catálogo, sitio público) y borrado de esa caché al cerrar sesión — Hecho y con pruebas automáticas (estrategias, solo GET, `BORRAR_DATOS`). Falta verlo con la API real (caché `-datos` llena y vacía al salir). Verificado en línea (2026-12-10): tras iniciar sesión, `omniserv-pos-datos` con 5 respuestas de la API de Render | C4 | ✅ |
| PWA.4 | Aviso "Hay una versión nueva" (sin `skipWaiting` automático) — Verificado (2026-12-07): con la app abierta se publicó otra versión; el SW nuevo quedó en espera, salió el aviso y solo al tocar Actualizar cambió la versión (la caché vieja se borró). Prueba automática: `install` no llama `skipWaiting` | C9 | ✅ |
| PWA.5 | Escanear código con la cámara (`BarcodeDetector`) y alternativa escrita si se niega el permiso — Hecho (`EscanerCodigo.svelte`, botón Escanear en Vender). Falta probarlo en un teléfono Android (cámara + lector) y negando el permiso. Verificada en línea la alternativa escrita sin permiso de cámara (2026-12-10); falta la lectura real con la cámara de un teléfono | C11 | 🟡 |
| PWA.6 | Ficha pública del negocio renderizada en el servidor (Svelte SSR) e hidratada en el navegador — Verificado (2026-12-07) con una API simulada: HTML completo sin JS, hidratación (`data-hidratada="si"`, "Ver horario"), XSS escapado, 404 y recorrido de rutas bloqueado | C5 | ✅ |
| PWA.7 | Notificaciones push (VAPID, RFC 8291) con título y texto del proyecto: prueba desde Ajustes y aviso de nueva solicitud del sitio — Hecho: `webpush` (pruebas de cifrado, firma VAPID y envío), migración 031 probada en Postgres (sube, baja y vuelve a subir; la RLS no deja ver ni tomar la suscripción de otro negocio). Falta: entrega real a un navegador con llaves VAPID en el servidor. Verificado en línea (2026-12-10): suscripción con FCM y notificación "OmniServ · Demo Salon & Spa" enviada por el servidor de Render | C10 | ✅ |
| PWA.8 | Workflow de GitHub Pages, pruebas automáticas de la PWA y guía de publicación — Hecho: `.github/workflows/pwa-pages.yml`, `pnpm test` (11 pruebas), `CORS_EXTRA_ORIGINS`, `VITE_SESION_TERMINAL`, `doc/pwa/PUBLICAR_PWA.md`. Verificado el build de Pages en local (`/OmniServ/`: SW activo, instalable, abre sin red y `/plataforma` por 404.html). Falta: que el dueño active Pages y corra el workflow — ⏸️ 2026-12-08: por indicación del profesor no se publica en Pages; se documentó por qué hace falta un VPS (`doc/H14_Justificacion_Despliegue_PWA_VPS.docx`). 2026-12-10: el profesor pidió la URL publicada y sugirió Render para el servidor; se reanuda con PWA.9. Publicada (2026-12-10): https://arielxdd.github.io/OmniServ/ con el workflow en verde; repositorio público | C12 | ✅ |
| PWA.9 | Servidor de la demo en Render (plan gratuito): un contenedor con PostgreSQL, Redis, API, ficha SSR, push y la PWA (`deploy/render/`, `render.yaml`) — Hecho: imagen con la base ya migrada y con datos demo, secretos nuevos en cada arranque, API en `production` con `omniserv_app` (RLS), proxy de `/api` con la IP real; `push.ts` se vuelve a suscribir si cambia la llave VAPID. Probado en local con `--memory=512m --cpus=0.1`: arranque en ~40 s, ~90 MB, CORS de `arielxdd.github.io`, login, terminal vinculada, `/sync/batch` sin duplicados, VAPID, ficha SSR, solicitud desde la ficha y la PWA instalable con login en Chrome. Falta: crear el servicio en Render y verificar en línea. En línea (2026-12-10): https://omniserv-wyag.onrender.com, prueba de punta a punta superada; reporte final H15 | C5, C8, C10, C12 | ✅ |

## 5. Correcciones al documento `doc/estado-implementacion.md`

La auditoría encontró que varias casillas marcadas como ✅ en ese documento no se cumplen en el código. Mientras la reconstrucción avanza, **este documento es la referencia del estado real**.

| Dice `estado-implementacion.md` | Realidad (2026-09-24) | Se corrige en |
| ------------------------------- | --------------------- | ------------- |
| Rol DB no superuser `omniserv_app` ✅ | El rol existe, pero la API se conecta como `omniserv` (superusuario), así que la RLS no aplica | F1.1 – F1.2 ✅ |
| TLS / HSTS de verdad ✅ | `main.go` siempre llama a `Start()` (HTTP); `StartTLS()` no se usa | F1.5 🟡 (Caddy + `StartTLS`; falta dominio real) |
| PIN cajero → token de 5 min ✅ | El token dura 10 min, el endpoint es público y el token lo acepta toda la API | F0.2 ✅ (ya no emite tokens) |
| MFA obligatorio owner/admin ✅ | Es opcional; se puede resetear sin reautenticación; el secreto está en claro | F1.7 ✅ (obligatorio para owner y superadmin en producción) |
| Tokens en keystore del OS ✅ | El móvil guarda el token en `SharedPreferences` en texto plano | F2.2 🟡 (ya en `flutter_secure_storage`; falta probar en teléfono) |
| Certificate pinning ✅ | Implementado con un socket aparte y el hash del certificado completo; solo se activa con `--dart-define` | F2.4 ✅ (anclas de confianza en la misma conexión, siempre en release) |
| PII cifrada con pgcrypto ✅ | Las funciones existen, pero ningún handler las usa | F2.5 |
| Audit log append-only ✅ | Se inserta en una goroutine (puede perderse) y no hay restricción de `UPDATE`/`DELETE` | F2.10 |
| Cuarentena: sync valida `device_id` ✅ | `device_id` viene del body y no se verifica | F0.7 ✅ (sale del token y se verifica) |
| Export/borrado GDPR en módulo auth ✅ | No existen rutas `/gdpr/*` en `auth.go`; el export está en `GET /customers/:id/export` | Revisar |
| CI con `golangci-lint` ✅ | El CI solo corre `go vet` y `govulncheck` | F2.9 |
| Enrolamiento / pairing móvil ✅ | El móvil llama a `/auth/devices/enroll` sin sesión, así que falla con 401 | M1.3 ✅ en la API (`/activation/redeem`); la app se adapta en M1.5 |

---

## 6. Bitácora de sesiones

> Formato de cada entrada: **fecha — título**, luego *Plan de la sesión*, *Hecho*, *Pendiente / notas* y *Commit*.

### 2026-11-17: Sesión · Análisis general y panel de la plataforma

**Plan de la sesión**
- Análisis completo del proyecto (seguridad, calidad, métricas): solo lectura.
- PA.1 y PA.2 (pedido del usuario): panel del superadmin para ver los negocios que compraron, su plan completo y editarlo por negocio.

**Hecho**
- Análisis: `go build/vet/test` en verde, `pnpm check` 0 errores, `flutter analyze` sin problemas. Hallazgos nuevos sin tarea todavía: las 28 etiquetas `validate:"..."` no se ejecutan (no hay validador en Echo), anular una venta no devuelve existencias, el CI no corre `go test`, 7 vulnerabilidades altas en dependencias web (herramientas de build). En F2.7 la parte del `FOR UPDATE` ya está cubierta por el `UPDATE ... WHERE revoked_at IS NULL` de `rotateRefreshToken`.
- ✅ **PA.1** Migración **021** (`platform_list_subscriptions`, `platform_tenant_orders`, `SECURITY DEFINER`, sin secretos ni claim). `billing/platform.go`: `GET /platform/subscriptions`, `GET/PATCH /platform/subscriptions/:tenant_id`, solo token de superadmin. El plan se valida con el mismo `buildQuote` del checkout; los módulos se recalculan desde los servicios; suspender/cancelar revoca los refresh del negocio; auditoría `critical` con antes/después **en la misma transacción**. Probada `down` → `up`. Prueba de punta a punta **33/33**: compra real en modo dev, token de dueño y basura rechazados, token de superadmin no sirve en rutas de negocio, validaciones (UUID, 404, plan/servicio/usuarios inválidos), agregar servicios → módulos `pos, agenda, crm, inventory`, quitar → solo `pos` (aplica al renovar el token), suspender → refresh y login 401, reactivar → vuelve a entrar.
- 🟡 **PA.2** `views/Plataforma.svelte` montado en `/plataforma` desde `main.ts` (app aparte): login del superadmin con MFA, indicadores (negocios, activos, ingreso mensual estimado), buscador y filtro, tabla de planes, y por negocio: estado, editor del plan (periodo, nivel, usuarios, sucursales, giro, servicios con sus requisitos) con precio actual vs. nuevo, usuarios y compras. `pnpm check` 0 errores; Vite lo sirve. No se revisó en el navegador (extensión de Chrome no conectada).

**Pendiente / notas**
- Revisar `/plataforma` en el navegador. La sesión del superadmin no se renueva: al recargar o tras 10 min hay que volver a entrar.
- Nuevas tareas PA.3 (límites de usuarios/sucursales), PA.4 (corte inmediato) y PA.5 (servir la web en producción).
- Cambiar el plan desde el panel no cobra; solo ajusta lo habilitado.
- La contraseña de `SUPERADMIN_PASSWORD` del `.env` no coincide con la base local; para probar se creó y luego se borró un superadmin temporal. Quedaron dos negocios de prueba "Negocio Panel PA" en la base local.
- `CLAUDE.md`: la siguiente migración libre es la **022**.

**Commit:** feat(platform): panel del superadmin para administrar los planes de cada negocio

**Hecho (bloque 2: PMV, Mago de Oz y pruebas con datos de práctica)**
- Documento "OmniServ — Producción y justificación del PMV" (Claude Docs) con capturas: piloto conserje (H1) + prueba de humo con cobro real (H2), métricas sobre las tablas reales.
- Ensayo de **Mago de Oz** de la reserva pública (M5 sin construir): 5 reservas ficticias desde "Portal de Reservas"; el mago registró 4 en la agenda real y 1 requirió llamada (servicio sin equivalente). La agenda rechaza empalmes del mismo profesional (409).
- Pruebas de todo el sistema con "Barbería El Ensayo" (datos ficticios): **31/37** casos; 6 fallas son errores reales → tareas QA.1–QA.8. App Flutter: 80 pruebas OK, 8 omitidas.
- Entregable: `doc/academico/PRUEBA_MAGO_DE_OZ_Y_SISTEMA_OMNISERV.docx` (20 páginas, 19 capturas). Scripts para repetirlo en `doc/pruebas/`.

**Pendiente / notas**
- En la base local quedan la barbería de práctica y 5 copias de corridas anteriores marcadas con `deleted_at`.
- Las corridas repetidas disparan los límites de intentos (5 activaciones / 15 min, 20 logins / 5 min por IP); para repetir el ensayo hay que esperar o borrar las claves `rl:*` del Redis local.

**Hecho (bloque 3: panel de la plataforma responsivo)**
- ✅ **PA.2** `/plataforma` en celular y tablet: debajo de 1024 px las tablas (negocios, usuarios, compras) pasan a tarjetas con etiqueta por dato (2 columnas en tablet, 1 en celular); indicadores compactos; buscador y filtro a todo el ancho; barra de "Guardar plan" fija abajo mientras se edita; controles de 44 px y letra de 16 px (sin zoom en iPhone); estado en verde sin cortarse. Verificado con capturas en Chrome a 390, 820, 1180 y 1366 px: sin desbordamiento horizontal y escritorio sin cambios. `pnpm check` 0 errores.

**Hecho (bloque 4: rediseño de la galería de plantillas)**
- `omniserv-web/src/views/GaleriaPlantillas.svelte`: tema oscuro, inicio con las 19 plantillas reales desfilando en un plano 3D (cada tarjeta abre su plantilla), catálogo con barra de filtros fija (búsqueda, categoría, para quién, dispositivo) y tarjetas sobrias. Se quitaron cifras que no eran reales (+100 plantillas, 6 categorías, 99.9 %, 24/7). Sin dependencias nuevas: el efecto de 21st.dev se portó a CSS (no se agregó React, Tailwind ni shadcn). Animaciones solo con `transform`/`opacity`, pausa con botón y al salir de pantalla, todo quieto con "reducir movimiento". Verificado: sin desbordamiento a 320, 390, 820, 1024 y 1440 px; clic en una tarjeta del fondo abre su plantilla; la pausa detiene el desfile.
- Pendiente: `omniserv-servicios/src/App.svelte` tiene su propia galería y no se cambió.

**Hecho (bloque 5: tema claro/oscuro y carga más rápida)**
- Galería: tema claro y oscuro con botón sol/luna (se guarda en `localStorage`, la primera vez sigue al sistema; fundido con View Transitions). "Ver plantillas"; "Arma tu plan" sin recuadro con relleno circular desde el cursor (portado del botón "Origin", sin la librería `motion`); separadores con íconos de Material Design (`@mdi/js`, solo los 3 usados).
- Carga: la galería, el cotizador, la tienda y cada plantilla se descargan al abrirse (la galería se precarga cuando el navegador está libre). JS inicial 555 → 211 KB (171 → 73 KB gzip); CSS inicial 268 → 32 KB. Favicon 617 KB → 3 KB; logo del cotizador 424 → 5 KB; fuentes como un archivo variable por familia; se quitaron `hero_devices.*` (4.1 MB, sin uso).
- Vite usaba un `postcss.config.js`/`tailwind.config.js` de la carpeta personal del usuario (fuera del proyecto) y procesaba todo el CSS con Tailwind; `css.postcss: {}` en `omniserv-web` y `omniserv-servicios` lo evita. Compilación 24 → 18 s.

**Hecho (bloque 6: cambio de tema y responsivo de la galería)**
- Cambio de tema como gota semitransparente que nace del botón (solo `transform`/`opacity`, < 0.7 s, el contenido se ve todo el tiempo). Se descartó View Transitions: capturar el desfile 3D causaba congelones de hasta 868 ms. Las transiciones de color se apagan durante el cambio para no repintar el desfile cuadro por cuadro; del segundo cambio en adelante, 0 cuadros > 34 ms (el primero de cada visita tiene una pausa de ~300 ms al pintar la otra paleta).
- Botón de tema solo con el ícono. Responsivo: debajo de 1024 px el desfile es una franja arriba y el texto va debajo (ya no se enciman); barra compacta en celulares angostos; categorías en una fila; filtros apilados; áreas táctiles ≥ 40 px; relleno de "Arma tu plan" solo al presionar en táctil. Verificado a 320, 360, 390, 430, 600, 768, 820, 1024 (ambas orientaciones) y 1180 px en ambos temas: sin desbordamiento, textos cortados ni controles chicos.
- Corrección posterior: el cambio de tema vuelve a View Transitions pero como revelación real en círculo (sin capa de color: la gota semitransparente se veía gris), con el desfile pausado y sin transiciones durante el cambio; del segundo cambio en adelante a lo más un cuadro de ~80 ms. En celular y tablet el desfile vuelve a cubrir todo el inicio con el texto encima; el velo sigue al texto (sólido detrás de él) y se reserva una franja arriba para el desfile.

### 2026-10-28: Sesión · Cobro real y alta del negocio

**Plan de la sesión**
- Seguir el cuello de botella de `doc/academico/PRESENTACION_PROYECTO.md`: `POST /billing/checkout`, webhook de Mercado Pago y alta del tenant al confirmarse el pago.
- Quitar el formulario de tarjeta simulada en Contratar.

**Hecho**
- `POST /billing/checkout` recalcula el plan en el servidor. Con `MP_ACCESS_TOKEN` abre Checkout Pro; en desarrollo, sin token, confirma el alta en local.
- `POST /billing/webhook` verifica la firma de Mercado Pago. `POST /billing/confirm` cierra el pago cuando el navegador regresa.
- Al aprobarse el pago se crean el negocio, el dueño, los módulos y el código de activación (migración 020, funciones `SECURITY DEFINER`).
- `Contratar.svelte` ya no simula la tarjeta. La contraseña y el código se muestran una sola vez; el correo sale si hay SMTP.
- Pruebas: `go test ./internal/modules/billing/` y `svelte-check` del panel. No se aplicó la migración: Docker no estaba en marcha.

**Pendiente / notas**
- Aplicar `make migrate` cuando Docker esté arriba.
- Configurar `MP_ACCESS_TOKEN`, `MP_WEBHOOK_SECRET` y `APP_PUBLIC_URL` para un cobro real.
- Siguiente tarea de la presentación: conectar las plantillas públicas a los endpoints reales (PM-01).
- Siguiente tarea de reconstrucción que no depende de un dominio: F2.5 (cifrado de PII) o F2.6 (CSP en Tauri).

**Commit:** feat(api): cobrar la contratación y dar de alta el negocio

### 2026-09-24: Sesión 1 · Auditoría y arranque de la reconstrucción

**Plan de la sesión**
- Auditar la seguridad de todo el sistema (API, BD, web/Tauri, móvil, infraestructura, CI).
- Escribir el informe y el plan de la app móvil por plantillas.
- Crear este documento de seguimiento.

**Hecho**
- ✅ Auditoría completa documentada en `doc/auditoria-seguridad-y-plan-movil.md`: 5 críticos, 8 altos, 12 medios y varios bajos.
- ✅ Plan de la app móvil: app vacía → código de plantilla → licencia firmada → descarga de config y datos; módulos Inventario, POS y Receptor de reservas.
- ✅ Creado `PROCESO_DE_RECONSTRUCCION.md` con todas las tareas numeradas (Fase 0–2, M1–M6).
- ✅ Tabla de correcciones al estado declarado en `doc/estado-implementacion.md`.

**Pendiente / notas**
- Siguiente sesión: empezar la **Fase 0** (F0.1 → F0.9), en ese orden.
- No se modificó código en esta sesión; solo documentación.

**Commit:** `docs: agregar auditoría de seguridad y proceso de reconstrucción`

### 2026-09-24: Sesión 2 · Fase 0 (agujeros críticos)

**Plan de la sesión**
- F0.1 → F0.9 en orden: validación estricta de JWT, PIN sin tokens de red, módulos *fail-closed*, escalada admin→owner, refresh con estado, fallback de PIN en el móvil, validación de ventas (POS + sync), migración 013 y anti-enumeración.

**Hecho**
- ✅ **F0.1** `middleware.ParseToken` + `AuthJWT(pub, issuer, audiences, superAdminAud, log)`: solo RS256, emisor y `exp` obligatorios, audiencia en lista blanca, `local_unlock` siempre rechazado, rol `superadmin` ⇔ audiencia `omniserv-admin` (antes `"admin"`). Tres grupos en `auth.go` (negocio / plataforma / comunes). `handleLoginMFA` usa la misma validación. El login rechaza audiencias que no sean `web|pos|mobile`. De paso se quitó el *nil pointer* del log (M8).
- ✅ **F0.2** `/auth/pin/verify` exige sesión con claim `did`, no emite tokens (responde `{"valid":true}`) y bloquea tras 5 fallos con backoff 1 min → 24 h, en una transacción con `FOR UPDATE`; auditoría `critical` al bloquear. `/auth/pin/set` reinicia el contador.
- ✅ **F0.3** `PATCH /tenant` ignora `modules`; `RequireModule` es *fail-closed*. En el panel web los módulos se muestran de solo lectura.
- ✅ **F0.4** `PATCH /users/:id`: solo un owner asigna el rol owner o modifica a un owner; no se puede quitar/suspender al último owner activo; auditoría `critical` con rol anterior y nuevo.
- ✅ **F0.5** Refresh: exige usuario y tenant activos (si no, revoca todas sus sesiones y responde 401); ya no ignora errores. Suspender o cambiar el rol revoca todas las familias de refresh del usuario.
- ✅ **F0.6** Móvil: `verifyPin` es *fail-closed*; credenciales demo solo con `kDebugMode`.
- ✅ **F0.7** Nuevo paquete `internal/platform/salecalc` (validación de cantidades, descuentos, pagos, tope del tenant, turno y dispositivo) usado por `POST /pos/sales` y por `sale.create` en `/sync/batch`. `device_id` sale del token y se verifica activo (también al hacer login con `device_id`). Los errores internos ya no se devuelven al cliente en esas rutas. Se corrigió el caso `ON CONFLICT DO NOTHING` que marcaba duplicados como rechazados.
- ✅ **F0.8** Migración `013_fase0_checks_y_bloqueo_pin`: `CHECK` en `sale_items` (cantidad > 0, descuento 0–100, precio e impuesto ≥ 0), `sale_payments.amount > 0` y columnas `pin_failed_attempts` / `pin_locked_until`. Probada `up` → `down` → `up`.
- ✅ **F0.9** Hash bcrypt dummy real (costo 12) en login, login de plataforma y PIN; los logs usan una huella SHA-256 del email (`email_fp`).
- **Verificación:** `go build ./... && go vet ./...` limpio; `go test ./...` con tests nuevos (`middleware_test.go`, `salecalc_test.go`, `auth_test.go`); `flutter analyze` sin problemas; `pnpm check` 0 errores. Script de ataques contra la API local: **46/46** casos (token `local_unlock` → 401, `PATCH /tenant` con `modules` → sin efecto, venta con cantidad negativa → 400, admin → owner → 403, refresh de suspendido → 401, 6.º PIN → 429, login inexistente 272 ms vs contraseña incorrecta 260 ms…) y **4/4** casos de ventas offline por `/sync/batch`.

**Pendiente / notas**
- La app móvil no hace login con `device_id`, así que su pantalla de PIN hoy siempre falla (de forma segura). Se resuelve con M1.3 / M2.4 (PIN local).
- Nueva tarea **F2.11**: el POS web/Tauri debe iniciar sesión con un dispositivo enrolado para poder sincronizar (antes también fallaba, por la FK de `sync_batches.device_id`).
- En la base local quedaron datos de prueba: usuarios `adm-*@demo.com` suspendidos, dispositivos "Terminal prueba F0" y algunas ventas/turnos de prueba.
- `CLAUDE.md`: la siguiente migración libre ahora es la **014**.
- Siguiente: **Fase 1**, empezando por **F1.1** (API conectada como `omniserv_app`).

**Commit:** `fix(api): cerrar agujeros críticos de la fase 0 (JWT, PIN, módulos, roles, ventas)`

### 2026-09-24: Sesión 3 · Fase 1 (aislamiento real entre negocios)

**Plan de la sesión**
- F1.1 API conectada como `omniserv_app` (sin superusuario ni `BYPASSRLS`), con chequeo al arrancar.
- F1.2 Migración 014: funciones `SECURITY DEFINER` para login, refresh, superadmin y listado de plataforma; quitar `WithSuperAdmin` de las rutas de negocio.
- F1.3 `customer.upsert` sin escritura entre tenants.
- F1.4 Tests de integración "tenant A no ve ni modifica datos de tenant B".
- Si queda tiempo: F1.5 → F1.7.

**Hecho (bloque 1: F1.1 – F1.4)**
- ✅ **F1.1** La API usa `DB_APP_USER`/`DB_APP_PASSWORD` (rol `omniserv_app`); `DB_USER` queda para migraciones y seed (`AdminDSN`). Al arrancar consulta `pg_roles`: en producción se niega a iniciar si el rol es superusuario o tiene `BYPASSRLS`, en desarrollo lo avisa. `DB_APP_*` es obligatorio en producción (`config.go` y `docker-compose.prod.yml`). `.env.example` documentado; en el `.env` local se generó una contraseña aleatoria para `omniserv_app`.
- ✅ **F1.2** Migración `014_rls_efectiva_auth_definer`: funciones `SECURITY DEFINER` con `search_path` fijo y `EXECUTE` solo para `omniserv_app` (`auth_lookup_user`, `auth_refresh_lookup`, `auth_lookup_superadmin`, `auth_get_superadmin`, `platform_list_tenants`); la política de `tenants` ya no deja ver todo sin tenant; `REVOKE` de `superadmins` y `schema_migrations`. `WithSuperAdmin` pasó a `WithNoTenant` (solo filas con `tenant_id` NULL y las funciones); refresh, logout, revocación y auditoría usan `WithTenant`. `WithTenant("")` ahora falla (`ErrNoTenant`). La rotación del refresh solo procede si la fila sigue sin revocar (evita doble rotación en paralelo, parte de M6).
- 🆕 Hallazgo nuevo corregido en la misma migración: la vista `alert_events` era del superusuario y **se saltaba la RLS** (el rol de la API veía las alertas de todos los negocios). Ahora es `security_invoker = true`.
- ✅ **F1.3** `customer.upsert`: `ON CONFLICT ... WHERE customers.tenant_id = EXCLUDED.tenant_id`, rechaza si no afectó filas, valida `id` UUID y nombre.
- ✅ **F1.4** `internal/platform/db/isolation_integration_test.go` (`make test-integration`): siembra dos negocios con filas en las 28 tablas/vistas con `tenant_id` y verifica con `omniserv_app` que A no lee, modifica ni borra datos de B; escrituras cruzadas (insertar con tenant ajeno, mover filas, upsert de cliente ajeno) fallan; sin tenant no se ve nada; `superadmins`/`schema_migrations` inaccesibles; las funciones de auth funcionan. **31/31 en verde.**
- Regresión: el script de ataques de la Fase 0 volvió a dar **46/46** con la API conectada como `omniserv_app`, sin errores de RLS en el log y con la auditoría escribiéndose.

**Hecho (bloque 2: F1.5 – F1.7)**
- 🟡 **F1.5** `Caddyfile` + servicio `caddy` en `docker-compose.prod.yml` (Let's Encrypt automático, IP fija `172.28.0.10`); la API ya no publica puertos en producción. `e.IPExtractor`: sin `TRUSTED_PROXIES` usa la IP de la conexión e **ignora** `X-Forwarded-For`/`X-Real-IP`; con proxies, solo acepta el header si la conexión viene de ellos. `main.go` llama a `StartTLS()` (TLS ≥ 1.2) si hay certificados. En producción se exige `TRUSTED_PROXIES` o `TLS_CERT_PATH/KEY`. Verificado en local: Caddy con CA interna → TLS 1.3 y el `X-Forwarded-For: 6.6.6.6` falso no llega a la API; `StartTLS` con certificado autofirmado → TLS 1.3, TLS 1.1 rechazado, HTTP plano → 400. Tests `server_test.go` y `config_test.go`. **Falta:** probar Let's Encrypt con un dominio real (M6.1).
- ✅ **F1.6** Paquete `internal/platform/ratelimit` (Redis, ventana fija con script Lua atómico; respaldo en memoria si Redis falla; claves con hash, sin emails en Redis). Límites: login 20/5 min por IP y 10/15 min por cuenta; MFA 20/5 min por IP y 5/10 min por `mfa_token`; login de plataforma 10 y 5/15 min; refresh 60/min por IP; PIN 30/5 min por IP y 10/15 min por dispositivo; pairing 10/h por usuario; enroll 10/15 min por IP y usuario. 429 con `Retry-After`. Redis es obligatorio en producción. Verificado: tests unitarios + contra Redis local, y en la API el 11.º intento a una cuenta (aunque cambie la IP en `X-Forwarded-For` y las mayúsculas del email) → 429; el 6.º código MFA con el mismo token → 429. `/activation/redeem` aún no existe: usará este paquete en M1.3.
- ✅ **F1.7** Migración `015_mfa_reforzado` + `auth/mfa.go` + `internal/platform/secretbox` (AES-256-GCM con contexto por usuario). Secreto nuevo queda **pendiente** hasta confirmarlo (reconfigurar no apaga el MFA); `/auth/mfa/setup` pide contraseña (+ código si ya hay MFA); nuevo `/auth/mfa/disable` con contraseña + código (prohibido para roles obligatorios); 10 intentos por usuario cada 15 min además del límite por token; `MFA_REQUIRED_ROLES` (por defecto `owner,superadmin` en producción, vacío en desarrollo): el login devuelve `mfa_setup_required` y un token de 5 min que solo sirve en `/auth/login/mfa/setup` y `/activate`. Superadmin con MFA (funciones `SECURITY DEFINER`) y login de plataforma auditado. Secretos heredados en claro se vuelven a cifrar al usarse. Panel web: pasos de código y alta de MFA en el login; móvil: mensaje claro si falta dar de alta el MFA. De paso, el panel web ya no precarga credenciales demo fuera de `DEV`. Verificado: **34/34** casos de extremo a extremo (incluido el superadmin) + 3/3 a través del proxy de Vite. No se pudo probar haciendo clic en el navegador (extensión de Chrome no conectada).
- Regresión final: `go test ./...` (con integración) en verde, `flutter analyze` y `pnpm check` sin errores, script de la Fase 0 **46/46**.

**Pendiente / notas**
- F1.5 queda 🟡 hasta probar con un dominio real (M6.1).
- Nueva tarea **F2.12**: evitar reutilizar el mismo código TOTP dentro de su ventana.
- Las cuentas demo (`admin@demo.com` y el superadmin) quedaron **sin MFA** en la base local; en desarrollo el MFA no es obligatorio salvo que se defina `MFA_REQUIRED_ROLES`.
- En el `.env` local se agregaron `DB_APP_USER`/`DB_APP_PASSWORD`. Falta `APP_ENCRYPT_KEY` (en desarrollo se usa una clave fija con aviso).
- Siguiente: **Fase 2 (F2.1)** en paralelo con **M1 (M1.1)**.

**Commit:** `fix(api): TLS con Caddy, límites de intentos en Redis y MFA reforzado (F1.5–F1.7)`

### 2026-09-24: Sesión 4 · Fase 2 y M1 en paralelo

**Plan de la sesión**
- F2.1 Seed con contraseñas del entorno, bloqueado en producción; contraseñas de roles de BD fuera de las migraciones 007 y 011.
- M1.1 Migración `activation_codes` (hash, módulos, máximo de dispositivos, expiración) con RLS.
- Si queda tiempo: F2.2 y M1.2 en adelante.

**Hecho (bloque 1: F2.1 y M1.1)**
- ✅ **F2.1** Nuevo paquete `internal/platform/bootstrap` y comando `cmd/provision` (`make provision`), apto para producción: asigna la contraseña de `omniserv_app` desde `DB_APP_PASSWORD` (con `format('%L')`, sin concatenar SQL) y crea el superadmin desde `SUPERADMIN_EMAIL`/`SUPERADMIN_PASSWORD` sin pisar uno existente (salvo `-reset-superadmin`). Valida longitud (≥16 en producción, ≥12 en desarrollo), variedad y rechaza las contraseñas que alguna vez estuvieron en el repositorio. `cmd/seed` se niega a correr fuera de `development`, lee `SEED_OWNER_PASSWORD`/`SEED_CAJERO_PASSWORD` y, si no hay `SUPERADMIN_PASSWORD`, genera una aleatoria y la muestra una sola vez. Migraciones 007 y 011 crean el rol **sin** contraseña; la nueva **016** borra la contraseña fija en bases existentes. Verificado en un Postgres desechable con **scram-sha-256** (como producción): las 17 migraciones aplican desde cero, las contraseñas viejas del repositorio y la vacía son rechazadas, `provision` en modo producción deja entrar a `omniserv_app` solo con `DB_APP_PASSWORD`, rechaza contraseñas débiles o publicadas, es idempotente, el seed se niega en producción, y la API **arrancó en modo producción** (rol sin privilegios de RLS, TLS por proxy, Redis) con el superadmin obligado a dar de alta el MFA.
- ✅ **M1.1** Migración **017**: tablas `activation_codes` (solo `code_hash`, `code_hint` de 4 caracteres, `template`, `modules` limitados a `pos|agenda|crm|inventory`, `max_devices` 1–50, `used_devices`, expiración y revocación) y `activation_redemptions` (código ↔ dispositivo), ambas con RLS + FORCE. Función `activation_claim(hash)` `SECURITY DEFINER`: valida y consume un lugar en un solo `UPDATE` (no revela por qué falla). Tests: aislamiento entre negocios ahora cubre 30 tablas/vistas; `TestActivationClaim` verifica cupo, código inexistente, revocado, vencido, negocio suspendido, módulo inválido y **10 canjes concurrentes sobre 3 lugares → exactamente 3**. Migraciones 016–017 probadas `down` → `up`.

**Pendiente / notas (bloque 1)**
- El `SUPERADMIN_PASSWORD` del `.env` local es el valor de ejemplo `CHANGE_ME_IN_PRODUCTION`; `provision` lo rechaza. Cambiarlo (el superadmin local ya existe y conserva su contraseña).
- Tras aplicar la migración 016 en cualquier base hay que correr `make provision` (si no, `omniserv_app` no puede autenticarse por contraseña).

**Hecho (bloque 2: M1.2)**
- 🟡 **M1.2** Nuevo módulo `internal/modules/activation`: códigos `OMNI-XXXX-XXXX-XXXX` (alfabeto sin ambiguos, ≈59 bits, muestreo con rechazo para que sea uniforme) generados en el servidor; se guarda solo `HMAC-SHA256(ACTIVATION_PEPPER, código)` y los últimos 4 caracteres; el código en claro se devuelve una sola vez. Rutas: `POST/GET /activation/codes` y `POST /activation/codes/:id/revoke` (owner/admin, solo con módulos que el negocio ya tiene y con el cupo de dispositivos del plan: starter 1, pro 3, enterprise 10; vence en 1–30 días) y `POST /platform/tenants/:id/activation-codes` (superadmin, en el papel del sistema de cobro). Todo auditado. `ACTIVATION_PEPPER` obligatorio (≥32) en producción. Panel web: sección **Códigos de activación** en Configuración (generar, ver una vez, copiar, listar, revocar). `ArmaTuPlan.svelte` (web y servicios) ya no inventa claves: indica que el código se genera en el panel al confirmarse el pago. Verificado: tests unitarios (formato, uniformidad de 5000 códigos, normalización, pepper, módulos) y **23/23** casos de extremo a extremo (el hash guardado coincide con el HMAC y `activation_claim` acepta el código generado; revocado ya no se canjea; cajero 403; límites del plan; rutas de plataforma y de negocio no intercambiables).
- **Falta en M1.2:** emitir el código automáticamente al confirmarse un pago: el cobro hoy es una simulación en el navegador y falta decidir el proveedor (el texto de la página menciona Mercado Pago) → ⏸️ decisión del usuario.

**Hecho (bloque 3: M1.3 y M1.4)**
- ✅ **M1.3** `POST /activation/redeem` (público, 5 intentos por IP cada 15 min): en **una sola transacción** consume un lugar del código (`activation_claim`), cambia la transacción al negocio del código, crea el dispositivo `mobile` activo, registra el canje, crea la sesión y audita; si algo falla, el lugar no se pierde. Devuelve `device_id`, access token de dispositivo (10 min), refresh token opaco (90 días, rotativo, guardado como hash), licencia y manifiesto. Clave pública EC P-256 opcional del teléfono (validada) para prueba de posesión futura. **El dispositivo no es un usuario**: rol `device` + audiencia `omniserv-device`, emparejados en `AuthJWT` en ambos sentidos, así que sus tokens son rechazados en todas las rutas de negocio (default-deny) y solo sirven en `/device/*`. `POST /activation/refresh` rota el token y, si alguien presenta el anterior (token copiado), revoca la sesión y lo audita como crítico. `/device/*` verifica en cada petición que el dispositivo y su sesión sigan activos: desvincular tiene efecto inmediato y responde `{"wipe": true}` para el borrado remoto (M1.8). Migración **018** (`device_sessions` con RLS + `device_session_lookup` `SECURITY DEFINER`).
- ✅ **M1.4** Licencia JWS RS256 (`typ: license+jwt`, audiencia `omniserv-license`, que ninguna ruta acepta como token) con negocio, dispositivo, plan y módulos = los del código **∩** los que el negocio tiene hoy; vale 14 días sin conexión (gracia offline) y se renueva en `GET /device/license` y en cada refresh. La verificación dentro de la app es M1.7.
- `GestorInventarioMovil.svelte` (web y servicios) ya no tiene claves `OMNI-*-2026`: es un simulador con botones "Ver demostración" y explica que los códigos reales se canjean en la app.
- Verificado: tests unitarios (clave pública P-256/P-384/RSA/basura, intersección de módulos, pares rol↔audiencia en el middleware), aislamiento entre negocios con la nueva tabla (31 tablas/vistas) y **29/29** casos de extremo a extremo: canje normalizando el código, licencia verificada offline con la clave pública y rechazada si se altera, token de dispositivo rechazado en `/users`, `/pos/sales` y `/activation/codes`, licencia rechazada como token, cupo del código, rotación y detección de reuso con revocación, licencia que pierde un módulo si el negocio deja de tenerlo, desvinculación inmediata con `wipe`, formato inválido y límite de intentos.

**Pendiente / notas**
- La app Flutter todavía usa el pairing viejo y muestra `OMNI-INV-2026` en su pantalla de vinculación: se reemplaza en **M1.5**.
- El refresh de dispositivo aún no exige prueba de posesión con la clave del teléfono (queda preparado con `public_key`).
- Siguiente: **F2.2** (tokens del móvil en `flutter_secure_storage`) y **M1.5** (pantalla de código en Flutter), que van juntos en la app.

**Commit:** `feat(api): canje de códigos de activación, sesión de dispositivo y licencia firmada (M1.3, M1.4)`

### 2026-09-24: Sesión 5 · App móvil: almacenamiento seguro y activación por código

**Plan de la sesión**
- F2.2 Tokens del móvil en `flutter_secure_storage`; refresh token en el body para `mobile`/`pos`.
- M1.5 Pantalla única de código (y QR) al abrir la app vacía, usando `/activation/redeem`.
- Si queda tiempo: M1.6 (descarga con progreso) y M1.7 (módulos según licencia verificada).

**Hecho**
- 🟡 **F2.2** `lib/services/secure_store.dart` (`flutter_secure_storage`: Keystore en Android, Keychain en iOS con `first_unlock_this_device`) guarda el access y refresh token del usuario y la sesión completa del dispositivo; al iniciar se **borra** el token viejo en texto plano de `SharedPreferences`. La API devuelve `refresh_token` en el body del login para `mobile`/`pos` (la web sigue solo con cookie HttpOnly) y `ApiClient` renueva la sesión sola ante un 401 y reintenta una vez (usuario: `/auth/refresh`; dispositivo: `/activation/refresh`). `minSdk` sube a 24 (lo exige el plugin).
- 🟡 **M1.5** La app vacía abre en `ActivationScreen`: campo `OMNI-XXXX-XXXX-XXXX` con formato automático y validación local (mismas reglas que el servidor), botón **Escanear código QR** (`mobile_scanner`, solo Android/iOS; permiso de cámara y texto de iOS) y enlace "Soy dueño: entrar con correo" al login existente. Tras canjear se entra a `DeviceHomeScreen` (negocio + módulos de la licencia; base para M1.6/M1.7). Si el servidor desvincula el teléfono (`"wipe": true`) o su refresh es rechazado, se borra la sesión y se vuelve a la activación. Se eliminó el pairing viejo (`/auth/devices/enroll`, roto: M12) y su texto `OMNI-INV-2026`. El panel web muestra el **QR** del código recién creado (generado en el navegador con `qrcode`, sin servicios externos).
- Verificado: `flutter analyze` sin problemas; **15/15** tests (`activation_code_test`, `api_client_test` con cliente HTTP simulado: token viejo borrado, tokens solo en el almacén seguro, sesión persistente, token correcto por ruta, renovación y reintento, borrado remoto, refresh copiado, refresh de usuario; y widget tests de la pantalla); prueba de contrato **real** contra la API local (`OMNISERV_E2E=1`): login mobile con refresh en el body → código → canje → `/device/me` → `/users` rechazado → renovación automática → segundo canje rechazado; APK debug compila (`minSdk 24`, permiso `CAMERA`); `pnpm check` sin errores.

**Pendiente / notas**
- **Falta la prueba en un teléfono físico** (sección 7): escanear el QR del panel, activar, cerrar y reabrir la app (sesión desde el Keystore), desvincular. No había teléfono ni emulador conectado; el APK está en `omniserv-mobile/build/app/outputs/flutter-apk/app-debug.apk`.
- El APK todavía permite HTTP en claro (`usesCleartextTraffic`), lo corrige **F2.3**.
- Siguiente: **M1.6** (descarga con progreso) y **M1.7** (licencia verificada con la clave pública embebida), o **F2.3** (release sin cleartext, URL por *flavor*, keystore propio).

**Commit:** `feat(mobile): activación por código con sesión en almacenamiento seguro (F2.2, M1.5)`

### 2026-09-24: Sesión 6 · Licencia verificada en la app y descarga inicial

**Plan de la sesión**
- M1.7 La app solo muestra los módulos de una licencia **verificada** con la clave pública embebida (firma, emisor, audiencia, dispositivo, vencimiento, gracia offline y reloj atrasado).
- M1.6 Pantalla de descarga con progreso (configuración → licencia → catálogo) con reintento, y el endpoint de datos para el dispositivo.

**Hecho**
- 🟡 **M1.7** `lib/services/license.dart`: la app verifica la licencia **offline** con la clave pública embebida (`lib/config/license_keys.dart`, por `kid`). Exige `alg` RS256 y `typ: license+jwt` **antes** de verificar (evita confusión de algoritmo `HS256`/`none`), emisor, audiencia `omniserv-license`, que `did`/`sub` sean este teléfono y `tid` su negocio. Estados: **activa**, **solo lectura** (venció la gracia offline de 14 días, o el reloj del teléfono se atrasó respecto de la emisión o de la última hora vista, guardada en el almacén seguro y que nunca retrocede) o **inválida** (ningún módulo). Los módulos visibles salen **solo** de la licencia verificada (ni de `/device/me` ni de la sesión). Aviso "sincroniza pronto" a 3 días del vencimiento. En release, sin `--dart-define=LICENSE_PUBKEY_B64` no hay clave → falla cerrado (se configura en F2.3).
- 🟡 **M1.6** `DownloadScreen` tras activar: 1) configuración del negocio, 2) licencia (renovada y verificada), 3) catálogo (solo si la licencia incluye inventario o POS); cada paso con estado, barra de progreso, "No incluido en tu licencia" y **Reintentar** desde el paso que falló; si se corta, la app la retoma al abrirse. Nuevo `GET /device/catalog` en la API (licencia con inventario o POS; sin costos; existencias solo con inventario) y el manifiesto apunta ahí. El catálogo se guarda **temporalmente** como JSON en la carpeta privada de la app (`device_data.dart`), hasta la base cifrada de M2.1. El borrado remoto también borra el catálogo y el estado de la licencia. Los empleados y su PIN se agregan en M2.4.
- Verificado: `flutter analyze` sin problemas; **38** tests (19 de licencia con claves de prueba: payload alterado, otra clave, HS256 con la clave pública como secreto, `alg: none`, token de acceso como licencia, audiencia/emisor ajenos, otro dispositivo/negocio, vencida → solo lectura, reloj atrasado → solo lectura, tolerancia de 5 min, aviso de vencimiento, `kid` desconocido; la última hora vista avanza y no retrocede; widget tests de descarga con fallo y reintento sin repetir pasos, y del inicio con licencia activa/solo lectura/inválida); prueba de contrato con la **API real**: la licencia emitida por el servidor se verifica con la clave embebida y no sirve para otro dispositivo, y `/device/catalog` entrega el catálogo sin costos; 3/3 casos en la API (licencia solo de agenda/CRM → catálogo 403); `go test ./...` con integración en verde.

**Pendiente / notas**
- **Falta la prueba en un teléfono físico** de M1.5–M1.7 (activar → descarga → inicio; modo avión; cambiar la hora del teléfono → solo lectura).
- Claves RSA de prueba en `omniserv-mobile/test/fixtures/` (solo tests); F2.9 debe excluirlas de gitleaks.
- Siguiente: **M1.8** (listar y desvincular dispositivos desde el panel web) para cerrar M1, o **F2.3**.

**Commit:** `feat(mobile): licencia verificada offline y descarga inicial con progreso (M1.6, M1.7)`

### 2026-09-25: Sesión 7 · Desvincular dispositivos desde el panel

**Plan de la sesión**
- M1.8 Listado de dispositivos con último uso y origen, y desvinculación desde el panel web con borrado remoto inmediato.

**Hecho**
- ✅ **M1.8** `GET /auth/devices` (ahora solo owner/admin) devuelve también sistema y versión, último uso, fecha de alta, motivo de desvinculación, el origen de la activación (pista del código y plantilla) y si la sesión del dispositivo sigue activa; ya no expone códigos de pairing de dispositivos activos. Nuevo `POST /auth/devices/:id/revoke` (owner/admin): marca el dispositivo `revoked` con motivo, borra su pairing y su PIN, revoca su sesión de dispositivo **y** las sesiones de usuario ligadas a ese `device_id`, y lo audita como crítico. La app recibe `{"wipe": true}` en su siguiente contacto y borra sesión, catálogo y estado de licencia. Panel web (Configuración → Dispositivos): tabla con origen, sistema/versión, último uso y estado, y botón **Desvincular** con confirmación y motivo.
- Verificado: **16/16** casos contra la API (listado con origen y sesión activa, cajero 403, token de dispositivo 401 en la ruta del panel, desvincular → teléfono fuera de inmediato con `wipe`, su refresh también, la sesión de usuario ligada al teléfono ya no se renueva ni se puede volver a entrar con ese `device_id`, listado con motivo, doble desvinculación e id inexistente 404, auditoría crítica); la prueba de contrato de la app contra la API real ahora incluye la desvinculación (la app borra su sesión y avisa); `go test ./...` con integración, `flutter analyze`/`flutter test` (38) y `pnpm check` en verde.

**Pendiente / notas**
- Con M1.8 queda cerrada la parte de servidor y panel de M1. Faltan: **M1.2** (emisión automática al pagar, ⏸️ proveedor de pagos) y la **prueba en teléfono físico** de M1.5–M1.7.
- Siguiente según el orden: **F2.3** (APK de release seguro, necesario antes de probar con clientes) o arrancar **M2.1** (base local cifrada, que reemplaza el catálogo temporal en JSON).

**Commit:** `feat: desvincular dispositivos desde el panel con borrado remoto (M1.8)`

### 2026-09-25: Sesión 8 · APK de release seguro

**Plan de la sesión**
- F2.3 Sin tráfico en claro ni CAs de usuario en release; URL del servidor fija por entorno; keystore de release propio (sin firmar con la clave de debug); `allowBackup=false`; clave pública de licencia inyectada en el build.

**Hecho**
- ✅ **F2.3** Android: `network_security_config.xml` de `src/main` (release y profile) **sin tráfico en claro y solo CAs del sistema**; la configuración permisiva (HTTP a la API local + CAs de usuario) pasó a `src/debug`. Se quitó `usesCleartextTraffic="true"`. `allowBackup=false`, `fullBackupContent=false` y `data_extraction_rules.xml` (Android 12+: nada se respalda ni se transfiere a otro equipo). Firma de release con **keystore propia** (`android/key.properties` no versionado o variables `OMNISERV_KEYSTORE*`); sin ella el build de release **falla** con un mensaje claro (antes se firmaba con la clave de debug). Dart: `lib/config/env.dart` con `API_BASE_URL` fija en el build (en release solo `https://` y **no se puede cambiar** desde la app; el diálogo del servidor solo existe en desarrollo) y `LICENSE_PUBKEY_B64`; si un release se compila sin ellas, la app arranca en una pantalla de error (falla cerrado). Sin esquema, las URLs van por `https://` (solo localhost/IPs privadas por `http://`, en desarrollo). Nuevo `omniserv-mobile/scripts/build-release.sh` (y `make mobile-release`) que exige URL https y una clave **pública**, compila con `--obfuscate` y guarda los símbolos aparte; instrucciones en `omniserv-mobile/RELEASE.md`.
- Verificado: `flutter analyze` sin problemas y **46** tests (8 nuevos de URL y configuración de release); el script rechaza URL http, una clave privada y la falta de clave; release sin keystore → `BUILD FAILED` con el mensaje; release con una keystore de prueba (fuera del repo) → APK firmado con esa clave (esquema v2, no la de debug), manifiesto sin `usesCleartextTraffic`, sin `debuggable`, `allowBackup=false`, y la configuración de red empaquetada con `cleartextTrafficPermitted=false` y solo `system`; el APK de debug conserva la configuración permisiva. El APK de release de prueba se borró.

**Pendiente / notas**
- Crear la keystore **real** de producción y guardarla en un gestor de secretos (ver `RELEASE.md`): es una decisión y un secreto del negocio.
- iOS ya no tenía excepciones de ATS (HTTPS obligatorio por defecto); falta configurar firma y build de iOS cuando haya cuenta de Apple.
- El build de release avisa que una librería nativa trae información de depuración DWARF; revisar en M6.3 (MobSF).
- Siguiente: **F2.4** (pinning SPKI con pin de respaldo) o **M2.1** (base local cifrada).

**Commit:** `fix(mobile): build de release sin tráfico en claro, URL fija y firma propia (F2.3)`

### 2026-09-25: Sesión 9 · Pinning TLS correcto

**Plan de la sesión**
- F2.4 Reemplazar el pinning actual (socket aparte + hash del certificado completo) por uno dentro de la misma conexión, que sobreviva a las renovaciones de Let's Encrypt y tenga respaldo.

**Hecho**
- ✅ **F2.4** Nuevo `lib/services/tls_pinning.dart`: **pinning de anclas de confianza** en la misma conexión. El `SecurityContext` no carga las raíces del sistema, solo las de `lib/config/tls_anchors.dart`; BoringSSL valida cadena y nombre de host como siempre y `badCertificateCallback` rechaza todo. Se activa siempre en release (en debug con `--dart-define=TLS_PINNING=true`); las anclas se pueden reemplazar con `TLS_TRUST_ANCHORS_B64` (si el override está mal formado, se usan las por defecto). Se eliminó el pinning viejo (socket aparte = TOCTOU, hash del certificado completo que se rompía en cada renovación, opcional) y la dependencia `crypto`.
  - **Por qué anclas y no SPKI del certificado:** en `dart:io`, `badCertificateCallback` solo se llama cuando la validación ya falló y solo ve la hoja; y Caddy genera una clave nueva en cada renovación, así que fijar la SPKI de la hoja rompería la app cada ~60 días. Fijar las raíces de Let's Encrypt cumple el objetivo (ninguna otra CA, pública o de usuario, sirve para interceptar) y sobrevive a renovaciones y a la rotación de intermedios.
  - **Anclas (con respaldo):** ISRG Root X1 y X2 (verificadas contra letsencrypt.org, el almacén de Windows y el bundle de Mozilla) y la nueva generación **Root YR / Root YE**: se detectó que Let's Encrypt ya emite con YE2 → Root YE (con firma cruzada de X2); YE/YR se verificaron comprobando que sus versiones con firma cruzada tienen la misma clave y que esa firma valida con X2/X1. Así la app no deja de conectar cuando Let's Encrypt retire las firmas cruzadas.
- Verificado: `flutter analyze` sin problemas, **49** tests en verde y **9/9** pruebas reales contra internet (`OMNISERV_NET_TEST=1`): con pinning un sitio de Let's Encrypt conecta; **google.com (certificado válido de otra CA) se rechaza**; sin pinning el mismo sitio conecta (control); con una CA ajena como única ancla se rechaza; con solo X2 o solo Root YE la cadena actual conecta. Documentado en `RELEASE.md` (cómo cambiar de CA sin dejar la app sin conexión).

**Pendiente / notas**
- Cambiar de CA en el servidor exige publicar antes una versión de la app con las nuevas anclas (ver `RELEASE.md`).
- Siguiente: **F2.5** (cifrado real de PII) o **M2.1** (base local cifrada en la app).

**Commit:** `fix(mobile): pinning TLS por anclas de Let's Encrypt en la misma conexión (F2.4)`

### Resumen de la jornada 2026-09-24 / 2026-09-25 (sesiones 2 a 9)

| Sesión | Tareas | Commit |
| ------ | ------ | ------ |
| 2 · Fase 0 | F0.1 – F0.9 ✅ (JWT estricto, PIN sin tokens, módulos *fail-closed*, escalada de roles, refresh con estado, ventas validadas, migración 013, anti-enumeración) | `8194ca8` |
| 3 · Fase 1 | F1.1 – F1.4 ✅ (API como `omniserv_app`, funciones `SECURITY DEFINER`, vista `alert_events`, tests de aislamiento); F1.5 🟡 (Caddy/TLS), F1.6 ✅ (límites en Redis), F1.7 ✅ (MFA reforzado) | `a8aaca2`, `a3561e1` |
| 4 · Fase 2 + M1 | F2.1 ✅ (aprovisionamiento seguro), M1.1 ✅ (códigos de activación), M1.2 🟡 (generación en servidor; ⏸️ pagos), M1.3 ✅ y M1.4 ✅ (canje, sesión de dispositivo, licencia firmada) | `eed6a2e`, `d8aa360`, `86552c8` |
| 5 · App móvil | F2.2 🟡 (almacenamiento seguro) y M1.5 🟡 (pantalla de código/QR) | `1ed82d8` |
| 6 · App móvil | M1.6 🟡 (descarga con progreso) y M1.7 🟡 (licencia verificada offline) | `dadb540` |
| 7 · Panel | M1.8 ✅ (desvincular dispositivos con borrado remoto) | `1af7140` |
| 8 · Release | F2.3 ✅ (sin tráfico en claro, URL fija, firma propia, sin respaldos) | `8bb292a` |
| 9 · TLS | F2.4 ✅ (pinning por anclas de Let's Encrypt, incl. generación Y) | `d2d639b` |

**Estado al cierre:** Fase 0 9/9 · Fase 1 6/7 (F1.5 🟡) · Fase 2 3/12 (+ F2.2 🟡) · M1 4/8 (+ M1.2, M1.5–M1.7 🟡). Migraciones aplicadas hasta la **018**; la siguiente libre es la **019**.

**Hallazgos nuevos corregidos en el camino:** la vista `alert_events` se saltaba la RLS (sesión 3); la política de `tenants` dejaba ver todos los negocios sin tenant (sesión 3); el login aceptaba cualquier `audience` y cualquier `device_id` (sesión 2); Let's Encrypt ya emite con su nueva generación de raíces (sesión 9).

**Pendientes que dependen del usuario:**
1. **Probar en un teléfono físico** M1.5–M1.7 y F2.2 (activar con QR, descarga, modo avión, hora atrasada, desvincular).
2. **Proveedor de pagos** para emitir códigos automáticamente al cobrar (M1.2).
3. Crear la **keystore real de producción** y guardarla en un gestor de secretos (`omniserv-mobile/RELEASE.md`).
4. Cambiar `SUPERADMIN_PASSWORD` del `.env` local (es el valor de ejemplo) y definir `APP_ENCRYPT_KEY` y `ACTIVATION_PEPPER`.
5. Probar Caddy + Let's Encrypt con un dominio real para cerrar F1.5 (M6.1).

**Siguiente tarea:** F2.5 (cifrado real de PII) o M2.1 (base local cifrada en la app).

### 2026-09-25: Sesión 10 · Núcleo offline de la app (M2)

**Plan de la sesión** (a pedido del usuario: se pausa la Fase 2 de seguridad y se avanza todo lo posible en la app móvil)
- M2.1 Base local Drift + SQLCipher con la clave en el almacén seguro; el catálogo pasa del JSON temporal a la base.
- M2.2 Outbox genérico en la base local → nuevo `POST /device/sync/batch` (sesión del dispositivo, el empleado que actuó va en cada evento).
- M2.3 `GET /device/sync/pull?since=` en la API (deltas de catálogo, existencias y empleados).
- M2.4 Empleados + PIN local (hash descargado, bloqueo por intentos y por inactividad).
- M2.5 Sync en segundo plano con `workmanager`.
- M2.6 Reorganizar `omniserv-mobile/lib` en carpetas por módulo.

**Hecho**
- 🟡 **M2.1** Base local con **Drift + SQLCipher** (`lib/core/db/`). `package:sqlite3` 3.x trae SQLCipher por *hooks* (`sqlcipher_flutter_libs` quedó descontinuado); `pubspec.yaml` lo elige con `hooks.user_defines.sqlite3.source: sqlcipher`. La clave son 32 bytes aleatorios que solo viven en el almacén seguro (Keystore/Keychain) y se aplica como clave cruda, con `secure_delete` y `busy_timeout`. **Falla cerrado**: si la librería cargada no es SQLCipher (`PRAGMA cipher_version` vacío), la base no se abre. Si la clave se perdió, el archivo ilegible se descarta y los datos se vuelven a descargar. El borrado remoto borra el archivo y la clave. Se eliminó el catálogo en JSON temporal de M1.6 (se borra al iniciar).
- 🟡 **M2.2** Outbox genérico en la base cifrada: `event_id` UUIDv7; el payload se serializa una vez y esos bytes exactos se firman (SHA-256) y se envían; estado aplicado/rechazado/pendiente con intentos y último error; lo aplicado se purga a los 7 días. API: nuevo **`POST /device/sync/batch`** con la sesión del **dispositivo** (el `/sync/batch` de usuarios no sirve para un teléfono sin usuario). Cada evento lleva el `actor_id` del empleado que lo hizo; el servidor solo acepta empleados **activos, con PIN y con un rol permitido** para ese tipo de evento, y solo tipos de evento de módulos que la licencia del teléfono tiene **hoy** (`requireActiveDevice` ahora pone en el contexto los módulos efectivos leídos de la base, no los del token). El modo dueño (login con correo) dejó `SharedPreferences`: su caché (catálogo, **clientes con teléfono y correo**, turno) va a la base cifrada y sus ventas sin red al outbox (canal `user` → `/pos/sales`, idempotente). La cola vieja se **migra** una vez y se borran las claves en claro; un 4xx de validación marca la venta como rechazada en vez de bloquear la cola; al cerrar sesión se borra la caché.
- ✅ **M2.3** **`GET /device/sync/pull?since=<cursor>`**: el cursor es la hora de la transacción del servidor; los cambios se leen con 5 min de margen (para no perder transacciones que confirmaron tarde) y la app hace *upsert*. Devuelve los empleados (solo activos con PIN; los suspendidos, borrados o sin PIN van en `deletes`) y, si la licencia tiene POS o inventario, el catálogo sin costos (existencias y mínimo solo con inventario; los desactivados o borrados van en `deletes`). Migración **019**: `users.pin_set_at`, trigger de `updated_at` en `inventory` (varias rutas cambiaban existencias sin tocarlo) e índices por `(tenant_id, updated_at)`.
- 🟡 **M2.4** PIN por empleado: `PUT/DELETE /users/:id/pin` (owner/admin; un admin no puede tocar el PIN de un owner), 4 a 8 dígitos, rechaza PINs triviales (1234, 0000, 9876…), bcrypt costo 10 y auditado; `GET /users` indica `has_pin`. Panel web: columna **PIN de la app** en Configuración → Usuarios (asignar, cambiar, quitar). App: pantalla **"¿Quién usa el teléfono?"** con teclado; el PIN se verifica **sin red** contra el hash descargado (bcrypt en otro isolate). **5 fallos → 1 min** de bloqueo, que se duplica hasta 30 min, por empleado y guardado en la base (no se reinicia cerrando la app). **Bloqueo por inactividad**: 5 min sin tocar la pantalla, o al volver de segundo plano después de ese tiempo. Si tras un sync el empleado fue suspendido o perdió el PIN, sale. El inicio del teléfono muestra al empleado, los pendientes de enviar y la última sincronización, con botón para bloquear o cambiar de empleado.
- 🟡 **M2.5** Sync en segundo plano con `workmanager` (Android): cada ~15 min con red y backoff exponencial. Renueva la licencia, sube el outbox y baja los cambios en otro isolate, con su propia conexión a la base; si el teléfono fue desvinculado, hace el borrado remoto también en segundo plano. La descarga inicial ahora es: configuración → licencia → **empleados y catálogo** (primer pull a la base cifrada).
- Verificado: `go build`/`go vet` y `go test ./...` con integración en verde (tests nuevos de reglas de eventos y de PIN débil). **31/31** casos contra la API real: PIN trivial o con letras rechazado; PIN no guardado en claro; pull completo con hash bcrypt y sin costos; owner sin PIN no se descarga; token de usuario en `/device/sync/pull` → 401; token de dispositivo en `/sync/batch` → 401; cursor inválido → 400; evento de la cajera aplicado e idempotente con su `actor_id`; actor desconocido, sin PIN, tipo no permitido y hash alterado rechazados; lote vacío → 400; deltas de existencias; ítem desactivado y empleado sin PIN en `deletes`; eventos rechazados tras quitar el PIN; desvinculado → 401 con `wipe`. Migración 019 probada `up → down → up`. App: `flutter analyze` sin problemas y **76** tests (archivo cifrado sin texto legible ni cabecera SQLite; otra clave → base nueva; wipe; cuerpo del lote y hash; pull completo, incremental, bajas y pérdida de módulo; push aplicado, rechazado y sin red; desvinculación; sync concurrente única; PIN contra un **hash real generado por Go**; bloqueo y su crecimiento; inactividad; revalidación; pantalla de PIN; migración de la cola vieja; caché de clientes cifrada; segundo plano sin red y desvinculado). Prueba de contrato con la **API real**: canje → pull a la base cifrada → PIN offline → outbox → cliente creado en el servidor → desvinculación. El APK debug compila y empaqueta `libsqlcipher.so`. `pnpm check` sin errores.

**Pendiente / notas**
- **Falta la prueba en un teléfono físico** de todo M2 (sección 7): activar, asignar PIN en el panel, entrar con PIN, bloqueo por intentos y por inactividad, modo avión con acciones en el outbox, volver a tener red, sync en segundo plano con la app cerrada y desvincular.
- Seguridad del PIN offline: un PIN de 4 a 8 dígitos no resiste fuerza bruta si alguien extrae el hash; la defensa es que solo existe dentro de SQLCipher (clave en Keystore) y el bloqueo en la app. Adelantar el reloj del teléfono acorta el bloqueo por intentos (anotado para M6.3).
- `shift.open` desde el teléfono no devuelve el id del turno a la app: se resuelve en **M4.2** (turno de caja sobre la base local).
- Nueva tarea **M2.7** (atribución de las ventas pendientes del modo dueño).

**Commit:** `feat: núcleo offline de la app con base cifrada, outbox, pull por deltas y PIN por empleado (M2.1–M2.5)` (`d642d01`)

- ✅ **M2.6** `lib/` reorganizado por módulo (37 archivos movidos con `git mv`; imports a `package:`): `core/` (config, net, security, license, db, sync, auth, models), `shared/` (tema, formatos, widgets, modelos), `modules/` (activation, device, pos, inventory, agenda, crm, owner). `core/` no depende de ningún módulo. Estructura documentada en `omniserv-mobile/lib/README.md`. Verificado: `flutter analyze` sin problemas, 76 tests, las 2 pruebas de contrato con la API real, código de Drift regenerado sin cambios y APK debug compilado.
- **Commit:** `refactor(mobile): lib/ organizado en core, shared y módulos (M2.6)`

### 2026-09-25: Sesión 11 · Primera prueba en teléfono físico y ajustes

**Plan de la sesión**
- El usuario probó la app en su teléfono con un código real (`OMNI-…-HCHH`, negocio demo): activación, descarga, "¿Quién usa el teléfono?", PIN y el inicio con módulos funcionaron. Reportó dos problemas: desde la pantalla de empleados no hay forma de salir (entrar con correo o desvincular) y las tarjetas de módulos no abren nada.

**Hecho**
- Pantalla de empleados: menú **⋮** con **"Entrar con correo (dueño)"** (abre el login de la cuenta) y **"Desvincular este teléfono"**. Desvincular pide el PIN de un **dueño o administrador** (verificación sin dejarlo dentro; los fallos cuentan para el bloqueo), llama al nuevo **`POST /device/unlink`** y borra todo lo local (base cifrada y su clave, licencia, sesión y sync programada) antes de volver a la activación. Sin red no se desvincula (el servidor debe enterarse).
- API `POST /device/unlink {actor_id}`: el teléfono solo puede desvincularse a sí mismo (el id sale de su sesión); solo con un owner/admin activo con PIN; revoca dispositivo y sesión en una transacción y lo audita como **crítico** con el actor; el panel lo ve como desvinculado "desde el teléfono por …".
- Módulos del inicio: **Inventario** y **Punto de venta** abren un catálogo **offline** desde la base cifrada (búsqueda por nombre/SKU/código, **escáner de códigos de barras** EAN/UPC/Code128/Code39/QR, existencias con aviso de **stock bajo** y filtro en inventario; precios con IVA en punto de venta). También se pueden consultar con la licencia en solo lectura. **Agenda** y **Clientes** explican que llegan en la siguiente fase (M5) y que mientras tanto se usan desde el panel o entrando con correo. El escáner de activación se generalizó (formatos y validación configurables).
- Verificado: **10/10** casos contra la API real (cajero → 403, sin actor → 400, actor inexistente → 403, token de usuario → 401, el teléfono sigue activo tras los rechazos, dueño con PIN → 200 con `wipe`, luego `/device/me` 401 con `wipe` y su refresh inválido, auditoría crítica con el actor, motivo visible en el panel); `go test ./...` en verde; `flutter analyze` sin problemas y **80** tests (catálogo: stock bajo, filtro, precios y búsqueda por código; menú del bloqueo; PIN que autoriza sin entrar); APK debug nuevo compilado.
- **Prueba en teléfono físico (parcial, hecha por el usuario):** activación con código, descarga, licencia con 4 módulos, lista de empleados, entrada con PIN y sincronización funcionan en un Android real.

**Pendiente / notas**
- Falta en el teléfono: modo avión con acciones pendientes, bloqueo por intentos e inactividad, hora atrasada (solo lectura), sync en segundo plano con la app cerrada, desvincular desde el panel y desde el teléfono, y el escáner.
- Siguiente: **M5** (receptor de reservas); M5.2/M5.3 necesitan un proyecto de Firebase y M5.1 elegir captcha (Turnstile o hCaptcha).

**Commit:** `feat(mobile): salir o desvincular desde la pantalla de empleados y catálogo offline con escáner`

---

### 2026-11-18: Sesión · POS separado de la web pública

**Plan de la sesión**
- Pedido del usuario (fuera de las fases): `omniserv-web` queda solo con la galería de plantillas (inicio) y "Arma tu plan"; el POS pasa a una carpeta propia.

**Hecho**
- Nueva carpeta `omniserv-pos/` (puerto 5174): `App.svelte` (login, caja, citas, clientes, inventario, reportes, ajustes), `/plataforma`, `lib/api|native|outbox` y la app de escritorio `src-tauri/` (con `git mv`, conserva historial; `devUrl` → 5174). Se copiaron los archivos compartidos (`types`, `format`, `offerings`, `app.css`, `NotFound`) y la vista "Ver Tienda Online" (`TiendaCliente` + `studioLook` + `StudioPanel`).
- `omniserv-web`: la galería se monta directo en `/`; `?plan` (desde el POS) y `?contratacion=<pedido>` (regreso del pago, `APP_PUBLIC_URL`) abren "Arma tu plan"; otras rutas, "no encontrado". Se quitó "Volver al POS"; la barra lleva el logo de OmniServ.
- El POS enlaza a la web con `VITE_WEB_URL` (por defecto `http://localhost:5173`). CI revisa ambos proyectos (matriz).
- Verificado: `pnpm check` 0 errores en ambos; `/`, `?plan`, "Volver a plantillas", ruta inexistente, login del POS y `/plataforma` en 5174.

**Pendiente / notas**
- Las tareas **F2.6** (CSP en Tauri) y **F2.11** (POS con dispositivo enrolado) ahora se hacen en `omniserv-pos/`.
- En producción la API solo acepta `https://<APP_DOMAIN>` (CORS en `internal/platform/server/server.go`): si el POS se publica en otro dominio hay que agregarlo. En desarrollo va por el proxy de Vite.
- `TiendaCliente`, `types`, `format` y `offerings` quedan duplicados en ambos proyectos: un cambio en uno no llega al otro.

### 2026-11-19: Sesión · Diseño unificado de la web pública

**Plan de la sesión**
- Pedido del usuario (fuera de las fases): aplicar la revisión de diseño de `omniserv-web` (galería y "Arma tu plan").

**Hecho**
- `src/lib/theme.css`: tokens compartidos (`.os-theme` + `data-theme`) para la galería y el plan; un solo oscuro (el de la galería). Se quitó el parche grafito del menú del plan.
- `Contratar.svelte`: tokens renombrados por uso (`--surface`, `--fill-*`, `--ink-*`, `--ok-*`, `--warn-*`…, antes `--bg-ffffff`, `--tx-0284c7`…). Los contenedores pasan a borde fino, radio 14 px y sombra suave; los botones conservan el borde y el hundido neo-brutalista. Texto mínimo de 13 px.
- Galería: cada tarjeta dice con qué módulo o giro se activa (desde `offerings.ts`); el hero muestra "módulos desde $99/mes" y tres beneficios; nueva sección "Cómo funciona"; pie con enlaces; categoría "Digital" en violeta; jerarquía de tablet ya no supera la de escritorio.
- Navegación con URL: `?t=<plantilla>` abre una plantilla y "Atrás" del navegador vuelve a la galería.
- Nombres de plantillas y módulos en mayúscula inicial ("Tienda en línea", "Escaparate y catálogo web").
- Verificado: `pnpm check` 0 errores; capturas claro/oscuro en escritorio, tablet y celular; abrir plantilla → Atrás → galería; enlace directo `?t=tienda-ecommerce`.

**Pendiente / notas**
- Falta aviso de privacidad, términos y contacto en el pie: se necesita el texto legal y los datos de contacto del usuario.
- `omniserv-pos/src/lib/offerings.ts` conserva los nombres viejos de los módulos (está duplicado).
- La miniatura de "Apartados para recoger" sale en blanco (no se tocó en esta sesión).

### 2026-11-19: Sesión · Páginas legales, aviso de cookies y 404

**Plan de la sesión**
- Pedido del usuario (fuera de las fases): términos de uso, aviso de privacidad, política de cookies y página 404.

**Hecho**
- `/terminos`, `/privacidad` y `/cookies` (`views/Legal.svelte`, textos en `lib/legal.ts`), basados en lo que el sitio y la API guardan de verdad: correo, nombre y negocio al contratar; cobro en Mercado Pago sin datos de tarjeta; IP para seguridad; almacenamiento local en lugar de cookies; Google Fonts como tercero.
- Aviso informativo de almacenamiento (`AvisoCookies.svelte`) en todas las páginas, salvo `/cookies`: no hay nada que aceptar porque no se usa rastreo; recuerda que ya se leyó.
- La 404 ya existía; se rehízo con el tema compartido (claro/oscuro).
- Enlaces legales en el pie de la galería y frase "Al pagar aceptas…" en el formulario de pago.
- Tema inicial compartido en `lib/theme.ts`.
- Verificado: `pnpm check` 0 errores, `pnpm test` en verde; capturas de privacidad, 404 e inicio en claro/escritorio y oscuro/celular; el aviso no vuelve tras "Entendido".

**Pendiente / notas**
- **Llenar `EMPRESA` en `omniserv-web/src/lib/legal.ts`** (razón social, domicilio, correo, ciudad de jurisdicción) y que un abogado revise los textos antes de publicar.
- En producción, el hosting debe servir `index.html` para `/terminos`, `/privacidad`, `/cookies` y cualquier ruta desconocida (fallback de SPA).
- Si se agrega analítica, hay que pedir consentimiento antes de activarla y actualizar `/cookies`.

### 2026-11-19: Sesión · Plantillas de sitio web y rediseño de dos existentes

**Plan de la sesión**
- Pedido del usuario (fuera de las fases): plantillas de páginas web con diseños distintos y de nivel profesional, y mejorar algunas de las existentes.

**Hecho**
- Tres plantillas nuevas, cada una con su propia tipografía y paleta, fotos reales y un flujo que funciona:
  - `SitioPanaderia` (Miga): estilo editorial cálido, con carta de precios y encargo con hora de recogida.
  - `SitioFloreria` (Tallo): minimalista, con ramos por tamaño y pedido con mensaje para la tarjeta.
  - `SitioForja` (Ceniza): suizo y condensado, con tabla de trabajos, proceso y solicitud de cotización.
- Las tres se dieron de alta en la galería (`?t=sitio-*`) y en `offerings.ts`, para saber con qué módulos se activan y para desbloquearlas al pagar. También tienen miniatura.
- `TiendaCliente` y `AgendarCliente`: se cambió el estilo neo-brutalista por bordes finos y sombras suaves, con paleta sobria por defecto, textos en mayúscula inicial y precios sin fuente mono.
- El script de miniaturas oculta el aviso de cookies; se regeneró la miniatura en blanco de "Apartados para recoger".
- Verificado: `pnpm check` 0 errores; capturas a 1440 y 390 de las tres plantillas nuevas y a 1440 de las dos rediseñadas.

**Pendiente / notas**
- Ver la sección 6 de `doc/pendientes-web-publica.md` (ahora en `PENDIENTES_GENERALES.md`, sección 8) (fotos de ejemplo con crédito, datos de demostración, formularios sin conectar, copia de la tienda en `omniserv-pos`).

### 2026-11-19: Sesión · Rediseño de todas las plantillas existentes

**Plan de la sesión**
- Pedido del usuario (fuera de las fases): llevar las plantillas existentes (web y teléfono) al nivel de las nuevas.

**Hecho**
- Se rehicieron desde cero, cada una con su tipografía, paleta y fotos, y conservando la personalización:
  - Tienda en línea: Barbería Nogal.
  - Reservas y citas: Salón Ámbar, con tira de días.
  - Catálogo mayorista: Distribuidora Norte, con escala por volumen y aviso de la siguiente escala.
  - Vitrina de existencias: buscador al frente y existencias por sucursal y pasillo.
  - Portal del cliente.
  - Recepción de vehículos: con diagrama de daños.
  - Menú QR: Taquería El Comal.
  - Apartados para recoger: con código de retiro.
- Inventario móvil y las 10 apps del negocio: sistema refinado, paletas compartidas más sobrias en `lib/studioLook.ts` (sin violeta, mismos id), tipografía por app y textos en mayúscula inicial.
- 16 fotos con licencia libre de Wikimedia Commons (descargadas con autorización del usuario), convertidas a webp y acreditadas en cada plantilla.
- Miniaturas regeneradas. "Digital" en la galería pasa de violeta a verde azulado.
- Verificado: `pnpm check` 0 errores; capturas a 1440 y 390; sin desborde horizontal; flujos probados (cita, apartado, pedido a cocina).

**Pendiente / notas**
- Ver la sección 7 de `doc/pendientes-web-publica.md` (ahora en `PENDIENTES_GENERALES.md`, sección 8).

### 2026-11-20: Sesión · Pendientes de la web: publicar sitios, API, POS y Flutter

**Plan de la sesión**
- Pedido del usuario (fuera de las fases): resolver todo lo pendiente de `doc/pendientes-web-publica.md` (ahora en `PENDIENTES_GENERALES.md`, sección 8) que no dependa de datos del dueño.

**Hecho**
- API: migración 022 (`tenant_sites`, `site_assets`, `site_requests` con RLS y funciones públicas SECURITY DEFINER) y módulo `sites`:
  - Rutas de edición para dueño o administrador con Escaparate.
  - Rutas públicas con límite por IP.
  - Validación estricta del JSON con pruebas.
- Web:
  - Publicar desde el editor, sitio público `?sitio=<slug>` y formularios reales.
  - Rutas estáticas y `404.html` al compilar.
  - Migración de diseños guardados (`rev`) y aviso de cookies que sigue el tema.
  - Apps del negocio con el panel común y el panel App.
- POS: copia de la tienda, `offerings` y `studioLook` al día, y sección "Sitio web" con solicitudes.
- Flutter: Ajustes → Apariencia (letra más grande y vibración al tocar), guardado en el teléfono.
- Verificado:
  - API: `go build`, `go vet` y `go test` de sites; prueba de punta a punta contra la base local (rechazo de `javascript:` y de un SVG disfrazado, 401 sin sesión, 404 sin publicar, publicar, imagen pública y solicitud).
  - Web y POS: `pnpm check` 0 errores; flujo Publicar → sitio público → formulario → solicitud visible en el POS.
  - Flutter: `flutter analyze` sin problemas y `flutter test` 82 en verde.
- Nota: en la base local se activó el módulo `escaparate` del negocio demo (`demo-salon`) para probar.

**Pendiente / notas**
- Ver la sección 11 de `doc/pendientes-web-publica.md` (ahora en `PENDIENTES_GENERALES.md`, sección 8) (datos legales, fotos reales, modo oscuro en Flutter).

### 2026-11-20: Sesión · Bloques funcionales y panel "App" para las apps móviles

**Plan de la sesión**
- Pedido del usuario (fuera de las fases): llevar la personalización por bloques a las demás plantillas y darle un toque propio a las apps móviles.

**Hecho**
- Editor: 5 bloques funcionales (`lib/builder/AppBlocks.svelte`):
  - Tienda: carrito o apartado.
  - Reservas: servicio, persona, día y hora.
  - Existencias por sucursal.
  - Cotizador por volumen: escala y RFC.
  - Pedido en mesa.
- Biblioteca separada en "Secciones" y "Funciones".
- Nuevos puntos de partida: tienda, citas, mayoreo, vitrina, menú y apartados, con botón "Editar este sitio" en cada plantilla.
- `lib/AppStudio.svelte`: panel "App" en Menú QR, Apartados e Inventario móvil:
  - Ícono con letras o logo, forma y color, y nombre en la pantalla de inicio.
  - Pantalla de arranque (color, eslogan, mostrarla al abrir).
  - Tema claro u oscuro (invierte tinta y papel), letra más grande, vibración al tocar.
  - Barra de pestañas con nombres, solo íconos o flotante (inventario).
  - Vista de la pantalla de inicio del teléfono: al tocar el ícono se abre la app con su arranque.
- Miniaturas sin pantalla de arranque ni botón "App".
- Verificado: `pnpm check` 0 errores; vistas previas de los 6 puntos de partida; cotizador y reserva probados; panel App probado (arranque, tema oscuro, pantalla de inicio, barra flotante).

**Pendiente / notas**
- Ver la sección 9 de `doc/pendientes-web-publica.md` (ahora en `PENDIENTES_GENERALES.md`, sección 8).

### 2026-11-20: Sesión · Editor de sitios por bloques

**Plan de la sesión**
- Pedido del usuario (fuera de las fases): personalización tipo WordPress, con mover elementos, editar textos y agregar imágenes.

**Hecho**
- `lib/builder/model.ts`, `presets.ts`, `BlockView.svelte` y `views/EditorSitio.svelte`: editor visual con 15 tipos de bloque:
  - Portada, texto, imagen, galería, columnas, lista de precios, tarjetas, cifras, llamado a la acción, ubicación y horario, preguntas, formulario, testimonio, video y separador.
- Funciones:
  - Bloques: arrastrar desde la biblioteca y reordenar (lienzo y capas), subir y bajar, duplicar y eliminar.
  - Edición: texto directo sobre la página y panel de propiedades con listas editables.
  - Imágenes: se suben comprimidas a WebP o se eligen de la biblioteca de fotos.
  - Estilo: por bloque (fondo, alineación, espacio, ocultar en celular o computadora) y diseño global (colores, fuentes de títulos y texto, esquinas, botones, ancho).
  - Herramientas: deshacer y rehacer (Ctrl+Z, Ctrl+Shift+Z, Ctrl+D, Supr), vista escritorio/tablet/celular con consultas de contenedor, vista previa, autoguardado, exportar e importar JSON y restablecer.
- Puntos de partida: panadería, florería, taller y página en blanco. Se entra desde la tarjeta "Sitio a tu medida" o desde "Editar este sitio" en los tres sitios.
- Verificado: `pnpm check` 0 errores; prueba de punta a punta (arrastrar bloque, editar sobre la página, deshacer y rehacer, subir imagen, vista celular, vista previa, persistencia tras recargar).

**Pendiente / notas**
- Guardar y publicar en la API por negocio: ver la sección 8 de `doc/pendientes-web-publica.md` (ahora en `PENDIENTES_GENERALES.md`, sección 8).

### 2026-11-20: Sesión · Apps del negocio e inventario móvil rehechos

**Plan de la sesión**
- Pedido del usuario (fuera de las fases): rehacer las plantillas restantes con diseños distintos.

**Hecho**
- `PlantillaNegocio.svelte`: las 10 apps tienen ahora pantalla y diseño propios:
  - Caja: total grande, cantidades editables, forma de pago y cobro.
  - Agenda: siguiente cita y línea de tiempo.
  - Ruta: progreso, parada actual y pasos.
  - Comandas: tickets de papel con tiempo que cambia de color.
  - Corte: conteo por denominación y faltante o sobrante.
  - Tablero: venta del día con curva contra ayer.
  - Compras: tabla con recepción.
  - Turnos: rol semanal en cuadrícula.
  - Precios: hoja editable con margen recalculado.
  - Conteo: merma valorizada.
- Marco de teléfono nuevo, modos foco/lista/tablero aplicados a las pantallas nuevas y radios 0/10/16.
- `GestorInventarioMovil.svelte`: rehecho como app oscura de escáner. Incluye activación de demostración (sin claves fijas; hallazgo C4 intacto), existencias con indicador contra el mínimo, visor de escaneo, ajuste de entrada/salida/merma, kardex y conteo. Usa el panel "Personalizar" común.
- Miniaturas regeneradas.
- Verificado: `pnpm check` 0 errores; capturas de las 11 pantallas; flujos de cobro, conteo de efectivo, precio editable, escaneo y ajuste.

**Pendiente / notas**
- Ver la sección 7 de `doc/pendientes-web-publica.md` (ahora en `PENDIENTES_GENERALES.md`, sección 8).

### 2026-11-22: Sesión · Distribución, datos e instalables

**Plan de la sesión**
- Pedido del usuario (fuera del orden de fases): documentar cómo se entregan las apps y dónde viven los datos, agregar respaldos y monitoreo al plan, y empezar los instalables.
- Nuevo documento `doc/distribucion-y-datos.md`; tareas nuevas F2.13, F2.14 y la sección D.
- Trabajar D.1 (PWA), D.2 (Caddy sirve web y POS) y D.3 (instalador de Windows).

**Hecho**
- `doc/distribucion-y-datos.md`: entrega de las apps (una por plataforma, código de activación, QR), canales, modelo híbrido de datos, VPS y lo obligatorio antes de clientes reales.
- Plan: F2.13 (respaldos fuera de la VPS con restauración probada), F2.14 (monitoreo) y sección **D** (D.1–D.9).
- 🟡 **D.1** `omniserv-pos/public/manifest.webmanifest` (standalone, `lang: es`), íconos 192/512 normales y maskable generados de `logos/logo.png`, `<link rel="manifest">` y `theme-color` en `index.html`.
- ✅ **D.2** `Caddyfile`: `APP_DOMAIN` sirve el POS y `/plataforma` (fallback a `index.html`), `WEB_DOMAIN` la web pública (rutas de `rutas.mjs` y 404 real); los dos mandan `/api/*` y `/health` a la API, así no hay CORS entre dominios y la cookie de sesión (sin `Domain`, `SameSite=Lax`) sirve en cada uno. `docker-compose.prod.yml` monta los `dist` y exige `WEB_DOMAIN`; `.env.example` lo documenta. Cierra **PA.5**.
- 🟡 **D.3** `tauri.conf.json`: solo NSIS, en español, instalación por usuario (sin administrador), publisher y los íconos que faltaban (la carpeta `src-tauri/icons` no existía, el build habría fallado). `@tauri-apps/cli` y script `pnpm tauri`.
- Verificado: `pnpm build` y `pnpm check` del POS (0 errores) y build de la web; Caddy real en Docker con una API de prueba: POS `/`, `/plataforma`, manifest e íconos 200; web `/`, `/terminos` 200 y `/no-existe` 404 con la página propia; `/api/v1/...` y `/health` llegan a la API en los dos dominios. `tauri.conf.json` validado contra el esquema de la CLI; `tauri info`: WebView2 y MSVC presentes, **Rust no instalado**.

**Pendiente / notas**
- D.1: abrir el POS en Chrome y confirmar el botón "Instalar".
- D.3: instalar Rust (rustup) para compilar el `.exe`. Aunque compile, el instalador no sirve hasta **D.4**: en Tauri `/api/v1` relativo no llega a la API y la cookie `SameSite=Lax` no viaja desde `tauri.localhost`.
- D.6 ⏸️: dominio https, keystore de release y `applicationId` definitivo (decisión del usuario).
- Las plantillas de sitio no llevan instalable: se publican en `WEB_DOMAIN` con `?sitio=`.

### 2026-11-22: Sesión · Cinco plantillas de sitio nuevas

**Plan de la sesión**
- Pedido del usuario (fuera de las fases; la sección D queda pendiente a petición suya): más plantillas de distintos servicios, con estilo profesional como las anteriores.
- Clínica dental (agenda), estudio de entrenamiento (clases con cupo), reparación de celulares (rastreo por folio y cotización), despacho contable (iguala mensual) y hotel boutique (reserva por noches). Cada una con preset en el editor, alta en `offerings.ts` y la galería, y miniatura.

**Hecho**
- Cinco sitios nuevos en `omniserv-web/src/views`, cada uno con tipografía, paleta y flujo propios:
  - `SitioDental` (Alba Dental): Newsreader + Manrope, verde azulado; tratamientos que llevan a la cita, primera visita y cita por día y hora con horarios ocupados y folio.
  - `SitioEstudio` (Pulso): oscuro con lima y Archivo condensada; horario por día y tipo con cupo en vivo, apartar y liberar lugar, y membresías con pago trimestral.
  - `SitioReparacion` (Circuito Lab): técnico con JetBrains Mono; rastreo por folio con línea de tiempo, precios por marca y modelo, y apartado.
  - `SitioContable` (Cifra y Asociados): editorial en azul marino y Fraunces; calculadora de iguala por régimen, facturas y nómina, calendario fiscal y diagnóstico.
  - `SitioHotel` (Casona Encino): Cormorant y arena; habitaciones alternadas y reserva con fechas, noches, huéspedes, IVA + hospedaje y código.
- 17 fotos libres de Wikimedia Commons en `public/plantillas/fotos` (crédito en el pie de cada sitio).
- Alta en `offerings.ts` (web y POS, que es copia), en la galería (vista, categoría y carga diferida) y en `TemplateMockup`. Cinco presets nuevos en el editor (`?editor=dental|estudio|reparacion|contable|hotel`). Miniaturas generadas con `scripts/capturar-plantillas.py`.
- Verificado: `pnpm check` 0 errores (los avisos son de archivos previos); capturas en 1366 y 390 px; sin desborde horizontal en celular (se corrigieron reparación y hotel); 17 flujos con Playwright (validaciones, cita, apartar/liberar lugar, filtro, trimestral, rastreo válido e inválido, cambio de modelo, iguala, total del hotel $28,203 por 3 noches, confirmaciones) sin errores de página; el editor abre los cinco presets.

**Pendiente / notas**
- Las cifras, nombres y direcciones son de ejemplo. El rastreo, el cupo y la reserva de hotel son de demostración (no llaman a la API).

### 2026-11-26: Sesión · Cuatro plantillas de negocio completas

**Plan de la sesión**
- Pedido del usuario (fuera de las fases): plantillas muy detalladas, distintas y completas, "como un punto de venta completo".
- Punto de venta de mostrador, punto de venta de restaurante (mesas, comanda y cocina), administración de inventario y compras, y agenda y cobro de salón. Cálculos de dinero en `src/lib/posCalc.ts` con pruebas, alta en `offerings.ts` (web y POS), galería, `TemplateMockup` y miniaturas.

**Hecho**
- Cuatro apps completas en `omniserv-web/src/views`, cada una con su propia identidad y varias pantallas:
  - `PosMostrador` (Abarrotes La Esquina, IBM Plex): lector de códigos y búsqueda (F2), productos por pieza y por kilo, descuento por línea y general, ventas en espera, cliente, cobro en efectivo con billetes sugeridos y cambio, tarjeta, transferencia, mixto o a crédito con límite; ticket imprimible; ventas del turno con cancelación que regresa la mercancía; caja con entradas y retiros, efectivo esperado y conteo por denominación; productos con precio editable, margen y por resurtir.
  - `PosRestaurante` (Brasa, oscuro con Bricolage Grotesque): plano de mesas por área con estado en vivo, abrir mesa con comensales y mesero, comanda por comensal con términos, extras, "sin" y nota, pantalla de cocina y barra con tiempos (ámbar a 10 min, rojo a 15), cuenta única, por comensal o en partes iguales, propina y cobro por parte; resumen por mesero y lo más pedido.
  - `InventarioAdmin` (Ferretería El Tornillo, Geist): existencias por sucursal, kardex, ajustes y mermas sin dejar negativos, traspasos entre sucursales, pedido sugerido hasta el máximo descontando lo que ya viene, órdenes de compra (borrador, enviada, recepción parcial) con costo promedio ponderado, y proveedores.
  - `AgendaSalon` (Estudio Ámbar, Instrument Serif): agenda del día por estilista con línea de la hora, alta de cita con aviso de choque y de cierre, cliente nuevo o existente, llegada, no llegó, cobro con productos, descuento y propina, ficha con notas, alergias, fórmula de color e historial, y comisiones por estilista.
- `src/lib/posCalc.ts`: totales en centavos con IVA incluido, cambio, billetes sugeridos, división exacta de cuentas, propina, costo promedio, margen, conteo de cajón y comisión, con `test/posCalc.test.ts`.
- Alta en `offerings.ts` (web y POS), galería (vista, categoría y carga diferida), `TemplateMockup` y miniaturas con `scripts/capturar-plantillas.py`.
- `test/offerings.test.ts` ya fallaba antes de esta sesión (la lista esperada no tenía `editor-sitio` ni `sitio-panaderia`); se actualizó con esas y `pos-restaurante`, que entra con el giro ferretería.
- Verificado: `pnpm check` 0 errores en web y POS; `pnpm build`; 20 pruebas de Node en verde; 40 comprobaciones con Playwright (cobro con faltante, cambio, crédito sin cliente, mixto con tarjeta mayor al total, cancelación, comanda a cocina, cuenta por comensal con efectivo insuficiente, recepción parcial, traspaso, ajuste negativo bloqueado, choque de citas, cobro de salón $506) sin errores de página; sin desborde a 390 px.
- Corregido durante la prueba: el detalle de la cita se reabría tras cobrar; el aviso de comanda decía "0 platillos"; en celular el catálogo del POS y el inventario se salían de la pantalla.

**Pendiente / notas**
- Datos de ejemplo; nada llama a la API. Conectarlas al backend real (ventas, inventario, citas) sería tarea aparte.

**Commit:** `feat(web): cuatro plantillas de negocio completas (punto de venta de mostrador y de restaurante, inventario y compras, agenda de salón)`

### 2026-11-26: Sesión · Rediseño de las cuatro plantillas de negocio con casos de uso reales y personalización

**Plan de la sesión**
- Pedido del usuario (fuera de las fases): los diseños de `PosMostrador`, `PosRestaurante`, `InventarioAdmin` y `AgendaSalon` quedaron básicos; rehacerlos según cómo se usan en un negocio real, minimalistas y creativos, con la opción de personalizar.
- Mostrador: ticket que crece con el escáner, multiplicador `3*`, teclas rápidas con báscula, consulta de precio, fiado y cobro con billetes mexicanos. Restaurante: plano dibujado con sillas, tiempos (enviar y marchar), agotados y cocina por tiempo. Inventario: días de cobertura contra el tiempo de entrega del proveedor, recepción contra la orden con faltantes, dañados y alza de costo, y conteo por pasillo. Salón: línea de tiempo con tiempo de pose libre, fila de espera con el hueco más cercano y confirmación por WhatsApp.
- Las cuatro con `StudioPanel` (identidad, tipografía, paleta, tema, densidad, bordes y secciones activas).

**Hecho**
- Las cuatro reescritas desde cero, cada una con su identidad y el panel **Personalizar** (`StudioPanel` + `studioLook`): nombre, logo, tipografía, paleta, tema claro u oscuro, densidad, botones, bordes y secciones que se encienden o apagan.
  - `PosMostrador` (Space Grotesk, amarillo de etiqueta de precio): el ticket crece con el escáner y el último producto se ve en grande; `3*` multiplica, búsqueda por nombre con flechas, consulta de precio (F4), teclas rápidas con báscula simulada, espera, fiado con límite y abonos, cobro de pantalla completa con billetes mexicanos en sus colores y el cambio enorme, ticket y corte por denominación.
  - `PosRestaurante` (Fraunces, Bosque): plano dibujado con sillas que se llenan, lista "Atender ahora", carta por tiempos, entradas que marchan y fuertes que esperan hasta "Marchar", agotados desde cocina, cocina con "Marchando" y "En espera", cuenta única, por comensal o en partes iguales con propina.
  - `InventarioAdmin` (Outfit, Industrial): "Hoy" con barra de días de cobertura contra el tiempo de entrega, pedido sugerido redondeado a la caja del proveedor y enviado por WhatsApp, recepción contra la orden con faltantes, dañados y alza de costo (sugiere el precio que conserva el margen), traspasos y conteo a ciegas por pasillo.
  - `AgendaSalon` (Newsreader, ciruela): línea del día por estilista donde la pose del tinte queda libre y se intercala otra clienta, fila de quienes llegan sin cita con el hueco más cercano, confirmación y recordatorio por WhatsApp, cobro con productos y propina, ficha con alergias y fórmula, y comisiones.
- Textos de la galería y de `offerings.ts` (web y POS) actualizados; miniaturas regeneradas.
- Se encontró que `app.css` define `.page` y `.muted` globales (fondo fijo, tamaño 13 px): las plantillas usan `.pane` y `.soft`, y anulan la sombra global de los `input`.
- El botón flotante de Personalizar se oculta con un diálogo abierto y en celular se deja espacio para que no tape "Cobrar".
- Verificado: `pnpm check` 0 errores en web y POS, `pnpm build`, 20 pruebas de Node y 46 comprobaciones con Playwright (multiplicador, sugerencias, agotado, consulta de precio, báscula, total $133.50 y cambio $16.50, fiado con límite y abono, tiempos y marchar, agotado desde cocina, cuenta en 5 partes, pedido por caja, alza de costo con precio nuevo $2,067.50, conteo a ciegas, choque en la pose, sin cita al hueco, cobro de salón $506, personalización que oculta secciones, tema oscuro) sin errores de página y sin desborde a 390 px.

**Pendiente / notas**
- Siguen con datos de ejemplo y sin API. La báscula, la terminal y el WhatsApp son simulados. La hora de la agenda del salón está fija en 12:40 para que la demostración tenga sentido a cualquier hora.

**Commit:** `feat(web): rediseño de las plantillas de negocio con casos de uso reales y personalización`

### 2026-11-26: Sesión · Agenda de salón e inventario con diseño de alta gama

**Plan de la sesión**
- Pedido del usuario (fuera de las fases): `AgendaSalon` e `InventarioAdmin` se ven básicos; rehacerlos por completo con diseño profesional y de alta gama, conservando los casos de uso reales y la personalización.
- Salón: barra lateral, semana con citas por día, calendario vertical por estilista con pose intercalada, panel del día (ingreso esperado, ocupación por estilista, sin cita, por confirmar) y ficha de la cita, caja de cobro, clientes y equipo.
- Inventario: barra lateral, resumen con indicadores y tendencias, reabastecer con fotos y cobertura, productos con ficha y gráfica de ventas, pedidos con línea de estado, recepción, conteo y proveedores con cumplimiento.

**Hecho**
- `AgendaSalon` reescrita: porcelana y bronce, DM Serif para nombres y cifras sobre Hanken Grotesk.
  - Barra lateral con la foto del salón y la semana con carga de citas por día.
  - Calendario vertical por estilista con barra de ocupación. La cita que entra en la pose de otra se dibuja intercalada; la pose va rayada.
  - Línea de la hora, puntos de WhatsApp sin confirmar y avisos de alergia.
  - Panel derecho contextual: sin selección muestra cobrado contra agendado, ocupación por estilista, sin cita con el hueco sugerido y por confirmar; con una cita muestra la ficha (visitas, gasto, notas, fórmula) y las acciones de llegada, silla y cobro.
  - Caja en dos paneles: productos en tarjetas, descuento y un ticket oscuro con propina y forma de pago.
  - Clientes en tabla con próxima cita y ficha lateral con historial en línea de tiempo; equipo con anillo de ocupación y lo que se paga a cada quien.
- `InventarioAdmin` reescrita: grafito con naranja de seguridad, Outfit para cifras sobre Geist.
  - Barra lateral con selector de sucursal, contadores y la foto del almacén.
  - Resumen con cuatro indicadores (dos con tendencia en SVG), reabastecer con cobertura, gráfica de dona por categoría, llegadas y movimientos.
  - Productos con ícono de categoría, reparto por sucursal, margen y tendencia de 30 días; ficha lateral con gráfica de barras, traspaso y movimientos.
  - Pedidos con línea de estado y la vista previa del mensaje de WhatsApp.
  - Recepción con lista de revisión y progreso; conteo a ciegas con progreso; proveedores con porcentaje de surtido completo y de entregas a tiempo.
- Llaves de guardado nuevas (`.v2`) para que diseños personalizados viejos no se mezclen con el nuevo.
- Miniaturas regeneradas (misma medida que `scripts/capturar-plantillas.py`).
- Verificado: `pnpm check` 0 errores, `pnpm build` y 20 pruebas de Node.
- Verificado también con 35 comprobaciones en Playwright sobre el build, servido desde el propio Playwright porque el servidor de desarrollo se detuvo por falta de memoria. Cubren pose intercalada, cobrado $1,700, sin cita al hueco, cita por clic a las 14:30 con choque a las 13:00, caja de $621 y $558.90 con descuento, recordatorio, días de la semana, pedido por caja, WhatsApp, alza de costo con precio $2,067.50, traspaso, conteo, sucursal Norte, personalización y tema oscuro. Sin errores de página y sin desborde a 390 y 1024 px.

**Pendiente / notas**
- Sin API: datos de ejemplo. La hora del salón sigue fija en 12:40. Los nombres de proveedores, clientas y negocios son ficticios.

**Commit:** `feat(web): agenda de salón e inventario con diseño de alta gama`

### 2026-11-26: Sesión · Punto de venta de restaurante con diseño de alta gama

**Plan de la sesión**
- Pedido del usuario (fuera de las fases): rehacer `PosRestaurante` con diseño profesional, moderno, minimalista y de alta gama, conservando los casos de uso (plano con sillas, tiempos y marchar, agotados, cocina, cuenta dividida) y la personalización.
- Tema oscuro por defecto (se trabaja con luz baja en el salón), plano arquitectónico, mesero activo con "Mis mesas", reservaciones próximas, cocina con barra de tiempo, cuenta por partes y cierre con ventas por hora.

**Hecho**
- `PosRestaurante` reescrita: grafito cálido con acento champaña; Newsreader para mesas, platillos y totales sobre Manrope.
  - Riel con secciones y el mesero en turno.
  - Plano arquitectónico sobre retícula de puntos con salón, terraza y barra con bancos; las sillas se llenan con la gente sentada. Cada mesa muestra su tiempo, el color de su estado y un punto con el color de su mesero. Las reservadas muestran la hora con contorno punteado.
  - Interruptor "Solo mis mesas", indicadores de cubiertos, mesas, dinero en mesas y platillos en cocina, la lista "Atender ahora" y las reservaciones con botón para sentar.
  - Hoja de la mesa: carta con descripción, línea de puntos y precio, búsqueda, tiempos y comensales. La orden va agrupada por tiempo con el estado de cada platillo y el botón "Marchar".
  - Cocina con comandas, barra de tiempo (ámbar a los 10 min, rojo a los 15), "En espera" y el tablero de agotados.
  - Cuenta en dos paneles con ticket impreso; cierre con venta por hora, meseros y lo que más salió.
- En esta plantilla el selector de tema manda: "Claro" invierte la paleta oscura por defecto.
- Miniatura regenerada.
- Verificado: `pnpm check` 0 errores, `pnpm build`, 20 pruebas de Node y 20 comprobaciones con Playwright sobre el build: mis mesas, sentar reservación, total $670, entradas que marchan y fuerte en espera, agotados desde cocina, marchar, cuenta en 5 partes con efectivo insuficiente, liberar mesa, cierre $5,197, personalización y tema claro. Sin errores de página y sin desborde a 390 y 1024 px.

**Pendiente / notas**
- Datos de ejemplo y sin API. En celular el plano se desplaza de lado.

**Commit:** `feat(web): punto de venta de restaurante con diseño de alta gama`

### 2026-11-27: Sesión · Reporte final de Desarrollo Móvil Integral

**Plan de la sesión**
- Pedido del usuario (fuera de las fases): verificar que el repo local esté al día con GitHub y armar el reporte final de la materia según `DESARROLLO MÓVIL INTEGRAL.docx`, con evidencias reales de la app en ejecución y del APK.

**Hecho**
- Repo local al día con `origin/main` (sin commits pendientes en ningún sentido).
- `Entrega_Desarrollo_Movil_Integral/`: reporte en Word y PDF (33 páginas, secciones 1–7 del anexo), APK de release firmado, capturas y `LEEME.md`.
- Verificado en una copia temporal de la app, sin tocar el repo:
  - `flutter analyze` sin problemas y `flutter test`: 82 pruebas aprobadas y 8 omitidas (E2E y red).
  - `app-debug.apk` y `app-release.apk` (84.5 MB) compilados con `scripts/build-release.sh`; firma v2 verificada con `apksigner` (keystore de prueba).
  - App de escritorio conectada a la API local con el seed: login, turno, cobro con IVA, venta con tarjeta aceptada (201), agenda, clientes, inventario, reportes y ajustes.
  - `go test ./internal/modules/billing/` en verde.
- Hallazgos nuevos: QA.10, QA.11 y QA.12.

**Pendiente / notas**
- Con Flutter 3.44.4 el `pubspec.lock` no resuelve (pide `meta 1.19.0` y `sqlite3 ^3.6.0`): el equipo debe correr `flutter upgrade`. Para el reporte se usó una copia con `sqlite3 ^3.5.2` y sin `build_runner`/`drift_dev`.
- En este equipo `omniserv-api/keys/private.pem` (29/10) no corresponde al `public.pem` del repo: el login falla con "token inválido". Para la prueba se usó un par temporal fuera del repo.
- Gradle necesita JDK 17+ (aquí solo había Java 8); se usó un JDK 21 portátil.
- La versión web de la app no compila: SQLCipher usa `dart:ffi`.
- El APK de la entrega usa una URL de ejemplo; se recompila cuando haya dominio (D.6).

**Commit:** `docs: reporte final de Desarrollo Móvil Integral con evidencias`

### 2026-12-01: Sesión · Evaluación comparativa y modelo Lean

**Plan de la sesión**
- Pedido del usuario: PDF con tabla comparativa, cumplimiento de objetivos, evolución del Lean Canvas y conclusión. No avanza IDs del plan.

**Hecho**
- `Tabla_Comparativa_Objetivos_y_Lean_OmniServ.pdf` (10 páginas). `pnpm check`: 0 errores en web y POS.
- Hallazgos nuevos por lectura del código: QA.13, QA.14 y QA.15.

**Pendiente / notas**
- No se corrieron los tests de Go (Go no instalado en este equipo) ni de Flutter (Dart 3.12.2 no resuelve dependencias); se citan los del 17 y 27 de noviembre.
- Siguiente tarea del plan: F2.5.

**Commit:** `docs: evaluación comparativa, objetivos y evolución del modelo Lean`

### 2026-12-02: Sesión · Simulación del pago en desarrollo

**Plan de la sesión**
- Pedido del usuario (relacionado con M1.2): poder simular el pago para probar el cobro y lo que pasa después (alta del negocio, accesos, código de activación).
- Sin llave de Mercado Pago, en desarrollo, mostrar una pasarela de prueba con "Aprobar", "Rechazar" y "Dejar pendiente" que regrese a la página igual que Mercado Pago (`?contratacion=…&pago=…`).

**Hecho**
- `Contratar.svelte`: con `dev_mode` ya no se aprueba en automático; aparece la "Pasarela simulada" (monto que recalculó el servidor, pedido y correo). "Aprobar" llama a `/billing/dev/approve` y recarga en `/?contratacion=<id>`; "Rechazar" regresa con `&pago=fallo` y "Dejar pendiente" con `&pago=pendiente`. Así se prueba el mismo camino de regreso (`resume`) que usa Mercado Pago.
- Error corregido (también afectaba el cobro real): al regresar del pago la página se recarga y perdía el plan, así que la pantalla final decía "Sin plan seleccionado" y no listaba plantillas. Ahora el plan se guarda junto al claim en `sessionStorage` y se restaura.
- Sin cambios en la API: `/billing/dev/approve` ya existía y solo responde con `APP_ENV=development` y sin `MP_ACCESS_TOKEN`.
- Verificado con Playwright contra la API y Postgres reales (10/10): pasarela con monto; aprobado → "Negocio activo" con contraseña temporal y código de activación y con el plan restaurado; al recargar, los accesos ya no se muestran; rechazado → vuelve a los datos con el error; pendiente → "Confirmando…" y luego "sigue en proceso"; sin errores de página. En la base, el aprobado crea negocio, usuario y código; el rechazado y el pendiente no crean nada. `pnpm check` sin errores.

**Pendiente / notas**
- Cómo probar: `docker compose up -d`, `go run ./cmd/api` (con `APP_ENV=development` y `MP_ACCESS_TOKEN` vacío), `pnpm dev` en `omniserv-web` y abrir `http://localhost:5173/?plan`.
- El checkout limita a 10 pedidos cada 15 min por IP; con el pago simulado el límite sube a 200 para poder probar seguido (producción sigue en 10).
- Para probar el Mercado Pago real se necesitan credenciales de prueba (`TEST-…`) y las tarjetas de prueba de MP. El webhook no llega a localhost; el regreso usa `payment_id`.
- No se probó entrar al POS con la contraseña generada (el alta es el mismo código de siempre).

**Commit:** `feat(web): pasarela de pago simulada en desarrollo y plan conservado al regresar del pago`

### 2026-12-02: Sesión · Instalables por plan y "Mi cuenta" con acceso por código

**Plan de la sesión**
- Pedido del usuario: en la pantalla de "ya pagado", mostrar los instalables y las plantillas que corresponden al plan (D.8).
- Pedido del usuario: login para el cliente, lo más seguro posible, solo con correo y nombre, y con un apartado de perfil (D.10, nuevo).

**Hecho**
- `lib/EntregaPlan.svelte` (nuevo): "Instala y empieza" (POS en el navegador e instalable como PWA, app Android, y caja de Windows solo si el plan trae `caja`) y las plantillas del plan como enlaces: las de la galería abren `/?t=<id>` y los giros abren el POS. Las URL salen de `VITE_POS_URL` (en desarrollo, `http://localhost:5174`), `VITE_ANDROID_URL` y `VITE_WINDOWS_URL`; sin URL, la tarjeta dice "En preparación" (`omniserv-web/.env.example`). Se usa en la pantalla final del pago y en "Mi cuenta".
- Migración **023** `cuenta_cliente`: `buyer_accounts`, `buyer_login_codes` y `buyer_sessions` con RLS forzada y sin permisos para `omniserv_app`; todo pasa por funciones `SECURITY DEFINER`. Se guardan hashes: el código como HMAC-SHA256 con el pepper y el correo, y la sesión como SHA-256 del token.
- API `billing/account.go`, rutas `/api/v1/cuenta/*`:
  - `POST /codigo`: siempre la misma respuesta, para no revelar qué correos existen. Límite: 10 cada 15 min por IP y 5 por hora por correo. Correo validado sin nombre ni saltos de línea (evita inyectar cabeceras). En producción sin SMTP responde 503; en desarrollo sin SMTP devuelve el código (`dev_code`) y lo escribe en el log.
  - `POST /entrar`: código de 6 dígitos con `crypto/rand`, vence en 10 min, sirve una vez y se borra tras 5 intentos fallidos. Límite: 30 por IP y 10 por correo cada 15 min.
  - Sesión: cookie `omni_cuenta` HttpOnly, `SameSite=Strict` y `Secure` fuera de desarrollo, con `Path=/api/v1/cuenta` y 7 días de duración. Respuestas con `Cache-Control: no-store`.
  - Contra CSRF, además de `SameSite`, se exige que el `Origin` sea igual a `APP_PUBLIC_URL`.
  - `GET` y `PATCH /perfil` (nombre de 2 a 80 caracteres, sin control ni `<>`), `POST /salir` (`todas: true` cierra todas las sesiones).
  - El perfil lista los pedidos pagados y pendientes del correo, sin secretos.
- `Mailer.SendLoginCode` en `mail.go`.
- Web: vista `Cuenta.svelte` (`/?cuenta`) con tres pasos: correo y nombre, código (`autocomplete="one-time-code"`) y perfil (datos, seguridad y negocios con `EntregaPlan`). "Mi cuenta" está en la barra de la galería y de "Arma tu plan", y "Ir a mi cuenta" en la pantalla final del pago.
- Verificado: `go build`, `go vet` y `go test ./internal/modules/billing/` (validación de correo y nombre, código, HMAC y origen). Pruebas con curl contra la API real: sin sesión responde 401; los códigos malos se rechazan; un código usado no vuelve a servir; otro `Origin` recibe 403; tras salir responde 401; un correo con `

Bcc:` recibe 400; los límites cortan los intentos de más. Playwright 14/14: pagar → "Instala y empieza" → "Ir a mi cuenta" → código malo rechazado → entrar → negocio activo con sus instalables → renombrar y recargar (la sesión persiste) → cookie HttpOnly y Strict que JS no puede leer → salir. Sin desborde a 390 px y sin errores de página. `pnpm check` sin errores.

**Pendiente / notas**
- En producción hace falta SMTP (`SMTP_HOST`…): sin él, "Mi cuenta" responde que el correo no está configurado.
- Faltan las URL reales de Android y Windows (D.6, D.3 y D.5) y la página pública de Descargas (D.8).
- La cuenta de la web es distinta del usuario del POS: comparten el correo, pero el POS sigue entrando con contraseña y MFA.

**Commit:** `feat: "Mi cuenta" con acceso por código al correo e instalables y plantillas por plan`

### 2026-12-02: Sesión · Ícono de la cuenta, filtro "Tuyas" y dominio propio de los sitios

**Plan de la sesión**
- Pedido del usuario: ícono del usuario con la sesión iniciada (D.11).
- Pedido del usuario: filtro "Tuyas" en el catálogo para abrir o descargar lo comprado en web, móvil y escritorio (D.11).
- Pedido del usuario: dominio propio para los sitios (D.12): aviso en los sitios, dominio administrado por nosotros con cobro extra y formulario, o el dominio que el cliente ya tiene, con disponibilidad en tiempo real.

**Hecho**
- Web:
  - `lib/sesion.svelte.ts`: sesión compartida, iniciales y plantillas propias.
  - `lib/descargas.ts`: URL de instalables en un solo lugar.
  - Galería: botón con iniciales que lleva a "Mi cuenta".
  - Filtro "Tuyas (n)" con la insignia "Tuya" en cada tarjeta. Bajo cada plantilla, sus acciones:
    - sitios web: "Ver mi sitio" y "Dominio propio", con el aviso del cobro extra;
    - teléfono: Android y abrir en web;
    - negocio web: abrir en web y Windows si el plan trae caja.
  - Si no hay archivo publicado, la acción dice "en preparación".
- Migración **024** `dominios`:
  - Tabla `site_domains` con los modos `administrado` y `propio`, y los estados `solicitado`, `pendiente_dns`, `activo` y `rechazado`. Un dominio solo puede estar en un negocio y hay un máximo de 5 por negocio. RLS forzada y sin permisos para `omniserv_app`.
  - Funciones de la cuenta: `buyer_domain_create`, `buyer_domains`, `buyer_domain_activate` y `buyer_domain_cancel`.
  - `site_domain_lookup(host)`, pública, para saber qué sitio corresponde a un host.
  - `buyer_orders` ahora devuelve el `slug` del negocio.
  - Se probó la vuelta atrás (`down`) y la subida otra vez.
- API (`billing/domaincheck.go` y `billing/domains.go`):
  - `GET /dominios/disponibles?nombre=`: consulta en paralelo RDAP (.com, .net, .shop, .store, .online) y el WHOIS de NIC México (.mx, .com.mx). Caché de 10 min y límite de 40 por minuto por IP. Limpia acentos, ñ, espacios y `www.`.
  - Precios provisionales por año en `tldOffers`.
  - `POST /cuenta/dominios`:
    - modo `administrado`: titular, teléfono y años; el servidor vuelve a comprobar que esté libre y calcula el precio;
    - modo `propio`: devuelve los registros TXT `_omniserv.<dominio>`, A (`SITES_DNS_IP`) y CNAME de www (`SITES_DNS_TARGET`).
  - `POST /cuenta/dominios/:id/verificar` lee el TXT y activa el dominio. `DELETE` cancela una solicitud que aún no está activa.
  - `GET /dominios/permitido` es para el `ask` de Caddy. `GET /public/dominios/:host` le dice a la web qué sitio montar.
- Caddyfile: `on_demand_tls` con `ask` a la API y un bloque `https://` para cualquier otro dominio. Así solo se emite certificado para dominios activos.
- `main.ts`: un host que no sea de la plataforma (`VITE_WEB_HOSTS`) monta el sitio del negocio dueño del dominio.
- `docker-compose.prod.yml`: `SITES_DNS_IP` y `SITES_DNS_TARGET` documentados.
- "Mi cuenta": panel "¿Quieres tu propio dominio?" en cada negocio con sitio web, con las pestañas "Quiero uno nuevo" (búsqueda en vivo, elegir, formulario) y "Ya tengo uno" (registros DNS con botón de copiar y "Verificar").
- Verificado:
  - `go test` cubre la limpieza de nombres y hosts, la terminación (.com.mx antes que .mx) y las respuestas del WHOIS.
  - Búsqueda real: google sale ocupado en las 7 terminaciones; un nombre nuevo sale disponible en las 7; respuesta en 0.8 s.
  - Playwright 11/11:
    - iniciales en la barra;
    - 7 resultados en vivo;
    - solicitud de `.com.mx` administrado;
    - dominio propio con 3 registros, y la verificación sin TXT avisa;
    - "Tuyas" con 6 plantillas, todas con acciones;
    - "Dominio propio" abre la cuenta en el negocio;
    - sin errores de página y sin desborde a 390 px.
  - Con el dominio activado en la base: el `ask` de Caddy responde 200 para el dominio y para `www`, y 404 para un host ajeno.
  - La web servida con ese host consulta la API y monta el sitio del negocio, no la galería.

**Pendiente / notas**
- D.12:
  - El dominio administrado queda "solicitado": falta cobrarlo (Mercado Pago) y que la plataforma lo registre en un registrador y lo active desde `/plataforma`.
  - Precios por confirmar.
  - Falta probar el certificado on-demand con un dominio real (junto con M6.1).
- "Disponible" quiere decir que el registro no lo tiene; un dominio premium o reservado todavía puede rechazarse al comprarlo.
- Nueva **D.13**: faltan variables de entorno de la API en `docker-compose.prod.yml` (Mercado Pago, SMTP, `APP_PUBLIC_URL`, `ACTIVATION_PEPPER`).

**Commit:** `feat: dominio propio de los sitios con búsqueda en tiempo real y filtro "Tuyas"`

### 2026-12-02: Sesión · Preparar apps y sitios para entregar a clientes

**Plan de la sesión**
- Pedido del usuario: dejar listas las apps móviles y los sitios para entregarlos a clientes. Decisiones del usuario: todavía no hay dominio ni VPS (se usa un dominio de ejemplo que se cambia en un solo lugar); `applicationId` = `com.omniserv.app`; primera entrega del móvil = APK descargable desde la web; correo con Resend o Brevo.
- QA.1, QA.2 y QA.3 (errores que un cliente encontraría el primer día), D.13 (variables de producción), D.6 (Android sin la parte que depende del dominio) y D.8 (APK descargable). Guía de salida a producción.

**Hecho**
- API:
  - QA.1: recibir una orden de compra ya no truena (upsert con `RETURNING`, movimiento `purchase`, errores propagados).
  - QA.2, QA.3 y QA.8 (`pos.go`, helper `moveStock`): la venta descuenta existencias y deja movimiento `sale`; si queda en negativo, la respuesta trae `stock_warnings`. La anulación bloquea la venta, devuelve las existencias (`return`) y responde 404/409/400 en vez de 422 con texto interno.
  - QA.5: el estado de cita se valida antes de tocar la base.
  - QA.7: los reenvíos de ventas sin internet se reportan en `duplicates`.
  - Correo: el sobre SMTP usa solo la dirección de `SMTP_FROM` (Resend y Brevo rechazan `Nombre <dir>` en `MAIL FROM`), asunto codificado en UTF-8 y encabezado `Date`.
- D.13: `docker-compose.prod.yml` pasa a la API el pepper, Mercado Pago, `APP_PUBLIC_URL` (desde `WEB_DOMAIN`) y SMTP; sin las obligatorias, compose se detiene con un mensaje claro.
- D.6: `applicationId` = `com.omniserv.app` (y `MainActivity` movida al paquete).
- D.8: `build-release.sh apk` deja `descargas/omniserv.apk` y su `.sha256`; Caddy sirve `/descargas/` en `WEB_DOMAIN` como descarga; `descargas/` está fuera de git.
- `doc/salida-a-produccion.md`: lista de pasos (dominio, VPS, correo Resend/Brevo, `.env`, compilación, arranque, keystore y APK, prueba final). El dominio real se escribe en cuatro lugares que la guía lista.
- Verificado:
  - Práctica completa (`doc/pruebas/practica.mjs`) 37/37 contra la API y la base reales (antes fallaban P17 y P33, y P14/P22/P25 eran los casos de QA.1–3). En la base quedan los movimientos `sale`, `return`, `purchase` y `adjustment`.
  - `go vet` y `go test ./...` pasan.
  - `flutter analyze` sin problemas, `flutter test` 82 pasan, y `flutter build apk --debug` genera un APK con paquete `com.omniserv.app` (revisado con `aapt`).
  - `docker compose ... config`: sin variables se detiene con el mensaje; con ellas, `APP_PUBLIC_URL` y el volumen `/srv/descargas` quedan bien.
  - `caddy validate` acepta el Caddyfile; en un Caddy de prueba, `/descargas/omniserv.apk` responde 200 con `Content-Type: application/vnd.android.package-archive` y `Content-Disposition: attachment`; un archivo que no existe y `../` responden 404.

**Pendiente / notas**
- No hay dominio ni VPS todavía: sin ellos no se puede firmar el APK de release (exige `API_BASE_URL` https) ni probar Let's Encrypt. Todo lo demás está listo; se sigue `doc/salida-a-produccion.md`.
- La keystore la debe crear el dueño y respaldarla; no se generó aquí para que no quede una copia en esta máquina sin respaldo.
- QA.4 (validador de Echo) y QA.6 (folios por negocio, requiere migración) siguen abiertas. QA.4 se dejó porque activar las 28 etiquetas de golpe puede rechazar peticiones que hoy funcionan; hay que revisarlas una por una.
- Gradle de Flutter pide 8 GB; en esta máquina se compiló con `GRADLE_OPTS="-Dorg.gradle.jvmargs=-Xmx1536m"`.

**Commit:** `fix: listo para entregar a clientes (existencias, citas, sincronización, variables de producción y APK descargable)`

### 2026-12-02: Sesión · Pendientes generales en un solo archivo

**Plan de la sesión**
- Pedido del usuario: dejar en un .md lo que falta para entregar a clientes y juntar todos los pendientes de los .md en uno solo.

**Hecho**
- `PENDIENTES_GENERALES.md` (raíz): lista única por áreas (lo que hace el dueño, producción, QA, seguridad, móvil, distribución, cobro, plantillas, piloto y entregables académicos). Se quitaron los puntos ya resueltos (Caddy en vez de Nginx, variables de producción, limitador en Redis, migración 020, etc.).
- Se eliminaron `ESTADO_Y_PENDIENTES.md`, `PENDIENTES_MERCADO_PAGO.md`, `ESTADO_ACTIVIDADES_FALTANTES_CALENDARIO.md` y `doc/pendientes-web-publica.md` (siguen en el historial de git). Las referencias de la bitácora anterior a `doc/pendientes-web-publica.md` apuntan ahora a `PENDIENTES_GENERALES.md`, sección 8.
- Este archivo sigue siendo el registro técnico por ID; los documentos de arquitectura, auditoría, presentación y calendario no se tocaron.

**Pendiente / notas**
- Mantener `PENDIENTES_GENERALES.md` al día cuando cambie una tarea aquí.

**Commit:** `docs: pendientes generales en un solo archivo`

### 2026-12-04: Sesión · Demostración en vivo sin VPS

**Plan de la sesión**
- Pedido del usuario: la VPS se pospone; dejar las apps listas para una demostración en vivo con la laptop como servidor.

**Hecho**
- `demo.ps1` (raíz): arranca Docker, la API, la web y el POS (con `--host`, visibles en la red local), espera a la API e imprime la IP de la ruta por defecto (no la de VPN como Radmin) y las direcciones. Si hay un celular por USB hace `adb reverse tcp:8080`, y la app funciona sin Wi-Fi ni firewall. Se probó con un Xiaomi 24069PC21G: el APK se instala y abre, el celular llega a la API (`/health` 200) y el login demo responde. `-Apk` compila el APK de demostración y `-Tunel` abre un túnel HTTPS con cloudflared si la red aísla los equipos.
- APK de demostración en modo *profile* (`descargas\omniserv-demo.apk`): compilado como release, pero con dirección de servidor editable, HTTP permitido solo en ese build (`android/app/src/profile/res/xml/network_security_config.xml`) y clave de licencias de desarrollo. El release real no cambia.
- `doc/demo-en-vivo.md`: pasos para preparar y dar la demo.

**Pendiente / notas**
- El APK de demostración no es para clientes. La entrega real sigue esperando la VPS, el dominio y la keystore (`PENDIENTES_GENERALES.md`).

**Commit:** `feat: demostración en vivo con la laptop como servidor`

### 2026-12-04: Sesión · QR de cobro por transferencia, manual de usuario y apps de plantillas en el móvil

**Plan de la sesión**
- Pedido del usuario: navegación más fácil de entender, manual de usuario al entrar, QR con CLABE y titular (texto plano) en las apps móviles y web, y llevar al móvil las apps de las plantillas de negocio, separadas por carpetas.

**Hecho**
- API: `payment_clabe` y `payment_name` en `GET/PATCH /tenant` (se guardan en `tenant_settings.receipt`). La CLABE se valida con 18 dígitos y su dígito verificador (`tenant.ValidCLABE`, con prueba). Nuevo `GET /device/payment` para el teléfono activado.
- Corrección: `PATCH /tenant` sobrescribía `branding` y `fiscal` completos y borraba lo que guarda el pago (plan, servicios). Ahora mezcla las llaves con `||`.
- POS web: `lib/QrTransferencia.svelte` (QR generado en el navegador). En Ajustes → "Cobro por transferencia" se editan los datos con vista previa. En la caja, "Transferencia" muestra el QR y el total y pide confirmar "Ya recibí la transferencia".
- Móvil:
  - `modules/payments/transfer_qr.dart`: QR, copiar CLABE y copia local para usarlo sin conexión. Al cobrar con transferencia se muestra la hoja con el QR. En Más (dueño, editable) y en el inicio del teléfono activado (solo lectura).
  - `modules/help/manual_screen.dart`: manual de 7 pasos que se abre la primera vez (con prueba de widget) y que se puede volver a abrir desde Más y con el "?" del teléfono activado.
  - Navegación: "Inicio" primero; luego Cobrar, Agenda y Más, con descripciones. Más queda dividido en "Apps del negocio" y "Administración".
  - Apps de plantillas: `pos/corte_turno_screen.dart` (conteo por denominación y cierre real del turno), `agenda/mi_dia_screen.dart` (siguiente cita, filtro por persona, huecos, "llegó" → `in_progress` y "atendida"), `kitchen/comanda_screen.dart` (mesa, platillo y estados) y `delivery/ruta_screen.dart` (paradas ordenables y entregado).
- Verificado: `go build`, `go vet` y la prueba de CLABE; `pnpm check` del POS sin errores; `flutter analyze` sin problemas y 83 pruebas OK. APK de demostración instalado en el Xiaomi: el manual y el QR con los datos del servidor se ven en el teléfono.

**Pendiente / notas**
- Comanda y ruta guardan sus datos en el teléfono: para compartirlas entre varios teléfonos y el panel hacen falta tablas y endpoints (tareas nuevas).
- "Fiado" y "propina" de la plantilla "Caja en el piso" no están: el API no tiene ese método de pago.
- El inventario móvil completo (recepciones, mermas y auditoría de anaquel de `GestorInventarioMovil`) y las plantillas de escritorio (tablero, compras, personal, listas de precio, conteos) quedan para la siguiente sesión.

**Commit:** `feat: QR de cobro por transferencia, manual de usuario y apps de plantillas en el móvil`

**Ajuste tras la prueba en vivo (mismo día)**
- A pedido del usuario: la CLABE solo exige 18 números (ya no se revisa el dígito verificador) y el titular es opcional; si falta, el QR lleva solo `CLABE: ...`.
- Varias cuentas por negocio (hasta 10): `payment_accounts: [{clabe, name}]` en `GET/PATCH /tenant` y en `GET /device/payment`, guardadas en `tenant_settings.receipt.accounts` (`tenant.CleanAccounts`, con prueba). Se borran las llaves anteriores `clabe` y `clabe_name`.
- POS web: en Ajustes se agregan y quitan cuentas, cada una con su QR de vista previa. En la caja, con varias cuentas, se elige con botones.
- Móvil: en la pantalla de cuentas se agregan, editan y quitan; al cobrar, con varias cuentas, se elige con chips. Prueba nueva del texto del QR. 85 pruebas OK, instalado en el teléfono.

**Commit:** `feat: varias cuentas de cobro por transferencia y CLABE sin dígito verificador`

### 2026-12-04: Sesión · Repositorio con presentación profesional

**Plan de la sesión**
- Pedido del usuario: dejar el repositorio con presentación profesional: README actualizado con capturas y orden general.

**Hecho**
- `README.md` reescrito: logo, insignias, capturas reales (`doc/img/`, tomadas con Playwright contra el entorno local y desde el teléfono), funcionalidades actuales, diagrama de arquitectura (Mermaid), tecnologías, estructura real de carpetas, inicio rápido con `demo.ps1`, pruebas, seguridad, grupos de la API e índice de documentación. Se quitó del README la contraseña del superadmin (se crea con `make provision`).
- Entregables académicos movidos de la raíz a `doc/academico/` (con `git mv`, conservan su historial), incluidas `canvas/` y `PlanMovil/` (ahora `doc/academico/plan-movil/`). Se corrigieron los enlaces que apuntaban a ellos.
- Detalles corregidos al revisar las capturas: en el POS, los botones de cuenta del modal de transferencia no tenían estilo y "Cancelar" no se veía (texto blanco sobre blanco). Los estados de citas y ventas se mostraban en inglés (`scheduled`, `confirmed`); ahora dicen "Agendada", "Pagada", etc.

**Pendiente / notas**
- La descripción y los *topics* del repositorio en GitHub no se cambiaron (no está instalado `gh`): se ponen a mano en la página del repositorio.

**Commit:** `docs: README profesional con capturas y entregables académicos en doc/academico`

### 2026-12-04: Sesión · APK por plantilla y "Más funciones" dentro de la app

**Plan de la sesión**
- Pedido del usuario (fuera del orden de fases): hacer las apps de las plantillas para descargarlas en el celular sin VPS (D.14), separar las funciones de la app por módulo para poder agregarlas o quitarlas y agregar una sección con las funciones que faltan y su precio en la membresía (D.15).
- Antes: el repo local se puso al día con GitHub (rebase de los 2 commits locales sobre los 7 del remoto).
- A media sesión, por pedido del usuario: manual de usuario en todas las apps, QR de cobro con varias cuentas editables y CI en verde. El compañero subió en paralelo el QR con varias cuentas, el manual y las apps de plantillas (commits `2744ed7` y `c59252e`); se integró su trabajo en vez de duplicarlo.

**Hecho**
- API, D.15 (`internal/modules/membership`, migración **025** `module_requests` con RLS):
  - `GET /tenant/membership`: funciones activas, las que faltan con su precio mensual (mismo precio que el cotizador, vía `billing.ServiceMonthlyCents`), total de la membresía y si el usuario puede administrarla.
  - Solo el dueño puede `POST /requests`: crea una solicitud pendiente con el precio del servidor y reutiliza la que ya exista.
  - `POST /requests/:id/dev-approve`: pago simulado, solo con `APP_ENV=development` y sin `MP_ACCESS_TOKEN`. Activa el módulo y lo audita.
  - `POST /requests/:id/cancel` cancela una solicitud.
  - `POST /modules/:id/remove` quita la función al momento, nunca la última, con auditoría.
  - Los módulos del token se renuevan en `/auth/refresh`.
- App:
  - `core/membership.dart` y `core/plantilla.dart`.
  - La barra inferior, "Hoy", "Más" (incluidas las apps del compañero: corte, agenda del personal, comanda, ruta y QR) y la carga de datos dependen de las funciones activas.
  - Nueva pantalla **Más › Más funciones**: membresía actual, agregar con precio y total nuevo, pago simulado, pendientes y quitar.
  - El teléfono del empleado lista las funciones que no tiene, con su precio.
  - El nombre de la plantilla aparece en la activación, el login y el título.
  - El manual de usuario cambia por plantilla (bienvenida con su giro y consejos propios) y tiene una página nueva sobre agregar o quitar funciones.
- D.14:
  - `-Pplantilla=<id>` en Gradle (sufijo de `applicationId` y nombre).
  - `scripts/build-plantillas.sh` compila en modo profile, solo arm64, con `API_BASE_URL` opcional.
  - `build-release.sh` acepta `PLANTILLA`.
  - La web (`descargas.ts`, galería y `EntregaPlan`) descarga la app de cada plantilla.
  - Caddy sirve `/descargas/plantillas/*.apk` como descarga de Android.
  - Instrucciones en `omniserv-mobile/RELEASE.md`.
- `.gitignore`: `imagenes_no_subir/`.
- Verificado:
  - API: `go build`, `go vet ./...`, `go test ./internal/...` y `govulncheck` (Go 1.27.4 en Docker), en verde.
  - Migración 025: se aplica, se revierte (`down`) y se vuelve a aplicar.
  - Con curl contra Postgres real:
    - quitar Agenda hace que `/appointments` responda 403 tras el refresh;
    - pedir, pagar en simulado y refrescar devuelve 200;
    - pedir dos veces reutiliza la solicitud;
    - aprobar dos veces o una cancelada responde 404;
    - una función ya activa responde 409 y una desconocida 400;
    - sin token responde 401;
    - quitar la última función responde 409;
    - un cajero ve la membresía, pero pedir o quitar le responde 403;
    - los cambios quedan en `audit_logs`.
  - App: `flutter analyze` sin problemas y `flutter test` con 91 aprobadas y 8 omitidas.
  - Web y POS: `pnpm install --frozen-lockfile` y `pnpm check` con 0 errores.
  - Caddy: `caddy validate` y prueba real de `/descargas/plantillas/*.apk` (200 con tipo de Android y descarga; 404 si no existe).

**Pendiente / notas**
- Instalar las APK en un teléfono físico y probar "Más funciones" en pantalla. En esta PC el emulador no arrancó.
- Cobro real de funciones nuevas: hoy, en producción, la solicitud queda pendiente. Falta cobrarla con Mercado Pago (cobro recurrente) o activarla desde `/plataforma`.
- Un teléfono activado con código conserva los módulos de su código. Si el dueño agrega una función, hay que generar un código nuevo para ese teléfono.
- En esta PC:
  - Flutter 3.44.4 es más viejo que el que pide el `pubspec`; se compiló con un `pubspec_overrides.yaml` local (`meta ^1.18.3`), no versionado. Lo correcto es `flutter upgrade`.
  - `keys/private.pem` no corresponde al `public.pem` del repo; la prueba usó un par temporal fuera del repo.
  - El contenedor manual `omniserv_api` fallaba (Go 1.27.3 en la imagen); quedó detenido y la prueba usó `omniserv_api_lan` (puerto 8080 abierto a la red local).
  - Las APK se compilaron con el JDK 21 de Neo4j (`JAVA_HOME`).

**Commit:** `feat: APK por plantilla y funciones de la membresía con precios en la app`

### 2026-12-04: Sesión · Diseño de la web dentro de cada app

**Plan de la sesión**
- Pedido del usuario (presentación de proyectos): que cada app se vea tal cual su plantilla de la web, con imágenes y "Arma tu plan", y que se distingan entre sí (D.16, opción 1 elegida por el usuario: web empaquetada en la app). Después, probar en su teléfono por USB.

**Hecho**
- App:
  - `webview_flutter` agregado. En el `pubspec.lock` solo se suman esos paquetes.
  - `lib/web/web_bundle_server.dart`: servidor en `127.0.0.1` dentro del teléfono que sirve `assets/web`, sin `..`, y reenvía `/api/` a la API configurada.
  - `lib/web/plantilla_web_screen.dart`: tres pestañas, la plantilla (Mi salón, Mi caja, Mis mesas, Mi almacén o Plantillas), **Arma tu plan** y **Mi negocio**, que abre la app nativa de siempre.
  - Solo se activa con `--dart-define=WEB_PLANTILLA=true`; los tests y el release abren como antes.
  - En las APK de prueba el login trae el correo del negocio de su plantilla. La contraseña no se precarga (H6).
- `build-plantillas.sh` compila `omniserv-web` y copia `dist/` a `assets/web`. En git solo van los `.gitkeep`.
- Seed: 4 negocios de prueba, cada uno con sus funciones y productos de su giro:
  - `salon@demo.com`: Estética Bella (agenda, cobrar, clientes);
  - `mostrador@demo.com`: Abarrotes Don Pepe (cobrar, inventario, clientes);
  - `restaurante@demo.com`: La Cocina de Mamá (cobrar);
  - `inventario@demo.com`: Ferretería El Tornillo (inventario).
- Verificado:
  - `flutter analyze` sin problemas y `flutter test` con 91 aprobadas.
  - `go build` y `go vet ./...` en verde.
  - El seed corre dos veces sin duplicar.
  - Con curl, cada cuenta ve solo sus funciones, su membresía y lo que le falta.
  - Cada APK lleva 156 archivos de la web (index.html, JS e imágenes).

**Pendiente / notas**
- Probar en el teléfono que cada plantilla se ve bien en el WebView y que "Mi negocio" y "Arma tu plan" funcionan con la API de la laptop.
- Sin internet, las fuentes de Google no cargan y se usan las del teléfono.
- El diseño muestra los datos de ejemplo de la web; los datos reales del negocio están en "Mi negocio".

**Commit:** `feat(mobile): diseño de la web dentro de cada app y negocios de prueba por plantilla`

### 2026-12-05 — Material de presentación: manual y videos de "Arma tu plan"

**Plan de la sesión**
- Pedido del usuario: por ahora no hay negocios reales; lo que se quiere dar a conocer son los paquetes y cómo serían las apps. Hacer el manual de las apps y uno o dos videos donde un cliente arma su paquete y se ve la app que recibe. La APK en el teléfono la muestra el equipo.

**Hecho**
- `doc/presentacion/Manual_apps_OmniServ.pdf` (8 páginas, con capturas reales): armar el paquete en 4 pasos, las 3 pestañas de la app, agregar o quitar funciones con precios, QR de transferencia, una página por app (Salón, Mostrador, Restaurante, Inventario) e instalación de la APK.
- Dos videos verticales de ~1 min con subtítulos y marca de cada toque, grabados con Playwright sobre la web compilada:
  - `video_abarrotes_arma_tu_plan.mp4`: Emprendedor + Abarrotes + WhatsApp, total $2,315.01, y el cobro en la caja con cambio;
  - `video_salon_arma_tu_plan.mp4`: paquete a la carta para salón y una cita nueva en la agenda.
- `doc/presentacion/fuente/`: HTML del manual, capturas y scripts para regenerarlos (README con los pasos).
- Verificado: se revisaron cuadros de ambos videos y todas las páginas del PDF.

**Pendiente / notas**
- Los videos y capturas son de la web (lo mismo que muestra la primera pestaña de cada APK); las pantallas de "Mi negocio" no salen porque no hubo teléfono ni emulador.
- No cambia el estado de D.16 (falta probar en el teléfono).

**Commit:** `docs: manual de las apps y videos de "Arma tu plan" para la presentación`

### 2026-12-05 — Video de presentación horizontal, como el video de funcionamiento

**Plan de la sesión**
- El usuario pidió rehacer los videos: los verticales se veían como una tira angosta. Lo quiere como el ejemplo de `imagenes_no_subir/` (video de funcionamiento 1440×900): en computadora, pidiendo el paquete en la web tal cual, bien hecho.

**Hecho**
- `doc/presentacion/video_presentacion_arma_tu_plan.mp4` (3:45, 1440×900): portadas verdes, pastilla de subtítulos y cursor animado, como el ejemplo.
  - Prueba 1: abarrotes; el pedido completo hasta el pago simulado contra la API local, la pantalla de negocio activo con el código de activación y la descarga de la app, y el cobro en la caja.
  - Prueba 2: salón con plan personalizado y una cita agendada.
- La contraseña temporal se oculta en el video.
- Se quitaron los dos videos verticales y su script; queda `fuente/presentacion.py`.
- Verificado: revisé cuadros de todo el video (pago aprobado, negocio activo, cambio $26, cita de Sofía Ramírez en la agenda).

**Pendiente / notas**
- La grabación crea un negocio de prueba en la base local cada vez (correo `ana.abarrotes<hora>@demo.com`).

**Commit:** `docs: video de presentación horizontal de "Arma tu plan"`

### 2026-12-05 — Prueba de las APK en un teléfono real y correcciones

**Plan de la sesión**
- El usuario conectó su teléfono (Redmi Note 10S, Android 13). Instalar y probar las 5 APK (D.16), revisar tamaños de cuadros y datos, y agregar un ícono por plantilla (pedido del usuario).

**Hecho**
- Instaladas las 5 APK por USB. En el teléfono funcionan:
  - la plantilla web dentro de la app;
  - "Arma tu plan";
  - "Mi negocio" con login contra la API de la laptop por Wi‑Fi;
  - "Más funciones" ($647/mes en Salón).
- Correcciones por lo que se vio en el teléfono:
  - Dentro de la app se ocultan el aviso de cookies y los botones flotantes del editor ("Personalizar", "App"), que tapaban la barra de Inventario. El tema empieza claro. Lo inyecta `web_bundle_server.dart`; los botones llevan `data-studio-launcher`.
  - Inventario abre directo la app a pantalla completa (`?app` en `GestorInventarioMovil`), sin portada ni marco de teléfono.
  - "Arma tu plan" en celular: el nombre del nivel y su precio ya no se cortan ("Emprendedo/r", "+$249.0").
  - Manual de bienvenida: página "Las 3 pestañas de abajo" en las APK de plantilla.
  - Agenda: el estado `scheduled` se mostraba en inglés y el filtro "Pendientes" nunca mostraba nada. Ahora sale "Pendiente" y el filtro incluye las citas agendadas (le pasaba también a un negocio real).
- Seed:
  - Estética Bella con 2 estilistas, 6 clientas y 5 citas diarias durante 31 días ("Servicio · Clienta"); Abarrotes con 4 clientes.
  - Es idempotente: solo llena los días sin citas.
- Ícono propio por app, en lugar del logo de Flutter:
  - OmniServ: logo en azul marino;
  - Salón: tijeras;
  - Mostrador: tienda;
  - Restaurante: cubiertos;
  - Inventario: caja.
  - Los genera `scripts/iconos/generar_iconos.py` y cada APK elige el suyo con `manifestPlaceholders["appIcon"]`.
- Verificado:
  - revisión automática de desbordes a 392 px;
  - capturas reales del teléfono;
  - `flutter analyze` sin problemas y `flutter test` con 91 aprobadas;
  - `go vet ./...` y `pnpm check` sin errores.

**Pendiente / notas**
- La activación por código sigue fallando en esta laptop: las llaves no coinciden (pendiente de antes).
- La API no devuelve el nombre del cliente en las citas; por eso el seed lo pone en la nota.
- Las citas de ejemplo duran 31 días desde que se corre el seed: correrlo otra vez antes de presentar.
- A pedido del usuario, el material de la presentación (`doc/presentacion/`: manual PDF, video y su fuente) ya no se sube al repositorio. Se sacó del seguimiento de git y se agregó al `.gitignore`; se conserva solo en la computadora. Sigue en el historial de los commits `eea8723` y `3ccb066`.

**Commit:** `fix(mobile): correcciones de la prueba en teléfono, íconos por plantilla y datos de ejemplo`

### 2026-12-05 — Activación por código en el teléfono (cierra D.16)

**Plan de la sesión**
- Arreglar la activación por código, que fallaba en esta laptop porque las llaves no coincidían (pendiente de D.16).

**Hecho**
- Causa: `keys/public.pem` del repositorio no corresponde a la `private.pem` de esta computadora, y la API de prueba corría con llaves temporales. Ahora:
  - `keys/public.local.pem` se deriva de la `private.pem` local (`openssl rsa -in private.pem -pubout`); no se sube (`.gitignore`);
  - `build-plantillas.sh` la inyecta en las APK como `LICENSE_PUBKEY_B64` si existe;
  - la API de la red local se levanta con ese par (`omniserv-api/api-lan.local.sh` y `api-lan.env.local`, solo locales).
- Probado en el teléfono: el dueño de Estética Bella genera el código, el teléfono se activa, descarga sus módulos y Valeria entra con su PIN.
- Error encontrado en la prueba: si se escribe o pega el código completo con "OMNI-", el prefijo se duplicaba (`OMNI-MN27-…`) y el código no servía. Corregido en `formatWhileTyping`, con prueba.
- Salón ya no muestra "Comanda de cocina" ni "Ruta de reparto" (no son de su giro): la comanda queda en Restaurante y la ruta en Mostrador e Inventario (la app general muestra todo).
- Verificado: `flutter analyze` sin problemas, `flutter test` aprobado y prueba en el teléfono.

**Pendiente / notas**
- En otra computadora hay que generar su `public.local.pem` antes de compilar las APK.
- PIN de prueba de Estética Bella (solo desarrollo local): dueño 4826, Valeria 2580, Renata 1397.

**Commit:** `fix(mobile): activación por código con la llave local y prefijo OMNI sin duplicar`

### 2026-12-05 — Apps por plantilla como producto terminado

**Plan de la sesión** (pedido del usuario, fuera del orden de fases)
- Rediseñar la app del salón al estilo de un gestor de tareas (tipo ClickUp) y la del restaurante como punto de venta con solo el cuadro de mesas.
- En todas: quitar la flecha que regresaba a la galería, quitar la barra inferior (Mi salón / Arma tu plan / Mi negocio) y poner arriba la bolsa "Mi plan"; tamaños responsivos, letra del teléfono, carruseles y sin zoom de pellizco.

**Hecho**
- Web: nuevo "modo app" `/?app=<salon|restaurante|mostrador|inventario>` (`omniserv-web/src/apps/`): armazón común (`AppShell`) con el negocio y la bolsa "Mi plan" arriba, secciones como pestañas arriba en carrusel y hojas inferiores para detalle y cobro.
  - Salón: citas agrupadas por estado (Por llegar, En recepción, En silla, Cobrada, No llegó) en lista o tablero, filtro por persona y día, equipo con comisiones, clientes, cobro con propina y alta de citas.
  - Restaurante: cuadro de mesas por zona (libre, ocupada, pide la cuenta); al tocar una se abre, se toma la orden, se envía a cocina y se cobra.
  - Mostrador: productos grandes, ticket, cobro con cambio, fiado con límite y corte del día. Inventario: existencias contra mínimo, movimientos y conteo por pasillo.
  - "Arma tu plan" con `&embed` se abre sin el menú de la galería.
- Móvil: `PlantillaWebScreen` sin barra inferior; la bolsa manda `OmniApp.postMessage('plan')` y abre `PlanScreen` (Mi plan, con "Activar" → Mi negocio). WebView sin zoom (viewport no escalable y `enableZoom(false)`) y con la letra del teléfono (`setTextZoom`, 85–135 %). Manual actualizado.
- Verificado: `pnpm check` sin errores, `flutter analyze` sin problemas, sin desbordes horizontales a 380 px.

**Pendiente / notas**
- Las vistas de escritorio de la galería (`AgendaSalon`, `PosRestaurante`, …) no cambian; la app general sigue abriendo la galería.
- Probado en el teléfono (Xiaomi): salón y restaurante abren a pantalla completa y la bolsa abre "Mi plan". Las APK se compilan con un JDK 17+ (`JAVA_HOME`); con el Java 8 del sistema Gradle falla.

**Commit:** `feat(mobile): apps por plantilla como producto terminado, sin barra inferior y con Mi plan arriba`

### 2026-12-05 — Registro de QA.16 (sincronización del POS en navegador)

**Plan de la sesión**
- Registrar la falla encontrada el 2026-12-03 al preparar la presentación de evidencias (pedido del usuario: sin prioridad especial).

**Hecho**
- Se revisó el código actual tras el `git pull`: `outbox.ts` y `sync.go` no cambiaron, la falla sigue. Registrada como QA.16 (Media). Se verificó leyendo el código; no se probó una venta sin internet.

**Pendiente / notas**
- Resolver QA.16 junto con F2.11.

**Commit:** `docs: registra QA.16 (sincronización del POS en navegador)`

### 2026-12-06 — Paso 1 hacia .exe, .deb y PWA: API real en Tauri, terminal vinculada y sync del POS web

**Plan de la sesión** (pedido del usuario: primer paso del orden sugerido para entregar `.exe`, `.deb` y PWA)
- D.4: el POS empaquetado llama a la API real (`VITE_API_URL`) y su sesión no depende de la cookie (audiencia `pos`, refresh en el body).
- F2.11: el POS (web y Tauri) inicia sesión con un `device_id` vinculado con el código de pairing de Ajustes.
- QA.16: la cola del POS web envía `payload_hash` y `client_time`, lee la respuesta real (`applied`, `duplicates`, `rejected`) y solo guarda en la cola cuando falla la red. Misma revisión para la cola de Tauri (Rust).

**Hecho**
- API: CORS acepta los orígenes de la app de escritorio (`http(s)://tauri.localhost`, `tauri://localhost`); un origen ajeno sigue sin cabeceras CORS.
- POS (`api.ts`): `API_BASE` con `VITE_API_URL`; en Tauri, audiencia `pos`, sin cookies y refresh guardado localmente (se envía en el body al renovar y al cerrar sesión). Login con el `device_id` vinculado; si la API responde 403 (revocado) lo olvida y entra sin él.
- POS (Ajustes → "Esta terminal"): estado de la vinculación y formulario con el código de pairing; tras vincular cierra la sesión para que el nuevo token lleve `did`.
- POS (`outbox.ts`, `App.svelte`): hash SHA-256 del payload, `client_time`, lotes de hasta 500, lectura de `applied`/`duplicates`/`rejected_items`; los eventos procesados salen de la cola (salvo "error interno"). La venta solo se encola si no hubo respuesta del servidor; un 4xx se muestra y el carrito se conserva.
- Tauri (`lib.rs`): el lote se arma con `RawValue` (al reserializar con `Value` se reordenaban las llaves y el hash no coincidía), se envía al `API_BASE` real con el `device_id` vinculado y cada evento queda `applied`/`rejected` según la respuesta. `serde_json` con `raw_value`; `src-tauri/target` al `.gitignore`.
- Verificado: `go build ./...` y `go vet` sin errores; `pnpm check` 0 errores. Prueba en el navegador (Playwright): vincular → volver a entrar → 422 simulado no se encola y conserva el carrito → venta sin red se encola (1) → al reconectar "Sincronizadas 1 de 1" y cola 0; en la base la venta queda `origin = offline` con su dispositivo. Casos con Node contra la API: reenvío del mismo evento → `duplicates: 1` sin venta doble; payload alterado → rechazado por hash; sesión sin terminal → 403; `device_id` ajeno → 403; refresh por body rota y el viejo da 401.

**Pendiente / notas**
- La parte de Rust no se pudo compilar: el Control de aplicaciones de Windows (Smart App Control) bloquea los scripts de compilación de Cargo (os error 4551). D.3 queda ⏸️; al compilar, revisar también la parte de Rust de D.4.
- F2.11 y D.4 se cierran al probarlos dentro de la app de escritorio.
- Siguiente paso del orden acordado: compilar el primer `.exe` (D.3).

**Commit:** `fix(pos): API real y sesión sin cookie en escritorio, terminal vinculada y sincronización de ventas sin conexión`

### 2026-12-06 — Paso 2: primer `.exe` de la app de escritorio

**Plan de la sesión:** D.3 (compilar el primer instalador) y cerrar D.4 y F2.11 probándolas en la app compilada.

**Hecho**
- El usuario desactivó el Control inteligente de aplicaciones de Windows (bloqueaba los scripts de compilación de Cargo).
- `lib.rs`: los comandos de Tauri dejan de ser `pub`; en la raíz de la biblioteca chocaban con los nombres que genera `#[tauri::command]` (E0255).
- `pnpm tauri build` con `VITE_API_URL=http://localhost:8080`: `OmniServ POS_1.0.0_x64-setup.exe` (3.6 MB, NSIS).
- Prueba del `.exe` (WebView2 con puerto de depuración + Playwright): origen `http://tauri.localhost`, login contra la API local, refresh guardado y sesión restaurada al recargar, vincular terminal, venta sin red guardada en SQLite ("1 pendientes") y "Sincronizadas 1 de 1" enviada por Rust; en la base, `sync_events` `applied` ligado al dispositivo de escritorio y venta `origin = offline`.

**Pendiente / notas**
- D.3: ejecutar el instalador en una PC limpia y recompilar con la URL de producción cuando haya dominio (paso 4 del orden).
- D.17 (nueva): la base SQLite se crea en el directorio de trabajo.
- Siguiente paso del orden acordado: PWA sin internet de las apps por plantilla.

**Commit:** `fix(pos): comandos de Tauri privados para compilar el instalador de Windows`

### 2026-12-06 — Paso 3: PWA sin internet

**Plan de la sesión:** D.18 (manifest por plantilla, íconos y service worker de las apps por plantilla en `omniserv-web`) y D.19 (service worker del POS y catálogo guardado para vender sin red).

**Hecho**
- `omniserv-web`: manifest por plantilla en `public/apps/` (nombre como la APK, colores de la plantilla, `id` y `start_url` `/?app=<plantilla>`); íconos 192, 512 y maskable con el mismo dibujo y color que la APK (`generar_iconos.py --solo-web`); `main.ts` agrega el manifest y registra el service worker solo en modo app y fuera de la APK.
- `scripts/sw.mjs` (web y POS, se ejecuta en `pnpm build`): guarda al instalar `index.html`, `/assets`, manifests e íconos; versión = hash de esos archivos (un build nuevo borra la caché anterior). Páginas: primero la red y sin red la guardada; `/assets`: primero la caché; fuentes de Google e imágenes: lo guardado y se actualiza en segundo plano; `/api` nunca se guarda.
- POS: service worker registrado en producción fuera de Tauri; al iniciar sesión sin red, aviso claro en vez de "Failed to fetch".
- Cambio de alcance de D.19: guardar el catálogo no sirve todavía porque sin red tampoco hay sesión al recargar; se registró D.20.
- Verificado: `pnpm check` (0 errores en web y POS) y `pnpm build`. Prueba con Playwright sobre `vite preview`: las 4 plantillas y el POS sin errores de instalación (`Page.getInstallabilityErrors`), el service worker controla la página y, sin red, al recargar abren completas (el POS en el login, con el aviso al intentar entrar). La galería no carga manifest ni service worker.

**Pendiente / notas**
- D.20 necesita una decisión: cómo abrir sesión sin internet de forma segura.
- Probar la instalación en un teléfono Android cuando la web esté publicada con https (paso 4: dominio y servidor).

**Commit:** `feat(web,pos): PWA sin internet de las apps por plantilla y del POS`

### 2026-12-06 — Manual de usuario del POS (Windows)

**Plan de la sesión** (pedido del jefe de proyecto, con prioridad en Windows): D.21, manual de usuario dentro del POS. D.22 (QR de transferencia en las apps por plantilla) queda registrada para después.

**Hecho**
- `views/Ayuda.svelte`: manual dentro del POS, con índice, secciones por rol (dueño y administrador ven todo; el cajero, lo de cobrar; técnico y solo agenda, lo general) y casilla "Ver todas las secciones". Los textos usan los nombres reales de los botones.
- "Ayuda y manual" en la barra lateral, arriba de "Cerrar sesión"; título "Ayuda".
- Impresión: oculta la barra lateral, el encabezado y el índice; cada sección no se corta entre páginas.
- `vite.config.ts`: el servidor de desarrollo ya no vigila `src-tauri` (la compilación de Rust lo tumbaba).
- Verificado: `pnpm check` 0 errores; Playwright en el navegador (12 secciones para el dueño, índice, impresión sin barra lateral; PDF de 4 páginas carta) y en el `.exe` recompilado (origen `tauri.localhost`, "en esta computadora", 12 secciones).

**Pendiente / notas**
- En el `.exe` no se probó el diálogo de impresión de Windows (es una ventana nativa); `window.print` existe y es el mismo que ya usa el ticket.
- D.22: QR de transferencia en las apps por plantilla que cobran.

**Commit:** `feat(pos): manual de usuario dentro del POS`

### 2026-12-06 — QR de transferencia en las apps por plantilla

**Plan de la sesión:** D.22. Componente de cobro por transferencia para Salón, Restaurante y Mostrador: QR con la CLABE y el titular, elegir cuenta, copiar CLABE, y agregar, editar y quitar varias cuentas guardadas en el dispositivo (las apps por plantilla son demostraciones sin servidor).

**Hecho**
- `src/apps/cuentas.svelte.ts`: cuentas en `localStorage` (`omniserv_app_cuentas_transferencia`), validación igual a la API del POS (`CleanAccounts`), texto del QR igual al del POS y la APK (`CLABE: …` + `Titular: …`), cuenta de ejemplo al primer uso.
- `src/apps/CobroTransferencia.svelte`: QR (librería `qrcode`, en SVG), CLABE en grupos, titular, "Copiar CLABE" (con respaldo si no hay portapapeles moderno), selector de cuenta y editor (agregar, editar, quitar; la CLABE solo acepta números; "Guardar cuentas" valida y muestra el error).
- Salón, Restaurante y Mostrador: al elegir "Transferencia" aparece el componente; el botón dice "Ya la recibí $…" y se oculta mientras se editan las cuentas.
- Verificado: `pnpm check` 0 errores (8 advertencias que ya existían) y `pnpm build`. Playwright en las tres apps: QR visible con aviso de ejemplo; CLABE de 5 números → "Cuenta 2: la CLABE debe tener 18 números."; letras y espacios se descartan; dos cuentas guardadas, selector, CLABE y titular de la elegida, portapapeles con la CLABE, cobro "Cobrado $31 con transferencia." y cuentas conservadas al recargar.

**Pendiente / notas**
- Las cuentas de estas apps son del dispositivo; las del POS y la APK viven en el servidor. Si algún día las apps por plantilla se conectan a la API, deben leer `payment_accounts`.

**Commit:** `feat(web): QR de transferencia con varias cuentas en las apps por plantilla`

### 2026-12-06 — Más funciones en el POS y un `.exe` por plantilla

**Plan de la sesión** (pedido del jefe de proyecto: "funciones separadas que se puedan agregar o quitar, y una sección con más funciones y el precio a sumar a la membresía"; instaladores de Windows "como en Android"): D.23 y D.24.

**Hecho (D.23)**
- `views/MasFunciones.svelte`: misma lógica y textos que `mas_funciones_screen.dart` (membresía actual, "En tu membresía" con "Quitar", "Agrega más funciones" con casillas y barra "Tu membresía pasa de … a …", "Pago simulado" con "Aprobar pago" / "Dejar pendiente", "Pendiente de pago" con "Pagar" y "Cancelar solicitud"). Solo el dueño puede cambiar (`can_manage`).
- `App.svelte`: "Más funciones" en el menú de Gestión; tras cada cambio `tryRefresh()` + `loadAll()` para que el token y el menú traigan los módulos nuevos. Manual: sección "Agregar o quitar funciones".
- Verificado: `pnpm check` 0 errores; Playwright contra la API local (quitar y volver a agregar Inventario, el menú cambia y la sección abre sin error).

**Hecho (D.24)**
- Web: `VITE_APP_FIJA=<plantilla>` abre siempre esa app (sin galería ni búsqueda de dominio); en el `.exe` no registra manifest ni service worker y "Mi plan" va a `/negocio/`.
- POS: funciona bajo `/negocio/` (`import.meta.env.BASE_URL` en la ruta, `/plataforma` y "volver al inicio"); con `VITE_PLANTILLA_NOMBRE` muestra "← Volver a OmniServ …" en el login y en la barra lateral, y "Tu plantilla" en Más funciones.
- `scripts/build-plantillas-windows.mjs`: compila la plantilla y el POS, genera los íconos con `tauri icon` desde `omniserv-web/public/apps/<plantilla>-512.png`, arma una configuración propia (`productName`, `identifier` `com.omniserv.<plantilla>`, título e íconos) y corre `tauri build --config`. `frontendDist` va relativo a `src-tauri` (una ruta `C:\…` la tomaba como dirección).
- Web: `windowsUrlFor(plantilla)` y `VITE_WINDOWS_PLANTILLAS_URL`: la galería y la pantalla final del pago enlazan el instalador de cada plantilla. Guía de producción actualizada (también `VITE_WEB_URL` del POS, que faltaba).
- Verificado: `pnpm check` 0 errores en web y POS; los cinco instaladores compilados (general 3.8 MB, plantillas 11 MB); en el `.exe` de Salón: abre "Ámbar Salón…", "Mi plan" → `/negocio/` con "← Volver a OmniServ Salón", login, Más funciones con "Tu plantilla: OmniServ Salón" y volver a la plantilla; el de Inventario abre su plantilla.

**Pendiente / notas**
- Instalados los cinco juntos en la PC del usuario: OmniServ POS, Salón, Restaurante, Mostrador e Inventario, cada uno con su entrada y su acceso en el menú Inicio.
- Los instaladores de hoy apuntan a la API local (`localhost:8080`); para clientes, recompilar con `--api` y `--web` del dominio.
- Sin firma (D.5): Windows muestra "Windows protegió su PC".

**Commit:** `feat(pos,web): Más funciones en el POS y un instalador de Windows por plantilla`

### 2026-12-06 — Sin app general: cada cliente recibe la app de su plantilla

**Plan de la sesión:** D.25 (quitar el `.exe` general, plantilla más cercana para el plan personalizado, nombre del negocio en el POS web).

**Hecho**
- `omniserv-pos/scripts/build-plantillas-windows.mjs`: sin "general"; siempre compila plantilla + POS en `/negocio/`. Borrado `descargas/windows/OmniServ-general-setup.exe` (no versionado).
- `omniserv-web/src/lib/descargas.ts`: `AppPlantilla` ya no incluye "general"; `appCercana(servicios)` (agenda → Salón, inventario sin caja → Inventario, si no Mostrador), `appDelPlan(plantillas, servicios)` y `nombreApp`; `windowsUrlFor(app)` sin respaldo general (`VITE_WINDOWS_URL` eliminada de `.env.example`). `taller` → Mostrador. Android sigue con su APK general (área del equipo móvil).
- `EntregaPlan.svelte`: recibe `verticalId` (Contratar y Mi cuenta); la tarjeta dice "OmniServ <plantilla> para Windows" y, en un plan armado a mano, un selector "Plantilla de tu app" con la recomendada (Restaurante no tiene servicio propio). `GaleriaPlantillas.svelte` ("Tuyas") usa la misma regla.
- POS: el inicio de sesión, la barra lateral y el título de la pestaña llevan el nombre del negocio (se recuerda en `omniserv_pos_negocio`); sin él, la plantilla o "Tu negocio". Manifest: "Mi negocio".
- Verificado: `pnpm check` 0 errores en web y POS; reglas de `appDelPlan` probadas con vite-node; navegador: POS con "Demo Salon & Spa" antes y después de cerrar sesión, y pantalla de entrega montada con dos planes (selector cambia el enlace a `OmniServ-restaurante-setup.exe`).

**Pendiente / notas**
- La app "OmniServ POS" sigue instalada en la PC del usuario: desinstalarla desde Configuración → Aplicaciones si se quiere.
- `pnpm tauri build` sin el script todavía produce el instalador base "OmniServ POS"; para entregar se usa solo el script.
- El inicio de sesión del POS aún enlaza "Arma tu plan" y "Ver plantillas" del sitio.

**Commit:** `feat(pos,web): sin app general, cada cliente recibe la app de su plantilla`

### 2026-12-06 — Diseño de las apps por plantilla en la computadora

**Plan de la sesión:** D.26 (barra lateral, ventanas centradas y ticket a la vista en Mostrador); después D.17, F2.6 y PWA para iOS.

**Hecho (D.26)**
- `AppShell.svelte`: desde 1024 px, barra lateral (negocio, secciones con contador y "Mi plan" abajo), título de la sección con sus filtros arriba y contenido alineado a la izquierda hasta 1280 px; nuevo `aside` para un panel derecho de altura completa. En el teléfono, igual que antes.
- `apps.css`: hojas inferiores como ventanas centradas en la computadora, aviso abajo a la derecha, efectos al pasar el mouse en botones, chips y tarjetas, y foco visible en la búsqueda.
- Mostrador: ticket siempre a la vista a la derecha (cantidades, vaciar, total y cobrar); íconos por categoría en lugar de iniciales. Inventario: indicadores "Productos" y "Movimientos hoy".
- Verificado: `pnpm check` 0 errores; navegador a 1280 px (las cuatro apps; en Mostrador, ticket lateral y cobro en ventana centrada) y a 390 px (Mostrador sin cambios en el teléfono).

**Pendiente / notas**
- Los `.exe` instalados se compilaron antes de D.25 y D.26: hay que recompilarlos para verlos.
- Restaurante no tiene secciones: su barra lateral solo lleva el negocio y "Mi plan".

**Commit:** `feat(web): diseño de las apps por plantilla en la computadora`

**Hecho (D.17, F2.6, D.27)**
- `lib.rs`: `abrir_base_local()` en el `setup` de Tauri, con la base en `app_data_dir` y copia de la antigua si existe.
- `tauri.conf.json`: CSP (ver F2.6); `build-plantillas-windows.mjs` pone en `connect-src` el origen de `--api`.
- Web: `instalable()` agrega ícono `apple-180`, etiquetas de Safari, título de la app (también dentro del `.exe`) y `viewport-fit=cover`; `AppShell` respeta `safe-area`. POS: etiquetas de Safari e ícono opaco.
- Verificado: `cargo check`, `pnpm check` y `pnpm build` sin errores en web y POS (el service worker guarda los íconos nuevos); `.exe` de Salón compilado y probado con Playwright por CDP (barra lateral, POS con sesión, IPC, CSP sin violaciones y bloqueando lo ajeno; base en `%APPDATA%\com.omniserv.salon`).

**Pendiente / notas**
- D.27: instalar la PWA en un iPhone real para cerrarla.
- Recompilar los cuatro instaladores para que lleven D.25, D.26, D.17 y F2.6 (hoy solo el de Salón está al día) y reinstalarlos.

**Commit:** `feat(pos,web): base local en la carpeta de datos, CSP en Tauri y PWA para iPhone`

### 2026-12-06 — Entrega: descargar el POS, sitio y PWA funcionando con y sin internet

**Plan de la sesión:** D.28 (descargas en la PC), D.29 (el `.exe` abre el negocio), D.20 (abrir sin red con la sesión guardada, decisión del usuario), D.30 (modo presentación y túnel para el celular, aprobado por el usuario) y ensayo completo como cliente.

**Hecho:**
- D.28, D.29, D.20 y D.30 (detalle en sus filas). `demo.ps1 -Presentacion` compila y sirve todo en `http://localhost:5173` (sitio en `/`, POS en `/negocio/`, `.exe` en `/descargas`); con `-Tunel` el túnel apunta ahí.
- Ensayo como cliente, sin ayuda, en el modo presentación: "Arma tu plan" → Boutique → pago simulado → credenciales y "Descargar instalador (.exe)" de Mostrador → POS en `/negocio/` → vincular terminal en un paso → producto → turno → venta → POS sin red (abre, vende a la cola, sincroniza al volver) → sitio editado y publicado. Lo mismo por el túnel HTTPS como celular.
- Problemas encontrados en el ensayo y corregidos: D.31 (el escaparate pagado no se activaba, sin "Sitio web" en el POS), D.32 (POS ilegible en el celular), aviso de venta sin red que pedía vincular una terminal ya vinculada (sin red no hay token en memoria; ahora también cuenta el dispositivo guardado), punto doble en la fecha del aviso sin red, dirección completa del sitio en "Sitio web" cuando la web está en el mismo dominio, y en la entrega del plan una línea que dice dónde se edita y publica el sitio.
- Los 4 `.exe` recompilados (salón, restaurante, mostrador, inventario) con D.20 y D.29.
- Comprobaciones: `pnpm check` 0 errores en POS y web; `go vet ./...` y tests de `billing` y `platform` en verde.

**Pendiente / notas:**
- D.29: abrir un `.exe` instalado para confirmarlo. Los `.exe` no llevan D.32 ni el cambio de dirección del sitio (solo afectan la web y la PWA).
- D.33 (precio e IVA) y D.34 (folio global), registradas sin corregir: cambian el cálculo de todas las ventas.
- Vincular la terminal cierra la sesión a propósito (el token nuevo lleva `did`): el cliente vuelve a escribir la contraseña temporal.
- La presentación será sin guía: la laptop queda para que cada persona contrate y pruebe sola.
- cloudflared quedó como ejecutable portátil fuera del repo; `demo.ps1 -Tunel` lo busca en el PATH (instalarlo con winget aceptando el permiso de administrador).

**Commit:** `feat(pos,web,api): modo presentación, POS sin internet y escaparate pagado`

### 2026-12-06 — Pendientes de web, `.exe` y PWA que no requieren túnel

**Plan de la sesión:** D.29 (abrir un `.exe` instalado), D.1 (instalable en Chrome de la PC), QA.6 / D.34 (folio por negocio), quitar la tarjeta de prueba `4242…` de los flujos no conectados al cobro y D.8 (página de Descargas). Fuera: D.27 (iPhone), D.3 (PC limpia), D.5 (certificado), datos legales y fotos (los da el usuario).

**Hecho:**
- D.29 ✅: `.exe` de Mostrador instalado y abierto (por CDP): entra a `/negocio/`, con demostración opcional.
- D.1 🟡: Chrome de la PC da 0 errores de instalación en el POS y en las apps por plantilla.
- QA.6 / D.34 ✅: folio por negocio (migración 026 aplicada en local; la siguiente libre es la 027).
- Tarjeta `4242…`: quitada de `offerings.ts` de web, POS y servicios (código sin uso). En `omniserv-servicios`, "Continuar al pago" lleva a "Arma tu plan" de la web (único flujo con cobro real) y se quitó la pasarela simulada.
- D.8 ✅: `/primeros-pasos` con descargas y primeros pasos.
- `go test ./...`, `pnpm check` (web y POS, 0 errores) y build de `omniserv-servicios` en verde.

**Pendiente / notas:**
- D.1 en Android, D.27 en iPhone: requieren el túnel y un teléfono.
- D.3 (PC limpia), D.5 (firma y actualización), datos legales, revisión legal y fotos propias: dependen de equipo, certificado o datos del usuario.
- `omniserv-servicios` no tenía dependencias instaladas; se compiló con `vite build` (pnpm 11 bloquea el script de esbuild; no se versionó el lockfile que generó).

**Commit:** `feat(web,api): folio por negocio, página de descargas y sin tarjeta de prueba`

### 2026-12-07 — Entrar al negocio sin depender de la contraseña temporal y las tres apps (web, APK, `.exe`)

**Plan de la sesión:** D.35 (nueva: entrar al POS y al `.exe` con un código al correo, "¿Olvidaste tu contraseña?" y cambiar contraseña con código; el dueño que pagó en el sitio nunca queda fuera ni tiene que pagar otra vez), D.14 (compilar las APK de prueba por plantilla y ofrecerlas en Descargas y en la entrega del plan), recompilar los `.exe` y el modo presentación, y ensayo como cliente nuevo con las tres opciones.

**Hecho:**
- D.35 ✅: API (migración 027 y `auth/codigo.go`), login del POS y del `.exe` con código, "¿Olvidaste tu contraseña?", Ajustes → "Mi contraseña" y correo prellenado desde el sitio. Textos de la entrega, el pago y "Primeros pasos" explican el acceso; sección "Cómo se entra" en `doc/distribucion-y-datos.md`.
- Se corrigió `pattern="[0-9]{6}"` en Svelte (leía `{6}` como expresión): el campo del código de dos pasos nunca validaba.
- Los 4 `.exe` recompilados (`descargas/windows/`) y modo presentación reconstruido.
- Ensayo como cliente nuevo (datos falsos `florencia.prueba@ejemplo.test`, "Papelería Florencia Prueba"): plan Personalizado Estándar con Caja, Inventario, Clientes y Reportes, pago simulado aprobado. El código de activación usado como contraseña da "credenciales inválidas" (no son la misma clave). Se descargó el `.exe` de Mostrador desde la página del plan (mismo SHA-256 que el compilado), se instaló, se entró con el código al correo y el menú muestra Cobrar, Hoy, Clientes, Inventario y Reportes, sin Agenda ni Compras (Agenda aparece como "Agrega más funciones").
- Corregido en el ensayo: en tema oscuro el texto escrito en los campos de "Arma tu plan" y del pago no se veía (azul marino sobre negro).

**Pendiente / notas:**
- D.14: las APK no se recompilaron por decisión del usuario (enfocarse en los `.exe`). El Flutter de esta PC (3.50.1) exige Gradle ≥ 9.3.1 y el plugin de Android ≥ 9.1.1; el proyecto móvil trae 9.1.0 y 9.0.1. Lo decide el equipo de Android. Sin APK, la web dice "Android: en preparación".
- D.36 (nueva): "Más funciones" muestra $797/mes para un plan de $1,395 y "Hoy" muestra la agenda sin tenerla contratada.
- La pantalla de login del navegador recuerda el nombre del último negocio que entró en ese navegador (en la laptop compartida muestra otro nombre a un cliente nuevo).
- El servidor y los compañeros deben aplicar las migraciones 026 y 027. Sin SMTP en producción las rutas del código responden 503.

**Commit:** `docs: ensayo como cliente nuevo con el .exe y D.35 terminada`

### 2026-12-07 — Código de activación + PIN en web, PWA y `.exe`; iniciar sesión antes de pagar

**Plan de la sesión:** D.37 (nueva: el código de activación sirve en el POS web, la PWA y el `.exe`, como en las APK, con PIN por persona), D.38 (nueva, pedido del jefe: iniciar sesión en "Mi cuenta" antes de pagar el plan, en todo el sitio), D.36 (el POS muestra el plan contratado y "Hoy" sin agenda si no se contrató), recompilar los `.exe` y probarlos instalados.

**Hecho:**
- D.37 ✅: migración 028 y `auth/terminal.go` (activar, personas, entrar con PIN; 5 PIN malos bloquean la terminal 5 min). POS: "Tengo un código de activación", "¿Quién eres?" y PIN; el dueño de un código pagado crea su PIN la primera vez.
- D.38 ✅: `/billing/checkout` exige la sesión (401 sin ella) y el pago va por `/cuenta/pagar` con el correo de la sesión. "Continuar al pago" pide correo + código antes de los datos del negocio.
- D.36 ✅: "Más funciones" muestra el plan contratado; "Hoy" sin agenda si el plan no la trae.
- Textos del sitio (pago, Descargas y entrega del plan): el código sirve también en Windows y el navegador, y luego se entra con PIN.
- Ensayo con cliente nuevo de prueba (`tomas.prueba@ejemplo.test`, "Abarrotes Tomás Prueba", Estándar + Mostrador): "Continuar al pago" pidió sesión, el correo quedó fijo, pago simulado aprobado, código `OMNI-…` mostrado. En el navegador: activar con el código (en minúsculas y con espacios), crear PIN, entrar, "Hoy" sin agenda, "Tu plan Estándar: $1,171.30/mes + IVA", cerrar sesión, PIN malo rechazado, PIN bueno entra.
- Los 4 `.exe` recompilados; Mostrador instalado con `/S` y probado controlando la PC: activar con el mismo código (segundo lugar del plan), "PIN incorrecto" con un PIN malo, entrar con el PIN del dueño, menú del plan y el mismo precio en "Más funciones". Modo presentación reconstruido.
- Commits subidos a GitHub por pedido del usuario.

**Pendiente / notas:**
- El servidor y los compañeros deben aplicar las migraciones 026, 027 y 028.
- La sesión se pide al ir a pagar, no al abrir "Arma tu plan" (se puede cotizar sin cuenta). Si el jefe la quiere desde el inicio, es un cambio pequeño en `Contratar.svelte`.
- El login del `.exe` muestra el nombre del último negocio que entró en esa computadora hasta activar otro.

**Commit:** `feat(web): textos del código de activación con PIN y bitácora de D.36–D.38` y `docs: bitácora de D.36–D.38`

### 2026-12-07 — Flujo del negocio: cuenta del sitio, cuenta del negocio, clave y PIN (D.39)

**Plan de la sesión:** D.39 (nueva, pedido del usuario): dejar un solo camino en el sitio y en todas las apps. Cuenta del sitio con correo y contraseña antes de armar el plan; al pagar, la cuenta del negocio con su propio correo y contraseña; la clave de activación arranca cada equipo una vez; luego "¿Quién eres?" + PIN. Incluye el teléfono (el dueño que pagó no podía entrar si nadie tenía PIN).

**Hecho:**
- API: migraciones 029 y 030; `/cuenta/login` (bcrypt, bloqueo 15 min al 5.º intento, misma respuesta exista o no la cuenta), `/cuenta/codigo` acepta la contraseña nueva (registro y "olvidé mi contraseña", se aplica al confirmar el código), `/cuenta/pagar` recibe correo y contraseña del negocio, `/cuenta/clave` (clave nueva con los lugares libres), `/device/owner-pin`. El aprovisionamiento usa la contraseña elegida y ya no muestra ni envía contraseña temporal.
- Sitio: `AccesoCuenta.svelte` en "Mi cuenta" y en "Arma tu plan" (que ya no muestra los planes sin cuenta); el pago crea la cuenta del negocio; la pantalla final pone la clave como lo principal; "Mi cuenta" muestra la cuenta de cada negocio y "Generar una clave nueva".
- POS (web, PWA, `.exe`): abre pidiendo la clave; "¿Sin tu clave? Entra con un código a tu correo" y "Entrar con mi contraseña" quedan como alternativas.
- Teléfono: "Soy el dueño: crear mi PIN" cuando nadie tiene PIN (`flutter analyze` sin errores, `flutter test test/employee_session_test.dart` en verde; no se compiló APK).
- Ensayo con cliente nuevo de prueba en el navegador: los 13 pasos del flujo pasaron. Los 4 `.exe` recompilados. Mostrador instalado y probado controlando la PC: cerrar sesión, "Olvidar la activación", la app vuelve a pedir la clave, activar con la clave de la prueba, "¿Quién va a usarla?" + PIN, y al cerrar y reabrir la app sigue activada sin pedir la clave.
- Arreglo en el POS: el menú lateral ahora hace scroll en pantallas bajas (1366x768), porque "Cerrar sesión" quedaba fuera de la vista. Mostrador e Inventario recompilados con el arreglo; Salón y Restaurante también.

**Pendiente / notas:**
- Servidor y compañeros: aplicar las migraciones 026 a 030.
- La APK no se recompiló (Gradle de esta PC, ver D.14): el cambio del teléfono queda en el código para el equipo de Android.
- Los pedidos viejos (antes de la migración 030) siguen con contraseña temporal; sus cuentas del sitio le ponen contraseña con "Olvidé mi contraseña".

**Commit:** `feat(web,api,pos,mobile): flujo del negocio con cuenta, clave de activación y PIN (D.39)`

### 2026-12-07 — Manuales de usuario con el flujo de clave y PIN (D.40)

**Plan de la sesión:** D.40 (nueva, pedido del usuario): poner al día los manuales de usuario con el flujo de D.39.

**Hecho:**
- POS (`Ayuda.svelte`): secciones nuevas de contratar, activar con la clave y entrar con "¿Quién eres?" + PIN; instalación con los instaladores por plantilla; la vinculación queda para cobrar sin internet con el botón actual ("Vincular esta terminal en un paso"); problemas comunes de clave, PIN y contraseñas.
- Teléfono (`manual_screen.dart`): páginas "Activa el teléfono con tu clave" y "Entra con tu PIN" (incluye "Soy el dueño: crear mi PIN"); la pantalla de activación ya no manda solo al panel web.
- `doc/Manual_de_usuario_OmniServ_POS.pdf` regenerado desde la Ayuda con todas las secciones (6 páginas).
- Modo presentación reconstruido y los 4 `.exe` recompilados con el manual nuevo.

**Pendiente / notas:**
- La APK no se recompiló (ver D.14): la guía nueva del teléfono queda en el código para el equipo de Android.

**Commit:** `docs(pos,mobile): manuales de usuario con el flujo de clave y PIN (D.40)`

### 2026-12-07 — PWA completa del POS para la rúbrica C1–C12

**Plan de la sesión**
- PWA.1 a PWA.8 en orden, un commit por tarea, en la rama `feat/pwa-completa` (el usuario no es dueño del repositorio: el dueño fusiona y activa GitHub Pages).

**Hecho**
- PWA.1 a PWA.8 implementadas, un commit por tarea (ver la tabla "Commits por fase" en `doc/pwa/PUBLICAR_PWA.md`).
- PWA.7: Web Push sin dependencias (VAPID ES256 + aes128gcm), rutas `/push/*`, aviso de solicitudes del sitio a dueños y administradores, Ajustes → Notificaciones. Migración 031 probada en un Postgres temporal (up/down/up y aislamiento RLS entre negocios).
- PWA.8: workflow `pwa-pages.yml` (check, pruebas, build con `--base /<repo>/`, `404.html`, deploy). `CORS_EXTRA_ORIGINS` en la API (solo orígenes https exactos, con prueba) y `VITE_SESION_TERMINAL=1` para la sesión desde otro dominio (Bearer + refresh en el body, como el `.exe`). Pruebas `pnpm test` del manifest, splash y service worker en sandbox. Variables nuevas en `.env.example` y `docker-compose.prod.yml`.
- Verificado con Chrome headless (DevTools) sirviendo `dist/` bajo `/OmniServ/` como Pages: SW activo con 18 archivos precargados, 0 errores de instalación, abre sin red, y el flujo de versión nueva (PWA.4) completo.

**Pendiente / notas**
- El dueño del repo debe fusionar la rama, poner Pages en "GitHub Actions", crear la variable `PWA_API_URL` y correr el workflow (guía: `doc/pwa/PUBLICAR_PWA.md`).
- Con la API publicada (https, `CORS_EXTRA_ORIGINS` y llaves VAPID): probar PWA.2 (venta sin red que llega una vez), PWA.3 (caché de datos) y PWA.7 (notificación real); PWA.5 en un Android.
- El navegador integrado del editor no registra service workers (ni uno de una línea): las pruebas de SW se hicieron con Chrome headless.
- `ci.yml` instala pnpm 9 con `pnpm/action-setup@v3` mientras `package.json` pide `pnpm@11.8.0`; si ese job falla por la versión, usar `package_json_file` como en `pwa-pages.yml`.
- T01–T12: la guía "Actividad Fallas" no está en el repo; la guía de publicación deja la lista para cruzarla.

**Commit:** `e16b585` feat(api,pos): notificaciones push… (PWA.7) · `feat(pos,api): publicación de la PWA en GitHub Pages con pruebas y guía (PWA.8)`

### 2026-12-08 — Justificación del despliegue de la PWA en VPS (H14)

**Plan de la sesión**
- PWA.8: el profesor pidió documentar por qué la PWA no puede funcionar completa en GitHub Pages (hace falta un VPS) y dejar constancia de que la PWA está lista.

**Hecho**
- `doc/H14_Justificacion_Despliegue_PWA_VPS.docx` y `.pdf` (formato de los H): límites oficiales de GitHub Pages (solo estático, no para negocios en línea ni SaaS, datos sensibles, 1 GB / 100 GB), qué características necesitan servidor (C5, C8, C10 y la sesión), por qué un VPS y no Railway/Render ni túnel, tabla C1–C12 con su evidencia, commits por fase, requisitos del VPS y pasos de despliegue.
- Verificado con Chrome headless: al abrir la PWA se crea IndexedDB `omniserv-pwa` v1 con `outbox` y `kv` (C7).
- `doc/pwa/PUBLICAR_PWA.md` con la nota de la decisión; PWA.8 pasa a ⏸️ hasta tener VPS.

**Pendiente / notas**
- Portada de H14 completa: materia Aplicaciones Web Progresivas, profesor Daniel Martínez Trejo.
- Con el VPS: agregar el servidor SSR a `docker-compose.prod.yml` y verificar C4, C5, C8, C10 y C11 con la API real.

**Commit:** `docs: justificación del despliegue de la PWA en VPS (PWA.8)`

### 2026-12-10 — Servidor de la demo de la PWA en Render

**Plan de la sesión**
- PWA.9 (nueva): el profesor rechazó la justificación del VPS como sustituto; pide la URL publicada, el repositorio revisable y el servidor en línea, con un servicio gratuito como Render.

**Hecho**
- `deploy/render/Dockerfile`, `preparar-base.sh`, `arranque.sh` y `sitio-demo.sql`, `render.yaml` y `.dockerignore`.
- `omniserv-pos/server/ssr.mjs`: `PROXY_API=1` (reenvía `/api` y `/health` con la IP real del cliente), `SERVIR_PWA=1` (PWA con rutas de la app, sin caché en `index.html` y `sw.js`), `API_PUBLICA` para el formulario de la ficha y `/salud` que espera a la API.
- `omniserv-pos/src/lib/push.ts`: si la llave VAPID del servidor cambió, cancela la suscripción vieja y crea otra.
- `doc/pwa/DESPLEGAR_RENDER.md`: pasos para Render (equipo) y GitHub (dueño del repositorio).
- Verificado en local con los límites del plan gratuito (prueba de punta a punta y Chrome sin ventana); `pnpm check` sin errores y `pnpm test` 11/11.

**Pendiente / notas**
- El equipo crea el Web Service en Render; el dueño hace público el repositorio, fusiona la rama, activa Pages, define `PWA_API_URL` y corre el workflow.
- Después: verificar en línea, capturar evidencia C1–C12 y armar el reporte PDF con las 7 secciones que pidió el profesor.
- En 0.1 CPU el login tarda ~9 s (Argon2); los datos de la demo vuelven al inicio cada vez que Render despierta.

**Commit:** `feat(deploy): demo de la PWA en Render con API, ficha SSR y push (PWA.9)`

### 2026-12-10 — PWA publicada y reporte final (H15)

**Plan de la sesión**
- Atender la retroalimentación del profesor: URL publicada, repositorio revisable y reporte PDF con sus siete apartados.

**Hecho**
- PWA en GitHub Pages (el dueño activó Pages, definió `PWA_API_URL` y corrió el workflow) y servidor en Render (`omniserv-wyag`); repositorio público.
- Evidencia en línea con Chrome de perfil nuevo (`doc/pwa/evidencias/`): splash, shell, manifiesto sin errores, SW activo, recarga sin red, cachés, ficha SSR hidratada, IndexedDB, venta sin red enviada por Background Sync una sola vez, push real vía FCM, alternativa de la cámara, workflow en verde.
- `doc/H15_Reporte_Final_PWA.docx` y `.pdf`: datos de la entrega, correspondencia C1–C12, justificación de plataformas, parámetros, evidencia, lista anti-fallas T01–T12 (propia: la guía "Actividad Fallas" no aplica a este proyecto), casos de prueba y bitácora de commits.
- README con la sección "Demo en línea (PWA)"; guía de Render con la URL real.

**Pendiente / notas**
- PWA.5: leer un código con la cámara de un teléfono (la alternativa ya se verificó).
- José Manuel y Julián deben entregar también (indicación del profesor).

**Commit:** `docs: reporte final de la PWA con evidencia en línea (H15)`

## 7. Cómo verificar cada fase

| Fase | Verificación mínima antes de marcar ✅ |
| ---- | -------------------------------------- |
| Fase 0 | `go build ./... && go vet ./...`; prueba manual con `curl` de cada caso de ataque del informe (token `local_unlock` en `/pos/sales` → 401, `PATCH /tenant` con `modules` → sin efecto, venta con cantidad negativa → 400) |
| Fase 1 | Tests de integración entre tenants en verde con la API conectada como `omniserv_app`; `curl -v https://...` muestra TLS válido |
| Fase 2 | CI en verde con los nuevos pasos; APK release sin cleartext (revisión con MobSF) |
| M1–M5 | `flutter analyze` limpio + prueba en dispositivo físico del flujo completo del módulo, con y sin red |
