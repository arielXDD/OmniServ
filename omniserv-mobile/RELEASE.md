# Build de release de la app móvil

El build de release está endurecido (tarea F2.3 de `PROCESO_DE_RECONSTRUCCION.md`):

| Qué | Release | Debug |
|-----|---------|-------|
| Tráfico HTTP en claro | **Prohibido** (`network_security_config.xml` de `src/main`) | Permitido (API local en la red) |
| CAs instaladas por el usuario | **No se confía** en ellas | Sí (para inspeccionar tráfico) |
| URL del servidor | **Fija** (`API_BASE_URL`, solo `https://`), no se puede cambiar en la app | Editable |
| Clave pública de licencias | **Obligatoria** (`LICENSE_PUBKEY_B64`) | La de `omniserv-api/keys/public.pem` |
| Pinning TLS | **Solo raíces de Let's Encrypt** (ISRG X1, X2, YR, YE) en la misma conexión (`lib/config/tls_anchors.dart`) | Sin pinning (API local por HTTP o CA interna de Caddy); se prueba con `--dart-define=TLS_PINNING=true` |
| Respaldo de Android / transferencia a otro equipo | **Desactivado** (`allowBackup=false`, `data_extraction_rules.xml`) | Desactivado |
| Firma | **Keystore propia** del negocio; sin ella el build falla | Clave de debug |

Si un release se compila sin `API_BASE_URL` https o sin `LICENSE_PUBKEY_B64`, la app arranca en
una pantalla de error y no funciona (falla cerrado).

## 1. Crear la keystore (una sola vez)

```bash
keytool -genkeypair -v -keystore omniserv-release.jks -alias omniserv \
  -keyalg RSA -keysize 4096 -validity 10000
```

Guarda la keystore y sus contraseñas en un gestor de secretos y con respaldo: si se pierde, no se
pueden publicar actualizaciones de la app con la misma firma. **Nunca** la subas al repositorio
(`.gitignore` ya excluye `*.jks`, `*.keystore` y `key.properties`).

## 2. Configurar la firma

Crea `omniserv-mobile/android/key.properties` (no versionado):

```properties
storeFile=C:/ruta/segura/omniserv-release.jks
storePassword=...
keyAlias=omniserv
keyPassword=...
```

O, en CI, las variables `OMNISERV_KEYSTORE`, `OMNISERV_KEYSTORE_PASSWORD`, `OMNISERV_KEY_ALIAS` y
`OMNISERV_KEY_PASSWORD`.

## 3. Compilar

Desde la raíz del repositorio (Git Bash en Windows, o cualquier shell en Linux/macOS):

```bash
API_BASE_URL=https://api.tunegocio.com LICENSE_PUBKEY_FILE=/ruta/public.pem   bash omniserv-mobile/scripts/build-release.sh          # APK
# o "appbundle" para Google Play; con make: make mobile-release API_BASE_URL=... LICENSE_PUBKEY_FILE=...
```

El script se niega a compilar sin `API_BASE_URL` https o si `LICENSE_PUBKEY_FILE` no es una clave pública.

`LICENSE_PUBKEY_FILE` es la clave **pública** del servidor de producción (la que firma las licencias).
El comando compila con `--obfuscate` y guarda los símbolos en `build/symbols` (necesarios para leer
reportes de errores; no se publican).

## Pinning TLS (F2.4)

La app en release solo confía en las raíces de Let's Encrypt, que emite el certificado de la API
vía Caddy. **Si algún día el servidor usa otra CA**, primero publica una versión de la app que
también confíe en ella (agrégala en `lib/config/tls_anchors.dart` o compila con
`--dart-define=TLS_TRUST_ANCHORS_B64=$(base64 -w0 raices.pem)`), espera a que se actualicen los
teléfonos y recién después cambia el certificado. Si se hace al revés, la app deja de conectar.

Prueba contra internet: `OMNISERV_NET_TEST=1 flutter test test/tls_pinning_test.dart`.
