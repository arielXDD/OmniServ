# OmniServ: auditoría de seguridad y plan de la app móvil

> Fecha: 24/09/2026 · Alcance: `omniserv-api` (Go/Echo/PostgreSQL), `omniserv-web` (Svelte + Tauri), `omniserv-servicios`, `omniserv-mobile` (Flutter), infraestructura (Docker Compose, CI).
> Método: revisión manual del código fuente, las migraciones SQL, la configuración y el historial de git. **No** se hicieron pruebas de penetración contra un servidor en ejecución. Cada hallazgo apunta a su archivo y línea para que se pueda verificar.

---

## Índice

1. [Resumen ejecutivo](#1-resumen-ejecutivo)
2. [Lo que ya está bien hecho](#2-lo-que-ya-está-bien-hecho)
3. [Hallazgos críticos](#3-hallazgos-críticos)
4. [Hallazgos de severidad alta](#4-hallazgos-de-severidad-alta)
5. [Hallazgos de severidad media](#5-hallazgos-de-severidad-media)
6. [Hallazgos de severidad baja y mejoras](#6-hallazgos-de-severidad-baja-y-mejoras)
7. [Plan de corrección priorizado](#7-plan-de-corrección-priorizado)
8. [Plan de la app móvil](#8-plan-de-la-app-móvil)
9. [Checklist de seguridad para la app móvil](#9-checklist-de-seguridad-para-la-app-móvil)
10. [Anexo: tabla resumen de hallazgos](#10-anexo-tabla-resumen-de-hallazgos)

---

## 1. Resumen ejecutivo

La **arquitectura** del sistema es buena: multitenant con RLS, JWT RS256, refresh tokens rotativos con detección de reutilización, recálculo de precios en el servidor, idempotencia en ventas offline y contenedor distroless. El problema está en la **implementación**: varias de esas defensas no funcionan como se pensó.

**Los 5 problemas más graves:**

| # | Problema | Consecuencia |
|---|----------|--------------|
| 1 | La API se conecta a PostgreSQL con un **superusuario**, y los superusuarios se saltan la RLS | El aislamiento entre negocios depende solo de que cada query incluya `tenant_id`. Ya existe un caso donde un negocio puede sobrescribir clientes de otro. |
| 2 | `POST /auth/pin/verify` **no requiere autenticación** y devuelve un JWT que la API acepta como token normal | Si alguien conoce un `device_id`, puede probar por fuerza bruta un PIN de 4 dígitos y obtener acceso a la API con los permisos de quien enroló el dispositivo. |
| 3 | El middleware JWT **no valida `aud` ni `iss`** | Cualquier token (móvil, POS, web, `local_unlock`) sirve en cualquier endpoint. |
| 4 | Un admin puede **activarse módulos de pago** con `PATCH /tenant`, y las claves de plantilla (`OMNI-INV-2026`…) están **fijas en el frontend** | Cualquiera puede usar lo que no ha pagado. Esto rompe el modelo de negocio. |
| 5 | En producción el servidor **nunca arranca con TLS** (`main.go` siempre llama a `Start()`) | Si no hay un proxy TLS delante, los tokens y las contraseñas viajan en texto plano. |

**Veredicto:** el sistema **no está listo para producción con clientes reales** hasta corregir los hallazgos críticos y altos. La mayoría se arregla con pocas líneas; la estimación es de **1 a 2 semanas** de trabajo enfocado (sección 7).

---

## 2. Lo que ya está bien hecho

Estas defensas hay que conservarlas:

- **JWT RS256** con verificación explícita del algoritmo (`middleware.go:61`), lo que evita ataques de confusión de algoritmo.
- **Refresh tokens opacos**: se generan con `crypto/rand`, se guardan solo como hash SHA-256, rotan en cada uso y detectan reutilización, revocando la familia (`auth.go:894`).
- **bcrypt cost 12** para contraseñas y PIN.
- **Precios recalculados en el servidor**: nunca se confía en el total que manda el cliente (`pos.go:287`).
- **Idempotencia** por `event_id` en ventas y sync.
- **SQL parametrizado en todo el backend**: no encontré inyección SQL.
- **Contenedor distroless `nonroot`** con binario estático sin símbolos.
- **Secretos fuera de git**: `.env` y `keys/private.pem` están en `.gitignore` y **nunca se commitearon** (verificado en el historial).
- **Web**: el access token vive solo en memoria y el refresh en cookie `HttpOnly` + `SameSite=Lax`.
- **Headers de seguridad**, `BodyLimit(2M)`, timeouts del servidor y CORS restringido a un origen.
- **Validaciones de arranque** en producción: rechaza contraseñas por defecto y exige TLS y la clave PII (`config.go:181`).
- **Auditoría** de eventos de autenticación y de negocio.

---

## 3. Hallazgos críticos

### C1. La RLS no protege nada: la app se conecta como superusuario

**Dónde:** `.env` → `DB_USER=omniserv`; `docker-compose.yml:14` → `POSTGRES_USER: ${DB_USER}`; `migrations/007_rls_policies.up.sql`, `011_app_db_role.up.sql`.

El usuario `omniserv` es el `POSTGRES_USER` del contenedor, es decir, un **superusuario**. En PostgreSQL los superusuarios (y los roles con `BYPASSRLS`) **siempre se saltan la RLS**, incluso con `FORCE ROW LEVEL SECURITY`. El rol restringido `omniserv_app` existe, pero la API nunca lo usa.

**Prueba de que ya tiene impacto:** `sync.go:430-438` (`customer.upsert`):

```sql
INSERT INTO customers (id, tenant_id, ...) VALUES ($1, $2, ...)
ON CONFLICT (id) DO UPDATE SET full_name = EXCLUDED.full_name, phone = ..., email = ...
```

Si un cajero del negocio A manda un `id` de cliente que pertenece al negocio B, el `DO UPDATE` **sobrescribe al cliente del negocio B**. Con la RLS activa esto fallaría. Los `id` son UUIDv7, que llevan timestamp y son parcialmente predecibles.

**Cómo corregirlo:**

1. Hacer que la API se conecte como `omniserv_app` (`NOSUPERUSER NOBYPASSRLS`) y dejar el superusuario solo para migraciones.
2. El login (`WithSuperAdmin` + tabla `users` con RLS) dejará de funcionar con ese rol. Hay dos soluciones:
   - Una función `SECURITY DEFINER` para el lookup de login, por ejemplo `auth_lookup_user(email)`, que devuelva solo lo necesario.
   - O un rol separado `omniserv_auth` con una política específica para `users`, `refresh_token_families`, `devices` y `audit_logs`.
3. En `customer.upsert`, cambiar el conflicto a `ON CONFLICT (id) DO UPDATE ... WHERE customers.tenant_id = EXCLUDED.tenant_id`, o mejor, no aceptar `id` del cliente para registros existentes.
4. Agregar un test de integración: con el tenant A, intentar leer y escribir datos del tenant B. Debe devolver 0 filas o un error.
5. Quitar las contraseñas fijas de los roles en las migraciones 007 y 011 (`'CHANGE_IN_PRODUCTION'`, `'omniserv_app_secure_pw'`) y asignarlas desde variables de entorno o un script de aprovisionamiento.

---

### C2. `/auth/pin/verify` sin autenticación emite un token válido para toda la API

**Dónde:** `auth.go:130` (ruta sin JWT), `auth.go:1064-1113`, `middleware.go:60`.

- El endpoint es público. Solo pide `device_id` + `pin` (de 4 a 8 dígitos).
- Si el PIN es correcto, llama a `issueAccessToken(userID, tenantID, "cajero", "local_unlock", ...)`. Ese token:
  - dura `AccessExpiry` (10 min), **no** los 5 min que dice el comentario;
  - usa como `userID` el `enrolled_by` del dispositivo, normalmente el **owner o admin**;
  - es **aceptado por `AuthJWT`** en todos los endpoints, porque no se valida la audiencia (ver C3).
- No hay bloqueo por intentos: con el rate limit global (20 req/s por IP, que además se puede evadir, ver M1), las 10 000 combinaciones de un PIN de 4 dígitos se prueban en minutos.

**Cómo corregirlo:**

- Validar el PIN **localmente en el dispositivo** (el hash se descarga al enrolar) y **no emitir tokens de red** por PIN. Si se necesita verificarlo en el servidor, el endpoint debe requerir la credencial del dispositivo (ver sección 8).
- Bloquear después de 5 intentos fallidos por dispositivo, con backoff exponencial y alerta al owner.
- Si se mantiene el token `local_unlock`, el middleware debe **rechazarlo** en la API normal (ver C3).

---

### C3. El middleware JWT no valida audiencia ni emisor

**Dónde:** `middleware.go:60`, `auth.go:241` (`handleLoginMFA`, que tampoco valida el algoritmo).

`jwt.ParseWithClaims` se llama sin `jwt.WithAudience(...)` ni `jwt.WithIssuer(...)`. Por eso un token `local_unlock`, uno `mobile` o uno `admin` son intercambiables.

**Cómo corregirlo:**

```go
token, err := jwt.ParseWithClaims(tokenStr, claims, keyFunc,
    jwt.WithIssuer(issuer),
    jwt.WithValidMethods([]string{"RS256"}),
    jwt.WithExpirationRequired(),
)
// Además: comprobar que claims.Audience contiene una de las audiencias permitidas
// para ESTE grupo de rutas (web|pos|mobile); rechazar "local_unlock" y "admin".
```

Recomendación adicional: usar una **clave distinta** (o como mínimo una audiencia exclusiva validada por separado) para los tokens de superadmin.

---

### C4. Los módulos de pago se pueden activar sin pagar

**Dónde:**

- `tenant.go:96-98`: `PATCH /tenant` con `{"modules":["pos","agenda","crm","inventory"]}` lo acepta cualquier owner o admin.
- `middleware.go:205-207`: `RequireModule` **deja pasar todo** si la lista de módulos está vacía (*fail-open*).
- `omniserv-web/src/views/ArmaTuPlan.svelte:262-270` y `GestorInventarioMovil.svelte:397-407`: las claves `OMNI-INV-2026`, `OMNI-POS-2026` y `OMNI-FULL-2026` están **escritas en el frontend** y son las mismas para todos los clientes. La "validación con el servidor" es una animación.

**Cómo corregirlo:**

- Los módulos solo los cambia el **sistema de facturación o el superadmin**. Hay que quitar `modules` de `patchReq`.
- `RequireModule` debe ser *fail-closed*: si no hay módulos, se niega el acceso.
- Las claves de plantilla se generan **en el servidor** al confirmar el pago: aleatorias, de un solo uso o con un máximo de dispositivos, y guardadas como hash. El diseño completo está en la sección 8.

---

### C5. En producción el servidor no usa TLS

**Dónde:** `cmd/api/main.go:121` siempre llama a `srv.Start()`; `server.go:140` (`StartTLS`) nunca se usa. `docker-compose.prod.yml` publica `443:8080` sobre HTTP plano, y su comentario ("el terminador TLS redirige aquí") no corresponde a ningún servicio definido.

`config.go` **exige** `TLS_CERT_PATH` en producción, lo que da una falsa sensación de seguridad.

**Cómo corregirlo:** elegir una de dos opciones:

- **(Recomendado)** Poner **Caddy o Traefik** delante con Let's Encrypt automático, dejar la API solo en la red interna y configurar `e.IPExtractor = echo.ExtractIPFromXFFHeader(...)` confiando **solo** en la IP del proxy.
- O llamar a `srv.StartTLS()` cuando `srv.UseTLS()` sea verdadero y agregar la redirección del puerto 80.

---

## 4. Hallazgos de severidad alta

### H1. Escalada de privilegios: un admin se puede volver owner

`auth.go:654-706` (`PATCH /users/:id`): la restricción "solo un owner puede crear otro owner" existe en `handleCreateUser` (`auth.go:632`) pero **no** en `handlePatchUser`. Un admin puede cambiarse a sí mismo (o a otro) a `owner`, y también degradar o suspender al owner original.

**Corrección:** replicar la regla en el PATCH, impedir que un admin modifique a un owner y auditar con severidad `critical`.

### H2. Los usuarios suspendidos siguen con sesión activa

- `handleRefresh` (`auth.go:437-443`) no revisa `u.status = 'active'` ni el estado del tenant, y **ignora el error**: si el usuario no se encuentra, emite un token con `role = ""`.
- Suspender a un usuario (`PATCH status`) no revoca sus refresh tokens.

**Corrección:** validar el estado en el refresh, revocar todas las familias del usuario al suspenderlo o cambiarle el rol, y fallar si la query falla.

### H3. MFA débil

- `handleMFASetup` (`auth.go:285`) **resetea el MFA** (`mfa_enabled = false`) sin pedir el código actual ni la contraseña. Con un access token robado se desactiva el MFA.
- `mfa_secret` se guarda en **texto plano**, aunque el comentario de la migración dice "cifrado".
- No hay límite de intentos en `/auth/login/mfa`.
- El superadmin **no tiene MFA** y su login no se audita.

**Corrección:** pedir reautenticación para setup y disable, cifrar el secreto (AES-GCM con `APP_ENCRYPT_KEY`), limitar a 5 intentos por `mfa_token` y hacer el MFA obligatorio para el superadmin y los owners.

### H4. App móvil: el PIN se desbloquea con cualquier combinación de 4 dígitos

`omniserv-mobile/lib/state/app_state.dart:655-662`:

```dart
} catch (e) {
  return pin.length == 4;   // ← cualquier PIN de 4 dígitos pasa si hay error
}
```

Además, la petición **no envía `device_id`**, así que el servidor siempre responde 400, cae en el `catch` y **cualquier PIN de 4 dígitos desbloquea la app**.

**Corrección:** eliminar el fallback y verificar contra el hash local (sección 8) con bloqueo por intentos.

### H5. Sync y POS aceptan valores negativos y descuentos sin límite

- `pos.go:301-337` y `sync.go:307-331`: no se valida `quantity > 0` ni `0 <= discount_pct`. Una cantidad negativa produce un total negativo (salida de dinero ficticia).
- `sync.go` **no aplica `max_discount_pct`**: una venta offline puede llevar un 100 % de descuento (o más, lo que da precios negativos).
- `sync.go`: no valida que la suma de los pagos cubra el total, ni que `shift_id` pertenezca al tenant y al cajero.
- `sync.go:57,102`: `device_id` **viene del body**, no del JWT, y no se verifica que el dispositivo esté enrolado y activo.
- La base de datos (`004_pos_sales.up.sql`) no tiene `CHECK (quantity > 0)` ni `CHECK (discount_pct BETWEEN 0 AND 100)`.

**Corrección:** una única función de validación compartida entre la venta online y la offline, `CHECK` constraints en la base de datos y `device_id` tomado del token (claim `did`) y verificado contra `devices.status = 'active'`.

### H6. Credenciales fijas y datos demo

| Dónde | Qué |
|-------|-----|
| `cmd/seed/main.go:55` | Superadmin `admin@omniserv.internal` / `SuperAdmin2026!` **fijo**. No usa `SUPERADMIN_PASSWORD`, así que la validación de `config.go:185` no lo detecta. |
| `cmd/seed/main.go:69` | `admin@demo.com` / `OmniServ2026!` |
| `omniserv-mobile/lib/screens/login_screen.dart:17-18` | Credenciales demo **precargadas** en el login de la app. |
| `migrations/007`, `011` | Contraseñas de los roles de base de datos. |
| `docker-compose.yml:19` | `POSTGRES_HOST_AUTH_METHOD: trust` (aceptable solo en desarrollo local). |

**Corrección:** que el seed lea la contraseña del entorno y se niegue a correr si `APP_ENV=production`; quitar los valores precargados en los builds de release (`kDebugMode`).

### H7. Almacenamiento y transporte inseguros en la app móvil

- **Token en `SharedPreferences` en texto plano** (`api_client.dart:161`). En un Android con root o con backup habilitado se extrae fácilmente.
- **La cola offline y el caché de clientes (PII)** también están en `SharedPreferences` sin cifrar (`offline_service.dart`).
- `AndroidManifest.xml`: `usesCleartextTraffic="true"`; `network_security_config.xml` permite HTTP y **confía en CAs instaladas por el usuario**, lo que facilita un MITM con un proxy.
- `build.gradle.kts:32`: el release se **firma con la clave de debug**.
- La URL del servidor la puede editar el usuario, y si no escribe esquema se le antepone `http://`. Un atacante puede convencer a un empleado de apuntar la app a su propio servidor.
- La app no maneja refresh tokens: el login solo devuelve el refresh en una cookie, así que la sesión móvil muere a los 10 minutos.

**Corrección:** `flutter_secure_storage` (Keystore/Keychain), base de datos local con SQLCipher, `cleartextTrafficPermitted="false"` en release, solo CAs del sistema, keystore de release propio, URL fija por *flavor* (dev/prod) y devolver el refresh token en el body cuando `audience ∈ {mobile, pos}`.

### H8. Enumeración de usuarios por tiempo de respuesta

`auth.go:162` y `auth.go:1084` usan un hash bcrypt "dummy" **inválido** (`"$2a$12$dummyhashfortiminng......"`). `CompareHashAndPassword` falla al instante sin hacer el trabajo de bcrypt, así que "usuario no existe" responde en ~1 ms y "contraseña incorrecta" en ~250 ms.

**Corrección:** generar un hash real una vez al arrancar (`bcrypt.GenerateFromPassword([]byte("dummy"), 12)`) y usarlo para comparar. Tampoco hay que registrar el email en texto plano en los logs (`auth.go:164`); basta con registrar un hash.

---

## 5. Hallazgos de severidad media

| ID | Hallazgo | Dónde | Corrección |
|----|----------|-------|------------|
| M1 | El rate limit es global, en memoria, por IP y usa `c.RealIP()`, que confía en `X-Forwarded-For` sin configurar `IPExtractor`, así que se evade cambiando el header. No hay límites por cuenta en login, MFA, PIN ni pairing. | `server.go:97-105` | `IPExtractor` con proxies de confianza; límites específicos en Redis (ya está en el compose) por email, dispositivo e IP; bloqueo progresivo. |
| M2 | `sslmode=disable` en el DSN | `config.go:119` | Aceptable en la red interna de Docker; si se usa una base gestionada (Neon, RDS), `sslmode=verify-full`. Que sea configurable. |
| M3 | El certificate pinning está mal implementado: abre **otro socket** para verificar (TOCTOU), hashea el certificado completo y no la clave pública (se rompe al renovar Let's Encrypt), y solo se activa con `--dart-define`. | `api_client.dart:22-91` | Pinning de SPKI dentro del mismo `HttpClient` (`badCertificateCallback` + `SecurityContext`), con 2 pines (actual + respaldo), o un paquete como `http_certificate_pinning`. |
| M4 | El cifrado de PII está declarado pero **no se usa**: `APP_ENCRYPT_KEY`, `encrypt_pii()` y `phone_enc` existen, pero ningún handler los usa. | `012_*.sql`, `config.go:178` | Cifrar al escribir o eliminar la promesa. Para buscar por teléfono, guardar un hash HMAC en una columna aparte. |
| M5 | CSP deshabilitada en Tauri (`"csp": null`) | `tauri.conf.json:25` | `default-src 'self'; connect-src 'self' https://api.tudominio.com` |
| M6 | Condición de carrera en la rotación del refresh: no hay `SELECT ... FOR UPDATE`, así que dos refresh simultáneos (dos pestañas) pueden disparar una falsa detección de reutilización. | `auth.go:405-429` | `FOR UPDATE` + un periodo de gracia de unos segundos para el token recién rotado. |
| M7 | Errores internos expuestos al cliente | `sync.go:199` (`%v` del error de la base de datos), `pos.go:194` | Mensajes genéricos al cliente y el detalle solo en el log con `request_id`. |
| M8 | Posible *nil pointer* en el log: `err.Error()` cuando `err == nil` y `!token.Valid` | `middleware.go:69` | Comprobar `err != nil` antes de usarlo. |
| M9 | Login ambiguo: el email es único **por tenant**, pero el login usa `LIMIT 1` sin tenant, así que con el mismo email en dos negocios se entra a uno aleatorio. | `auth.go:152-156` | Hacer el email único global o pedir el negocio en el login. |
| M10 | El healthcheck de producción usa `wget`, que **no existe** en distroless. No hay `.dockerignore`, así que `keys/private.pem` y `.env` entran al contexto de build. | `docker-compose.prod.yml`, `Dockerfile` | Healthcheck con el propio binario (`/app/omniserv-api -health`) y `.dockerignore` con `keys/`, `.env`, `tmp/`. |
| M11 | CI débil: `pnpm audit ... \|\| true` nunca falla; no hay tests, `gosec`, escaneo de secretos ni análisis de Flutter. | `.github/workflows/ci.yml` | Agregar `gosec`, `gitleaks`, `flutter analyze` + `flutter test`, `go test -race` con Postgres de servicio y quitar el `\|\| true`. |
| M12 | El pairing móvil no funciona: `/auth/devices/enroll` exige JWT, pero la app lo llama **antes** del login, y el endpoint no devuelve ningún token. | `auth.go:127`, `app_state.dart:391` | Rediseñar como "canje de código de activación" (sección 8). |

---

## 6. Hallazgos de severidad baja y mejoras

- **Auditoría "fire-and-forget"** (`auditAsync` en una goroutine): los eventos se pierden si el proceso muere. Hay que escribirlos en la misma transacción para las acciones críticas y hacer `audit_logs` *append-only* (revocar `UPDATE/DELETE` al rol de la app).
- **Sin rotación de claves JWT**: el `kid` está fijo (`"omniserv-key-2026-v1"`). Conviene preparar un JWKS con 2 claves activas.
- `X-XSS-Protection` está obsoleto; se puede quitar.
- La política de `sensitive_data` hace `current_setting(...)::UUID`, que falla con `''`. Se debe usar `current_tenant_id()` como en las demás tablas.
- `randomPairingCode` devuelve `"FALLBACK1"` (9 caracteres, fijo) si falla `crypto/rand`. Debe ser un `panic`, igual que en `generateOpaqueToken`.
- La app web tiene archivos de plantilla sobrantes de Vite (`counter.js`, `main.js` con `innerHTML`). Son inofensivos, pero conviene eliminarlos.
- **Backups**: no hay estrategia documentada de respaldo cifrado de PostgreSQL ni prueba de restauración.
- **Monitoreo**: los logs `SECURITY_AUTH_ALERT` existen, pero nada los envía a una alerta (correo, Telegram o Slack).

---

## 7. Plan de corrección priorizado

### Fase 0: antes de cualquier cliente real (1 a 3 días)

| Paso | Qué hacer | Hallazgo |
|------|-----------|----------|
| 1 | Validar `aud`/`iss`/`alg` en `AuthJWT` y rechazar `local_unlock`/`admin` en rutas normales | C3 |
| 2 | Quitar la emisión de tokens en `/auth/pin/verify` (o protegerla) y agregar bloqueo por intentos | C2 |
| 3 | Quitar `modules` de `PATCH /tenant` y hacer `RequireModule` *fail-closed* | C4 |
| 4 | Corregir `PATCH /users/:id` (owner) y el refresh con usuario suspendido | H1, H2 |
| 5 | Eliminar el fallback `pin.length == 4` y las credenciales precargadas en móvil | H4, H6 |
| 6 | Validar cantidades, descuentos y pagos en POS y sync + `CHECK` en la base de datos | H5 |
| 7 | Arreglar el hash dummy de bcrypt | H8 |

### Fase 1: aislamiento real (3 a 5 días)

| Paso | Qué hacer | Hallazgo |
|------|-----------|----------|
| 8 | Conectar la API como `omniserv_app`, crear la función `SECURITY DEFINER` para login y corregir `customer.upsert` | C1 |
| 9 | Test de integración "tenant A no ve ni toca datos de tenant B" en cada módulo | C1 |
| 10 | Caddy/Traefik con TLS + `IPExtractor` + rate limit en Redis por cuenta | C5, M1 |
| 11 | MFA: reautenticación, secreto cifrado, límite de intentos y MFA obligatorio para superadmin | H3 |
| 12 | Seed que lea del entorno y se bloquee en producción; contraseñas de roles fuera de las migraciones | H6 |

### Fase 2: endurecimiento (1 a 2 semanas, en paralelo con la app móvil)

| Paso | Qué hacer | Hallazgo |
|------|-----------|----------|
| 13 | App móvil: secure storage, SQLCipher, sin cleartext, keystore de release, URL por flavor | H7 |
| 14 | Pinning SPKI correcto con pin de respaldo | M3 |
| 15 | Cifrado real de PII o eliminar la promesa | M4 |
| 16 | CSP en Tauri, `.dockerignore`, healthcheck, CI con `gosec`/`gitleaks`/tests | M5, M10, M11 |
| 17 | Auditoría transaccional y *append-only*, backups cifrados, alertas | Bajos |

---

## 8. Plan de la app móvil

### 8.1 La idea

> Una app que **al instalarse está vacía**. Al abrirla solo pide un **código de plantilla**. Con ese código se **descarga lo que el negocio compró** (inventario, punto de venta, receptor de reservas…). El teléfono se usa para **operación local y física**: inventario, caja, tickets y recibir avisos de clientes.

La idea es buena y encaja con el modelo de plantillas de OmniServ. Hay una sola restricción técnica y legal que define cómo implementarla.

### 8.2 Restricción importante: qué se puede "descargar"

**Google Play y la App Store prohíben descargar código ejecutable nuevo** fuera de la tienda (Google Play: *Device and Network Abuse*; Apple: guideline 2.5.2). Flutter compila a código nativo, así que tampoco hay forma práctica de hacerlo.

Lo que **sí** se puede (y conviene) descargar:

| Se descarga | No se descarga |
|-------------|----------------|
| Qué módulos están habilitados (licencia firmada) | El código de las pantallas |
| Configuración del negocio (nombre, logo, colores, moneda, impuestos) | Binarios o scripts |
| Datos: catálogo, inventario, clientes, horarios, empleados | |
| Plantillas de ticket, textos y formularios configurables (JSON) | |

**Por eso el enfoque recomendado es:** la app trae **todos los módulos compilados pero bloqueados**. Con el código de plantilla, el servidor entrega una **licencia firmada** que desbloquea los módulos comprados, y después se descargan **la configuración y los datos** de esos módulos. Para el usuario se siente exactamente como "se descargó lo que compré".

> Opcional (solo Android): *Flutter deferred components* + *Play Feature Delivery* permite que el código de un módulo se instale bajo demanda **a través de Google Play**, lo que está permitido. Reduce el tamaño del APK, pero agrega complejidad y no existe en iOS. **No lo recomiendo para la v1.**

### 8.3 Flujo del usuario

```mermaid
flowchart TD
    A[Instala la app] --> B[Pantalla única: Ingresa tu código de plantilla]
    B -->|POST /activation/redeem| C{¿Código válido?}
    C -- No --> B
    C -- Sí --> D[El servidor enrola el dispositivo y entrega:<br/>credencial del dispositivo + licencia firmada + config]
    D --> E[Pantalla de descarga con progreso:<br/>1. Configuración del negocio<br/>2. Catálogo / inventario<br/>3. Empleados y PIN<br/>4. Horarios / servicios]
    E --> F[Selección de empleado + PIN local]
    F --> G[Inicio con SOLO los módulos comprados]
    G --> H1[📦 Inventario]
    G --> H2[💵 Punto de venta]
    G --> H3[🔔 Receptor de reservas]
```

**Pantallas de la v1:**

1. **Bienvenida / código**: un solo campo (`OMNI-XXXX-XXXX-XXXX`) y, opcionalmente, **escanear un QR** que muestra el panel web al comprar. El QR es más cómodo y evita errores de tipeo.
2. **Descarga**: lista de pasos con check, barra de progreso y reintento si falla la red.
3. **¿Quién eres?**: lista de empleados del negocio + PIN de 4 a 6 dígitos (verificado **localmente**, funciona sin internet).
4. **Inicio**: tarjetas solo de los módulos habilitados.
5. **Ajustes**: estado de sincronización, "cerrar turno", "desvincular dispositivo" (solo el owner).

### 8.4 Diseño del código de plantilla (seguro)

El esquema actual (`OMNI-INV-2026` fijo en el frontend) debe reemplazarse:

| Propiedad | Recomendación |
|-----------|---------------|
| Generación | **En el servidor**, al confirmarse el pago de la plantilla |
| Formato | `OMNI-` + 12 caracteres del alfabeto sin ambiguos (`ABCDEFGHJKMNPQRSTUVWXYZ23456789`), unos 60 bits de entropía |
| Almacenamiento | Solo el **hash** (SHA-256 con *pepper*), nunca el código en claro |
| Uso | Limitado a N dispositivos según el plan (ej. Básico = 1, Pro = 3) |
| Expiración | El código de activación caduca (ej. 7 días) si no se usa; la **licencia** dura lo que dure la suscripción |
| Revocación | El owner puede desvincular dispositivos desde el panel web; el siguiente sync borra los datos locales (*remote wipe*) |
| Antifuerza bruta | 5 intentos por IP cada 15 min + retraso progresivo + alerta |

**Nuevas tablas (migración 013):**

```sql
CREATE TABLE activation_codes (
    id            uuid PRIMARY KEY DEFAULT uuid_generate_v7(),
    tenant_id     uuid NOT NULL REFERENCES tenants(id),
    code_hash     text NOT NULL UNIQUE,
    template      text NOT NULL,             -- 'inventario', 'pos', 'peluqueria', 'full'...
    modules       text[] NOT NULL,           -- lo que se compró
    max_devices   int  NOT NULL DEFAULT 1,
    used_devices  int  NOT NULL DEFAULT 0,
    expires_at    timestamptz NOT NULL,
    created_by    uuid,                      -- sistema de pago / superadmin
    created_at    timestamptz NOT NULL DEFAULT now(),
    revoked_at    timestamptz
);

CREATE TABLE device_push_tokens (
    device_id   uuid PRIMARY KEY REFERENCES devices(id) ON DELETE CASCADE,
    tenant_id   uuid NOT NULL REFERENCES tenants(id),
    fcm_token   text NOT NULL,
    platform    text NOT NULL CHECK (platform IN ('android','ios')),
    updated_at  timestamptz NOT NULL DEFAULT now()
);
-- + RLS y FORCE RLS en ambas tablas
```

### 8.5 Protocolo de activación (API)

```
POST /api/v1/activation/redeem          (público, con rate limit estricto)
{
  "code": "OMNI-7KQ4-XM2P-9RTA",
  "device_public_key": "<clave pública EC P-256 generada en el Keystore/Secure Enclave>",
  "device_info": { "model": "...", "os": "Android 15", "app_version": "1.0.0" }
}

200 OK
{
  "device_id": "...",
  "refresh_token": "<opaco, ligado al device_id>",
  "access_token": "<JWT aud=mobile, did=device_id, 10 min>",
  "license": "<JWS firmado por el servidor: tenant_id, device_id, modules, plan, exp>",
  "manifest": {
    "config":   "/api/v1/mobile/config",
    "modules":  {
      "inventory": { "version": 3, "data": "/api/v1/sync/catalog" },
      "pos":       { "version": 2, "data": "/api/v1/mobile/pos/bootstrap" },
      "bookings":  { "version": 1, "data": "/api/v1/mobile/bookings/bootstrap" }
    }
  }
}
```

Puntos clave:

- **Licencia firmada (JWS)**: la app la verifica con la **clave pública embebida**, así que funciona offline y no se puede editar para agregar módulos. Se renueva en cada sync. Tiene un **periodo de gracia offline** (ej. 14 días); pasado ese tiempo, los módulos quedan en solo lectura hasta sincronizar.
- **Credencial ligada al dispositivo**: el refresh token solo sirve con el `device_id` correcto. Opcionalmente, cada refresh se firma con la clave privada del dispositivo (*proof of possession*), lo que impide que un token copiado funcione en otro teléfono.
- **Empleados en el dispositivo**: se descarga la lista de empleados con el **hash del PIN** (bcrypt/argon2). El PIN se verifica localmente, con bloqueo después de 5 intentos. Las acciones se registran con `actor_id` del empleado y se envían en el sync.
- Esto **reemplaza** el flujo de pairing actual, que está roto (M12).

### 8.6 Arquitectura local de la app

```mermaid
flowchart LR
    subgraph Teléfono
      UI[Pantallas por módulo<br/>habilitadas por licencia]
      ST[Estado<br/>Riverpod/Provider]
      DB[(SQLite cifrada<br/>Drift + SQLCipher)]
      OB[Outbox<br/>eventos pendientes]
      SS[Secure Storage<br/>tokens, licencia, clave BD]
      UI --> ST --> DB
      ST --> OB
    end
    OB -- POST /sync/batch --> API[(OmniServ API)]
    API -- GET deltas por versión --> DB
    FCM[Firebase Cloud Messaging] -- aviso sin datos personales --> UI
```

| Pieza | Paquete sugerido | Para qué |
|-------|------------------|----------|
| Base de datos local | `drift` + `sqlcipher_flutter_libs` | Inventario, ventas, clientes y citas **offline**, cifrados |
| Secretos | `flutter_secure_storage` | Tokens, licencia y clave de la base de datos (Keystore/Keychain) |
| Cámara / códigos | `mobile_scanner` | Escanear códigos de barras en el inventario y QR de activación |
| Impresora de tickets | `print_bluetooth_thermal` o `esc_pos_utils_plus` | Tickets ESC/POS por Bluetooth (el backend ya genera ESC/POS en `/pos/sales/:id/ticket/escpos`) |
| Notificaciones | `firebase_messaging` + `flutter_local_notifications` | Receptor de reservas |
| Tareas en segundo plano | `workmanager` | Sync periódico aunque la app esté cerrada |
| Estado | `provider` (ya lo usas) o `riverpod` | |

**Sincronización (reusar lo que ya existe):**

- **Subida:** patrón *outbox*. Cada acción local (venta, ajuste de stock, cita atendida) se guarda como evento con `event_id` UUIDv7 y se envía a `POST /sync/batch`, que **ya existe** y es idempotente. Hay que agregar los tipos `inventory.adjust`, `inventory.count` y `booking.status`.
- **Bajada:** por versión. `catalog_version` ya existe en `items`; conviene generalizarlo a `GET /sync/pull?since=<cursor>` que devuelva los cambios de todas las tablas del tenant.
- **Conflictos:** el servidor es la fuente de verdad para precios y stock. Para el inventario, enviar **deltas** (ej. +5 o −2), no valores absolutos, para que dos teléfonos no se pisen.

### 8.7 Módulos del teléfono

#### 📦 Módulo 1: Inventario local

**Para qué:** contar mercancía en el almacén o la tienda, recibir proveedores y ajustar stock, **sin necesidad de internet**.

| Función | Detalle |
|---------|---------|
| Escaneo | Cámara → código de barras → busca el producto localmente |
| Conteo físico | Modo "inventario cíclico": escanear, escribir la cantidad y ver la diferencia contra el sistema |
| Recepción | Recibir una orden de compra (`purchase_orders` ya existe) y marcar lo que llegó |
| Ajustes | Merma, robo, caducado… con motivo obligatorio |
| Alertas | Stock bajo (`min_stock`) visible sin conexión |
| Alta rápida | Crear un producto con foto (solo owner/admin) |

**Permisos:** el cajero puede consultar y contar; el admin/owner puede ajustar y dar de alta.

#### 💵 Módulo 2: Punto de venta móvil

**Para qué:** cobrar desde el teléfono (ventas en mostrador, a domicilio, en ferias o como caja de respaldo).

| Función | Detalle |
|---------|---------|
| Carrito | Catálogo local, búsqueda y escaneo |
| Turno de caja | Abrir y cerrar con arqueo (ya existe) |
| Cobro | Efectivo, tarjeta (referencia manual), transferencia |
| Ticket | Impresora Bluetooth, o compartir PDF/imagen por WhatsApp |
| Offline | La venta se guarda en el outbox con un folio local `OFF-…` y se sincroniza después |
| Límites | Descuento máximo del tenant validado **en el teléfono y en el servidor** (H5) |

#### 🔔 Módulo 3: Receptor de reservas y mensajes (ej. peluquería)

**Para qué:** el teléfono del negocio funciona como **"timbre"**. Cuando un cliente aparta un lugar desde la página pública, llega una notificación, y el dueño o el recepcionista acepta, reprograma o rechaza.

```mermaid
sequenceDiagram
    participant C as Cliente (página pública)
    participant API as OmniServ API
    participant FCM as Firebase
    participant T as Teléfono del negocio
    C->>API: POST /public/{slug}/bookings (nombre, tel, servicio, hora)
    API->>API: Valida horario disponible, captcha, rate limit
    API->>API: Crea cita en estado "pendiente"
    API->>FCM: Push "Nueva reserva" (SIN datos personales)
    FCM->>T: Notificación
    T->>API: GET /appointments/{id} (con token del dispositivo)
    T->>T: El dueño ve el detalle y Acepta / Reprograma / Rechaza
    T->>API: PATCH /appointments/{id}/status
    API-->>C: Confirmación (WhatsApp/SMS/correo — opcional)
```

| Función | Detalle |
|---------|---------|
| Bandeja | Lista de reservas: pendientes, confirmadas, hoy, mañana |
| Notificación | Sonido distintivo; con la app cerrada llega por FCM |
| Acciones rápidas | Aceptar / Rechazar desde la propia notificación |
| Agenda del día | Vista por estilista o empleado (`staff_schedules` ya existe) |
| Llegada | Marcar "llegó", "no se presentó" o "atendido" y, opcionalmente, cobrar con el módulo POS |
| Mensajes | Notas del cliente ("quiero corte y barba") dentro de la reserva |

**Seguridad de este módulo:**

- El endpoint público `POST /public/{slug}/bookings` es **el único endpoint sin login**. Necesita un rate limit fuerte por IP y por teléfono, captcha (Cloudflare Turnstile o hCaptcha), validación de que el horario existe y está libre, un tamaño máximo de notas y sanitización.
- El **push no lleva datos personales** (solo "Tienes 1 reserva nueva"); el detalle se pide con el token del dispositivo.
- Los clientes solo pueden ver o cancelar su propia reserva mediante un **enlace con token de un solo uso**, nunca con el ID de la cita.
- Ya tienes la vista `AgendarCliente.svelte` en `omniserv-servicios`: solo hay que conectarla a este endpoint.

#### Otros módulos que encajan con "algo físico"

| Módulo | Idea |
|--------|------|
| Recepción de taller | Fotos del equipo al recibirlo, firma del cliente en pantalla y etiqueta con QR (ya existe `RecepcionTaller.svelte`) |
| Pedidos / pick-up | El teléfono recibe los pedidos para recoger (`EncargoPickUp.svelte`) con el mismo mecanismo de push |
| Comandas de restaurante | Tablet en cocina como receptor de pedidos (`MenuRestaurante.svelte`) |

Los tres reutilizan el mismo patrón que el receptor de reservas (**endpoint público → cola → push → acción en el teléfono**), así que construir bien el módulo 3 deja resueltos los demás.

### 8.8 Qué se puede reusar del código actual

| Existe | Estado | Acción |
|--------|--------|--------|
| `omniserv-mobile` (pantallas Hoy, Cobrar, Agenda, Inventario, Clientes, Reportes) | Funcional, pero con sesión frágil | Reorganizar en carpetas por módulo y mostrar u ocultar según la licencia |
| `offline_service.dart` (cola en SharedPreferences) | Inseguro y limitado | Migrar a Drift + SQLCipher con outbox genérico |
| `POST /sync/batch` | Bueno (idempotente) | Endurecer (H5) y agregar tipos de evento |
| `GET /sync/catalog` | Bueno | Generalizar a `/sync/pull?since=` |
| Tickets ESC/POS en el backend | Bueno | Usar desde el teléfono para impresión Bluetooth |
| Pairing por código de 8 caracteres | Roto (M12) | Reemplazar por `/activation/redeem` |
| Claves `OMNI-*-2026` en el frontend | Inseguro (C4) | Reemplazar por códigos generados en el servidor |
| `GestorInventarioMovil.svelte` (maqueta web) | Buena referencia de UX | Usarla como diseño de referencia para Flutter |

### 8.9 Roadmap de la app móvil

| Fase | Duración estimada | Entregable |
|------|-------------------|------------|
| **M0: Base segura** | 1 semana | Fase 0 + Fase 1 de seguridad del backend; flavors dev/prod; secure storage; keystore de release |
| **M1: Activación** | 1 semana | Tabla `activation_codes`, `POST /activation/redeem`, licencia JWS, generación del código al pagar en `ArmaTuPlan`, pantalla de código/QR y pantalla de descarga |
| **M2: Núcleo offline** | 1 a 2 semanas | Drift + SQLCipher, outbox genérico, `/sync/pull`, empleados + PIN local, sync en segundo plano |
| **M3: Inventario** | 1 semana | Escáner, conteo cíclico, ajustes con motivo, recepción de órdenes de compra |
| **M4: POS móvil** | 1 semana | Carrito offline, turno, cobro, impresión Bluetooth, límites de descuento |
| **M5: Receptor de reservas** | 1 a 2 semanas | Endpoint público + captcha, FCM, bandeja, acciones rápidas y conexión con `AgendarCliente` |
| **M6: Piloto** | 2 semanas | 1 o 2 negocios reales (ej. una peluquería y una tienda), métricas de fallos de sync y ajustes |

**Orden sugerido:** M0 y M1 primero, porque sin ellas cualquier módulo nuevo hereda los problemas actuales. Después, **M5 antes que M4** si tu primer cliente objetivo es una peluquería, ya que es el módulo que más valor visible da ("me llegan las reservas al teléfono").

---

## 9. Checklist de seguridad para la app móvil

- [ ] Sin credenciales ni claves precargadas en builds de release
- [ ] Tokens, licencia y clave de la base de datos en `flutter_secure_storage`
- [ ] Base de datos local cifrada (SQLCipher); nada sensible en `SharedPreferences`
- [ ] `android:allowBackup="false"` (o reglas de backup que excluyan los datos)
- [ ] Solo HTTPS en release; sin CAs de usuario; pinning SPKI con pin de respaldo
- [ ] URL de la API fija por flavor (no editable en producción)
- [ ] Keystore de release propio, guardado fuera del repo y con respaldo
- [ ] Ofuscación en release: `flutter build apk --obfuscate --split-debug-info=...`
- [ ] PIN verificado localmente contra un hash, con bloqueo por intentos y sin fallback
- [ ] Licencia JWS verificada con clave pública embebida, con periodo de gracia offline
- [ ] Borrado remoto al desvincular el dispositivo
- [ ] Pantallas sensibles (arqueo, reportes) con `FLAG_SECURE` para evitar capturas
- [ ] Push sin datos personales
- [ ] Bloqueo automático tras inactividad (vuelve a pedir el PIN)
- [ ] Logs de release sin tokens ni datos de clientes

---

## 10. Anexo: tabla resumen de hallazgos

| ID | Severidad | Componente | Resumen |
|----|-----------|------------|---------|
| C1 | 🔴 Crítica | BD / API | La API usa un superusuario, así que la RLS se salta; `customer.upsert` permite escribir entre tenants |
| C2 | 🔴 Crítica | API auth | `/auth/pin/verify` es público y emite un JWT aceptado por toda la API |
| C3 | 🔴 Crítica | API auth | No se valida `aud`/`iss` en `AuthJWT` |
| C4 | 🔴 Crítica | Negocio | Módulos autoactivables y claves de plantilla fijas en el frontend |
| C5 | 🔴 Crítica | Infra | Producción sin TLS real |
| H1 | 🟠 Alta | API auth | Un admin se puede promover a owner |
| H2 | 🟠 Alta | API auth | El refresh ignora la suspensión del usuario |
| H3 | 🟠 Alta | API auth | MFA reseteable sin reautenticación, secreto en claro, sin límite de intentos |
| H4 | 🟠 Alta | Móvil | Cualquier PIN de 4 dígitos desbloquea |
| H5 | 🟠 Alta | POS / Sync | Cantidades y descuentos negativos o ilimitados; `device_id` sin verificar |
| H6 | 🟠 Alta | Varios | Credenciales fijas (seed, login móvil, migraciones) |
| H7 | 🟠 Alta | Móvil | Tokens y PII en claro, cleartext, CAs de usuario, firma debug |
| H8 | 🟠 Alta | API auth | Enumeración de usuarios por tiempo (hash dummy inválido) |
| M1 | 🟡 Media | API | Rate limit evadible y sin límites por cuenta |
| M2 | 🟡 Media | BD | `sslmode=disable` |
| M3 | 🟡 Media | Móvil | Pinning mal implementado |
| M4 | 🟡 Media | BD | El cifrado de PII no se usa |
| M5 | 🟡 Media | Tauri | CSP deshabilitada |
| M6 | 🟡 Media | API auth | Condición de carrera en la rotación del refresh |
| M7 | 🟡 Media | API | Errores internos expuestos |
| M8 | 🟡 Media | API | Posible nil pointer en el log del middleware |
| M9 | 🟡 Media | API auth | Login ambiguo con email repetido entre tenants |
| M10 | 🟡 Media | Infra | Healthcheck roto en distroless; sin `.dockerignore` |
| M11 | 🟡 Media | CI | Auditorías que nunca fallan; sin tests ni SAST |
| M12 | 🟡 Media | Móvil / API | Pairing móvil roto |

---

*Documento generado a partir de la revisión del repositorio en el commit `0d37a1c`. Conviene repetir la auditoría después de aplicar las fases 0 y 1, idealmente con pruebas dinámicas (por ejemplo, OWASP ZAP contra un entorno de staging y MobSF para el APK).*
