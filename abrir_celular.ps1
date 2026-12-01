# Abre la app en una ventana de Edge con tamaño de celular (412 x 915, como un Android común).
# Espera a que Laravel responda en el puerto 8000 y luego abre la ventana.
#   Uso:  powershell -ExecutionPolicy Bypass -File app_movil/abrir_celular.ps1
param([string]$Url = 'http://localhost:8000/app/', [int]$Ancho = 412, [int]$Alto = 915)

$edge = @(
    "${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe",
    "$env:ProgramFiles\Microsoft\Edge\Application\msedge.exe"
) | Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $edge) { Write-Host 'No se encontró Microsoft Edge.'; exit 1 }

# Esperar al servidor (hasta 90 s)
for ($i = 0; $i -lt 180; $i++) {
    # 127.0.0.1 y no "localhost": PowerShell prueba primero IPv6 y Laravel solo escucha en IPv4
    try { Invoke-WebRequest 'http://127.0.0.1:8000/up' -UseBasicParsing -TimeoutSec 2 | Out-Null; break }
    catch { Start-Sleep -Milliseconds 500 }
}

# Perfil aparte para que la ventana respete el tamaño de celular
$perfil = Join-Path $env:LOCALAPPDATA 'ObraControl\edge-celular'
Start-Process $edge -ArgumentList @(
    "--app=$Url", "--window-size=$Ancho,$Alto", "--user-data-dir=$perfil",
    '--no-first-run', '--no-default-browser-check'
)
