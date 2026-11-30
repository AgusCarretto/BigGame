# De dónde sale el arte y cómo reconstruirlo en otra máquina

`assets_src/` no se sube a GitHub. Después de clonar el repositorio hay que reconstruirla. **Para jugar, testear y publicar no hace falta:** todo lo que usa el juego ya está en `assets/`. Hace falta para importar arte nuevo con `tools/arte/importar.js`.

## Opción 1: copiar

Copiar la carpeta `assets_src/` entera (unos 445 MB) desde la otra máquina a la raíz del repositorio. Después conviene verificarla:

```powershell
powershell -File tools/arte/bajar_fuentes.ps1 -SoloVerificar
```

## Opción 2: bajarla con el script

Hace falta Git. Desde la raíz del repositorio:

```powershell
powershell -File tools/arte/bajar_fuentes.ps1
```

Hace esto, según el [manifiesto](#manifiesto) de abajo:

- Clona el generador LPC en su commit fijo. Si ya está en ese commit y sin cambios, lo saltea; si tiene cambios locales, no lo toca y avisa.
- Baja cada archivo cuyo sha256 no coincide o que falta, verifica el sha256 de lo bajado y recién ahí lo guarda. Si lo bajado no coincide, no lo usa y avisa: el archivo cambió en la página y hay que revisar el contenido y la licencia antes de actualizar el manifiesto.
- Extrae los zips en su carpeta: compara cada archivo extraído con su entrada del zip y escribe solo los que faltan o difieren. Ignora `__MACOSX` y `.DS_Store`.
- Crea `assets_src/.gdignore`, para que Godot no importe la carpeta.

Con `-SoloVerificar` no baja ni escribe nada: solo informa. Con `-Destino <carpeta>` trabaja en otra carpeta. Sale con código 1 si queda algún problema.

No recrea las vistas previas (`lpc/_previews/`); las genera `node tools/arte/generar.js` (ver abajo).

## Manifiesto

Lo lee `tools/arte/bajar_fuentes.ps1`: para cambiar una fuente se edita esta sección, respetando el formato de las filas.

### Repositorios

| Carpeta | Repositorio | Commit |
|---|---|---|
| `generator` | https://github.com/LiberatedPixelCup/Universal-LPC-Spritesheet-Character-Generator | `86a3719ee4a7e2e9fb27c7c152e29a741d3e930a` |
| `revised` | https://github.com/ElizaWy/LPC | `f07f7f5892e67c932c68f70bb04472f2c64e46bc` |

- **Generador LPC:** se clona entero con `--depth 1` (unos 86.000 archivos). Las licencias y autores de cada imagen están en `generator/CREDITS.csv` y `generator/sheet_definitions/`.
- **LPC Revised (ElizaWy)**, commit del 2023-12-02: solo las piezas elegidas, archivo por archivo (el repo tiene 52.000 archivos), con la misma ruta que en el repo. El README declara CC-BY 3.0 u OGA-BY 3.0; usamos **OGA-BY 3.0**. La licencia de cada PNG se revisa en el `Credits.txt` de su carpeta (`node tools/arte/revised.js` lista cada archivo con su entrada); todas las piezas bajadas son OGA-BY 3.0.

### Archivos

Rutas relativas a `assets_src/lpc/`. `repo:revised` quiere decir que se baja de `raw.githubusercontent.com` en el commit fijado de la tabla de arriba.

| Archivo | Origen | sha256 | Se extrae en |
|---|---|---|---|
| `bat-evert/bat.png` | https://opengameart.org/sites/default/files/bat_2.png | `685fb004e08c4db2bfe7c58279a46b93a48e10e3ed226ef438a25e4ec4343538` | — |
| `_descargas/lpc-monsters.zip` | https://opengameart.org/sites/default/files/lpc-monsters.zip | `2c591d0e0c89dd579f84fb10ac9b24b97836941d6881abb5db85dc257892878f` | `monsters/` |
| `_descargas/Atlas.zip` | https://opengameart.org/sites/default/files/Atlas_0.zip | `4b8d0030c4e5c18029a0298caf11c74d38eb10273ac44e364ef620b81bcaa5fd` | `tile-atlas/` |
| `_descargas/dungeon.zip` | https://opengameart.org/sites/default/files/dungeon_0.zip | `bf9c9b4fdc2045107134bd12f9c9ce9cabf2c1f3cd983c2c6c964a7310e712c9` | `dungeon-elements/` |
| `_descargas/ItemsAndEffects.zip` | https://opengameart.org/sites/default/files/ItemsAndEffects_0.zip | `3e7addbd7c0c8d71654f7f5eef1810c8e7d42709153f5c02145b3e75615b83b1` | `items-effects/` |
| `_descargas/pixel_operator.zip` | https://dl.dafont.com/dl/?f=pixel_operator | `95b33667e4884f5714db33d8324472df28f9d5ffed49108824c5819c1a217dad` | `pixel-operator/` |
| `revised/Objects/Furniture/Barrel.png` | repo:revised | `d6416ffdb15762f572a9a850b155207d05d50e2fe6c66bcdbd9a2dfc79df20d2` | — |
| `revised/Objects/Furniture/Chest.png` | repo:revised | `4a2982eccfdae791240e69125537071cd2d4406d7a516d8e0914c8a0589c1f7e` | — |
| `revised/Objects/Furniture/Countertop.png` | repo:revised | `d3ff59068bd4aafada8fe162cc3aeefa7ea04ab58093d4be44ac6791ad70a264` | — |
| `revised/Objects/Furniture/Crate.png` | repo:revised | `cc618819a17a823ba846938e4dabfe51a7eb624815a3e4c9509f725dc7f0362f` | — |
| `revised/Objects/Furniture/Credits.txt` | repo:revised | `a8b68ab8853d14ad1712c5d8203889766ba035bbec17e28cc0bab2ecc65bfdcb` | — |
| `revised/Objects/Furniture/Lighting, Floor.png` | repo:revised | `f07f83b5cd3819deb9d50de0f08d40b21d47542470833ffde2ebbb657fb2c13c` | — |
| `revised/Objects/Furniture/Lighting, Outdoors.png` | repo:revised | `189037e31c5a50653d140c0b93647d3419c8e77006f6950bd6f669f67a749053` | — |
| `revised/Objects/Furniture/Planter.png` | repo:revised | `f48ea3ec96136aa8935abdfd69bf53b6211c2c9866cb4c5b94ac135bc5151fdc` | — |
| `revised/Objects/Furniture/Shelf.png` | repo:revised | `7e2bed1a15206af3d3024c8caedcf6809566024bf849911c9bd40ccdbf7ca01e` | — |
| `revised/Objects/Small Items/Boxes.png` | repo:revised | `8c24b264b22183c9db18f0c9d7ae47fa8b284daac9e16b8bee0ad07a119b71af` | — |
| `revised/Objects/Small Items/Credits.txt` | repo:revised | `a271706939f7725af53129344493f57492c902b5e7669c9efb34d39e0943c2f4` | — |
| `revised/Objects/Small Items/Dungeon Elements.png` | repo:revised | `8ea088abd1737d70eed2993c0394e6d625a358e88271f829127f0c6d34c7d894` | — |
| `revised/Objects/Small Items/Skeletons A.png` | repo:revised | `649f5cbf972ce00b1db4b8402fe0ee0a53e2f8d4d70514bdc13f1df049097597` | — |
| `revised/Objects/Wall Items/Credits.txt` | repo:revised | `77d4508c8b68399f666b34995b898c51020f8c15835191351bc2acb7e2c357ca` | — |
| `revised/Objects/Wall Items/Lighting, Wall.png` | repo:revised | `33ec7027db9abe6e0725dae83d309abc7f34f34d0086639ea13d311fc708fc83` | — |
| `revised/README.md` | repo:revised | `17d205b3243ff635139edc10e9f2b95e1d1cf7497e53c79b370abc3730dac88d` | — |
| `revised/Structure/Doors/32x64px Doors/15 Panel Door A.png` | repo:revised | `9976d8a675105414a9894f11399a11eba4b194e31b75bccc92fe2132ebcb615f` | — |
| `revised/Structure/Doors/32x64px Doors/Doorframe A.png` | repo:revised | `23873c3414aeed5224197f57df02662a5d29db0f770a2b3b126961742183e198` | — |
| `revised/Structure/Doors/Credits.txt` | repo:revised | `b90a92c378bde477d9df45a926b25aa1f375e9fd71e508b8e6cffa16c46dae95` | — |
| `revised/Structure/Floor/Credits.txt` | repo:revised | `056b180b0196e6f4d519087504452bfbd8d8c7eea1c13c43f1114d1ffdd1acd0` | — |
| `revised/Structure/Floor/Diamond Tile A.png` | repo:revised | `8e726bfc0635eca2db9444c14e7ad9381d27c86a9a2b92f039fb2cb5c86c2d2c` | — |
| `revised/Structure/Floor/Gritty Dirt.png` | repo:revised | `54dc6fff9802f358ece4512fbfe4c2721e71ab53be7933dc65f9ee5a8bec2ccc` | — |
| `revised/Structure/Floor/Subfloor.png` | repo:revised | `10dc49d10f9ee5925fc880ddc9a8f4473e0c44ce9aaf76f387e9b150dcff6651` | — |
| `revised/Structure/Floor/Tile A.png` | repo:revised | `3ba4879c03e8d3c2334bfc87540a9a51dcec08b8ea877330d0ad0e6afd37ba1f` | — |
| `revised/Structure/Floor/Tile B.png` | repo:revised | `57bdf4da621ec0cf7e8996e8bdbe2767e4c7f81a4cf7f59091b8358d2ce7db65` | — |
| `revised/Structure/Floor/Tile C.png` | repo:revised | `9d6981cc0bad03a48889aa020d1df032245a8f1fcac587a11763457d9a2ad762` | — |
| `revised/Structure/Misc/Credits.txt` | repo:revised | `ca479b16ca2e5cd1cb6ba0d0f31cbef40e34f384630e80c2a9b4a8e22411f2ad` | — |
| `revised/Structure/Misc/Drain A.png` | repo:revised | `685d773604004f9ce5b59de53ee691d57d370b69d4488d371308e6b7c5784cf9` | — |
| `revised/Structure/Misc/Fountain A.png` | repo:revised | `32eb7173038aa43e9cc24f143639882950ce200d14b207a65fb11368b5509c77` | — |
| `revised/Structure/Misc/Prison A.png` | repo:revised | `e35d40deb911e169407d20b6e3ccb9efc05af33c700c59adfb0edc8a93260923` | — |
| `revised/Structure/Pillars/Credits.txt` | repo:revised | `dbb1cd301b9cb4458f516211dc4d58d0dfd24ed1dbf2d18856ba0bb0cc1ca152` | — |
| `revised/Structure/Pillars/Stone Pillar A.png` | repo:revised | `9fa1c4e00ca64ab47834b9ada4eee4dd21d675a90b257eb84bb8d0a1bc2c2b11` | — |
| `revised/Structure/Roofing/Credits.txt` | repo:revised | `919fe2605031b6af4da844fee424a8c06203b7b1e65ddfdef44bffd80bf8cdfc` | — |
| `revised/Structure/Roofing/Flat Shingle Roof A.png` | repo:revised | `9e0e44086d5ae9528473e58c5a66d2b2d943e40d7f0208a7832d937e913b7d98` | — |
| `revised/Structure/Roofing/Gable Shingle Roof A.png` | repo:revised | `d78e0a048e9b449e1f45ae5bfd31878d9979c879f53a4332a7f3713e9c089ca7` | — |
| `revised/Structure/Roofing/Roof Trim.png` | repo:revised | `3c47784210ebbc79f7ff4e8815b238b8cfc0af88af0b0cabd7012e94b74a88c8` | — |
| `revised/Structure/Signs/Credits.txt` | repo:revised | `e82a8775f1dbf04f1cb30bac9b83f6903476c3e578f1fb04b788a5c91918fbb9` | — |
| `revised/Structure/Signs/Sign Backgrounds A.png` | repo:revised | `9508252c25b2d3640decbb19a32d59617d81d33a80a1c253d7256db18a9b6123` | — |
| `revised/Structure/Signs/Sign Icons A.png` | repo:revised | `60b5ade8f65fafc32f48292e20398df33e1e39a6614ec5ad3a8c9135c7f15f21` | — |
| `revised/Structure/Stairs/Cement Stairs A.png` | repo:revised | `334bd35c6483202cb727a6819439f9809cc756134fc79dd37a746a236a60b192` | — |
| `revised/Structure/Stairs/Credits.txt` | repo:revised | `05bfcbd7fd5e95e4c5a1854e1c7c2467ed2b6b26c247979d649c55239bd591da` | — |
| `revised/Structure/Wall Borders/Credits.txt` | repo:revised | `e5f086eab3f3d00f0cb3dfeb4a9bf121cc12f84d702c5e5db8875b731cc6c381` | — |
| `revised/Structure/Wall Borders/Plain Edged Border.png` | repo:revised | `6989abe97ff2a2d76df5313a2c7f654e719ddf09cbb15238868dd3f97bf2f002` | — |
| `revised/Structure/Wall Borders/Plain Smooth Border.png` | repo:revised | `50a38480b9d7baee27a38c4034ac75e34f3981677aac7256fd5c89fdd4b0a987` | — |
| `revised/Structure/Walls/Brick Wall A.png` | repo:revised | `bbfbb14a2ecf2319d0fb2cfbd026e3f8c26cd555bd932ef4afd757cf637350fe` | — |
| `revised/Structure/Walls/Brick Wall B.png` | repo:revised | `1080633322d230c8caf43dd0c818ecc5b4b258e49d8eb65c733ddf8350dc04d9` | — |
| `revised/Structure/Walls/Brick Wall Block Edging.png` | repo:revised | `14baa1c4a5b0c3688230530c0421cf62dc90c9227bec2203e2f325b9cb3dcf07` | — |
| `revised/Structure/Walls/Credits.txt` | repo:revised | `ceb46b36c03f0d83f7f274046c7d79586a7f36e72cec922ce071d383e51f22fe` | — |
| `revised/Structure/Walls/Grainy Plain Wall.png` | repo:revised | `9f5b04740b7c551fd5b27636baea5f2dae5996ff0501b035fc61d50cb3867a9b` | — |
| `revised/Structure/Walls/Jagged Stone Walls.png` | repo:revised | `1ee2577aeda6bac783dad9ce986c6f754ee7b5f9f4aa2451691e146ed37fa12a` | — |
| `revised/Structure/Windows/Credits.txt` | repo:revised | `2e3e7ad9cefe95241d51756bb9757e158b1c77eb24c5703430fa3b6e0ea77f22` | — |
| `revised/Structure/Windows/Ornamental Windows B.png` | repo:revised | `688ea2b7aff0156021481d948d535d7f26a808a4719bea5a464f1850c7d6df56` | — |
| `revised/Structure/Windows/Stone Windows A.png` | repo:revised | `1b3644e696570fed11a748f76c3ca16b4bfe0b53b2ad0782b30a246dbfdfb4d1` | — |
| `revised/Terrain/Credits.txt` | repo:revised | `b0f3a11db7ece49cbf5483a36909a8c31310b9169932052710e6a76172d1a6c0` | — |
| `revised/Terrain/flowers.png` | repo:revised | `e698d0db83e5238ea3fcc8783f1294b70312e2170a8856cb5a99ca40e7f6cddb` | — |
| `revised/Terrain/plants_summer.png` | repo:revised | `66ca3a60067d123c02cbae5874c17da1c7a3f0da4142066b9711de79f99228d7` | — |
| `revised/Terrain/terrain_summer.png` | repo:revised | `1251a6ea556330190ccb1e3af166eb69fbec4b7a3f7d51c1f54728abd75bd752` | — |
| `revised/Terrain/trees_summer.png` | repo:revised | `c00e3728ea975c05b77972e3bff1162ddb7eebcaf626046d1f0c81c6824af674` | — |
| `revised/Terrain/wildflowers_summer.png` | repo:revised | `ec0774429f514ae192f25466ccfd5cbaa3426f23e4533df7621e2d42e3de9f3a` | — |

### Páginas de origen

- **Murciélago, "[LPC] Bat combined/extended" (Evert):** https://opengameart.org/content/lpc-bat-combinedextended, licencia **OGA-BY 3.0** (revisada a mano el 2026-11-29). Atribución pedida: *"[LPC] Bat extended" by bagzie and bluecarrot16* (Evert pide no acreditarlo a él). En el servidor se llama `bat_2.png`.
- **Letra del juego, Pixel Operator (Jayvee Enaguas):** https://www.dafont.com/pixel-operator.font, licencia **CC0 1.0** (el `LICENSE.txt` del zip). Se usa `PixelOperatorHB.ttf`.
- **Packs que ya no se usan en el juego** (quedan solo como referencia; ver abajo):
  - `lpc-monsters.zip`: https://opengameart.org/content/lpc-monsters
  - `Atlas.zip`: https://opengameart.org/content/lpc-tile-atlas
  - `dungeon.zip`: https://opengameart.org/content/lpc-dungeon-elements (está en la colección https://opengameart.org/content/lpc-collection)
  - `ItemsAndEffects.zip`: https://opengameart.org/content/lpc-items-and-game-effects

  En el servidor tres de ellos tienen otro nombre (`Atlas_0.zip`, `dungeon_0.zip`, `ItemsAndEffects_0.zip`): `Atlas.zip` y `dungeon.zip` existen, pero son otros archivos.

## Regenerar documentos y vistas previas

```powershell
node tools/arte/generar.js
```

Hace esto:
- Reescribe `docs/arte-catalogo-lpc.md` y `docs/arte-licencias.csv`.
- Genera en `assets_src/lpc/_previews/` las vistas previas y los borradores de objetos y de lanza. Contienen arte de terceros con atribución obligatoria, por eso no se suben.
- Verifica el registro: licencias de personajes, rutas y enlaces. Es normal que liste `torso_clothes_longsleeve` como pieza citada sin fila: el inventario la nombra para decir que no se use.

Para cambiar el registro de licencias se edita `tools/arte/registry.js`, no el CSV.

## Ya no se usan en el juego

Desde 2026-11-29 todo el arte del juego tiene que ser CC0 u OGA-BY (CC-BY, CC-BY-SA y GPL quedan afuera por la cláusula anti-DRM y Play Store). LPC Tile Atlas (CC-BY-SA), LPC Monsters (CC-BY-SA/GPL), Items and game effects y Dungeon Elements del zip quedan solo como referencia en `assets_src/`.
