<#
.SYNOPSIS
  Publica SOLO el build web del juego (no el código) en un repo público aparte, servido por GitHub Pages:
  https://github.com/AgusCarretto/the-ten-seals (R3.10a), en https://aguscarretto.github.io/the-ten-seals/.

.DESCRIPTION
  1. Exporta (tools/export_web.ps1: revisa licencias y créditos) salvo -SkipExport.
  2. Revisa que la licencia de cada pack comercial (docs/licencias/packs.json) permita distribuir el build en una web
     pública ("distribucion_web": true). Hoy no hay packs: todo es CC0, OGA-BY (créditos en CREDITS.md, que va en el
     build), arte propio y letras SIL OFL.
  3. Arma build/pages/: la página del juego (index.html), manifest, íconos y la versión instalable. Los archivos del
     motor van en una carpeta por versión (v0.20.0/index.wasm, ...): una versión nueva nunca mezcla archivos con la
     vieja aunque el navegador tenga la página guardada (GitHub Pages guarda 10 min). Sin service worker: no queda
     nada cacheado para siempre.
  4. Clona el repo de destino en build/pages-repo, reemplaza su contenido (conserva la carpeta de la versión anterior,
     para quien tenga la página vieja abierta) y lo sube como un solo commit sin historia a la rama main (push
     forzado: cada versión pesa ~57 MB y el repo del build no necesita las viejas).

  El repo de destino sale de -Repo, de tools/pages_target.txt (una línea, la URL .git) o, si no, es the-ten-seals.
  El repo del código (BigGame) no se toca.

.EXAMPLE
  powershell -File tools/publish_pages.ps1 -DryRun        (arma build/pages/ sin subir nada)
  powershell -File tools/publish_pages.ps1
  powershell -File tools/publish_pages.ps1 -SkipExport -Repo https://github.com/AgusCarretto/the-ten-seals.git
#>
param(
    [string]$Repo = "",
    # El repo del build por defecto (R3.10a). tools/pages_target.txt o -Repo lo cambian.
    [string]$DefaultRepo = "https://github.com/AgusCarretto/the-ten-seals.git",
    [switch]$SkipExport,
    [switch]$DryRun
)

$ErrorActionPreference = "Stop"
$project = Split-Path -Parent $PSScriptRoot
$web = Join-Path $project "build\web"
$site = Join-Path $project "build\pages"

# --- Exportar ---
if (-not $SkipExport) {
    & (Join-Path $PSScriptRoot "export_web.ps1")
}
$settings = Get-Content -Raw -Encoding UTF8 (Join-Path $project "project.godot")
if ($settings -notmatch 'config/version="([^"]+)"') { throw "project.godot no tiene config/version." }
$version = $Matches[1]
foreach ($f in @("index.html", "index.js", "index.wasm", "index.pck", "CREDITS.md")) {
    if (-not (Test-Path (Join-Path $web $f))) { throw "Falta build/web/${f}: exportá primero (sin -SkipExport)." }
}

# --- Licencias: ¿se puede distribuir el build en una web pública? ---
$packs = (Get-Content -Raw -Encoding UTF8 (Join-Path $project "docs\licencias\packs.json") | ConvertFrom-Json).packs
foreach ($p in $packs.PSObject.Properties) {
    if (-not $p.Value.distribucion_web) {
        throw "El pack '$($p.Name)' no tiene ""distribucion_web"": true en docs/licencias/packs.json: confirmá en su licencia que permite publicar el build en una web pública antes de subirlo."
    }
}
Write-Host "Licencias: ningún pack impide publicar el build (CC0, OGA-BY con CREDITS.md, arte propio, SIL OFL)."

