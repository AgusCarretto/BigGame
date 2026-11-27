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
