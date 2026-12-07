# ─── Demostración en vivo sin servidor (VPS) ──────────────────────────────────
# La laptop hace de servidor: levanta Postgres + Redis, la API, la web y el POS, y los
# deja visibles en la red local para que el celular (y otras PCs) se conecten.
#
#   .\demo.ps1          arranca todo
#   .\demo.ps1 -Apk     además compila el APK de demostración (descargas\omniserv-demo.apk)
#   .\demo.ps1 -Tunel   además abre un túnel HTTPS público (cloudflared) a la API, por si
#                       la red del lugar no deja que los equipos se vean entre sí
#   .\demo.ps1 -Presentacion
#                       en lugar de los servidores de desarrollo compila la web y el POS como en
#                       producción y los sirve en una sola dirección (http://localhost:5173):
#                       sitio en /, POS instalable en /negocio/, .exe en /descargas. Con -Tunel
#                       el túnel apunta a esa dirección, para abrirla en el celular por HTTPS.
#
# Ver doc/demo-en-vivo.md. No usar para clientes reales: es solo para presentar.
param([switch]$Apk, [switch]$Tunel, [switch]$Presentacion)
# Sin 'Stop': en PowerShell 5.1 convierte la salida de error de docker en excepción; se revisa $LASTEXITCODE.
$root = $PSScriptRoot

function Wait-Url($url, $segundos) {
  for ($i = 0; $i -lt $segundos; $i++) {
    try { Invoke-WebRequest $url -UseBasicParsing -TimeoutSec 2 | Out-Null; return $true } catch { Start-Sleep 1 }
  }
  return $false
}

function Start-Window($titulo, $carpeta, $comando) {
  Start-Process powershell -WorkingDirectory (Join-Path $root $carpeta) `
    -ArgumentList '-NoExit', '-Command', "`$Host.UI.RawUI.WindowTitle='$titulo'; $comando"
}

# 1. Docker (Postgres + Redis + migraciones)
docker info *> $null
if ($LASTEXITCODE -ne 0) {
  Write-Host 'Iniciando Docker Desktop...'
  Start-Process 'C:\Program Files\Docker\Docker\Docker Desktop.exe'
  for ($i = 0; $i -lt 90; $i++) { Start-Sleep 2; docker info *> $null; if ($LASTEXITCODE -eq 0) { break } }
  if ($LASTEXITCODE -ne 0) { throw 'Docker no arrancó. Ábrelo a mano y vuelve a correr el script.' }
}
docker compose -f (Join-Path $root 'docker-compose.yml') up -d
if ($LASTEXITCODE -ne 0) { throw 'docker compose falló.' }

# 2. API, web pública y POS, cada uno en su ventana (ciérralas para apagar la demo)
if (-not (Wait-Url 'http://localhost:8080/health' 1)) { Start-Window 'OmniServ API' 'omniserv-api' 'go run ./cmd/api' }
if ($Presentacion) {
  # D.30: una sola dirección como en producción (requiere cerrar antes cualquier "pnpm dev" en 5173).
  Push-Location (Join-Path $root 'omniserv-web')
  try {
    node scripts/presentacion.mjs
    if ($LASTEXITCODE -ne 0) { throw 'Falló la compilación del modo presentación.' }
  } finally { Pop-Location }
  if (-not (Wait-Url 'http://localhost:5173' 1)) { Start-Window 'OmniServ Presentacion' 'omniserv-web' 'pnpm preview --host' }
} else {
  if (-not (Wait-Url 'http://localhost:5173' 1)) { Start-Window 'OmniServ Web' 'omniserv-web' 'pnpm dev --host' }
  if (-not (Wait-Url 'http://localhost:5174' 1)) { Start-Window 'OmniServ POS' 'omniserv-pos' 'pnpm dev --host' }
}

Write-Host 'Esperando a la API...'
if (-not (Wait-Url 'http://localhost:8080/health' 120)) { throw 'La API no respondió en 2 minutos: revisa la ventana "OmniServ API".' }

