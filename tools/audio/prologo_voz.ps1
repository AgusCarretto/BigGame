<#
  Voz del prólogo (R2.6): decodifica las narraciones de assets/audio/entrantes (MP3 u otro formato que lea
  Windows) con Media Foundation, sin herramientas externas, y corre tools/audio/prologo_voz.js, que recorta los
  silencios largos, pasa a mono 24 kHz, iguala el volumen y escribe assets/voz/prologo_<idioma>.wav y
  data/prologo_tiempos.json.

  Si hay ffmpeg (variable FFMPEG o en el PATH), además pasa cada voz a OGG Vorbis mono y la tabla apunta al .ogg.

  Uso (desde la raíz): powershell -File tools/audio/prologo_voz.ps1
  Después: godot --headless --path . --import
#>
param(
    [string]$Es = "assets/audio/entrantes/PROLOGO_ESP*.mp3",
    [string]$En = "assets/audio/entrantes/PROLOGO_ENG*.mp3"
)
$ErrorActionPreference = "Stop"
$root = Resolve-Path (Join-Path $PSScriptRoot "..\..")
$tmp = Join-Path ([System.IO.Path]::GetTempPath()) "prologo_voz"
New-Item -ItemType Directory -Force $tmp | Out-Null

Add-Type -AssemblyName System.Runtime.WindowsRuntime
$null = [Windows.Storage.StorageFile, Windows.Storage, ContentType = WindowsRuntime]
$null = [Windows.Media.Transcoding.MediaTranscoder, Windows.Media.Transcoding, ContentType = WindowsRuntime]
$null = [Windows.Media.MediaProperties.MediaEncodingProfile, Windows.Media.MediaProperties, ContentType = WindowsRuntime]
$methods = [System.WindowsRuntimeSystemExtensions].GetMethods()
$asTask = $methods | Where-Object { $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 -and $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1' } | Select-Object -First 1
$asTaskP = $methods | Where-Object { $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 -and $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncActionWithProgress`1' } | Select-Object -First 1
function Wait-Op($op, [Type]$t) { $task = $asTask.MakeGenericMethod($t).Invoke($null, @($op)); $task.Wait(-1) | Out-Null; $task.Result }

# A WAV PCM 16 bits (el perfil por defecto: cambiarle canales o frecuencia hace fallar al transcodificador).
function Convert-ToWav([string]$in, [string]$out) {
    $src = Wait-Op ([Windows.Storage.StorageFile]::GetFileFromPathAsync($in)) ([Windows.Storage.StorageFile])
    $dir = Wait-Op ([Windows.Storage.StorageFolder]::GetFolderFromPathAsync((Split-Path $out))) ([Windows.Storage.StorageFolder])
    $dst = Wait-Op ($dir.CreateFileAsync((Split-Path $out -Leaf), [Windows.Storage.CreationCollisionOption]::ReplaceExisting)) ([Windows.Storage.StorageFile])
    $prof = [Windows.Media.MediaProperties.MediaEncodingProfile]::CreateWav([Windows.Media.MediaProperties.AudioEncodingQuality]::High)
    $prep = Wait-Op ((New-Object Windows.Media.Transcoding.MediaTranscoder).PrepareFileTranscodeAsync($src, $dst, $prof)) ([Windows.Media.Transcoding.PrepareTranscodeResult])
    if (-not $prep.CanTranscode) { throw "No se puede decodificar ${in}: $($prep.FailureReason)" }
    $task = $asTaskP.MakeGenericMethod([double]).Invoke($null, @($prep.TranscodeAsync())); $task.Wait(-1) | Out-Null
}

Convert-ToWav (Resolve-Path (Join-Path $root $Es) | Select-Object -First 1).Path (Join-Path $tmp "es.wav")
Convert-ToWav (Resolve-Path (Join-Path $root $En) | Select-Object -First 1).Path (Join-Path $tmp "en.wav")
Push-Location $root
try {
    node tools/audio/prologo_voz.js $tmp
    if ($LASTEXITCODE -ne 0) { throw "prologo_voz.js falló" }
    $ff = if ($env:FFMPEG) { $env:FFMPEG } else { (Get-Command ffmpeg -ErrorAction SilentlyContinue).Source }
    if ($ff) {
        foreach ($lang in "es", "en") {
            & $ff -hide_banner -loglevel error -y -i "assets/voz/prologo_$lang.wav" -ac 1 -c:a libvorbis -q:a 3 "assets/voz/prologo_$lang.ogg"
            if ($LASTEXITCODE -ne 0) { throw "ffmpeg falló con $lang" }
            Remove-Item "assets/voz/prologo_$lang.wav"
        }
        $json = Get-Content data/prologo_tiempos.json -Raw -Encoding UTF8
        [System.IO.File]::WriteAllText((Join-Path $root "data/prologo_tiempos.json"), ($json -replace 'prologo_(es|en)\.wav', 'prologo_$1.ogg'))
        Write-Host "voces en OGG Vorbis"
    } else {
        Write-Host "sin ffmpeg: las voces quedan en WAV (Godot las importa comprimidas en QOA)"
    }
} finally {
    Pop-Location
}