# --- Armar el sitio ---
if (Test-Path $site) { Remove-Item -Recurse -Force $site }
$engineDir = Join-Path $site "v$version"
New-Item -ItemType Directory -Force $engineDir | Out-Null
Get-ChildItem -File $web | ForEach-Object {
    if ($_.Name -like "index.*" -and $_.Name -ne "index.html" -and $_.Name -notlike "index.*icon*.png") {
        Copy-Item $_.FullName $engineDir
    } else {
        Copy-Item $_.FullName $site
    }
}
foreach ($f in @("icono-180.png", "icono-192.png", "icono-512.png")) {
    Copy-Item (Join-Path $project "web\$f") $site
}
# R3.10a: un manifest por idioma, con el nombre de i18n/textos.csv; la página elige el del navegador (id bg-manifest).
$names = & (Join-Path $PSScriptRoot "nombre_juego.ps1")
$utf8 = New-Object Text.UTF8Encoding $false
foreach ($lang in "es", "en") {
    $manifest = [ordered]@{
        name             = $names["__NOMBRE_$($lang.ToUpper())__"]
        short_name       = $names["__CORTO_$($lang.ToUpper())__"]
        lang             = $lang
        start_url        = "./"
        scope            = "./"
        display          = "fullscreen"
        orientation      = "landscape"
        background_color = "#16121b"
        theme_color      = "#16121b"
        icons            = @(
            @{ src = "icono-192.png"; sizes = "192x192"; type = "image/png" },
            @{ src = "icono-512.png"; sizes = "512x512"; type = "image/png" },
            @{ src = "icono-512.png"; sizes = "512x512"; type = "image/png"; purpose = "maskable" }
        )
    }
    [IO.File]::WriteAllText((Join-Path $site "manifest-$lang.webmanifest"), ($manifest | ConvertTo-Json -Depth 4), $utf8)
}
$html = [IO.File]::ReadAllText((Join-Path $site "index.html"), [Text.Encoding]::UTF8)
foreach ($must in @('<!--BG_PAGINAS-->', '"executable":"index"', '<script src="index.js"></script>')) {
    if (-not $html.Contains($must)) { throw "index.html no tiene $must (¿salió de web/shell.html?)." }
}
$html = $html.Replace('<!--BG_PAGINAS-->', '<link rel="manifest" id="bg-manifest" href="manifest-es.webmanifest">' + "`n" + '<link rel="apple-touch-icon" sizes="180x180" href="icono-180.png">')
$html = $html.Replace('"executable":"index"', """executable"":""v$version/index""")
$html = $html.Replace('<script src="index.js"></script>', "<script src=""v$version/index.js""></script>")
[IO.File]::WriteAllText((Join-Path $site "index.html"), $html, $utf8)
New-Item -ItemType File -Force (Join-Path $site ".nojekyll") | Out-Null
$mb = (Get-ChildItem -Recurse -File $site | Measure-Object Length -Sum).Sum / 1MB
Write-Host ("Sitio armado en {0} ({1:N1} MB, versión {2})." -f $site, $mb, $version)

if ($DryRun) {
    Write-Host "DryRun: no se sube nada. Probalo con: node tools/web/probar_iphone.js build/pages"
    exit 0
}

# --- Subir al repo público del build ---
$targetFile = Join-Path $PSScriptRoot "pages_target.txt"
if (-not $Repo -and (Test-Path $targetFile)) { $Repo = (Get-Content -Raw -Encoding UTF8 $targetFile).Trim() }
if (-not $Repo) { $Repo = $DefaultRepo }
$origin = (& git -C $project remote get-url origin 2>$null)
if ($origin -and ($origin.Trim().TrimEnd('/') -replace '\.git$', '') -eq ($Repo.Trim().TrimEnd('/') -replace '\.git$', '')) {
    throw "El repo de destino es el mismo del código. El build va en un repo aparte."
}
# git escribe avisos por stderr (por ejemplo, al clonar un repo vacío): que no corten el script; se mira el código.
$ErrorActionPreference = "Continue"
$clone = Join-Path $project "build\pages-repo"
if (Test-Path $clone) { Remove-Item -Recurse -Force $clone }
# Sin autocrlf desde el clon: el build (y la versión anterior que se conserva) se sube byte por byte.
& git clone -q --depth 1 -c core.autocrlf=false $Repo $clone 2>&1 | Out-Null
if ($LASTEXITCODE -ne 0) { throw "No pude clonar $Repo (¿existe y tenés permiso?)." }
# La versión que tenía publicada (para no romperle la página a quien la tenga abierta) se conserva una vuelta más.
$previous = ""
$oldIndex = Join-Path $clone "index.html"
if ((Test-Path $oldIndex) -and ((Get-Content -Raw -Encoding UTF8 $oldIndex) -match '"executable":"(v[^/"]+)/index"')) { $previous = $Matches[1] }
Get-ChildItem -Force $clone | Where-Object { $_.Name -ne ".git" -and $_.Name -ne $previous } | Remove-Item -Recurse -Force
Copy-Item -Recurse -Force (Join-Path $site "*") $clone
Copy-Item -Force (Join-Path $site ".nojekyll") $clone
# Un solo commit, sin historia: cada versión pesa ~57 MB y el repo del build no necesita las viejas.
& git -C $clone checkout -q --orphan publicar 2>&1 | Out-Null
& git -C $clone add -A
& git -C $clone commit -q -m "$($names['__NOMBRE_EN__']) v$version"
if ($LASTEXITCODE -ne 0) { throw "git commit falló (¿falta configurar user.name y user.email?)." }
# El paquete pesa decenas de MB: con el búfer por defecto (1 MB) git no puede reenviarlo si el servidor pide repetir
# ("unable to rewind rpc post data"). 200 MB alcanzan para las dos versiones.
$pushLog = & git -C $clone -c http.postBuffer=209715200 push -q -f origin HEAD:main 2>&1
if ($LASTEXITCODE -ne 0) { throw "git push falló: $($pushLog -join ' ')" }
Write-Host "Publicado v$version en $Repo (rama main). GitHub Pages tarda 1 o 2 minutos en actualizarse."
