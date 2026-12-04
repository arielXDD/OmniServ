# Demostración en vivo sin servidor (VPS)

Mientras no haya VPS, la laptop hace de servidor. Todo corre en ella y el celular se conecta por la misma red Wi-Fi.

## Una vez (preparación)

1. Compila el APK de demostración: `.\demo.ps1 -Apk` → queda en `descargas\omniserv-demo.apk`.
   Pásalo al celular (cable, Drive o WhatsApp) e instálalo (permite "orígenes desconocidos").
2. En PowerShell **como administrador**, abre los puertos en el firewall (redes privadas):
   ```powershell
   New-NetFirewallRule -DisplayName 'OmniServ demo' -Direction Inbound -Protocol TCP -LocalPort 8080,5173,5174 -Action Allow -Profile Private
   ```
   La red Wi-Fi de la laptop debe estar marcada como **privada** en Windows.

## El día de la demo

0. **Lo más confiable: el celular conectado por USB** (depuración USB activada). `demo.ps1` hace `adb reverse` y la app funciona con la dirección que trae (`localhost:8080`), sin Wi-Fi ni firewall.
1. Sin cable: conecta la laptop y el celular a la **misma red**. Lo más seguro es el **punto de acceso del celular**: el Wi-Fi de escuelas y oficinas suele aislar a los equipos entre sí.
2. Corre `.\demo.ps1`. Abre tres ventanas (API, Web y POS) e imprime la IP de la laptop.
3. Laptop: web pública en `http://localhost:5173` y POS/panel en `http://localhost:5174` (`admin@demo.com` / `OmniServ2026!`).
4. Celular: en la pantalla de inicio toca la dirección subrayada (`localhost:8080`) y escribe `IP-de-la-laptop:8080`.

Para apagar, cierra las tres ventanas y corre `docker compose down`.

## Si los equipos no se ven en la red

Corre `.\demo.ps1 -Tunel` (requiere `winget install --id Cloudflare.cloudflared` y conexión a internet). En la ventana "OmniServ Tunel" aparece una dirección `https://...trycloudflare.com`: escríbela en el celular como servidor. La dirección cambia cada vez que abres el túnel.

## Por qué es un APK aparte

El APK de demostración se compila en modo *profile*: va compilado y es rápido como el de release, pero permite cambiar la dirección del servidor, acepta HTTP en la red local (`android/app/src/profile/res/xml/network_security_config.xml`), no fija certificados y usa la clave de licencias de desarrollo. **No se entrega a clientes.** El APK real sigue siendo `scripts/build-release.sh`, con servidor HTTPS fijo, y necesita la VPS y la keystore.
