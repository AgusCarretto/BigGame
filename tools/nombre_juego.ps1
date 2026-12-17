<#
  El nombre del juego (R3.10a) leído de i18n/textos.csv, el único lugar donde está: GAME_NAME y GAME_SHORT
  (columnas keys,en,es). Devuelve un diccionario con lo que reemplazan export_web.ps1 (en web/shell.html) y
  publish_pages.ps1 (en el manifest): __NOMBRE_ES__, __NOMBRE_EN__, __CORTO_ES__ y __CORTO_EN__.
#>
$ErrorActionPreference = "Stop"
$csv = [IO.File]::ReadAllText((Join-Path (Split-Path -Parent $PSScriptRoot) "i18n\textos.csv"), [Text.Encoding]::UTF8)
$out = [ordered]@{}
foreach ($pair in @(@("GAME_NAME", "NOMBRE"), @("GAME_SHORT", "CORTO"))) {
    $m = [regex]::Match($csv, "(?m)^$($pair[0]),([^,\r\n]*),([^\r\n]*)\r?$")
    if (-not $m.Success) { throw "Falta $($pair[0]) en i18n/textos.csv." }
    $out["__$($pair[1])_EN__"] = $m.Groups[1].Value.Trim()
    $out["__$($pair[1])_ES__"] = $m.Groups[2].Value.Trim()
}
return $out
