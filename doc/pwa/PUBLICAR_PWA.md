# Publicar y probar la PWA del POS (GitHub Pages + servidor)

> **2026-12-10:** el servidor de la demo va en Render (plan gratuito), como pidió el profesor. Pasos para Render y para el dueño del repositorio en GitHub: [`DESPLEGAR_RENDER.md`](DESPLEGAR_RENDER.md).

> **Decisión (2026-12-08):** el profesor indicó documentar por qué la PWA no puede funcionar completa solo en GitHub Pages: hace falta un **VPS** para la API, la base de datos, el SSR, la sincronización y el push. La justificación está en `doc/H14_Justificacion_Despliegue_PWA_VPS.docx` (y `.pdf`). Esta guía queda lista para cuando exista el VPS; el workflow de Pages es opcional.

Guía para el **dueño del repositorio** (`arielXDD/OmniServ`): solo quien administra el repo puede activar GitHub Pages y crear variables de Actions. Todo lo demás ya está en el código.

| Pieza | Dónde vive | Qué hace |
| ----- | ---------- | -------- |
| PWA del POS (CSR, service worker, manifest) | **GitHub Pages**: `https://arielxdd.github.io/OmniServ/` | App shell instalable, sin internet, cola de ventas, escáner, aviso de versión |
| API (`omniserv-api`) | Servidor propio (`docker-compose.prod.yml`) | Sesión, datos, **sincronización** (`/sync/batch`) y **push** (`/push/*`) |
| Ficha pública con SSR (`omniserv-pos/server/ssr.mjs`) | Servidor propio (Node, sin dependencias) | `/ficha/<slug>`: HTML desde el servidor e hidratado en el navegador |

GitHub Pages solo sirve archivos estáticos, por eso la API y el SSR van en el servidor (lo pide la rúbrica: "GitHub Pages + servidor para SSR, sincronización y push").

---

## 1. Activar GitHub Pages (una sola vez)

1. Fusionar a `main` la rama con este trabajo (`feat/pwa-completa`).
2. **Settings → Pages → Build and deployment → Source: `GitHub Actions`.**
3. **Settings → Secrets and variables → Actions → pestaña _Variables_ → New repository variable:**

   | Variable | Valor | ¿Obligatoria? |
   | -------- | ----- | ------------- |
   | `PWA_API_URL` | URL **https** de la API, sin `/api/v1` (ej. `https://app.tudominio.com`) | Para iniciar sesión, sí. Sin ella la PWA se publica igual (instalable y sin internet), pero no puede entrar |
   | `PWA_BASE` | Ruta base. Por defecto `/<nombre-del-repo>/` = `/OmniServ/` | No. Solo si usan dominio propio (`/`) |

4. **Actions → "PWA en GitHub Pages" → Run workflow** (rama `main`).
   Después se vuelve a publicar sola en cada push a `main` que toque `omniserv-pos/`.

El workflow (`.github/workflows/pwa-pages.yml`) hace, en orden:
`pnpm install` → `pnpm check` (tipos) → **`pnpm test`** (pruebas de la PWA) → `vite build --base /OmniServ/` con `VITE_API_URL` y `VITE_SESION_TERMINAL=1` → genera `sw.js` → copia `index.html` a `404.html` (rutas directas como `/OmniServ/plataforma`) → publica.

La URL publicada aparece en el resumen del job **Publicar** y en Settings → Pages.

## 2. Preparar la API para la PWA publicada

En el `.env` del servidor (plantilla en `.env.example`, sección "PWA"):

```bash
# Orígenes que pueden llamar a la API: la PWA en Pages y, si lo usan, el servidor SSR.
# Solo https exacto (sin ruta ni comodines); los demás se ignoran.
CORS_EXTRA_ORIGINS=https://arielxdd.github.io,https://ficha.tudominio.com

# Notificaciones push (C10). Generar una vez:
#   cd omniserv-api && go run ./cmd/vapid
VAPID_PUBLIC_KEY=...
VAPID_PRIVATE_KEY=...        # secreto: nunca al repositorio
VAPID_SUBJECT=mailto:soporte@tudominio.com
# A dónde lleva la notificación al tocarla:
PWA_PUBLIC_URL=https://arielxdd.github.io/OmniServ/
```

