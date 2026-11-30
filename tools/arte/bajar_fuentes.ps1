<#
.SYNOPSIS
  Recrea assets_src/ desde cero (o completa lo que falte) según el manifiesto de docs/arte-fuentes.md.

.DESCRIPTION
  Lee de docs/arte-fuentes.md, sección "Manifiesto":
    - la tabla de repositorios (carpeta, repositorio, commit fijo);
    - la tabla de archivos (ruta dentro de assets_src/lpc, origen, sha256 y, para los zips, dónde se extraen).

  Para cada cosa revisa primero lo que ya está y saltea lo que está bien:
    - generator/: repositorio git en el commit fijado y sin cambios. Si está en otro commit, lo mueve al
      fijado; si tiene cambios locales, no lo toca y avisa.
    - Archivos sueltos y zips: sha256 contra el manifiesto. Si falta o no coincide, lo baja a un archivo
      temporal, verifica el sha256 y recién ahí lo pone en su lugar. Si lo bajado no coincide, no toca nada
      y avisa (el archivo cambió en la página: hay que revisar contenido y licencia antes de usarlo).
    - Contenido de los zips: cada archivo extraído se compara con su entrada del zip (sha256); se escriben
      solo los que faltan o difieren. Se ignoran __MACOSX y .DS_Store. Los archivos de más no se borran.
  También crea assets_src/.gdignore (para que Godot no importe la carpeta).

  No recrea las vistas previas (_previews/): las genera `node tools/arte/generar.js`.

  Sale con código 0 si todo quedó bien y 1 si algo falló.

.EXAMPLE
  powershell -File tools/arte/bajar_fuentes.ps1
  powershell -File tools/arte/bajar_fuentes.ps1 -SoloVerificar
  powershell -File tools/arte/bajar_fuentes.ps1 -Destino D:\prueba\assets_src
#>
param(
    [string]$Destino = "",
    [switch]$SoloVerificar
)

$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"   # Invoke-WebRequest es lentísimo con la barra de progreso en 5.1
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem

$project = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
if (-not $Destino) { $Destino = Join-Path $project "assets_src" }
$lpc = Join-Path $Destino "lpc"
$doc = Join-Path $project "docs\arte-fuentes.md"

# --- Manifiesto ---
$repos = @{}
$files = @()
foreach ($line in (Get-Content -LiteralPath $doc -Encoding UTF8)) {
    # | `generator` | https://github.com/... | `86a3...` |
    if ($line -match '^\|\s*`([^`]+)`\s*\|\s*(https://github\.com/\S+?)\s*\|\s*`([0-9a-f]{40})`\s*\|') {
        $repos[$Matches[1]] = [pscustomobject]@{ Url = $Matches[2]; Commit = $Matches[3] }
    }
    # | `bat-evert/bat.png` | https://... o repo:revised | `sha256` | `carpeta/` o — |
    elseif ($line -match '^\|\s*`([^`]+)`\s*\|\s*(\S+)\s*\|\s*`([0-9a-f]{64})`\s*\|\s*(?:`([^`]+)`|—)\s*\|') {
        $files += [pscustomobject]@{ Path = $Matches[1]; Origin = $Matches[2]; Sha = $Matches[3]; ExtractTo = $Matches[4] }
    }
}
if (-not $repos.ContainsKey("generator") -or $files.Count -eq 0) {
    throw "No pude leer el manifiesto de $doc (sección 'Manifiesto')."
}

$script:ok = 0; $script:fixed = 0; $script:errors = @()
function Write-Ok([string]$msg) { $script:ok++ }
function Write-Fixed([string]$msg) { $script:fixed++; Write-Host "  + $msg" -ForegroundColor Green }
function Write-Problem([string]$msg) { $script:errors += $msg; Write-Host "  ! $msg" -ForegroundColor Red }

