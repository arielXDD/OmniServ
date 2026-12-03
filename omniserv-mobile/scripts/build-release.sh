#!/usr/bin/env bash
# Build de release firmado y endurecido de la app móvil (F2.3). Ver omniserv-mobile/RELEASE.md.
#
#   API_BASE_URL=https://api.tunegocio.com LICENSE_PUBKEY_FILE=/ruta/public.pem \
#     omniserv-mobile/scripts/build-release.sh [apk|appbundle]
set -euo pipefail

target="${1:-apk}"
case "$target" in apk|appbundle) ;; *) echo "❌ Uso: $0 [apk|appbundle]"; exit 1;; esac

if [ -z "${API_BASE_URL:-}" ]; then echo "❌ Falta API_BASE_URL (https://...)"; exit 1; fi
case "$API_BASE_URL" in https://*) ;; *) echo "❌ API_BASE_URL debe empezar con https://"; exit 1;; esac
if [ -z "${LICENSE_PUBKEY_FILE:-}" ] || [ ! -f "$LICENSE_PUBKEY_FILE" ]; then
  echo "❌ Falta LICENSE_PUBKEY_FILE (clave pública de producción que firma las licencias)"; exit 1
fi
if ! grep -q "BEGIN PUBLIC KEY" "$LICENSE_PUBKEY_FILE"; then
  echo "❌ LICENSE_PUBKEY_FILE no parece una clave pública PEM (¿pasaste la privada?)"; exit 1
fi

key_b64="$(base64 -w0 "$LICENSE_PUBKEY_FILE" 2>/dev/null || base64 "$LICENSE_PUBKEY_FILE" | tr -d '\n')"
cd "$(dirname "$0")/.."
flutter build "$target" --release --obfuscate --split-debug-info=build/symbols \
  --dart-define=API_BASE_URL="$API_BASE_URL" \
  --dart-define=LICENSE_PUBKEY_B64="$key_b64"

# APK descargable desde la web (D.8): Caddy sirve ../descargas en https://WEB_DOMAIN/descargas/.
if [ "$target" = "apk" ]; then
  out="../descargas"
  mkdir -p "$out"
  cp build/app/outputs/flutter-apk/app-release.apk "$out/omniserv.apk"
  (cd "$out" && sha256sum omniserv.apk > omniserv.apk.sha256)
  echo "✅ APK listo: descargas/omniserv.apk"
  echo "   SHA-256: $(cut -d' ' -f1 "$out/omniserv.apk.sha256")"
  echo "   Sube la carpeta descargas/ al servidor y compila la web con VITE_ANDROID_URL=/descargas/omniserv.apk"
fi
