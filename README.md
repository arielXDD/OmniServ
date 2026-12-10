<p align="center">
  <img src="doc/img/logo.png" alt="OmniServ" width="96" />
</p>

<h1 align="center">OmniServ</h1>

<p align="center">
  <strong>Punto de venta, agenda, clientes e inventario para pequeños negocios de servicios y comercio.</strong><br />
  Un solo sistema en el navegador, en el celular y en la computadora del mostrador, incluso sin internet.
</p>

<p align="center">
  <img alt="Go" src="https://img.shields.io/badge/API-Go_1.27-00ADD8?logo=go&logoColor=white" />
  <img alt="Svelte" src="https://img.shields.io/badge/Web-Svelte_5-FF3E00?logo=svelte&logoColor=white" />
  <img alt="Flutter" src="https://img.shields.io/badge/M%C3%B3vil-Flutter-02569B?logo=flutter&logoColor=white" />
  <img alt="Tauri" src="https://img.shields.io/badge/Escritorio-Tauri_2-24C8DB?logo=tauri&logoColor=white" />
  <img alt="PostgreSQL" src="https://img.shields.io/badge/PostgreSQL_16-RLS-4169E1?logo=postgresql&logoColor=white" />
  <img alt="Licencia" src="https://img.shields.io/badge/licencia-privada-lightgrey" />
</p>

<p align="center">
  <img src="doc/img/web-galeria.png" alt="Galería de plantillas de OmniServ" width="900" />
</p>

---

## Demo en línea (PWA)

| | |
| --- | --- |
| **App publicada (PWA del punto de venta)** | https://arielxdd.github.io/OmniServ/ |
| Servidor: API, ficha SSR, sincronización y push | https://omniserv-wyag.onrender.com |
| Ficha SSR del negocio demo | https://omniserv-wyag.onrender.com/ficha/demo-salon |
| Cuenta demo | `admin@demo.com` / `OmniServ2026!` (botón **Entrar con mi contraseña**) |
| Reporte final de la PWA (C1–C12) | [`doc/H15_Reporte_Final_PWA.pdf`](doc/H15_Reporte_Final_PWA.pdf) |

La PWA estática se publica en **GitHub Pages** con el workflow [`pwa-pages.yml`](.github/workflows/pwa-pages.yml). El servidor corre en **Render** (plan gratuito, [`deploy/render/`](deploy/render/)).

> El servidor gratuito se duerme tras 15 minutos sin uso: la primera visita tarda cerca de 1 minuto. Los datos de la demo vuelven a su estado inicial cada vez que despierta.

---

## Contenido

