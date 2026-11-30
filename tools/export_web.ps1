<#
.SYNOPSIS
  Exporta BigGame a Web en build/web/ (preset "Web") y arma el zip para itch.io.

.DESCRIPTION
  Antes de exportar revisa las licencias (node tools/arte/importar.js --check): si algún asset del juego
  no tiene crédito o tiene la licencia "sin confirmar" en docs/arte-licencias.csv, no se exporta.

  Godot: $env:GODOT, si no C:\Godot, si no el de Descargas (tools/find_godot.ps1).
  Necesita los export templates de la misma versión.

  Para probar el resultado:  node tools/serve_web.mjs

.EXAMPLE
  powershell -File tools/export_web.ps1
  powershell -File tools/export_web.ps1 -DebugBuild
  powershell -File tools/export_web.ps1 -Final   (versión final: falla si queda algún archivo PROVISORIO)
#>
param(
    [string]$Godot = $(& (Join-Path $PSScriptRoot "find_godot.ps1")),
    [switch]$DebugBuild,
    # Versión final (tienda): además de las licencias, exige que no quede nada PROVISORIO (imágenes generadas, voces TTS).
    [switch]$Final
)

$ErrorActionPreference = "Stop"
$project = Split-Path -Parent $PSScriptRoot

if (-not (Test-Path $Godot)) {
    throw "No encuentro Godot en '$Godot'. Pasalo con -Godot o definí la variable GODOT."
}

Write-Host "Revisando licencias..."
$checkArgs = @("--check")
if ($Final) { $checkArgs += "--final" }
& node (Join-Path $project "tools\arte\importar.js") @checkArgs
if ($LASTEXITCODE -ne 0) {
    throw "Hay assets sin crédito, con licencia sin confirmar o (con -Final) provisorios: no se exporta. Confirmá la licencia en docs/arte-licencias.csv (tools/arte/registry.js) o sacá el asset de data/art/seleccion.json."
}

$build = Join-Path $project "build"
$out = Join-Path $build "web"
if (Test-Path $out) {
    Remove-Item -Recurse -Force $out
}
New-Item -ItemType Directory -Force $out | Out-Null
New-Item -ItemType File -Force (Join-Path $build ".gdignore") | Out-Null

$mode = if ($DebugBuild) { "--export-debug" } else { "--export-release" }
Write-Host "Exportando Web ($mode) -> $out"
& $Godot --headless --path $project $mode "Web" (Join-Path $out "index.html")
if ($LASTEXITCODE -ne 0) {
    throw "La exportación falló (código $LASTEXITCODE)."
}
if (-not (Test-Path (Join-Path $out "index.pck"))) {
    throw "La exportación no dejó index.pck en $out."
}
Copy-Item (Join-Path $project "CREDITS.md") $out

Get-ChildItem $out | Select-Object Name, @{n = "KB"; e = { [math]::Round($_.Length / 1KB) } } | Format-Table -AutoSize

if (-not $DebugBuild) {
    $settings = Get-Content -Raw -Encoding UTF8 (Join-Path $project "project.godot")
    if ($settings -notmatch 'config/version="([^"]+)"') {
        throw "project.godot no tiene config/version."
    }
    $zip = Join-Path $build "biggame-web-v$($Matches[1]).zip"
    $files = Get-ChildItem -File $out
    if (Test-Path $zip) {
        Remove-Item -Force $zip
    }
    Compress-Archive -LiteralPath $files.FullName -DestinationPath $zip
    Write-Host ("Zip para itch.io: {0} ({1:N1} MB)" -f $zip, ((Get-Item $zip).Length / 1MB))
}
Write-Host "Listo. Probalo con: node tools/serve_web.mjs"
