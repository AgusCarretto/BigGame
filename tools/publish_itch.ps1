<#
.SYNOPSIS
  Exporta el juego a Web y sube el zip a itch.io con butler (canal html5).

.DESCRIPTION
  1. Corre tools/export_web.ps1 (revisa licencias, exporta en release y arma build/biggame-web-v<versión>.zip).
  2. butler push del zip a <usuario>/<juego>:html5, con la versión de project.godot (config/version).
  3. Muestra el estado del canal.

  El juego de itch.io sale de -Target, o si no del archivo tools/itch_target.txt (una línea). Acepta
  "usuario/juego" o la URL de la página (https://usuario.itch.io/juego).

  butler: $env:BUTLER, si no el del PATH, si no %LOCALAPPDATA%\butler\butler.exe.
  La sesión se abre una sola vez a mano con:  & "$env:LOCALAPPDATA\butler\butler.exe" login

.EXAMPLE
  powershell -File tools/publish_itch.ps1
  powershell -File tools/publish_itch.ps1 -DryRun
  powershell -File tools/publish_itch.ps1 -SkipExport -Target "usuario/juego"
#>
param(
    [string]$Target = "",
    [string]$Channel = "html5",
    [switch]$SkipExport,
    [switch]$DryRun
)

$ErrorActionPreference = "Stop"
$project = Split-Path -Parent $PSScriptRoot

# --- A dónde ---
$targetFile = Join-Path $PSScriptRoot "itch_target.txt"
if (-not $Target -and (Test-Path $targetFile)) {
    $Target = (Get-Content -Raw -Encoding UTF8 $targetFile).Trim()
}
if (-not $Target) {
    throw "Falta el juego de itch.io: pasalo con -Target usuario/juego o escribilo en tools/itch_target.txt."
}
if ($Target -match '^https?://([A-Za-z0-9_-]+)\.itch\.io/([A-Za-z0-9_-]+)') {
    $Target = "$($Matches[1])/$($Matches[2])"
}
if ($Target -notmatch '^[A-Za-z0-9_-]+/[A-Za-z0-9_-]+$') {
    throw "No entiendo '$Target': tiene que ser usuario/juego o https://usuario.itch.io/juego."
}

# --- butler y sesión ---
$butler = if ($env:BUTLER) { $env:BUTLER }
          elseif (Get-Command butler -ErrorAction SilentlyContinue) { (Get-Command butler).Source }
          else { Join-Path $env:LOCALAPPDATA "butler\butler.exe" }
if (-not (Test-Path $butler)) {
    throw "No encuentro butler en '$butler'. Instalalo (ver CLAUDE.md) o definí la variable BUTLER."
}
# butler guarda la sesión en %USERPROFILE%\.config\itch (versiones nuevas) o en %APPDATA%\itch (viejas).
$creds = @((Join-Path $env:USERPROFILE ".config\itch\butler_creds"), (Join-Path $env:APPDATA "itch\butler_creds"))
if (-not $DryRun -and -not $env:BUTLER_API_KEY -and -not ($creds | Where-Object { Test-Path $_ })) {
    throw "butler no tiene sesión. Abrila una vez con:  & `"$butler`" login"
}

# --- Exportar ---
if (-not $SkipExport) {
    & (Join-Path $PSScriptRoot "export_web.ps1")
}
$settings = Get-Content -Raw -Encoding UTF8 (Join-Path $project "project.godot")
if ($settings -notmatch 'config/version="([^"]+)"') {
    throw "project.godot no tiene config/version."
}
$version = $Matches[1]
$zip = Join-Path $project "build\biggame-web-v$version.zip"
if (-not (Test-Path $zip)) {
    throw "No existe $zip. Exportá primero (sin -SkipExport)."
}

# --- Subir ---
$dest = "$Target`:$Channel"
Write-Host "Subiendo $(Split-Path -Leaf $zip) a $dest (versión $version)..."
$pushArgs = @("push", $zip, $dest, "--userversion", $version)
if ($DryRun) { $pushArgs += "--dry-run" }
& $butler @pushArgs
if ($LASTEXITCODE -ne 0) {
    throw "butler push falló (código $LASTEXITCODE)."
}
if (-not $DryRun) {
    & $butler status $dest
}
Write-Host "Listo: https://$($Target.Split('/')[0]).itch.io/$($Target.Split('/')[1])"
