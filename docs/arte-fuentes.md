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
| `revised/Terrain/Waterfall.png` | repo:revised | `5225ab0a7451a90d3b9b4cad37188b63467dc61797369fcec746b583a270dcb6` | — |
| `revised/FX/Water Reflections.png` | repo:revised | `3b6601fb1a75b0dd37a16711e582ee8a242e624c04caadaefa41555cc63adfa7` | — |
| `revised/Terrain/Rocks, Cliffs.png` | repo:revised | `aa7b4cb7e20ca8f95071eaa41373ecdacf8995a440595d58b10ec7d1ad243256` | — |
| `revised/Terrain/tilled_soil.png` | repo:revised | `4b2bfa6d9b7140f50cdba08a39472e745f065bba65002fe331bcf39580e1a09f` | — |
| `revised/FX/Credits.txt` | repo:revised | `9e953fe4166a8a37d62e711ef5d74b12606196c467bec202841096e834c79f2a` | — |
| `revised/FX/WaterRipple.png` | repo:revised | `0157ad0bb20361c6788f56642033dbd10ea5c4114317e82f179d0dcaa3b5bd92` | — |
| `revised/Terrain/cliff_summer.png` | repo:revised | `94bd2ddb2c51677498453486092ef28e57e0c1880f4334359189229590298147` | — |
| `revised/Terrain/flowers.png` | repo:revised | `e698d0db83e5238ea3fcc8783f1294b70312e2170a8856cb5a99ca40e7f6cddb` | — |
| `revised/Terrain/plants_summer.png` | repo:revised | `66ca3a60067d123c02cbae5874c17da1c7a3f0da4142066b9711de79f99228d7` | — |
| `revised/Terrain/terrain_summer.png` | repo:revised | `1251a6ea556330190ccb1e3af166eb69fbec4b7a3f7d51c1f54728abd75bd752` | — |
| `revised/Terrain/trees_summer.png` | repo:revised | `c00e3728ea975c05b77972e3bff1162ddb7eebcaf626046d1f0c81c6824af674` | — |
| `revised/Terrain/wildflowers_summer.png` | repo:revised | `ec0774429f514ae192f25466ccfd5cbaa3426f23e4533df7621e2d42e3de9f3a` | — |
| `revised/Objects/Furniture/Beds/Beds, Single  A.png` | repo:revised | `d58e55afc4abbe8782bfd28116bbf4b63e9f1e1c088209fd2bff4f26c6c6a84c` | — |
| `revised/Objects/Furniture/Beds/Beds, Single B.png` | repo:revised | `f49959d936a85bc424f183e2ba650f5a9e6d98bd362163fbf2e63afe6966856d` | — |
| `revised/Objects/Furniture/Beds/Credits.txt` | repo:revised | `48ae51a076a0016e533e829de641d2254799b610490ba2e00868fdd4a62d02b0` | — |
| `revised/Objects/Furniture/Cabinet.png` | repo:revised | `1d3e959626365e288bb7e0b7b89dd65a6b422fe8d17e9f8599c5a1a8e0f2935a` | — |
| `revised/Objects/Furniture/Dresser.png` | repo:revised | `a2ba85b9b3e478711f07c07c4040c71d3864f46d06d22d56d56b30f3e809db2f` | — |
| `revised/Objects/Furniture/End Table.png` | repo:revised | `9aa5ffd054cd65915e758ec6b9da4e46af035ad210c5c2c5cd3cf1674c41b57d` | — |
| `revised/Objects/Furniture/Fireplace.png` | repo:revised | `8536955ed50a551b8417c620b387f32fcfd5bb9a26acdef18fe159379f71144b` | — |
| `revised/Objects/Furniture/Rugs/Credits.txt` | repo:revised | `154ff81f52441afe43d722f7ebd8d19f0fd1a2af363e5d712157cf33c8d603c0` | — |
| `revised/Objects/Furniture/Rugs/Swirling Vine Rug.png` | repo:revised | `40255017b36b59fbd08166dd77195df7b12397d69912a6f8395ece3dfebcef1d` | — |
| `revised/Objects/Furniture/Seating/Bar Stools.png` | repo:revised | `b9b98695eb5fbdf14ee4108b0c34bf7245954510447d65b23e2bb5b503f2b42c` | — |
| `revised/Objects/Furniture/Seating/Chair, Dining A.png` | repo:revised | `af76ce09777e65143f89201648a023ef68587ea1db5a248b06beb2581c381c33` | — |
| `revised/Objects/Furniture/Seating/Credits.txt` | repo:revised | `25d3bc8e9a150d05735617381208687eef992e34a9d2f2859678fe88d7e781f0` | — |
| `revised/Objects/Furniture/Seating/Ottoman, Long A.png` | repo:revised | `892ce2bdffa9cf82f459c4f19266a70e79679384d10a6c193cc61dd637c2dd3e` | — |
| `revised/Objects/Furniture/Smithing/Anvils.png` | repo:revised | `0c6062c22bf63691b3f2698b46963a57f1b479dff343e871d6b331be78052afc` | — |
| `revised/Objects/Furniture/Smithing/Bellows.png` | repo:revised | `8b289d1453b44fdbcbcb84e8279391c44be57d8367390cd05856138a2f42c74b` | — |
| `revised/Objects/Furniture/Smithing/Coal Piles.png` | repo:revised | `6bdbc01d9c2bb231328a9c4ab33ffc4479e6facb5c8a13be321d7f1853d7d32e` | — |
| `revised/Objects/Furniture/Smithing/Credits.txt` | repo:revised | `23f9c8ceb65f5b7291840d9dc83f7352f88eca9b9465b7c1fc1c198b490e40fa` | — |
| `revised/Objects/Furniture/Smithing/Forge A.png` | repo:revised | `2c5b0ae2abcb811ed3f96e8d85b9f6f210ab81104536dae09ee7c1fe98eeaeb0` | — |
| `revised/Objects/Furniture/Smithing/Grindstone.png` | repo:revised | `b4ac0fd6cdcf9813e1c36a1844bf8080d2cbda413cc5ef193d98d1230e115028` | — |
| `revised/Objects/Furniture/Smithing/Workbench, Smith.png` | repo:revised | `2b6a6381ee3b0c15c84144eec77ead9dac1701ea6a745433c110258650c16b8b` | — |
| `revised/Objects/Furniture/Stone Slab.png` | repo:revised | `e608c2e98d8d5f6e1fedfa349826eed6d408beaf56b91afd036b9825d5491279` | — |
| `revised/Objects/Furniture/Table, Rough Wood.png` | repo:revised | `bb1a846dbab420a3d2670937f4892265eb5f33814f9b556a486fa307977c7590` | — |
| `revised/Objects/Furniture/Trough.png` | repo:revised | `96a8ccc78d38631e554170ddccb119a0c7f9d487edd4150f3be268302e5fd954` | — |
| `revised/Objects/Small Items/Baskets A.png` | repo:revised | `4530ed48a053ad3221e896d8c743e035948b911fd19c3948c4b66e577116003e` | — |
| `revised/Objects/Small Items/Buckets.png` | repo:revised | `dc35c4e1cc69494b45aec6cfaa1613d6692cd69626fab0177e56e37d1fe88af4` | — |
| `revised/Objects/Small Items/Dishes A.png` | repo:revised | `88221d8d7b8b710c3929d3557caa7585cdd5af12f5108a4c008b83cde9098f34` | — |
| `revised/Objects/Small Items/Fire, Fireplace.png` | repo:revised | `df74ef7d2b60a0d7dd1029ef2f10cf1d2caccfb3e4bbb97b9e87ad22c0aa4240` | — |
| `revised/Objects/Small Items/Flowers.png` | repo:revised | `e5e54d428557c50e779695747834e66e5c0d34c9f0472767ed69585579f26c63` | — |
| `revised/Objects/Small Items/Hay & Straw.png` | repo:revised | `fc7c37215c369b501c63e2bad54b8380cdff4cfc013d95a09235d2979730d230` | — |
| `revised/Objects/Small Items/Lumber.png` | repo:revised | `9c703031e6e8c03d596244980cad2aec6688c83b38bf5449d09dd5deba6dba76` | — |
| `revised/Objects/Small Items/Tools, Smithing.png` | repo:revised | `74f07b16d6c4874cbe7166250c03fccfa30ed404e5cd60269e66f87623050062` | — |
| `revised/Objects/Wall Items/Curtains.png` | repo:revised | `6eccf8ce365aa56fb7c1397a7608c592a57efc102fec83c5c0a6e333a8a94963` | — |
| `revised/Objects/Wall Items/Paintings, Landscape.png` | repo:revised | `93c6e7a4f1bb3365e4a5ef60ccf8dcacc0bf19d27a2cbd578f1aff1b631735c8` | — |
| `revised/Structure/Bridges/Credits.txt` | repo:revised | `7a304cfac3df7f7e81285a714a3b81ba67e7df22edce2a8f9ba66c890ef54d9e` | — |
| `revised/Structure/Bridges/Wood Bridge A - No Rails.png` | repo:revised | `f514822ea07fad29cdcf53c3e819f3c38fd49c20d9f74962cef806ed53425093` | — |
| `revised/Structure/Bridges/Wood Bridge A - Rails.png` | repo:revised | `e390086ef0a6c02799006cc0a63ad6554e1fd90cb9f2c623bfd0c6c1b33fad1a` | — |
| `revised/Structure/Doors/32x64px Doors/Doorframe A Shadows.png` | repo:revised | `e9ba645bdbf2b7bc61b9c22fdacb298afa914b7569920a19da14688c10f66ba6` | — |
| `revised/Structure/Fences/Credits.txt` | repo:revised | `25395ff1df8d6cf395a481b4d41b7e31bfe0887a39e64850d8142a5c0ebd962c` | — |
| `revised/Structure/Fences/Ornamental Fence A.png` | repo:revised | `5bd584f915d4d52ddaefae9775947aff50c0619fdd252ed80182d23400b5d711` | — |
| `revised/Structure/Fences/Plain Fence A.png` | repo:revised | `75c4675199e3bac5f60ebab6092b64f05b285dc68397595d80be119635599c2f` | — |
| `revised/Structure/Floor/Herringbone A.png` | repo:revised | `250375b18208e694102b855ab0a9da65e288f52d8bf4a5bf12a2955cbd451e6b` | — |
| `revised/Structure/Floor/Wood Floor A.png` | repo:revised | `dbce22679bc0469c4063c626504d98b469b2fdf279e9630b7021ffbcfb113f9d` | — |
| `revised/Structure/Floor/Wood Floor B.png` | repo:revised | `0c9e5393b22c3fb63f498d41b7ec6b61d441ca5b750f9f249635420943f498f0` | — |
| `revised/Structure/Misc/Trellis A.png` | repo:revised | `f27ba58b3363914db58dbefcf7e967cd59f64d21564a62a1912cd8d3bc216b9a` | — |
| `revised/Structure/Roofing/Brick Chimney A.png` | repo:revised | `5b428207b5aacbea65ca7b462049ee85b035b336affcb8ad7db91deacc7abdb3` | — |
| `revised/Structure/Roofing/Hipped Shingle Roof A.png` | repo:revised | `fbc3b32a439f1906cc567a5da2540fd76e4825a7f496abb99b4a2ce38b060fa5` | — |
| `revised/Structure/Structures/Brick House A.png` | repo:revised | `6396c0c396fec2956ff5617df20a2061fc1650c4f585ac41962f12634c9150c1` | — |
| `revised/Structure/Structures/Brick House B.png` | repo:revised | `bfac6cbb375bcd775b3e184f5ba31bae03287e58a26b97af72b386bbbfba0259` | — |
| `revised/Structure/Structures/Credits.txt` | repo:revised | `1315c96f1e19b7ca02b1af58609fbfe6c1c7dc491fd70c0b94a0088693c715ed` | — |
| `revised/Structure/Structures/Paneled House A.png` | repo:revised | `576434a3c3079259e8a503827e54a2eed1bd9ee8beae48f060c634d13ea2cdac` | — |
| `revised/Structure/Walls/Half-Wall Paneling A.png` | repo:revised | `a6c37e99959ae16d3df731b04d7af245a72767130e696b08b6475aa883675c91` | — |
| `revised/Structure/Walls/Molding.png` | repo:revised | `7c9713c1a320bd1c7f816deb23b1cb45a0e041e2f43c3184d19f69a9878f262e` | — |
| `revised/Structure/Walls/Painted Walls.png` | repo:revised | `93303c755db676a7010d2b40ae9d050e12541494e5734a3019c0b608145c9ce3` | — |
| `revised/Structure/Walls/Panels A.png` | repo:revised | `3c61ce8ff88fd4bc97a3e3bd5af40b361afc697a06602024e9c7a14c131203e5` | — |
| `revised/Structure/Walls/Siding, Plain.png` | repo:revised | `1f09561bbaf8d21da6b12f9b178540e7249b3c9a675ca5f2b27ad8bd6c921c19` | — |
| `revised/Structure/Windows/Stone Windows A - Emission.png` | repo:revised | `574d5aecd57cb4c1345e2886f9d91dbd22c12669622ee5e22b8821af121664e4` | — |
| `revised/Structure/Windows/Window Awnings A.png` | repo:revised | `f8f9f3acc2165d371bb0e1861c1e7b42f342b6484eff079379af0e8cf6ca3b62` | — |
| `revised/Terrain/Rocks, Grasslands.png` | repo:revised | `615a67744c0c57d14d009ced1ea4fab34b24560ad9c08812da7eb01f80082c1b` | — |
| `revised/Terrain/mushrooms.png` | repo:revised | `b83d21f0ffbbe5d21963d4ccc1f28baae6cca6bedc901cd54924f9a3c370354a` | — |
| `revised/Objects/Furniture/Desk, Vanity.png` | repo:revised | `8c59b2b64c1f244eb79b8b5a07893a8de4f5b23a3d6567c1d485e64a79d29120` | — |
| `revised/Objects/Furniture/Clock, Grandfather.png` | repo:revised | `2e48831aa80bc7600dd7e827745e001debd5cea06f09071652e8f45b472ab80a` | — |
| `revised/Objects/Furniture/Sawhorse.png` | repo:revised | `a76bd9d529159a34b9f8120b78f2c99b732a31ee762419a7f9448c823178c8ac` | — |
| `revised/Objects/Furniture/Workbench, Carpentry.png` | repo:revised | `82c237c507c40855642ce947008e42fbd7b609ebeb62c23eb363a35eca860298` | — |
| `revised/Objects/Furniture/Cauldron.png` | repo:revised | `561a383053ffea228f764317af77f0d3834b549ec147660fc835255282a230e4` | — |
| `revised/Objects/Furniture/Mirror, Standing.png` | repo:revised | `3a431606ee7cbffe19168ad67f82d5124112a9c223bd08dc6fbe7910c82cf932` | — |
| `revised/Objects/Furniture/Ladder.png` | repo:revised | `8ad361399f0170fd0ce233804d8676b79fbdbee151cda0675553ec43d498e3b2` | — |
| `revised/Objects/Furniture/Fireplace, Cast Iron.png` | repo:revised | `36c9be7277b56b1bb5f871ea40d4bb58b6aa9256acb723239d475a5b470db7e2` | — |
| `revised/Objects/Furniture/Seating/Chair, Dining B.png` | repo:revised | `4e8183d8150eea93105b348676dd16a446a4a2e11d3b3986a8a383356f46673e` | — |
| `revised/Objects/Furniture/Seating/Chair, Sofa A.png` | repo:revised | `705f377ebaf24a583fb618202a800c9c6488d541d3b612fac3f5f9bf33fd4201` | — |
| `revised/Objects/Furniture/Sewing & Weaving/Loom.png` | repo:revised | `6d74da58994db8bea2d02c953847db1e779fdd7e8187f6a981d1ec35b6b51d36` | — |
| `revised/Objects/Furniture/Sewing & Weaving/Spinning Wheel.png` | repo:revised | `d45580649bd8453cb8d9440dbd2bd969d9124838e047f2eac85eb4cd5e2f525d` | — |
| `revised/Objects/Furniture/Sewing & Weaving/Credits.txt` | repo:revised | `b70cab1a415cd79c2785d2c35f6ad503d6e4ef8c8e2b1ee4b2c75c2f5559c641` | — |
| `revised/Objects/Small Items/Lighting, Table.png` | repo:revised | `16a90021cabee1a5878fd5b6f23ce9d10fea461496062b1b62a1b983706e18ad` | — |
| `revised/Objects/Small Items/Loose Paper.png` | repo:revised | `3da8463b310f8e71175b69ec3aac64c2f45efe7f89c783eaa94c24f60b7bb9ba` | — |
| `revised/Objects/Small Items/Tools, Carpentry.png` | repo:revised | `5bd5ce07ad8e632aa23b10f5f1a7c9588eaea84a1bf66a68bc37c62afd730ff1` | — |
| `revised/Objects/Small Items/Sawdust.png` | repo:revised | `dedc9fecdbb48223c94378584026eae7e943f0eb7363ff586a6abc1aa098d850` | — |
| `revised/Objects/Small Items/Kitchen Clutter A.png` | repo:revised | `6b4d0b97b9498bf733943de00b6c3a307d5be2a6794e7c9b4287399e21f6c6e2` | — |
| `revised/Objects/Small Items/Pillows.png` | repo:revised | `e91b0993e38bb8cd906b57024dbc0cc8d0fd5b579973e185dbdede544658a6f4` | — |
| `revised/Objects/Small Items/Fireplace, Accessories A.png` | repo:revised | `fc24919ca5b275c1547325900fd2963444b0106f2fafa1e0a4d78dfd0e18d74a` | — |
| `revised/Objects/Wall Items/Paintings, Portraits.png` | repo:revised | `833056185812f382a17b28da1aab35390fed64b8886e3bc48a5c52bc58b30e17` | — |
| `revised/Objects/Wall Items/Paintings, Still Life.png` | repo:revised | `953b5bc48a01b121bcab3eb79dee8637f06a2f324dd25531d8ceaa25c7787004` | — |
| `revised/Objects/Wall Items/Mirrors.png` | repo:revised | `96083be6e683de8cc2a9fa5277010daf1af739603b26e6f477c43cb0336e7e12` | — |
| `revised/Structure/Stairs/Wood Interior Stairs A.png` | repo:revised | `e770327488445c7257ebeeb55364e46ba5751e74f1a3917d377ed843cdfd30eb` | — |
| `revised/Objects/Small Items/Fire, Camp.png` | repo:revised | `affd9567d0062c7791bc49553b1e64b7ac6eed2b77e71daae71843f331b1bea7` | — |
| `explosion-7/explosion1_5.png` | https://opengameart.org/sites/default/files/explosion1_5.png | `b89c9e2b565147fa5ae1fdae955d2b6cab0bd1f2b91065150cfdac49ef2f0f52` | — |
| `_descargas/sfx_breaking_and_falling.zip` | https://opengameart.org/sites/default/files/sfx_breaking_and_falling.zip | `e6ee04d91c5f4d30cfda1260d2c9d1faf96fda36319287215fbd07bcb1a80451` | `sfx-breaking/` |

### Páginas de origen

- **Murciélago, "[LPC] Bat combined/extended" (Evert):** https://opengameart.org/content/lpc-bat-combinedextended, licencia **OGA-BY 3.0** (revisada a mano el 2026-11-29). Atribución pedida: *"[LPC] Bat extended" by bagzie and bluecarrot16* (Evert pide no acreditarlo a él). En el servidor se llama `bat_2.png`.
- **Letra del juego, Pixel Operator (Jayvee Enaguas):** https://www.dafont.com/pixel-operator.font, licencia **CC0 1.0** (el `LICENSE.txt` del zip). Se usa `PixelOperatorHB.ttf`.
- **Explosión, "Explosion 7" (BenHickling, 2018):** https://opengameart.org/content/explosion-7, licencia **CC0** (revisada a mano el 2026-12-02). Hoja de 10 × 5 cuadros de 100 px; en el servidor se llama `explosion1_5.png`.
- **Sonidos, "75 CC0 breaking / falling / hit sfx":** https://opengameart.org/content/75-cc0-breaking-falling-hit-sfx, licencia **CC0** (revisada a mano el 2026-12-02). Golpes, roturas y caídas de piedra, madera, metal y vidrio; se usan para los puzzles de la mazmorra.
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