Después: `docker compose -f docker-compose.yml -f docker-compose.prod.yml up -d --build api` (la migración `031_push_suscripciones` corre con el resto).

- Sin las llaves VAPID la API arranca igual y `/push/*` responde 503 ("las notificaciones no están configuradas").
- **Sesión desde otro dominio:** el build de Pages usa `VITE_SESION_TERMINAL=1`. Pide sesión con audiencia `pos`, manda el token `Bearer` y guarda el refresh en el navegador (igual que la app de escritorio). Así no depende de cookies de terceros, que Safari y Chrome bloquean. Servida desde el mismo dominio de la API (Caddy), la web sigue con la cookie HttpOnly.

## 3. Servidor SSR de la ficha pública (C5)

En el servidor, con Node 22+:

```bash
cd omniserv-pos
pnpm install --frozen-lockfile
pnpm build            # base "/": cliente que hidrata la ficha (dist/.vite/manifest.json)
pnpm build:ssr        # dist-ssr/: render en el servidor
API_URL=https://app.tudominio.com \
PWA_URL=https://arielxdd.github.io/OmniServ/ \
PORT=8090 node server/ssr.mjs
```

- Rutas: `GET /ficha/<slug>` (HTML renderizado), `/assets/*`, `/salud`.
- Pónganlo detrás de Caddy con https (por ejemplo, `ficha.tudominio.com { reverse_proxy localhost:8090 }`) y agreguen ese origen a `CORS_EXTRA_ORIGINS`, porque el formulario de contacto de la ficha llama a la API.
- Prueba: `curl https://ficha.tudominio.com/ficha/<slug-publicado>` debe traer el nombre del negocio en el HTML (sin JavaScript).

## 4. Cómo probar cada característica (C1–C12)

Usen Chrome o Edge (Android/escritorio). En iPhone, Safari → Compartir → **Agregar a inicio**. Las herramientas están en DevTools → **Application**.

| C | Característica | Dónde está en el proyecto | Cómo se prueba |
| - | -------------- | ------------------------- | -------------- |
| C1 | App shell y repositorio | `omniserv-pos/` (Svelte 5 + Vite), `index.html` + `src/App.svelte` | Abrir la URL de Pages; el shell carga antes que los datos |
| C2 | Manifiesto instalable | `public/manifest.webmanifest` (standalone, íconos 192/512 normal y maskable, `background_color` = `--bg-main`) | Application → Manifest sin errores; Lighthouse → "Installable" |
| C3 | Service worker y offline | `scripts/sw.mjs` → `dist/sw.js` (precarga del shell) | Application → Service workers "activated"; Network → Offline → recargar: abre igual |
| C4 | Estrategias de caché | `sw.js`: Cache First `/assets`, SWR fuentes y estáticos, Network First (4 s) para `/sync/catalog`, `/tenant`, `/appointments`, `/customers`, `/inventory` y el sitio público | Application → Cache storage: `omniserv-pos-<versión>`, `-runtime`, `-datos`; al cerrar sesión `-datos` se borra |
| C5 | CSR + ficha SSR hidratada | Vistas CSR en `src/views/*`; ficha en `src/ssr/*` + `server/ssr.mjs` | Ver código fuente de `/ficha/<slug>` (HTML completo); "Ver horario" funciona = hidratada (`data-hidratada="si"`) |
| C6 | Splash y Home con botón de instalación | `src/lib/Splash.svelte`, `src/lib/BotonInstalar.svelte` (inicio de sesión e Inicio) | Abrir: splash con el color del manifiesto; botón **Instalar app** → diálogo del navegador; en iPhone muestra las instrucciones |
| C7 | IndexedDB y localStorage | `src/lib/idb.ts` (`omniserv-pwa`: `outbox`, `kv`); preferencias y sesión en localStorage | Application → IndexedDB / Local storage |
| C8 | Background Sync sin duplicados | `src/lib/outbox.ts` (tag `omniserv-outbox`) + `sync` en `sw.js`; la API deduplica por `event_id` + hash | Offline → vender → cerrar la pestaña → volver a tener red: la venta llega **una vez** (Application → Background sync registra el evento) |
| C9 | Aviso de versión nueva | `src/lib/pwa.svelte.ts` + `src/lib/AvisoVersion.svelte` (sin `skipWaiting` automático) | Publicar un cambio; con la app abierta aparece "Hay una versión nueva · Actualizar" |
| C10 | Push con título y texto del proyecto | API `internal/modules/push`, `internal/platform/webpush`; PWA `src/lib/push.ts`, Ajustes → **Notificaciones** | Activar → **Enviar prueba** ("OmniServ · <negocio>"); otra prueba: mandar una solicitud desde el sitio publicado → llega "Nueva solicitud en tu sitio" |
| C11 | Elemento físico con alternativa | Cámara (`getUserMedia` + `BarcodeDetector`) en `src/lib/EscanerCodigo.svelte`, botón **Escanear** en Vender | Permitir: lee el código y agrega el producto. Negar el permiso (o Safari/Firefox sin `BarcodeDetector`): aparece el campo para escribir el código |
| C12 | Pruebas y publicación | `omniserv-pos/test/pwa.test.mjs` (`pnpm test`), `webpush_test.go`, `config_test.go`; workflow de Pages | Actions → job "Revisar, probar y compilar" en verde; URL de Pages funcionando |