function Get-Sha([string]$path) { (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash.ToLowerInvariant() }

function Get-SourceUrl($f) {
    if ($f.Origin -match '^repo:(.+)$') {
        $r = $repos[$Matches[1]]
        if (-not $r) { throw "El archivo $($f.Path) apunta al repositorio '$($Matches[1])', que no está en la tabla." }
        $sub = $f.Path.Substring($Matches[1].Length + 1)   # sin "revised/"
        $owner = $r.Url -replace '^https://github\.com/', ''
        $escaped = ($sub -split '/' | ForEach-Object { [uri]::EscapeDataString($_) }) -join '/'
        return "https://raw.githubusercontent.com/$owner/$($r.Commit)/$escaped"
    }
    return $f.Origin
}

# --- 0. Carpeta base ---
Write-Host "Destino: $Destino"
if (-not $SoloVerificar) {
    New-Item -ItemType Directory -Force $lpc | Out-Null
    $gd = Join-Path $Destino ".gdignore"
    if (-not (Test-Path $gd)) { New-Item -ItemType File $gd | Out-Null; Write-Fixed ".gdignore" }
} elseif (-not (Test-Path (Join-Path $Destino ".gdignore"))) {
    Write-Problem "falta .gdignore"
}

# --- 1. Generador LPC (git, commit fijo) ---
Write-Host "Generador LPC..."
$gen = Join-Path $lpc "generator"
$g = $repos["generator"]
$git = Get-Command git -ErrorAction SilentlyContinue
if (-not $git) { throw "Hace falta git en el PATH." }
$head = if (Test-Path (Join-Path $gen ".git")) { (& git -C $gen rev-parse HEAD 2>$null) } else { "" }
if ($head -eq $g.Commit) {
    $dirty = & git -C $gen status --porcelain
    if ($dirty) { Write-Problem "generator/ está en el commit fijado pero tiene cambios locales (git -C `"$gen`" status)" }
    else { Write-Ok "generator" }
} elseif ($SoloVerificar) {
    Write-Problem $(if ($head) { "generator/ está en $head y no en $($g.Commit)" } else { "falta generator/" })
} else {
    if ($head -and (& git -C $gen status --porcelain)) {
        Write-Problem "generator/ tiene cambios locales: no lo muevo de commit."
    } else {
        if (-not $head) {
            New-Item -ItemType Directory -Force $gen | Out-Null
            & git init -q $gen
            & git -C $gen remote add origin $g.Url
        }
        & git -C $gen config core.longpaths true
        & git -C $gen fetch -q --depth 1 origin $g.Commit
        if ($LASTEXITCODE -ne 0) { throw "git fetch del generador falló." }
        & git -C $gen -c advice.detachedHead=false checkout -q FETCH_HEAD
        if ($LASTEXITCODE -ne 0) { throw "git checkout del generador falló." }
        if ((& git -C $gen rev-parse HEAD) -eq $g.Commit) { Write-Fixed "generator/ en $($g.Commit.Substring(0, 9))" }
        else { Write-Problem "generator/ no quedó en el commit fijado." }
    }
}

# --- 2. Archivos sueltos y zips (sha256) ---
Write-Host "Archivos ($($files.Count))..."
$tmpDir = Join-Path ([IO.Path]::GetTempPath()) ("bajar_fuentes_" + [guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Force $tmpDir | Out-Null
try {
    foreach ($f in $files) {
        $dst = Join-Path $lpc ($f.Path -replace '/', '\')
        if ((Test-Path -LiteralPath $dst) -and (Get-Sha $dst) -eq $f.Sha) {
            Write-Ok $f.Path
        } elseif ($SoloVerificar) {
            Write-Problem $(if (Test-Path -LiteralPath $dst) { "$($f.Path): sha256 distinto" } else { "falta $($f.Path)" })
            continue
        } else {
            $url = Get-SourceUrl $f
            $tmp = Join-Path $tmpDir ([guid]::NewGuid().ToString("N"))
            try {
                Invoke-WebRequest -Uri $url -OutFile $tmp -UseBasicParsing -UserAgent "Mozilla/5.0 (bajar_fuentes)"
            } catch {
                Write-Problem "$($f.Path): no se pudo bajar de $url ($($_.Exception.Message))"
                continue
            }
            $got = Get-Sha $tmp
            if ($got -ne $f.Sha) {
                Write-Problem "$($f.Path): lo bajado tiene sha256 $got y el manifiesto dice $($f.Sha). No lo uso: revisá la página y la licencia."
                continue
            }
            New-Item -ItemType Directory -Force (Split-Path -Parent $dst) | Out-Null
            Move-Item -LiteralPath $tmp -Destination $dst -Force
            Write-Fixed $f.Path
        }

        # Contenido del zip
        if ($f.ExtractTo) {
            $outDir = Join-Path $lpc ($f.ExtractTo.TrimEnd('/') -replace '/', '\')
            $zip = [IO.Compression.ZipFile]::OpenRead($dst)
            try {
                $sha = [Security.Cryptography.SHA256]::Create()
                $bad = 0; $wrote = 0
                foreach ($e in $zip.Entries) {
                    if ($e.FullName.EndsWith('/') -or $e.FullName -match '(^|/)__MACOSX/|(^|/)\.DS_Store$') { continue }
                    $target = Join-Path $outDir ($e.FullName -replace '/', '\')
                    $s = $e.Open(); try { $want = -join ($sha.ComputeHash($s) | ForEach-Object { $_.ToString("x2") }) } finally { $s.Dispose() }
                    if ((Test-Path -LiteralPath $target) -and (Get-Sha $target) -eq $want) { continue }
                    if ($SoloVerificar) { $bad++; continue }
                    New-Item -ItemType Directory -Force (Split-Path -Parent $target) | Out-Null
                    [IO.Compression.ZipFileExtensions]::ExtractToFile($e, $target, $true)
                    $wrote++
                }
                if ($bad) { Write-Problem "$($f.ExtractTo): $bad archivos faltan o difieren del zip" }
                elseif ($wrote) { Write-Fixed "$($f.ExtractTo): $wrote archivos extraídos" }
                else { Write-Ok $f.ExtractTo }
            } finally { $zip.Dispose() }
        }
    }
} finally {
    Remove-Item -LiteralPath $tmpDir -Recurse -Force -ErrorAction SilentlyContinue
}

# --- Resumen ---
Write-Host ""
Write-Host "Bien: $($script:ok)   Arreglados: $($script:fixed)   Problemas: $($script:errors.Count)"
if ($script:errors.Count -gt 0) {
    Write-Host "Quedaron problemas:" -ForegroundColor Red
    $script:errors | ForEach-Object { Write-Host "  - $_" -ForegroundColor Red }
    exit 1
}
Write-Host "assets_src/ está completo y verificado." -ForegroundColor Green
exit 0