- [Demo en línea (PWA)](#demo-en-línea-pwa)
- [Qué es OmniServ](#qué-es-omniserv)
- [Capturas](#capturas)
- [Funcionalidades](#funcionalidades)
- [Arquitectura](#arquitectura)
- [Tecnologías](#tecnologías)
- [Estructura del repositorio](#estructura-del-repositorio)
- [Inicio rápido](#inicio-rápido)
- [Pruebas y calidad](#pruebas-y-calidad)
- [Seguridad](#seguridad)
- [API](#api)
- [Documentación](#documentación)
- [Estado del proyecto](#estado-del-proyecto)
- [Licencia](#licencia)

---

## Qué es OmniServ

OmniServ es una plataforma **multitenant** (un servidor atiende a muchos negocios con sus datos aislados) para estéticas, barberías, talleres, restaurantes, ferreterías, abarrotes y comercios afines. El negocio arma su plan con los módulos que necesita, elige una **plantilla** según su giro y empieza a trabajar:

| Superficie | Para quién | Qué hace |
| --- | --- | --- |
| **Web pública** | Clientes nuevos | Galería de 32 plantillas, "Arma tu plan", pago y cuenta del cliente |
| **POS y panel web** | Dueño, encargado, cajero | Caja, agenda, clientes, inventario, reportes, sitio web y ajustes |
| **App móvil** | Dueño y empleados | Cobro, agenda, corte de turno, comanda, ruta de reparto y QR de transferencia, con modo sin conexión |
| **Caja de escritorio** | Mostrador | El mismo POS empaquetado para Windows con base local |

---

## Capturas

<table>
  <tr>
    <td width="50%"><img src="doc/img/pos-inicio.png" alt="Operación de hoy" /><p align="center"><sub><b>Operación de hoy</b>: lo cobrado, la caja y los últimos tickets</sub></p></td>
    <td width="50%"><img src="doc/img/pos-transferencia-qr.png" alt="Cobro por transferencia con QR" /><p align="center"><sub><b>Cobro por transferencia</b>: QR con la CLABE y elección de cuenta</sub></p></td>
  </tr>
  <tr>
    <td><img src="doc/img/pos-caja.png" alt="Caja" /><p align="center"><sub><b>Caja</b>: catálogo, ticket y métodos de pago</sub></p></td>
    <td><img src="doc/img/pos-agenda.png" alt="Agenda" /><p align="center"><sub><b>Agenda</b>: citas por profesional y servicio</sub></p></td>
  </tr>
  <tr>
    <td><img src="doc/img/pos-reportes.png" alt="Reportes" /><p align="center"><sub><b>Reportes</b>: ventas del día y del mes, reimpresión y anulación auditada</sub></p></td>
    <td><img src="doc/img/pos-login.png" alt="Inicio de sesión" /><p align="center"><sub><b>Acceso</b>: inicio de sesión con MFA opcional</sub></p></td>
  </tr>
</table>

<p align="center">
  <img src="doc/img/movil-qr.png" alt="App móvil: QR de cobro" width="260" /><br />
  <sub><b>App móvil</b>: cuentas para recibir transferencias, mostradas como QR</sub>
</p>

---

## Funcionalidades

**Ventas y caja**
- Apertura y corte de turno con conteo por denominación y diferencia contra lo esperado.
- Cobro en efectivo, tarjeta o transferencia. El servidor recalcula precios e IVA y no confía en el total que manda el cliente.
- QR de cobro por transferencia: varias cuentas (CLABE y titular), generado en el dispositivo sin servicios externos.
- La anulación de tickets no borra la venta: queda registrada como un evento nuevo y auditado.

**Agenda y clientes**
- Citas por profesional y servicio, con estados agendada → confirmada → en atención → completada.
- "Agenda del personal" en el celular: siguiente cita, huecos libres y "el cliente ya llegó".
- Fichas de clientes con historial de compras y citas.

**Inventario y compras**
- Existencias, mínimos y alertas de stock bajo, ajustes y órdenes de compra a proveedores.

**Apps del negocio en el celular** (plantillas de giro)
- Corte de turno, agenda del personal, comanda de cocina y ruta de reparto.
- Manual de usuario que se abre la primera vez y se puede volver a ver en cualquier momento.
- Activación por código o QR: cada teléfono descarga solo los módulos contratados y trabaja **sin conexión** (base cifrada y cola de sincronización).

**Plataforma**
- Galería pública de plantillas, cotizador "Arma tu plan", pago y "Mi cuenta" con acceso por código al correo.
- Editor de sitios por bloques con dominio propio para cada negocio.
- Panel `/plataforma` para administrar negocios y suscripciones.

---

## Arquitectura

```mermaid
flowchart LR
  subgraph Clientes
    W[Web pública<br/>Svelte 5]
    P[POS y panel<br/>Svelte 5 · PWA]
    D[Caja de escritorio<br/>Tauri 2 · SQLite]
    M[App móvil<br/>Flutter · SQLCipher]
  end
  C[Caddy<br/>HTTPS automático]
  A[API · Go<br/>monolito modular]
  DB[(PostgreSQL 16<br/>Row Level Security)]
  R[(Redis 7<br/>límites y revocación)]

  W & P & D & M --> C --> A
  A --> DB
  A --> R
```

- **Monolito modular:** cada dominio (`pos`, `appointments`, `inventory`, `billing`, `sites`, `sync`…) vive en su paquete dentro de `omniserv-api/internal/modules`, con sus rutas y su servicio.
- **Aislamiento por negocio:** toda consulta corre dentro de `db.WithTenant(...)`, que fija `app.tenant_id` en la transacción. Las políticas RLS de PostgreSQL impiden leer datos de otro negocio aunque la consulta tenga un error.
- **Fuera de línea primero:** el celular y la caja de escritorio guardan cada operación en una cola local (*outbox*) y la envían al volver la red. El servidor detecta duplicados y conflictos.

---

## Tecnologías

| Capa | Tecnología |
| --- | --- |
| API | Go 1.27 · Echo v5 · pgx v5 · go-redis v9 · JWT RS256 · TOTP |
| Datos | PostgreSQL 16 con RLS · Redis 7 · migraciones SQL numeradas |
| Web y POS | Svelte 5 (runes) · TypeScript · Vite 7 · PWA |
| Escritorio | Tauri 2 (Rust) con SQLite local |
| Móvil | Flutter / Dart 3 · Provider · SQLCipher · almacenamiento seguro del sistema · pinning TLS |
| Infraestructura | Docker Compose · Caddy (Let's Encrypt) · GitHub Actions |

---

## Estructura del repositorio

```text
OmniServ/
├── omniserv-api/            API en Go
│   ├── cmd/                 api (servidor), provision (alta segura) y seed (datos demo)
│   ├── internal/modules/    activation · appointments · auth · billing · catalog · crm
│   │                        inventory · pos · reports · sites · sync · tenant
│   ├── internal/platform/   config, db (RLS), middleware, rate limit, logger, server
│   └── migrations/          migraciones SQL numeradas (NNN_nombre.up/down.sql)
├── omniserv-pos/            POS y panel (Svelte) + app de escritorio (src-tauri/)
├── omniserv-web/            web pública: galería, "Arma tu plan", pago y "Mi cuenta"
├── omniserv-servicios/      vistas en vivo de las plantillas (tienda, menú QR, agenda…)
├── omniserv-mobile/         app Flutter
│   └── lib/modules/         activation · agenda · crm · delivery · device · help
│                            inventory · kitchen · owner · payments · pos
├── doc/                     documentación técnica, capturas (img/) y entregables (academico/)
├── demo.ps1                 levanta todo para una demostración en vivo
├── docker-compose.yml       Postgres + Redis + migraciones (desarrollo)
├── docker-compose.prod.yml  ajustes de producción
└── Caddyfile                HTTPS y rutas de producción
```

---

## Inicio rápido

### Requisitos

Docker Desktop, Go 1.27+, Node 20+ con pnpm, y Flutter estable con Dart 3.12+ (solo para la app móvil).

### Opción A: demostración en un comando (Windows)

```powershell
copy .env.example .env      # una sola vez
.\demo.ps1                  # Docker, API, web y POS; imprime las direcciones
.\demo.ps1 -Apk             # además compila el APK de demostración
```

Si el celular está conectado por USB, `demo.ps1` lo enlaza solo a la API (`adb reverse`). Detalles y opciones por Wi-Fi o túnel en [`doc/demo-en-vivo.md`](doc/demo-en-vivo.md).

### Opción B: paso a paso

```bash
cp .env.example .env
docker compose up -d                       # PostgreSQL, Redis y migraciones

cd omniserv-api && go run ./cmd/api        # API en http://localhost:8080
cd omniserv-pos && pnpm i && pnpm dev      # POS y panel en http://localhost:5174
cd omniserv-web && pnpm i && pnpm dev      # web pública en http://localhost:5173
cd omniserv-mobile && flutter run          # app móvil (dispositivo o emulador)
```

**Usuario de demostración** (solo desarrollo local): `admin@demo.com` / `OmniServ2026!` (dueño). El superadministrador se crea con `make provision` a partir de las variables `SUPERADMIN_*` del `.env`.

---

## Pruebas y calidad

| Proyecto | Comando |
| --- | --- |
| API | `cd omniserv-api && go vet ./... && go test ./...` |
| POS / web | `pnpm check` (svelte-check y TypeScript) |
| Móvil | `cd omniserv-mobile && flutter analyze && flutter test` |
| Sistema completo | `node doc/pruebas/practica.mjs <salida> <correo_superadmin> <archivo_contraseña>`: casos de punta a punta contra la API local (ver [`doc/pruebas/`](doc/pruebas/README.md)) |

La integración continua (`.github/workflows/ci.yml`) ejecuta `go vet`, `govulncheck`, `svelte-check` y la auditoría de dependencias npm en cada *push* y *pull request* a `main`.

---

## Seguridad

- **RLS obligatorio** en PostgreSQL y consultas siempre parametrizadas.
- **JWT RS256** con *refresh tokens* rotativos (si se reutiliza uno robado, se revocan todas las sesiones), MFA por TOTP y límites de intentos en Redis.
- **Roles**: `owner`, `admin`, `cajero`, `tecnico` y `solo_agenda` por negocio, más `superadmin` de plataforma.
- **Dispositivos**: activación con código de un solo uso, licencia firmada que se verifica sin conexión, PIN por empleado, bloqueo por inactividad y borrado remoto.
- **Móvil**: tokens en el almacén seguro del sistema, base local cifrada y *pinning* TLS a las raíces de Let's Encrypt en los builds de producción.
- **Auditoría** solo de escritura (*append-only*) para caja, anulaciones y cambios sensibles.

Revisión completa y plan de corrección: [`doc/auditoria-seguridad-y-plan-movil.md`](doc/auditoria-seguridad-y-plan-movil.md).

---

## API

REST bajo `/api/v1`. Grupos principales:

| Ruta | Para qué |
| --- | --- |
| `/auth` | Inicio de sesión, *refresh*, MFA, PIN y sesiones |
| `/tenant` | Ajustes del negocio, datos fiscales y cuentas de cobro |
| `/pos` | Turnos, ventas, tickets y anulaciones |
| `/appointments` | Citas y cambios de estado |
| `/customers` | Clientes e historial |
| `/catalog` · `/inventory` | Catálogo, existencias, proveedores y órdenes de compra |
| `/reports` | Ventas del día y del mes |
| `/activation/codes` · `/device` · `/device/sync` | Alta de teléfonos, licencia, catálogo y sincronización |
| `/site` · `/cuenta` | Sitios publicados y cuenta del cliente final |
| `/platform/subscriptions` | Panel de plataforma (superadmin) |

---

## Documentación

| Documento | Contenido |
| --- | --- |
| [`PENDIENTES_GENERALES.md`](PENDIENTES_GENERALES.md) | Lista única de lo que falta |
| [`PROCESO_DE_RECONSTRUCCION.md`](PROCESO_DE_RECONSTRUCCION.md) | Plan por fases y bitácora de cada sesión |
| [`doc/salida-a-produccion.md`](doc/salida-a-produccion.md) | Lista de verificación para publicar en un servidor |
| [`doc/distribucion-y-datos.md`](doc/distribucion-y-datos.md) | Cómo se entregan las apps y dónde viven los datos |
| [`doc/demo-en-vivo.md`](doc/demo-en-vivo.md) | Demostración con la laptop como servidor |
| [`doc/recomendacion-stack-y-seguridad.md`](doc/recomendacion-stack-y-seguridad.md) | Decisiones de arquitectura |
| [`doc/H15_Reporte_Final_PWA.pdf`](doc/H15_Reporte_Final_PWA.pdf) | Reporte final de la PWA: correspondencia, plataformas, configuración, evidencia C1–C12, T01–T12, casos de prueba y commits |
| [`doc/pwa/DESPLEGAR_RENDER.md`](doc/pwa/DESPLEGAR_RENDER.md) | Publicar la demo: Render (servidor) + GitHub Pages (PWA) |
| [`doc/academico/`](doc/academico/) | Entregables académicos: presentación, canvas, calendario, pruebas |

---

## Estado del proyecto

En desarrollo activo. La API, el POS web, la web pública y la app móvil funcionan de punta a punta en local. Para operar con clientes reales faltan, sobre todo, el servidor (VPS) con dominio, la llave de firma de Android y las credenciales de Mercado Pago. Ver [`PENDIENTES_GENERALES.md`](PENDIENTES_GENERALES.md).

---

## Licencia

Software privado de OmniServ. Todos los derechos reservados. No se permite su copia, distribución ni uso comercial sin autorización por escrito.
