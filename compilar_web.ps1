# Compila la app (versión final, rápida) dentro de public/app de Laravel.
# Solo vuelve a compilar si cambió algo en lib/, assets/, web/ o pubspec.yaml;
# si no hay cambios termina al instante.
#   Uso:  powershell -ExecutionPolicy Bypass -File app_movil/compilar_web.ps1 [-Forzar]
param([switch]$Forzar)

$ErrorActionPreference = 'Stop'
$app     = $PSScriptRoot
$destino = Join-Path (Split-Path $app -Parent) 'public\app'
$marca   = Join-Path $destino 'main.dart.js'
$flutter = 'C:\Users\sotoy\flutter\bin\flutter.bat'
if (Get-Command flutter -ErrorAction SilentlyContinue) { $flutter = 'flutter' }

if (-not $Forzar -and (Test-Path $marca)) {
    $compilado = (Get-Item $marca).LastWriteTime
    $cambios = Get-ChildItem (Join-Path $app 'lib'), (Join-Path $app 'assets'), (Join-Path $app 'web') -Recurse -File |
        Where-Object { $_.LastWriteTime -gt $compilado }
    if (-not $cambios -and (Get-Item (Join-Path $app 'pubspec.yaml')).LastWriteTime -lt $compilado) {
        Write-Host 'App web al día: no hay cambios, no se recompila.'
        exit 0
    }
}

Write-Host 'Compilando la app web (tarda ~1 minuto, solo cuando hay cambios)...'
Push-Location $app
try {
    & $flutter build web --release --no-web-resources-cdn --base-href /app/ -o $destino
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
} finally { Pop-Location }
Write-Host 'Listo: http://localhost:8000/app/'
