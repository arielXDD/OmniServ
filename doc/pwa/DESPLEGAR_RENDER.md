# Publicar la demo de la PWA: Render (servidor) + GitHub Pages (PWA)

Este documento responde a lo que pidió el profesor: una **URL de la app publicada**, un
**repositorio que se pueda revisar** y un **servidor en línea** para la ficha SSR (C5), la
sincronización (C8) y las notificaciones push (C10). El servidor va en el plan gratuito de
Render, como sugirió el profesor.

## Qué se publica

| Pieza | Dónde | URL |
| --- | --- | --- |
| PWA del POS (estática) | GitHub Pages | `https://arielxdd.github.io/OmniServ/` |
| Servidor: API + ficha SSR + push + base de datos | Render (Web Service gratuito, Docker) | `https://omniserv-wyag.onrender.com` |
| La misma PWA, servida por Render | Render | `https://omniserv-wyag.onrender.com/` |
| Ficha SSR del negocio demo | Render | `https://omniserv-wyag.onrender.com/ficha/demo-salon` |

**Cuenta demo:** `admin@demo.com` / `OmniServ2026!` (en el POS: "Entrar con mi contraseña").

### Cómo está armado el servidor (`deploy/render/`)

Un solo contenedor (`deploy/render/Dockerfile`, Blueprint en `render.yaml`) con PostgreSQL 16,
Redis, la API en Go y el servidor Node de la ficha SSR (`omniserv-pos/server/ssr.mjs`), que
también sirve la PWA y reenvía `/api` a la API.

- La base se crea **al construir la imagen** (`preparar-base.sh`): 31 migraciones, datos demo
  (`cmd/seed`) y el sitio publicado de `demo-salon` (`sitio-demo.sql`).
- Al arrancar (`arranque.sh`) se generan secretos nuevos: contraseñas de la base y de Redis,
  llaves JWT, llaves VAPID, pepper y llave de cifrado. La API corre en modo `production`, con
  el rol `omniserv_app` sin superusuario, así que la RLS se aplica. Solo se desactiva el MFA
  obligatorio (`MFA_REQUIRED_ROLES` vacío) para que se pueda entrar con la cuenta demo.

### Límites del plan gratuito (decirlo al presentar)

- **Se duerme tras 15 minutos sin uso.** La primera visita después tarda alrededor de 1 minuto
  en despertar. Antes de presentar, abran la URL de Render y esperen a que cargue.
- **Los datos vuelven a los de la demo cada vez que despierta o se redespliega.** Las ventas de
  prueba se pierden; para la demo no importa.
- **0.1 CPU:** iniciar sesión tarda unos 9 segundos, porque el hash de contraseñas (Argon2) es
  costoso a propósito. Es normal.
- **Push:** las llaves VAPID cambian en cada arranque. La PWA detecta el cambio y se vuelve a
  suscribir al activar las notificaciones en Ajustes, así que hay que activarlas en la misma
  sesión en que se prueban.

Probado en local con los mismos límites (`docker run --memory=512m --cpus=0.1`):

- arranca en ~40 s;
- usa ~90 MB de RAM;
- CORS: acepta `https://arielxdd.github.io` y rechaza otros orígenes;
- login de terminal, vinculación de terminal, catálogo y apertura de turno;
- `/sync/batch`: una venta se aplica una vez y su reenvío cuenta como duplicado;
- llave VAPID, ficha SSR, solicitud desde la ficha;
- la PWA: service worker activo, instalable, y el login entra al POS de "Demo Salon & Spa".

---

## 1. Lo que hace el dueño del repositorio (Ariel) en GitHub

Primero el paso A (Render necesita leer el repositorio). Los pasos B a E van **después** de que
Render dé su URL (sección 2).

**A. Hacer público el repositorio** (el profesor lo pidió y Render lo lee sin conectar cuentas).
`arielXDD/OmniServ` → **Settings** → **General** → hasta abajo, **Danger Zone** →
**Change repository visibility** → **Change to public** → confirmar.
Se revisó todo el historial: no hay contraseñas, tokens ni llaves privadas reales. Las únicas
`.pem` son llaves de prueba de `omniserv-mobile/test/fixtures` y la llave **pública** de JWT.

