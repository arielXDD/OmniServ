# Salida a producción: lista de pasos

Qué hacer, en orden, para que los clientes compren, reciban su acceso y descarguen las apps.
La estrategia (por qué VPS, respaldos, datos) está en `doc/distribucion-y-datos.md`.

En esta guía, `tudominio.com` es un ejemplo. El dominio real se escribe **solo** en estos lugares:

| Dónde | Variable | Ejemplo |
|-------|----------|---------|
| `.env` del servidor | `WEB_DOMAIN` (web pública, catálogo y "Mi cuenta") | `tudominio.com` |
| `.env` del servidor | `APP_DOMAIN` (punto de venta, panel `/plataforma` y API para las apps) | `app.tudominio.com` |
| Al compilar la web | `VITE_POS_URL`, `VITE_WEB_HOSTS` | `https://app.tudominio.com`, `tudominio.com` |
| Al compilar el APK | `API_BASE_URL` | `https://app.tudominio.com` |

## 1. Comprar dominio y servidor

- [ ] Dominio (.com o .mx) en cualquier registrador.
- [ ] VPS Ubuntu 24.04 con **4 GB de RAM** y 2 vCPU, con Docker instalado.
- [ ] En el DNS del dominio:
  - `A  @    → IP de la VPS`
  - `A  app  → IP de la VPS`
  - (para los dominios propios de los clientes) `A  sitios → IP de la VPS`

## 2. Correo (Resend o Brevo)

Sin correo no se pueden enviar los accesos ni los códigos de "Mi cuenta"; por eso `docker compose` no arranca si falta `SMTP_HOST`.

- [ ] Crea la cuenta, agrega `tudominio.com` y copia en el DNS los registros que te dé (SPF, DKIM y DMARC). Espera a que diga "verificado".
- [ ] Datos SMTP para el `.env`:

| | Resend | Brevo |
|---|---|---|
| `SMTP_HOST` | `smtp.resend.com` | `smtp-relay.brevo.com` |
| `SMTP_PORT` | `587` | `587` |
| `SMTP_USER` | `resend` | el usuario SMTP de tu cuenta |
| `SMTP_PASSWORD` | la API key | la clave SMTP |

- [ ] `SMTP_FROM=OmniServ <no-responder@tudominio.com>`

## 3. Configurar el servidor

```bash
git clone <repo> omniserv && cd omniserv
cp .env.example .env      # y llénalo; nunca lo subas al repositorio
make keys                 # claves de las sesiones y de las licencias de las apps
```

En `.env`, además de dominios y correo:

- [ ] `APP_ENV=production`
- [ ] Contraseñas largas y distintas: `DB_PASSWORD`, `DB_APP_PASSWORD`, `REDIS_PASSWORD`, `SUPERADMIN_PASSWORD`. Genera cada una con `openssl rand -base64 32`.
- [ ] `ACTIVATION_PEPPER` y `APP_ENCRYPT_KEY` con `openssl rand -base64 48`. **No los cambies después**: los códigos de activación ya emitidos dejarían de servir.
- [ ] `ACME_EMAIL` (avisos de Let's Encrypt).
- [ ] `SITES_DNS_IP` = IP de la VPS y `SITES_DNS_TARGET=sitios.tudominio.com` (lo que se les indica a los clientes con dominio propio).
- [ ] Mercado Pago: `MP_ACCESS_TOKEN` y `MP_WEBHOOK_SECRET` de producción. En el panel de Mercado Pago, la URL del webhook es `https://tudominio.com/api/v1/billing/webhook`.

Respalda fuera del servidor `.env`, `omniserv-api/keys/` y la keystore de Android (paso 6). Si se pierden, no se recuperan.

## 4. Compilar la web y el punto de venta

```bash
cd omniserv-web
VITE_POS_URL=https://app.tudominio.com VITE_WEB_HOSTS=tudominio.com,www.tudominio.com \
VITE_ANDROID_URL=/descargas/omniserv.apk VITE_WINDOWS_PLANTILLAS_URL=/descargas/windows pnpm build
cd ../omniserv-pos && VITE_WEB_URL=https://tudominio.com pnpm build
```

`VITE_WEB_URL` es a donde llevan "Arma tu plan" y "Plantillas" desde el POS; sin ella apuntan a `localhost`.

### Instaladores de Windows por plantilla (D.24)

En una PC con Windows (Rust y la CLI de Tauri, ver `omniserv-pos`):

```bash
cd omniserv-pos
node scripts/build-plantillas-windows.mjs --api https://app.tudominio.com --web https://tudominio.com
```

Deja `descargas/windows/OmniServ-<plantilla>-setup.exe` (salon, restaurante, mostrador, inventario). Cada uno abre la app de su plantilla y "Mi plan" lleva al negocio real. Copia `descargas/windows/` al servidor: con `VITE_WINDOWS_PLANTILLAS_URL=/descargas/windows` cada plantilla de la web descarga el suyo.

No hay instalador general (D.25): el sitio solo vende y entrega. Un plan con giro descarga la app de ese giro; uno armado a mano, la plantilla más cercana a sus servicios (con agenda, Salón; con inventario y sin caja, Inventario; si no, Mostrador), y el cliente puede elegir otra (por ejemplo, Restaurante) en la pantalla de entrega.

## 5. Arrancar

```bash
docker compose -f docker-compose.yml -f docker-compose.prod.yml up -d
make migrate
make provision     # contraseña del rol de la API y superadmin
```

- [ ] `https://tudominio.com` abre el catálogo con candado (Caddy saca el certificado solo).
- [ ] `https://app.tudominio.com/plataforma` deja entrar al superadmin.

## 6. App de Android (APK descargable)

Una sola vez, crea la keystore **fuera del repositorio** y guárdala con respaldo (ver `omniserv-mobile/RELEASE.md`):

```bash
keytool -genkeypair -v -keystore omniserv-release.jks -alias omniserv -keyalg RSA -keysize 4096 -validity 10000
```

Luego, en cada versión (sube `version:` en `omniserv-mobile/pubspec.yaml`):

```bash
API_BASE_URL=https://app.tudominio.com LICENSE_PUBKEY_FILE=omniserv-api/keys/public.pem \
  bash omniserv-mobile/scripts/build-release.sh apk
```

El script deja `descargas/omniserv.apk` y su SHA-256. Copia la carpeta `descargas/` al servidor; Caddy la publica en `https://tudominio.com/descargas/omniserv.apk` y "Mi cuenta" muestra el botón de descarga.

`LICENSE_PUBKEY_FILE` debe ser la `public.pem` **del servidor de producción**: con otra, la app rechaza las licencias.

## 7. Prueba final antes de vender

- [ ] Contratar un plan barato con una tarjeta real y reembolsarlo después: llega el correo de bienvenida.
- [ ] Entrar a "Mi cuenta" con el código que llega al correo.
- [ ] Descargar el APK en un Android, activarlo con el código del correo y vender sin internet; al volver la red, la venta aparece en el punto de venta.
- [ ] Publicar el sitio de un negocio y abrir `https://tudominio.com/?sitio=<slug>`.
- [ ] Respaldo diario de la base copiado fuera de la VPS (ver `doc/distribucion-y-datos.md`, sección 2).

## Lo que todavía no está

- Firma de los instaladores de Windows (D.5): sin ella Windows muestra "Windows protegió su PC" al instalar.
- Google Play (se decidió empezar con el APK).
- Cobro y alta automática de los dominios administrados (D.12).
