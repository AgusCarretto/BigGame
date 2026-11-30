# De dónde sale el arte y cómo reconstruirlo en otra máquina

`assets_src/` no se sube a GitHub. Después de clonar el repositorio hay que reconstruirla.

## Opción fácil

Copiar la carpeta `assets_src/` entera (unos 445 MB) desde la otra máquina, por pendrive o disco, a la raíz del repositorio.

## Opción desde cero

Hace falta Git. Para las herramientas de arte, además, Node (se probaron con la versión 24).

Todos los comandos son de PowerShell, parados en la raíz del repositorio.

### 1. Generador LPC

```powershell
New-Item -ItemType Directory -Force assets_src\lpc\_descargas | Out-Null
New-Item -ItemType File -Force assets_src\.gdignore | Out-Null
git init assets_src/lpc/generator
git -C assets_src/lpc/generator config core.longpaths true
git -C assets_src/lpc/generator remote add origin https://github.com/LiberatedPixelCup/Universal-LPC-Spritesheet-Character-Generator
git -C assets_src/lpc/generator fetch --depth 1 origin 86a3719ee4a7e2e9fb27c7c152e29a741d3e930a
git -C assets_src/lpc/generator checkout FETCH_HEAD
```

`assets_src/.gdignore` hace que Godot no importe la carpeta. Las licencias y autores de cada imagen del generador están en `generator/CREDITS.csv` y `generator/sheet_definitions/`.

### 2. Packs de OpenGameArt

Se bajan a mano (la página rechaza descargas automáticas) y se guardan en `assets_src/lpc/_descargas/`.

| Zip | Página | Carpeta destino | sha256 |
|---|---|---|---|
| `lpc-monsters.zip` | https://opengameart.org/content/lpc-monsters | `monsters/` | `2c591d0e0c89dd579f84fb10ac9b24b97836941d6881abb5db85dc257892878f` |
| `Atlas.zip` | https://opengameart.org/content/lpc-tile-atlas | `tile-atlas/` | `4b8d0030c4e5c18029a0298caf11c74d38eb10273ac44e364ef620b81bcaa5fd` |
| `dungeon.zip` | https://opengameart.org/content/lpc-dungeon-elements (está en la colección https://opengameart.org/content/lpc-collection) | `dungeon-elements/` | `bf9c9b4fdc2045107134bd12f9c9ce9cabf2c1f3cd983c2c6c964a7310e712c9` |
| `ItemsAndEffects.zip` | https://opengameart.org/content/lpc-items-and-game-effects | `items-effects/` | `3e7addbd7c0c8d71654f7f5eef1810c8e7d42709153f5c02145b3e75615b83b1` |

```powershell
$z = "assets_src\lpc\_descargas"
Get-FileHash "$z\*.zip"          # comparar con la tabla
Expand-Archive "$z\lpc-monsters.zip" assets_src\lpc\monsters
Expand-Archive "$z\Atlas.zip" assets_src\lpc\tile-atlas
Expand-Archive "$z\dungeon.zip" assets_src\lpc\dungeon-elements
Expand-Archive "$z\ItemsAndEffects.zip" assets_src\lpc\items-effects
Remove-Item -Recurse -Force assets_src\lpc\monsters\__MACOSX -ErrorAction SilentlyContinue
```

Si un sha256 no coincide, el pack cambió en la página: revisar el contenido y la licencia antes de usarlo.

## Regenerar documentos y vistas previas

```powershell
node tools/arte/generar.js
```

Hace esto:
- Reescribe `docs/arte-catalogo-lpc.md` y `docs/arte-licencias.csv`.
- Genera en `assets_src/lpc/_previews/` las vistas previas y los borradores de objetos y de lanza. Contienen arte de terceros con atribución obligatoria, por eso no se suben.
- Verifica el registro: licencias de personajes, rutas y enlaces. Es normal que liste `torso_clothes_longsleeve` como pieza citada sin fila: el inventario la nombra para decir que no se use.