**B. Fusionar la rama.** **Pull requests** → **New pull request** → base `main` ← compare
`feat/pwa-completa` → **Create pull request** → **Merge pull request**.

**C. Activar Pages.** **Settings** → **Pages** (menú izquierdo, sección *Code and automation*)
→ **Build and deployment** → **Source: GitHub Actions**.

**D. Decirle a la PWA dónde está el servidor.** **Settings** → **Secrets and variables**
(sección *Security*) → **Actions** → pestaña **Variables** → **New repository variable**:

| Name | Value |
| --- | --- |
| `PWA_API_URL` | la URL de Render, sin `/` final (ej. `https://omniserv-pwa.onrender.com`) |

**E. Publicar.** **Actions** → **PWA en GitHub Pages** → **Run workflow** → rama `main` →
**Run workflow**. Al terminar (unos 2 min, palomita verde), la PWA queda en
`https://arielxdd.github.io/OmniServ/`.

## 2. Lo que hace el equipo en Render

1. Entrar a <https://render.com> → **Get Started** (pueden registrarse con su cuenta de GitHub o
   con correo; el plan gratuito no pide tarjeta).
2. **+ New** → **Web Service** → pestaña **Public Git Repository** → pegar
   `https://github.com/arielXDD/OmniServ` → **Connect**.
3. Llenar:

   | Campo | Valor |
   | --- | --- |
   | Name | `omniserv-pwa` (si está ocupado, otro: la URL cambia) |
   | Language | **Docker** |
   | Branch | `main` (o `feat/pwa-completa` si aún no se fusiona) |
   | Region | Oregon (US West) |
   | Instance Type | **Free** |
   | *Advanced* → Dockerfile Path | `./deploy/render/Dockerfile` |
   | *Advanced* → Docker Build Context Directory | `.` |
   | *Advanced* → Health Check Path | `/salud` |

   No hace falta agregar variables de entorno. El servidor ya permite
   `https://arielxdd.github.io` y enlaza la ficha con `https://arielxdd.github.io/OmniServ/`.
   Si el repositorio tiene otro dueño, agreguen las variables `CORS_EXTRA_ORIGINS` y
   `PWA_PUBLIC_URL` con esos valores.
4. **Deploy Web Service.** La primera construcción tarda de 5 a 10 minutos. Cuando en *Logs*
   aparezca `✅ Demo lista en https://…onrender.com`, copiar esa URL (arriba a la izquierda) y
   pasársela a Ariel para el paso D.

Comprobar:

- `https://omniserv-wyag.onrender.com/salud` muestra `ok`;
- `https://omniserv-wyag.onrender.com/ficha/demo-salon` muestra la ficha del salón;
- `https://omniserv-wyag.onrender.com/` abre el POS y deja entrar con la cuenta demo.

*Alternativa:* **+ New** → **Blueprint** con el repositorio lee `render.yaml` y llena todo solo
(Render pide conectar la cuenta de GitHub para esta opción).

## 3. Qué entregar al profesor

- **URL de la app publicada:** `https://arielxdd.github.io/OmniServ/`. Como respaldo con el mismo
  servidor: `https://omniserv-wyag.onrender.com/`.
- **Servidor:** `https://omniserv-wyag.onrender.com` (ficha SSR en `/ficha/demo-salon`).
- **Repositorio:** `https://github.com/arielXDD/OmniServ` (público).
- **Cuenta demo** y la nota de que el servidor gratuito tarda ~1 min en despertar.

## Problemas comunes

| Síntoma | Causa y solución |
| --- | --- |
| La PWA de Pages dice "Sin conexión con el servidor" | Render está dormido: abrir la URL de Render, esperar y reintentar. Revisar que `PWA_API_URL` no tenga `/` al final. |
| Error de CORS en la consola | El repositorio no es `arielXDD/OmniServ`: en Render agregar `CORS_EXTRA_ORIGINS=https://<usuario>.github.io` y redesplegar. |
| La construcción en Render falla en `pnpm install` | Revisar que la rama tenga `omniserv-pos/pnpm-lock.yaml` actualizado. |
| Las notificaciones no llegan después de un rato | Render se reinició y cambió la llave VAPID: en Ajustes, desactivar y volver a activar las notificaciones. |
| Las ventas de ayer no están | Es lo esperado: la demo vuelve a sus datos al despertar. |
