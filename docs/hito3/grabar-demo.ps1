# Demo del Hito 3 en modo sombra: decide la regla de siempre; el modelo solo opina por consola.
# Uso, desde la raiz del repo:
#   powershell -ExecutionPolicy Bypass -File docs\hito3\grabar-demo.ps1 ensayo    (45 s, muestra tambien cuantos objetos ve)
#   powershell -ExecutionPolicy Bypass -File docs\hito3\grabar-demo.ps1 delante   (150 s, tapar la mochila sin tocarla)
#   powershell -ExecutionPolicy Bypass -File docs\hito3\grabar-demo.ps1 retiro    (150 s, llevarse la mochila)
# Colores: celeste = en reposo | verde = el modelo espera | MORADO = la regla da el retiro y el modelo no | rojo = el modelo dice retirado.
param(
    [Parameter(Mandatory = $true)][ValidateSet('ensayo', 'delante', 'retiro')][string]$Toma
)

Set-Location (Join-Path $PSScriptRoot '..\..')

# Solo afecta a esta corrida: no borra las variables de usuario de Windows.
# Sin NVIDIA_API_KEY no sale ninguna cara; sin SAFEMODE_REMOVAL_LOG no se escribe nada en el dataset.
'NVIDIA_API_KEY', 'SAFEMODE_REMOVAL_LOG', 'SAFEMODE_SCENE', 'SAFEMODE_SESSION', 'SAFEMODE_LABEL', 'SAFEMODE_SCENARIO',
'SAFEMODE_REMOVAL_MODEL_FILE', 'SAFEMODE_FRAME_SOURCE', 'SAFEMODE_CAMERAS', 'SAFEMODE_MODEL', 'SAFEMODE_DETECTOR_THREADS',
'SAFEMODE_DB_URL' | ForEach-Object { Remove-Item "Env:$_" -ErrorAction SilentlyContinue }
$env:SAFEMODE_REMOVAL_MODEL = 'shadow'
# Tildes bien escritas y sin los WARNING de ONNX en pantalla.
$env:MAVEN_OPTS = '-Dstdout.encoding=UTF-8 --enable-native-access=ALL-UNNAMED'

$segundos = 150
$filtro = 'Modelo de verificacion|\[MODELO\]|marcado EN REPOSO|Duracion de captura|AVISO|BUILD FAILURE|\[ERROR\]|Exception'
if ($Toma -eq 'ensayo') {
    $segundos = 45
    $filtro += '|objeto\(s\)'
}
# Un archivo distinto por corrida: nunca se sobrescribe una toma anterior.
$log = "object-presence-tracker\data\demo-$Toma-$(Get-Date -Format 'HHmmss').log"

$codificacionAnterior = [Console]::OutputEncoding
[Console]::OutputEncoding = New-Object System.Text.UTF8Encoding $false
Clear-Host
Write-Host "Cargando los modelos... empieza a actuar cuando salga 'Duracion de captura'." -ForegroundColor White
try {
    mvn -pl object-presence-tracker exec:java "-Dexec.mainClass=com.safemode.presence.ObjectPresenceTrackerTest" "-Dexec.args=$segundos" |
        Where-Object { $_ -match $filtro } |
        ForEach-Object {
            $color = 'Gray'
            if ($_ -match 'marcado EN REPOSO') { $color = 'Cyan' }
            elseif ($_ -match '\[MODELO\].*-> espera.*regla: REMOVE') { $color = 'Magenta' }
            elseif ($_ -match '\[MODELO\].*-> RETIRADO') { $color = 'Red' }
            elseif ($_ -match '\[MODELO\].*-> espera') { $color = 'Green' }
            elseif ($_ -match 'AVISO|ERROR|FAILURE|Exception') { $color = 'Yellow' }
            Write-Host $_ -ForegroundColor $color
            Add-Content -Path $log -Value $_ -Encoding utf8
        }
}
finally {
    [Console]::OutputEncoding = $codificacionAnterior
}
Write-Host ""
Write-Host "Fin de la toma. Registro: $log" -ForegroundColor White
