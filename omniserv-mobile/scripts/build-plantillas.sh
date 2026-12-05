#!/usr/bin/env bash
# APK de pruebas por plantilla (D.14), para instalar en el celular mientras no hay VPS.
#
#   API_BASE_URL=http://192.168.1.50:8080 bash omniserv-mobile/scripts/build-plantillas.sh [salon mostrador ...]
#
# - Sin argumentos compila todas: general, salon, mostrador, restaurante, inventario.
# - API_BASE_URL (opcional): IP de la PC con la API en la red Wi-Fi. Queda como dirección
#   inicial y se puede cambiar dentro de la app (en estos builds la URL es editable).
# - Modo "profile": rápido como release, pero acepta HTTP en la red local y la dirección
#   editable. NO es para clientes: a ellos se les entrega el release con HTTPS fijo
#   (scripts/build-release.sh) cuando haya dominio y VPS.
# - Solo arm64 (casi todos los teléfonos actuales) para que cada APK pese menos.
#
# - Cada app abre en su plantilla de la web, tal cual (D.16): se compila omniserv-web y su
#   dist/ se empaqueta en assets/web; "Mi negocio" lleva a la app con las funciones reales.
#   SIN_WEB=1 compila sin la web (la app abre directo en "Mi negocio").
#
# Las APK quedan en descargas/plantillas/ (fuera de git) con su SHA-256.
set -euo pipefail

todas=(general salon mostrador restaurante inventario)
if [ "$#" -gt 0 ]; then plantillas=("$@"); else plantillas=("${todas[@]}"); fi

for p in "${plantillas[@]}"; do
  case " ${todas[*]} " in *" $p "*) ;; *) echo "❌ Plantilla desconocida: $p (usa: ${todas[*]})"; exit 1;; esac
done

cd "$(dirname "$0")/.."
out="../descargas/plantillas"
mkdir -p "$out"

defines=()
# Llave pública de las licencias de activación. Si existe omniserv-api/keys/public.local.pem
# (derivada de la private.pem de esta computadora: openssl rsa -in private.pem -pubout),
# las apps verifican con ella; si no, usan la del repositorio.
llave="../omniserv-api/keys/public.local.pem"
if [ -z "${LICENSE_PUBKEY_B64:-}" ] && [ -f "$llave" ]; then
  LICENSE_PUBKEY_B64=$(base64 -w0 "$llave")
  echo "▶ Licencias: llave pública local ($llave)"
fi
if [ -n "${LICENSE_PUBKEY_B64:-}" ]; then
  defines+=(--dart-define=LICENSE_PUBKEY_B64="$LICENSE_PUBKEY_B64")
fi

if [ -z "${SIN_WEB:-}" ]; then
  echo "▶ Compilando la web para empaquetarla en las apps"
  (cd ../omniserv-web && pnpm build >/dev/null)
  find assets/web -type f ! -name .gitkeep -delete
  cp -r ../omniserv-web/dist/. assets/web/
  defines+=(--dart-define=WEB_PLANTILLA=true)
fi
if [ -n "${API_BASE_URL:-}" ]; then
  defines+=(--dart-define=API_BASE_URL="$API_BASE_URL")
fi

for p in "${plantillas[@]}"; do
  echo "▶ Compilando plantilla: $p"
  flutter build apk --profile --target-platform android-arm64 \
    --dart-define=PLANTILLA="$p" "${defines[@]}" -Pplantilla="$p"
  cp build/app/outputs/flutter-apk/app-profile.apk "$out/omniserv-$p.apk"
  (cd "$out" && sha256sum "omniserv-$p.apk" > "omniserv-$p.apk.sha256")
  echo "✅ $out/omniserv-$p.apk ($(du -h "$out/omniserv-$p.apk" | cut -f1))"
done

echo
echo "Listo. Pasa las APK al teléfono (cable, WhatsApp o Drive), ábrelas y permite"
echo "\"instalar apps desconocidas\". Cada plantilla se instala como una app aparte."