# 3. APK de demostración (modo profile: compilado y rápido, pero acepta la IP de la laptop por HTTP)
if ($Apk) {
  Push-Location (Join-Path $root 'omniserv-mobile')
  try {
    flutter build apk --profile
    if ($LASTEXITCODE -ne 0) { throw 'Falló la compilación del APK.' }
    Copy-Item 'build\app\outputs\flutter-apk\app-profile.apk' (Join-Path $root 'descargas\omniserv-demo.apk') -Force
  } finally { Pop-Location }
}

# 4. Celular conectado por USB: su localhost:8080 llega a la laptop sin Wi-Fi ni firewall
$adb = Join-Path $env:LOCALAPPDATA 'Android\Sdk\platform-tools\adb.exe'
$usb = $false
if (Test-Path $adb) {
  & $adb reverse tcp:8080 tcp:8080 *> $null
  $usb = ($LASTEXITCODE -eq 0)
}

# 5. Túnel HTTPS opcional (dirección nueva en cada arranque)
if ($Tunel) {
  if (Get-Command cloudflared -ErrorAction SilentlyContinue) {
    $destino = if ($Presentacion) { 'http://localhost:5173' } else { 'http://localhost:8080' }
    Start-Window 'OmniServ Tunel' '.' "cloudflared tunnel --url $destino"
    Write-Host 'Túnel abierto: copia la dirección https://....trycloudflare.com de la ventana "OmniServ Tunel".'
  } else {
    Write-Host 'Falta cloudflared. Instálalo con: winget install --id Cloudflare.cloudflared' -ForegroundColor Yellow
  }
}

# 6. Resumen
# La interfaz de la ruta por defecto con menor métrica (evita VPN como Radmin o Hamachi).
$ruta = Get-NetRoute -DestinationPrefix 0.0.0.0/0 |
  Sort-Object { $_.RouteMetric + (Get-NetIPInterface -InterfaceIndex $_.ifIndex -AddressFamily IPv4).InterfaceMetric } |
  Select-Object -First 1
$ip = (Get-NetIPAddress -InterfaceIndex $ruta.ifIndex -AddressFamily IPv4 | Select-Object -First 1).IPAddress
if (-not (Get-NetFirewallRule -DisplayName 'OmniServ demo' -ErrorAction SilentlyContinue)) {
  Write-Host ''
  Write-Host 'El firewall de Windows puede bloquear al celular. Una sola vez, en PowerShell como administrador:' -ForegroundColor Yellow
  Write-Host "  New-NetFirewallRule -DisplayName 'OmniServ demo' -Direction Inbound -Protocol TCP -LocalPort 8080,5173,5174 -Action Allow -Profile Private" -ForegroundColor Yellow
  Write-Host '  y marca la red Wi-Fi como privada: Configuración > Red e Internet > Wi-Fi > (tu red) > Red privada.' -ForegroundColor Yellow
}
Write-Host ''
Write-Host '=== OmniServ listo para la demostración ===' -ForegroundColor Green
Write-Host "  Web pública : http://localhost:5173   (otros equipos: http://${ip}:5173)"
if ($Presentacion) {
  Write-Host "  POS / panel : http://localhost:5173/negocio/   (otros equipos: http://${ip}:5173/negocio/)"
} else {
  Write-Host "  POS / panel : http://localhost:5174   (otros equipos: http://${ip}:5174)"
}
if ($usb) { Write-Host '  App móvil   : celular por USB listo, déjalo en http://localhost:8080' -ForegroundColor Green }
Write-Host "  App por Wi-Fi: toca la dirección subrayada (localhost:8080) y escribe  ${ip}:8080"
Write-Host '  Usuario demo: admin@demo.com / OmniServ2026!'
if (Test-Path (Join-Path $root 'descargas\omniserv-demo.apk')) {
  Write-Host "  APK         : descargas\omniserv-demo.apk (pásalo al celular por cable, Drive o WhatsApp)"
}
