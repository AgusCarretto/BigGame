# Devuelve la ruta del Godot de consola: $env:GODOT, si no C:\Godot, si no el de Descargas.
if ($env:GODOT) { return $env:GODOT }
$inC = Get-ChildItem "C:\Godot" -Filter "*console.exe" -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1
if ($inC) { return $inC.FullName }
return (Join-Path $env:USERPROFILE "Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe")
