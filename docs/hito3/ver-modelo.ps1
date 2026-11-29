# Muestra con colores lo que dice el modelo mientras la vigilancia corre desde el panel (lee tracker.log; no cambia nada).
# La abre sola abrir-panel.ps1. Celeste = en reposo | verde = el modelo espera | MORADO = la regla da el retiro y el modelo no |
# rojo = el modelo dice retirado.
param([string]$Ruta)

if (-not $Ruta) { $Ruta = Join-Path $PSScriptRoot '..\..\object-presence-tracker\data\tracker.log' }
[Console]::OutputEncoding = New-Object System.Text.UTF8Encoding $false
$Host.UI.RawUI.WindowTitle = 'SafeMode - modelo en modo sombra'
$filtro = 'Modelo de verificacion|\[MODELO\]|marcado EN REPOSO|Duracion de captura|AVISO|BUILD FAILURE|\[ERROR\]|Exception'
$decodificador = [System.Text.Encoding]::UTF8.GetDecoder()
$resto = ''
# Empieza al final del registro que ya exista, para no mostrar la corrida anterior.
$posicion = 0
if (Test-Path $Ruta) { $posicion = (Get-Item $Ruta).Length }
Write-Host "Esperando: pulsa 'Iniciar vigilancia' en el panel." -ForegroundColor White

while ($true) {
    if (Test-Path $Ruta) {
        $archivo = [System.IO.File]::Open($Ruta, 'Open', 'Read', 'ReadWrite, Delete')
        try {
            if ($archivo.Length -lt $posicion) {
                # cada inicio desde el panel reemplaza el registro
                $posicion = 0; $resto = ''; $decodificador.Reset()
                Write-Host "--- vigilancia nueva ---" -ForegroundColor White
            }
            if ($archivo.Length -gt $posicion) {
                $archivo.Position = $posicion
                $bytes = New-Object byte[] ($archivo.Length - $posicion)
                $leidos = $archivo.Read($bytes, 0, $bytes.Length)
                $posicion += $leidos
                $letras = New-Object char[] ($leidos + 4)
                $cuantas = $decodificador.GetChars($bytes, 0, $leidos, $letras, 0)
                $lineas = ($resto + (New-Object string ($letras, 0, $cuantas))) -split "`n"
                $resto = $lineas[-1]
                for ($i = 0; $i -lt $lineas.Count - 1; $i++) {
                    $linea = $lineas[$i].TrimEnd("`r")
                    if ($linea -notmatch $filtro) { continue }
                    $color = 'Gray'
                    if ($linea -match 'marcado EN REPOSO') { $color = 'Cyan' }
                    elseif ($linea -match '\[MODELO\].*-> espera.*regla: REMOVE') { $color = 'Magenta' }
                    elseif ($linea -match '\[MODELO\].*-> RETIRADO') { $color = 'Red' }
                    elseif ($linea -match '\[MODELO\].*-> espera') { $color = 'Green' }
                    elseif ($linea -match 'AVISO|ERROR|FAILURE|Exception') { $color = 'Yellow' }
                    Write-Host $linea -ForegroundColor $color
                }
            }
        }
        finally { $archivo.Dispose() }
    }
    Start-Sleep -Milliseconds 400
}