### Lista anti-fallas T01–T12

La guía "Actividad Fallas" no está en el repositorio. Antes de entregar, crucen cada falla T01–T12 con la tabla de arriba y anoten la evidencia. Ya están cubiertas las fallas típicas:
- `start_url`/`scope` absolutos rompen el subdirectorio de Pages: son relativos y una prueba lo revisa.
- `skipWaiting` automático: no lo hay y una prueba lo revisa.
- Caché de POST o de datos de otra sesión: solo se cachean GET y `-datos` se borra al cerrar sesión.
- Ventas duplicadas al sincronizar: `event_id` fijo y deduplicación en la API.
- Sin alternativa al negar la cámara.
- Íconos que faltan: una prueba los revisa.
- Splash con otro color: una prueba lo revisa.
- Push desde el cliente sin servidor: el push lo manda la API con VAPID.

### Commits por fase

| Fase | Commit |
| ---- | ------ |
| Base PWA (manifest, SW, offline) | `b32884b` |
| PWA.1 Splash e instalación (C2, C6) | `e6b8c14` |
| PWA.2 IndexedDB + Background Sync (C7, C8) | `ef83332` |
| PWA.3 Network First (C4) | `d307fc2` |
| PWA.4 Aviso de versión (C9) | `0d7d68f` |
| PWA.5 Cámara con alternativa (C11) | `22b4f42` |
| PWA.6 Ficha SSR hidratada (C5) | `1f1b049` |
| PWA.7 Push (C10) | `e16b585` |
| PWA.8 Pages, pruebas y esta guía (C12) | `git log --grep "PWA.8"` |

## 5. Probar en local antes de publicar

```bash
cd omniserv-pos
pnpm test                                    # pruebas de la PWA
VITE_API_URL=https://app.tudominio.com VITE_SESION_TERMINAL=1 \
  pnpm exec vite build --base /OmniServ/ && node scripts/sw.mjs
```

Sirvan `dist/` bajo `/OmniServ/` (por ejemplo, con cualquier servidor estático que monte la carpeta en esa ruta) y abran `http://localhost:<puerto>/OmniServ/`. `localhost` cuenta como origen seguro, así que el service worker funciona sin https. En Git Bash de Windows antepongan `MSYS_NO_PATHCONV=1` para que no convierta `/OmniServ/` en una ruta de disco.

## 6. Problemas comunes

| Síntoma | Causa | Solución |
| ------- | ----- | -------- |
| El job "Publicar" falla con "Pages not enabled" | Pages no está en modo GitHub Actions | Paso 1.2 |
| `PWA_API_URL inválida` | La URL no es https | Una PWA en https no puede llamar a una API http |
| Al entrar: "Failed to fetch" / error de CORS | Falta el origen de Pages en la API | `CORS_EXTRA_ORIGINS=https://arielxdd.github.io` y reiniciar la API |
| Notificaciones: "no están configuradas" | Faltan las llaves VAPID | Paso 2 |
| Notificaciones: "ya recibe avisos de otro negocio" | Ese navegador está suscrito con otra cuenta | Desactivarlas en la otra cuenta o borrar los datos del sitio |
| Una página en blanco tras publicar | El navegador tiene el SW viejo | Aparece el aviso de versión; o Application → Service workers → Update |