Para cambiar el registro de licencias se edita `tools/arte/registry.js`, no el CSV.

### 3. LPC Revised (ElizaWy), solo las piezas elegidas

Repositorio https://github.com/ElizaWy/LPC, fijado al commit `f07f7f5892e67c932c68f70bb04472f2c64e46bc` (2023-12-02). El README declara CC-BY 3.0 u OGA-BY 3.0; usamos **OGA-BY 3.0**. La licencia de cada PNG se revisa en el `Credits.txt` de su carpeta (`node tools/arte/revised.js` lista cada archivo con su entrada); todas las piezas bajadas son OGA-BY 3.0.

Se bajan archivo por archivo (no hace falta clonar los 52.000 archivos del repo) a `assets_src/lpc/revised/`, con la misma ruta que en el repo:

```powershell
$sha = "f07f7f5892e67c932c68f70bb04472f2c64e46bc"
$files = @(
  "README.md",
  "Structure/Floor/Credits.txt", "Structure/Floor/Gritty Dirt.png", "Structure/Floor/Tile A.png", "Structure/Floor/Tile B.png", "Structure/Floor/Tile C.png", "Structure/Floor/Subfloor.png", "Structure/Floor/Diamond Tile A.png",
  "Structure/Walls/Credits.txt", "Structure/Walls/Jagged Stone Walls.png", "Structure/Walls/Brick Wall A.png", "Structure/Walls/Brick Wall B.png", "Structure/Walls/Brick Wall Block Edging.png", "Structure/Walls/Grainy Plain Wall.png",
  "Structure/Wall Borders/Credits.txt", "Structure/Wall Borders/Plain Edged Border.png", "Structure/Wall Borders/Plain Smooth Border.png",
  "Structure/Pillars/Credits.txt", "Structure/Pillars/Stone Pillar A.png",
  "Structure/Misc/Credits.txt", "Structure/Misc/Prison A.png", "Structure/Misc/Drain A.png",
  "Objects/Wall Items/Credits.txt", "Objects/Wall Items/Lighting, Wall.png",
  "Objects/Furniture/Credits.txt", "Objects/Furniture/Barrel.png", "Objects/Furniture/Crate.png", "Objects/Furniture/Chest.png", "Objects/Furniture/Lighting, Floor.png",
  "Objects/Small Items/Credits.txt", "Objects/Small Items/Dungeon Elements.png", "Objects/Small Items/Skeletons A.png", "Objects/Small Items/Boxes.png"
)
foreach ($f in $files) {
  $dst = Join-Path "assets_src\lpc\revised" $f
  New-Item -ItemType Directory -Force (Split-Path $dst) | Out-Null
  Invoke-WebRequest -Uri ("https://raw.githubusercontent.com/ElizaWy/LPC/$sha/" + [uri]::EscapeUriString($f)) -OutFile $dst
}
```

### 4. Murciélago: "[LPC] Bat combined/extended" (Evert)

https://opengameart.org/content/lpc-bat-combinedextended, licencia **OGA-BY 3.0** (revisada a mano el 2026-11-29). Atribución pedida: *"[LPC] Bat extended" by bagzie and bluecarrot16* (Evert pide no acreditarlo a él). Archivo `bat.png` (en el servidor, `bat_2.png`), 9.810 bytes, sha256 `685fb004e08c4db2bfe7c58279a46b93a48e10e3ed226ef438a25e4ec4343538`, guardado en `assets_src/lpc/bat-evert/bat.png`.

### Ya no se usan en el juego

Desde 2026-11-29 todo el arte del juego tiene que ser CC0 u OGA-BY (CC-BY, CC-BY-SA y GPL quedan afuera por la cláusula anti-DRM y Play Store). LPC Tile Atlas (CC-BY-SA), LPC Monsters (CC-BY-SA/GPL), Items and game effects y Dungeon Elements del zip quedan solo como referencia en `assets_src/`.
