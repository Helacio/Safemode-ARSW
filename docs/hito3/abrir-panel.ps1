# Abre el panel de SafeMode en este computador con el modelo en modo sombra. La terminal solo sirve para arrancarlo:
# despues todo se hace en http://localhost:8080 (iniciar vigilancia, compartir la ventana de la camara, alertas, reporte).
# Uso, desde la raiz del repo:   powershell -ExecutionPolicy Bypass -File docs\hito3\abrir-panel.ps1
# Antes (una sola vez): poner SAFEMODE_GOOGLE_CLIENT_ID y SAFEMODE_ALLOWED_EMAILS en el archivo .env (no se sube a git).
# Para apagarlo: Ctrl+C en esta ventana (tambien detiene la vigilancia).
param(
    [switch]$Telegram,     # por defecto NO se mandan avisos por Telegram
    [switch]$SinVentanaModelo
)

Set-Location (Join-Path $PSScriptRoot '..\..')

foreach ($nombre in 'SAFEMODE_GOOGLE_CLIENT_ID', 'SAFEMODE_ALLOWED_EMAILS') {
    if (-not [Environment]::GetEnvironmentVariable($nombre)) {
        $linea = Get-Content .env -ErrorAction SilentlyContinue | Where-Object { $_ -match "^\s*$nombre\s*=" } | Select-Object -First 1
        if ($linea) { Set-Item "Env:$nombre" (($linea -split '=', 2)[1].Trim().Trim('"')) }
    }
    $valor = [Environment]::GetEnvironmentVariable($nombre)
    if (-not $valor -or $valor -match 'PENDIENTE') {
        Write-Host "Falta $nombre en el archivo .env de la raiz del repo: el panel no arranca sin el login de Google." -ForegroundColor Yellow
        return   # no 'exit': cerraria la ventana antes de poder leer el mensaje
    }
}

if (Get-NetTCPConnection -State Listen -LocalPort 8080, 8090 -ErrorAction SilentlyContinue) {
    Write-Host "Los puertos 8080 u 8090 estan ocupados: cierra el otro panel (o los contenedores de Docker) y repite." -ForegroundColor Yellow
    return
}

# Solo afecta a este arranque (no borra las variables de usuario de Windows). El tracker que lanza el boton hereda lo que quede aqui.
# SAFEMODE_BIND_HOST se quita para que el panel escuche solo en este computador y ofrezca el boton "Iniciar vigilancia".
'NVIDIA_API_KEY', 'SAFEMODE_REMOVAL_LOG', 'SAFEMODE_SCENE', 'SAFEMODE_SESSION', 'SAFEMODE_LABEL', 'SAFEMODE_SCENARIO',
'SAFEMODE_REMOVAL_MODEL_FILE', 'SAFEMODE_MODEL', 'SAFEMODE_DETECTOR_THREADS', 'SAFEMODE_DB_URL', 'SAFEMODE_BIND_HOST',
'SAFEMODE_PUBLIC_HOST', 'SAFEMODE_SESSION_STORE', 'SAFEMODE_COLLAB_URL' |
    ForEach-Object { Remove-Item "Env:$_" -ErrorAction SilentlyContinue }
if (-not $Telegram) {
    Remove-Item Env:SAFEMODE_TELEGRAM_BOT_TOKEN, Env:SAFEMODE_TELEGRAM_CHAT_IDS -ErrorAction SilentlyContinue
}
$env:SAFEMODE_REMOVAL_MODEL = 'shadow'
$env:MAVEN_OPTS = '-Dstdout.encoding=UTF-8 --enable-native-access=ALL-UNNAMED'

Write-Host "Preparando (compila lo necesario)..."
mvn -q -pl realtime-gateway -am install -DskipTests
if ($LASTEXITCODE -ne 0) {
    Write-Host "No compilo. Si menciona 'class file for Alert not found': mvn -pl realtime-gateway clean, y repite." -ForegroundColor Yellow
    return
}

if (-not $SinVentanaModelo) {
    Start-Process powershell -ArgumentList '-NoExit', '-ExecutionPolicy', 'Bypass', '-File', "`"$(Join-Path $PSScriptRoot 'ver-modelo.ps1')`""
}
Write-Host "Cuando diga 'Escuchando', abre http://localhost:8080" -ForegroundColor Cyan
mvn -q -pl realtime-gateway exec:java "-Dexec.mainClass=com.safemode.gateway.GatewayRunner" "-Dexec.args=0"
