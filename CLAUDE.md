# Los Diez Sellos (The Ten Seals; repo BigGame)

El nombre del juego está solo en `i18n/textos.csv` (`GAME_NAME`, `GAME_SHORT`); todo lo lee de ahí (`GameTitle`, `tools/nombre_juego.ps1`, `tools/arte/logo.js`). BigGame es el nombre interno (`config/name`: carpeta del guardado y clave del localStorage): no se cambia.

Acción y aventura de aldea y mazmorra (con bajadas; ya no es roguelite), Godot 4.7, celular en horizontal, resolución base 640×360, pixel art nítido (filtro Nearest).

- **Estado actual, decisiones vigentes y próximo paso: [docs/estado.md](docs/estado.md)** (leerlo al empezar).
- Diseño: [docs/gdd-roguelite.md](docs/gdd-roguelite.md)
- Guía visual (paleta, luz, reglas y vara de calidad): [docs/diseno/biblia-de-arte.md](docs/diseno/biblia-de-arte.md). La skill `/pulido-visual` la aplica, pero es manual: solo corre cuando el usuario la escribe. Hasta tener la base jugable, a los hitos les alcanza con un visual aceptable.
- Arte, qué se usa y qué falta: [docs/arte-inventario.md](docs/arte-inventario.md)
- Licencia de cada pieza: [docs/arte-licencias.csv](docs/arte-licencias.csv) (se edita en `tools/arte/registry.js`)
- Reconstruir `assets_src/` en otra máquina: [docs/arte-fuentes.md](docs/arte-fuentes.md)
- Mundo, mazmorra de la zona 1, historia (con el giro final; no mostrar a testers) y assets que faltan: [docs/diseno/](docs/diseno/).
- v0.1: diseño en [docs/superpowers/specs/2026-11-29-v01-combate-design.md](docs/superpowers/specs/2026-11-29-v01-combate-design.md), plan en `docs/superpowers/plans/`.

Se responde en español.

## Reglas para Claude

- **Modo ahorro de límite:**
  - Respuestas cortas.
  - Sin subagentes salvo que lo pida.
  - Leer los archivos por partes y solo lo necesario; no volver a leer lo que ya se leyó en la sesión.
  - Mientras se trabaja, correr solo los tests relacionados; la suite completa (`-All`) antes de cada commit de fase.
  - Preguntar antes de tareas grandes.
- Antes de cambios grandes, proponer el plan en pocas líneas y esperar el OK.
- Al cerrar cada hito, actualizá `docs/estado.md`.
- **Decisiones chicas:** las toma Claude y las lista al final de la fase.
- Commits chicos y descriptivos, uno por funcionalidad. Al cerrar una fase: commit, push, captura, lista de decisiones y **publicar en itch y en GitHub Pages**.
- **Publicar es siempre en los dos lados** (regla del usuario, 2026-12-18): cada vez que se sube a itch (`tools/publish_itch.ps1`) se sube también el mismo build al repo `the-ten-seals` (`tools/publish_pages.ps1 -SkipExport`), para que todos puedan jugar la última versión en https://aguscarretto.github.io/the-ten-seals/. Después se comprueba que esa página ya sirva la versión nueva.
- Después de cada cambio, correr los tests headless que corresponden y revisar errores en la salida.
- No editar archivos `.import` ni la carpeta `.godot/`. **Excepción:** las imágenes ilustradas grandes (prólogo, título, carga y las que vengan, en `assets/prologo/`) se importan con pérdida (`compress/mode=1`, `compress/lossy_quality=0.8`), después de achicarlas a 1920×1080 como máximo con `tools/achicar_imagenes.gd`. El resto de los `.import` sigue sin tocarse.
- No agregar dependencias ni plugins sin preguntar.
- Los valores de balance viven en `data/`, no en el código.
- `core/` (copiado de Pozo Profundo) no depende de nada de `game/`.
- Todo texto visible usa `tr("CLAVE")`, con la clave en `i18n/textos.csv` (columnas `keys,en,es`). `tests/i18n_test.gd` lo exige.
- **Letra:** Pixel Operator HB (CC0) por `assets/fonts/ui.tres` (1 px entre letras, aire entre líneas), sin suavizado (`UiText.setup()`). Solo dos tamaños, `UiText.SIZE` (16) y `UiText.BIG` (32): otro tamaño reparte los píxeles desparejos. Las flechas, la tilde, la cruz y el "seguir" (→ ← ↑ ↓ ✓ ✗ ▶) salen de `assets/propio/simbolos.fnt` (`node tools/arte/simbolos.js`). `tests/glyphs_test.gd` falla si un texto usa un carácter que la letra no tiene o un tamaño suelto; `tests/hud_layout_test.gd`, si algo de la interfaz fija se encima.
- En los tests (`--script`) los autoloads no existen como identificadores al compilar. Lo que el juego necesita desde scripts usa `class_name` (por ejemplo `Controls`, `CombatData`, `HitFx`), y los autoloads se buscan con `get_node("/root/...")`.

## Arte, créditos y licencias

- `assets_src/` nunca se sube a GitHub; Godot la ignora con `.gdignore`. Se recrea con `tools/arte/bajar_fuentes.ps1` (ver Comandos).
- `importar.js` copia las fuentes y sonidos de `externos` desde `../pozo-profundo`; si en esa PC no está, usa la copia que ya está en el repo.
- **Todo el arte y el sonido: CC0, OGA-BY o COMERCIAL-VERIFICADA** (decisiones del 2026-11-29 y 2026-11-30). CC-BY, CC-BY-SA y GPL quedan bloqueadas por la cláusula anti-DRM y Play Store. Excepciones: fuentes SIL OFL y arte propio.
  - **COMERCIAL-VERIFICADA:** packs comprados o encargados. Cada uno va en `docs/licencias/packs.json`, con la licencia guardada en `docs/licencias/<pack>/` (con su sha256), revisada a mano y con una cita que pruebe que permite juegos comerciales, Play Store y productos hechos con IA. Procedimiento: `docs/licencias/README.md`. Lo valida `tools/arte/comerciales.js`. El protagonista sigue siendo solo CC0/OGA-BY. LPC Tile Atlas, LPC Monsters, Items and game effects y el zip de Dungeon Elements ya no se usan.
- Fuentes de arte libres: el generador LPC (piezas CC0/OGA-BY), **LPC Revised de ElizaWy** (OGA-BY; licencia por archivo en su `Credits.txt`, que lee `tools/arte/revised.js`) y el murciélago de Evert (OGA-BY). Ver `docs/arte-fuentes.md`.
- **Lo único que entra al juego** se elige en `data/art/seleccion.json`.
  - `node tools/arte/importar.js` copia a `assets/` solo esas capas, animaciones y recortes, más las fuentes y sonidos de `externos`.
  - Genera `data/art/parts.json` (paper doll), `data/art/tiles.json`, `data/credits.json` y `CREDITS.md`.
  - Después hay que correr `godot --headless --path . --import`.
- El arte propio lo dibuja `node tools/arte/propio.js` (`assets/propio/`).
- `tests/licenses_test.gd` exige crédito para cada PNG, CC0 u OGA-BY para el protagonista y packs comerciales verificados.
- **El export web falla** si un asset no tiene crédito, tiene la licencia "sin confirmar", no es CC0/OGA-BY o es de un pack comercial sin verificar (`importar.js --check`). `importar.js` además se niega a importar piezas que no lo sean.
- Recortes de `seleccion.json`: `[x, y]` (32×32, sirven de tiles) o `[x, y, w, h]`; `hojas` copia hojas enteras (monstruos fuera del generador).

## Estructura

```
core/        Save, Settings, Audio, web_* (de Pozo Profundo; autoloads Save, Settings, Audio)
game/
  controls.gd    teclas (autoload ControlsSetup + clase Controls)
  credits.gd     lectura de data/credits.json
  combat/        reglas puras: CombatData (data/combat.json, data/enemies.json), Health, Targeting, Cooldown
  character/     CharacterVisual (paper doll: un Sprite2D por capa LPC, shader de paleta, tinte y destello)
  player/        Player
  enemies/       Enemy (base) y Skeleton
  room/          Room: plano (data/rooms/*.txt) + receta (data/rooms/recetas/*.json); WallTops, WallShadows
  fx/            HitFx (pausa, chispas, números), SwordTrail (estela), TargetMarker (marca del blanco)
  view/          GameCamera (suavizado, adelanto, sacudida y empujón), Vignette
  ui/            UiText (letra), Hud, TouchControls, EndPanel, CreationPanel, el menú del jugador (InventoryPanel y menu/) y los carteles de la aldea
  dungeon/       mazmorra por salas: FloorPlan, DungeonFloor, Door, DungeonState, DungeonBits (llaves, palanca), RoomPuzzle y las piezas de los puzzles
  main.gd        arma la sala y reinicia
data/        combat.json, enemies.json, sounds.json, rooms/, art/ (seleccion.json, parts.json, tiles.json), credits.json
i18n/        textos.csv
tests/       tests headless (test_base.gd de Pozo)
tools/       run_tests.ps1, export_web.ps1, serve_web.mjs, find_godot.ps1, screenshot.gd, arte/
```

## Comandos (desde la raíz)

- Godot: `$env:GODOT`, si no `C:\Godot`, si no el de Descargas (`tools/find_godot.ps1`).
- Tests rápidos: `powershell -File tools/run_tests.ps1`; todos (antes de cada commit de fase): `-All`; uno solo: `-Filter "player*"`.
- Importar arte: `node tools/arte/importar.js` y después `godot --headless --path . --import`.
- Fuentes de arte (`assets_src/`): `powershell -File tools/arte/bajar_fuentes.ps1` la recrea desde cero o completa lo que falte (unos 100 s desde cero; saltea lo que ya está bien). Lee el manifiesto de `docs/arte-fuentes.md`: generador LPC y ElizaWy fijados a su commit, archivos de OpenGameArt y de ElizaWy con su sha256, y los zips con su carpeta. `-SoloVerificar` solo informa (sale con 1 si algo falta o difiere); `-Destino` usa otra carpeta. Si cambia una fuente, se actualiza el manifiesto, no el script. Las vistas previas (`_previews/`) las genera `node tools/arte/generar.js`.
- Primera vez en una PC: `godot --headless --path . --import` antes de los tests (sin `.godot/` fallan todos por no encontrar las clases).
- Captura: `godot --path . --windowed --script res://tools/screenshot.gd -- docs/capturas-v01/etapa1.png`. Las herramientas con `--script` nunca tocan la partida guardada (arrancan sin guardado; `--ranura=<nombre>` usa `user://save_<nombre>.json`; `tests/tool_save_test.gd`).
- Recorrido de jugador nuevo (revisiones): `godot --path . --windowed --script res://tools/recorrido.gd -- [carpeta]`. Capturas de R2: `tools/capturas_r2.gd -- <sub-hito> [antes|despues]`.
- Menú de desarrollo: solo con el binario del editor o `-- --dev` (`DevMode`): F10 o 5 toques a la versión al pie del Menú. El menú del jugador es uno solo con pestañas (`InventoryPanel`; ver R3.6b); Volver al título está en Opciones.
- Web: `powershell -File tools/export_web.ps1` y después `node tools/serve_web.mjs` (imprime la URL para el celular en la misma red).
- itch.io: `powershell -File tools/publish_itch.ps1` exporta y hace `butler push` del zip al canal `html5` (juego en `tools/itch_target.txt`; `-DryRun` para probar). butler 15.32.0 está en `%LOCALAPPDATA%\butler` (de https://broth.itch.zone/butler/windows-amd64/15.32.0/archive/default, firmado por itch corp.); la sesión se abre una vez a mano con `butler login`.
- GitHub Pages (versión instalable): `powershell -File tools/publish_pages.ps1` exporta, revisa las licencias y sube solo el build a un repo público aparte (por defecto `the-ten-seals`; `tools/pages_target.txt` o `-Repo` lo cambian; nunca el repo del código). `-DryRun` arma `build/pages/` sin subir; `-SkipExport` usa el export que ya está.
- Pruebas del build web con Playwright (solo herramientas, `tools/web/`; la primera vez `npm install --prefix tools/web` y `npx --prefix tools/web playwright install webkit`):
  - `node tools/web/probar_iphone.js [build] [salida] [--motor webkit|chromium|chromium-iphone]` recorre carga, título, prólogo, casa, aldea, piso 1 y mapa con toques, con capturas y memoria. Chromium usa el Edge instalado.
  - `node tools/web/comparar.js <build A> <build B> --motor webkit|chromium|escritorio --veces 3` compara tiempo hasta el título, bajada y memoria.
  - Es una aproximación: WebKit en Windows no tiene el límite de memoria del iPhone ni Web Audio.
- Memoria en Godot (PC): `godot --headless --path . --script res://tools/medir_memoria.gd -- [salida.json]`.

## Combate (v0.1)

La prioridad 1 del juego es que los gráficos y la fluidez de animación y movimiento sean impecables. Todos los valores de sensación de juego están en `data/combat.json`.

- **Pantalla:** stretch `canvas_items` con escala entera (`scale_mode = integer`) y filtro Nearest: el arte queda nítido y el movimiento y la cámara se ven suaves, sin escalones. Las franjas que deja la escala entera son del color oscuro de la mazmorra.
- **Fluidez:**
  - Interpolación de física activa: lo que se mueve en `_physics_process` (jugador, enemigos, cámara) se dibuja suave a 90/120 Hz.
  - Al teletransportar algo, llamar a `reset_physics_interpolation()`.
  - `Main._warm_up()` muestra una vez, fuera de la vista, las chispas y la estela, para que el primer golpe no se trabe compilando shaders.
- **Movimiento:**
  - Aceleración y frenado (`player.accel` / `decel`).
  - `walk` va a la velocidad del desplazamiento (`walk_anim_speed`) y su ciclo salta el cuadro 0 ("de pie"; `CharacterVisual.LOOP_FROM`).
  - Se usa `walk` porque la espada no tiene hoja de `run`.
- **Ataque (`attack.steps`):** `slash` → `backslash` → `halfslash`. Cada paso tiene:
  - `active`: cuadros donde pega; `backslash` tiene dos ventanas, así que pega dos veces;
  - `lunge`: avance que frena en paredes y no pasa al enemigo;
  - `hitstop`: más largo en el tercero;
  - `pitch` del sonido, `camera_kick` hacia el golpe y `trail_dir` de la estela.
  
  El arte de la espada ya trae el barrido. La estela propia es suave y aditiva, y las chispas salen en la dirección del golpe.
- **Puntería:**
  - Elige el más cercano dentro de un cono (`cone_deg`) hacia donde mira o camina; si no hay nadie en el cono, el más cercano en `aim_radius`.
  - Mantiene el blanco durante el combo (`keep_target_radius`).
  - Marca sutil debajo del elegido (`feel.marker`).
  - Mantener el botón re-ataca solo.
- **Cámara (`GameCamera`):** sigue con suavizado, se adelanta hacia donde camina y queda dentro de la sala. La sacudida y el empujón usan reloj real.
- **Esquive (dash, R3.7c):** impulso con los cuadros de `jump`, estela de siluetas e invulnerabilidad. Atraviesa enemigos, nunca paredes. No está al empezar: se aprende (`Player.can_dash`, `Progress.has_skill("dash")`).
- **Poción:** botón de objeto. No se gasta con la vida llena.
- **Esqueleto:** 120 de vida. Se acerca, avisa en rojo durante `windup` y pega si el jugador sigue en rango y delante de él. Un golpe no corta el aviso, pero el retroceso del remate lo puede sacar de rango.
- **Sensación de golpe** (valores en `combat.json` → `feel`):
  - destello blanco, retroceso, pausa del golpe (`time_scale` 0, con reloj real), sacudida de cámara y números (VT323);
  - "Reducir efectos" (Settings) saca la sacudida y el destello.
- **Muerte:** cámara lenta, cartel "Caíste" y Reintentar (`Main.restart()` vuelve a armar la sala). Al limpiar la sala, "¡Sala limpia!".
- Los números de cada animación (cuadros por segundo) están en `CharacterVisual.FPS`. Todo el balance está en `data/`.

## Estado (2026-11-29)

- **v0.1, etapa 1 (hecha):** sala, jugador, esqueletos, poción, sensación de golpe, muerte y reinicio, tests y export web.
- **Pulido (hecho):** escenario por receta con tiles OGA-BY, golpe, puntería, movimiento, cámara y fluidez. Plan en `docs/superpowers/plans/2026-11-29-v01-pulido.md`.
- **Escenario (receta `data/rooms/recetas/mazmorra.json`):**
  - piso con losas espejadas, baldosas rotas y manchas;
  - pared norte de 3 tiles con sombra al pie; topes con borde;
  - decoración con reglas (pared norte, esquinas, junto a la pared, libre) y semilla fija;
  - columnas, barriles y cajas que chocan y tapan la luz (`LightOccluder2D`);
  - antorchas animadas que titilan, polvo y viñeta.
- **Etapa 2 (hecha):**
  - **Murciélago** (`game/enemies/bat.gd`, hoja de Evert, OGA-BY): duerme colgado, revolotea errático alrededor del jugador, avisa en rojo, se lanza en línea recta, pega al tocarlo y se aleja. Vuela: la sombra queda en el piso (`GroundShadow`).
  - **Baba** (`game/enemies/slime.gd`, arte propio de `tools/arte/baba.js`, aprobada): descansa, se agacha (aviso), salta en arco hacia el jugador y pega al caer (`land_radius`); muere en un charco que queda un rato.
  - Las hojas sueltas se animan con `SheetVisual` según `data/art/monstruos.json`.
- **Sala de pruebas** (`data/rooms/pruebas.txt`), desde el botón **Menú** (arriba a la derecha) o desde "¡Sala limpia!":
  - esqueleto, 2 murciélagos y 2 babas que reaparecen a los 3 s;
  - muñeco de práctica (`Dummy`, arte propio) con vida infinita que cuenta toques y aciertos (el backslash suma 2 aciertos por toque);
  - el menú prende o apaga las **áreas de golpe** (`HitboxDebug`, apagadas por defecto) y reinicia el contador.
- **Salas:** se listan en `data/rooms/salas.json`. Los enemigos salen de las letras del plano: E esqueleto, M murciélago, B baba, D muñeco.
- **Golpes perdidos (2026-11-29):** la causa era el retroceso. Cada golpe empujaba al enemigo unos 6 px y, tras dos o tres tajos, quedaba fuera de los 32 px de alcance: 2 de cada 11 tajos fallaban con el enemigo pegado (`tests/combo_input_test.gd`). Los enemigos no tienen invulnerabilidad después de un golpe.
  - Arreglo: retroceso por paso (chico en el combo, fuerte en el remate), seguimiento del blanco en cada corte con paso corto, margen de alcance sobre el blanco del combo (`lock_reach`), buffer de toques en reloj real (`input_buffer`) y cancelar la recuperación desde el cuadro `cancel`.
- **v0.2, ciclo completo mínimo (hecho la noche del 2026-11-30):**
  - Spec en `docs/superpowers/specs/2026-11-30-v02-ciclo-design.md`, decisiones en `docs/decisiones-ciclo1.md`, resumen en `docs/resumen-noche.md`.
  - `Main` maneja los lugares de `data/rooms/salas.json`: la aldea (`game/world/village.gd`, plano `aldea.txt` y receta `recetas/aldea.json`), los pisos 1 a 4 (`piso1..4.txt`: X escalera, O portal) y la sala de pruebas. El cambio de lugar se aplica al final del cuadro (`restart.call_deferred`).
  - `Progress` (estático, sección `partida` de Save) guarda el oro, las pociones y el piso más hondo; el oro de la bajada se suma al volver por el portal y se pierde al morir, junto con el 25% del guardado. Los valores están en `data/economia.json`.
  - Monedas (`game/loot/coin.gd`) con imán; salidas (`game/world/exits.gd`: escalera y portal) que se abren al limpiar el piso; tienda (`ShopPanel`), descanso en la casa y avisos (`Toast`).
  - La prueba de humo del ciclo entero es `tests/cycle_test.gd`.
- **v0.2.1 y v0.3, progresión (2026-11-30):** decisiones en `docs/decisiones-v03.md`, resumen y cómo seguir en `docs/resumen-noche.md`.
  - **Hecho:**
    - carteles en la aldea, música propia (`tools/arte/musica.js`) y bajada desde el último portal (`ChoicePanel`);
    - materiales y anciano;
    - inventario (`InventoryPanel`, arma y armadura);
    - herrería (mejoras +1..+5, brillo del arma en el shader);
    - nivel de cuenta (`LevelUpFx`);
    - mini-jefe en el piso 5 (`SkeletonBoss`, letra J, `BossBar`, `Chest`).
  - **Balance:** en `data/progresion.json`.
  - **Hito 6, creación de personaje (hecho):**
    - `CreationPanel` (`game/ui/creation_panel.gd`): chico o chica, nombre (hasta 12 letras; en la web, con el campo del navegador de `core/web_text_dialog.gd`) y color de piel, pelo y ropa. A la izquierda, el personaje girando; tocarlo prueba la espada. Botón "Al azar".
    - Se abre al empezar si la partida no tiene personaje (también en las partidas de antes del hito 6). `Main.ask_for_hero` la apaga en los tests headless; `tests/creation_test.gd` la prende.
    - Colores: `data/art/seleccion.json` → `apariencia` (grupos, prefijos de pieza y colores); `importar.js` genera `data/art/apariencia.json` con las rampas y el color por defecto de cada cuerpo. `CharacterVisual.apply_look()` pisa `ramp_to` de las capas de cada grupo.
    - Se guarda en `Progress.hero` (clave `personaje` de la partida); `Progress.clean_hero()` corrige lo inválido. El nombre aparece en el HUD.
    - Captura: modo `creacion` (o `creacion:chico`) de `tools/screenshot.gd`.
- **v0.4, tanda de arreglos (2026-11-30):** decisiones en `docs/decisiones-v04.md`.
  - **Hito 1, letra y HUD:** ver "Letra" en las reglas; HUD chico (vida, nivel y oro), nombre y lugar al llegar, números de daño sin amontonarse.
  - **Hito 2, interacción:** nada se usa al pasar. `Interactable` (`game/world/interactable.gd`) en NPCs, puertas, la entrada, las salidas de los pisos y el cofre; `Interaction` elige lo más cercano a tiro, muestra su globito (tocable) y el botón de ataque pasa a decir el verbo. `DialogBox`: retrato, nombre y texto, con opciones. NPCs en `data/npcs.json` (`Main.talk(id)`).
  - **Hito 3, aldea grande:** `game/world/village.gd` arma la aldea de 48×34 desde `data/rooms/aldea.txt` y `recetas/aldea.json` (leyenda, modelos de casa con puerta, huellas y partes para el orden por profundidad, aldeanos con rutina). Aldeanos: `Villager` (caminar, sentarse, charlar; frases en `data/npcs.json`), `SpeechBubble`. El importador mide el aire al pie de cada recorte (`pie`) y limpia la fuente (`limpiar`). `tests/village_test.gd`.
  - **Hito 4, interiores:** `Interior` (`game/world/interior.gd`) arma la casa, la tienda y la herrería desde `data/rooms/interiores.json` (muebles, luces, NPCs, cama). Lugares `casa`, `tienda`, `herreria` en `salas.json`. `Main.travel(id)` cambia de lugar con fundido; al salir, el jugador queda frente a la puerta (`Village.door_front`); la vida se conserva entre la aldea y las casas.
  - **Hito 5, pantallas:** `UiKit` (piezas comunes), `ShopPanel` (Comprar/Vender con confirmación; Rosa compra los materiales), `SmithPanel` (antes y después, ✓/✗, Mejorar), `ElderPanel` (encargos; los de traer se llevan los materiales: `Progress.claim_milestone`), `InventoryPanel` (pantalla de personaje con grilla y pestaña de puntos). `tests/screens_test.gd`.
- **Región (v0.4.5 a v0.7.0):** hitos 0 a 7 y la revisión "mundo vivo" (4b) hechos; decisiones en `docs/decisiones-region.md`.
  - Región de 128×96 (`region.txt`), edificios con identidad y nueve interiores (`tools/mapas/interiores.js` genera `interiores.json`).
  - Reloj y día y noche (`Clock`, `DayNight`, `data/dia.json`) y rutinas de los 12 NPCs (`Townsfolk`, `data/rutinas.json`).
  - **Horario de atención** (`Hours`, `data/horarios.json`): Rosa atiende la tienda de 8 a 19 y Bruno la herrería de 8 a 18. Fuera de horario, cerrado y con una tablita del horario en la puerta. Rosa vende solo pociones en la posada. `tests/hours_test.gd`.
  - **Interiores:** nada de pie usa `z` (rompe el orden por profundidad). Lo que va sobre otro mueble usa `alzado`; `interiors_test` lo controla.
  - **Vida (hito 4, `data/vida.json`):**
    - flora con letras propias en `region.js` (sorteo aparte para no mover el mapa);
    - `Wind`: shaders que mecen plantas y cruzan el pasto, y hojas que caen;
    - `WaterLife`: brillo, onditas, peces y cascada;
    - `Critters`: gallinas, patos y mariposas, con arte de `tools/arte/animales.js`.
    - `tests/life_test.gd`.
  - **Mundo orgánico (4b):**
    - piso por píxel desde una máscara (`Ground`);
    - caminos y arroyo en curvas (`along` en `region.js`);
    - 22 casas por partes (`HouseGen`; vecinos con puerta para golpear);
    - `CliffDetails`, campos con pasillos y `WorkTool`.
    - FPS: `tools/medir_fps.gd`.
  - **Secretos (hito 5):**
    - `Secrets` (`game/world/secrets.gd`), con los lugares en `recipe.secretos` (`region.js`), los valores en `data/secretos.json` y el estado en `Progress.secrets`;
    - árbol hueco (interior `arbol_hueco`), runas y estanque, hongos y bendición, baldosa y gato, entrenamiento, aserradero, altar y promesas.
    - `tests/secrets_test.gd`.
  - **Pesca (hito 6):**
    - `Fishing` (`game/world/fishing.gd`), con los valores en `data/pesca.json`, los peces en `tools/arte/peces.js` y los datos en `Progress.fish`, `fish_records` y `rods`;
    - el registro, en la pestaña Pesca de la pantalla de personaje.
    - `tests/fishing_test.gd`; capturas con `tools/capturas_pesca.gd`.
  - **Misiones (hito 7):**
    - `Quests` (`game/quests.gd`) y `QuestWorld`, con los datos en `data/misiones.json`;
    - el "!", el tablero y el diario (pestaña de la pantalla de personaje);
    - los encargos de Elías también salen de `misiones.json`.
    - `tests/quests_test.gd`; capturas con `tools/capturas_misiones.gd`.
  - **Movimiento por cuadro:** la llegada se mide por la distancia al destino, nunca por el largo del paso del cuadro (a 120 Hz el paso es diminuto).
- **Mazmorra nueva, hito M1 (v0.8.0, motor de salas):** decisiones en `docs/decisiones-mazmorra.md`.
  - Grilla de 20 × 12 tiles y plantillas en `data/rooms/zona1/plantillas/` (plano y JSON). Cada piso es un JSON (`data/rooms/zona1/prueba.json`, lugar `mazmorra_prueba`).
  - `FloorPlan` lee y talla las puertas, `DungeonFloor` arma una `Room` por sala, `Door` dibuja los nueve tipos y `DungeonState` guarda lo resuelto (clave `mazmorra`).
  - Cámara que se desliza en 0,3 s (`GameCamera.slide_to`), llaves por piso en el HUD, mapa con la brújula (`MapPanel`) y piso de prueba con disparador en el menú.
  - `tests/dungeon_test.gd`; capturas con `tools/capturas_mazmorra.gd`.
  - Cada sala dibuja su puerta entera en su propia pared (`tools/capturas_puertas.gd`).
- **Mazmorra, hito M2 (v0.9.0, puzzles y combate de sala):** decisiones en `docs/decisiones-mazmorra.md`.
  - `RoomPuzzle` arma las piezas de cada sala desde letras del plano: Q placa, K/H bloque, N/Z barril, R reja de adentro, F brasero, A antorcha, Y/G/V rayo, cristal y ojo, U pozo, L palanca, 2/3 oleadas. La configuración va en el JSON del piso (`palancas`, `rejas`, `puzzle`, `oleadas`).
  - Piezas: `PressurePlate`, `PushBlock` y `ExplosiveBarrel`, `InnerGate`, `FirePiece`, `LightPuzzle` (con `Crystal`, `Eye`, `PitField`) y `DungeonFx` (humo, polvo, explosión). Los colores son por sala (`DungeonFloor.set_color`).
  - Golpes a objetos: grupo `golpeables` (`hit_point_for`, `sword_hit`). Espada en llamas: `Player.ignite()` y `SwordFlame`.
  - Valores en `data/puzzles.json`. Salas de prueba debajo de la entrada del piso de prueba (`tools/mapas/plantillas_prueba.js`).
  - `tests/puzzles_test.gd`; capturas con `tools/capturas_puzzles.gd` (`docs/capturas-mazmorra/m2/`).
- **Mazmorra, hito M3 (v0.10.0, piso 1 Las Galerías):** `data/rooms/zona1/piso1.json` (lugar `zona1_piso1`), con plantillas `g1_*` de `tools/mapas/plantillas_piso1.js`.
  - La boca de la mazmorra baja ahí: `Main._descend(n)` usa `zona1_pisoN` si existe; si no, el piso viejo de una sala.
  - Escalera de subida `^` (vuelta a pie a la boca, `Main._walk_home`) y fuente del descanso `$`.
  - Capitán Esqueleto (`CaptainSkeleton`, letra W): escudo de frente, embestida que lo aturde contra columnas y refuerzos a media vida.
  - `tests/floor1_test.gd`; capturas con `tools/capturas_piso1.gd` (`docs/capturas-mazmorra/m3/`).

- **Mazmorra, hito M4 (v0.11.0, reglas de bajada):** decisiones en `docs/decisiones-m4.md`.
  - `Incursion` (`game/dungeon/incursion.gd`, clave `incursion`): cada bajada desde la boca tiene su semilla; guarda los enemigos vencidos (por lugar) y los cofres comunes (`"comun"`) abiertos por piso. Lo permanente sigue en `DungeonState`. Tabla `"sorteo"` en el JSON del piso.
  - Bolsa: `run_mats` y objetos con `"bolsa"`; la Bolsa los marca en naranja. Morir y volver pierde eso y el 30% del oro de la bajada (`perdida_oro`); desde R3.11b, pociones, pergaminos, bombas y el oro guardado quedan.
  - `DeathPanel` (revivir pagando o volver; Doña Inés en tu casa), `StoragePanel` y `Storage` (cofre de la casa y de la plaza, mismo almacén), pergamino (`Main.use_scroll`, `ReturnPortal`, `Progress.portal`), escalera de subida (`RoomExit.Kind.STAIRS_UP`, `Main._go_up`), zonas (`Zones`, `data/zonas.json`) y `Main.start_place` (retomar en la entrada del piso).
  - Valores en `data/economia.json` (`revivir`, `pergamino`, `cofre_comun`).
  - `tests/incursion_test.gd` y `tests/descent_test.gd`; capturas con `tools/capturas_m4.gd` (`docs/capturas-mazmorra/m4/`).

- **Mazmorra, hito M4.5 (v0.11.1, cerrar el piso 1):** decisiones en `docs/decisiones-m4-5.md`.
  - Escudo del Capitán (bloquea sin daño, guardia abierta tras el tajo y aturdido, se parte a los 8 bloqueos), Coraza del Capitán (cofre `"equipo"`, fuera de la bolsa), altar de bendiciones (letra `&`, `Blessings`, `data/bendiciones.json`, duran la incursión), eco (`EcoEgg`, caja de música) y llama inclinada (`"pista"`, `Room.lean_torch`).
  - Cerrar en medio de una pelea: esa sala vuelve con todos sus enemigos (`Incursion.set_fight` / `reset_fight`).
  - Pulido del piso 1 en `docs/capturas-mazmorra/m4-5/pulido/`. Capturas y FPS con `tools/capturas_m4_5.gd`.
  - Tests: `captain_test`, `floor1_extras_test`.
- **Hito R2, rearmado antes del M5 (v0.12.x):** decisiones en `docs/decisiones-r2.md`, capturas en `docs/capturas-r2/N/`.
  - **R2.0:** herramientas sin guardado, recorrido, menú del jugador (`GameMenu`, `OptionsPanel`) y menú de desarrollo oculto (`DevMode`).
  - **R2.1, primer día guiado:**
    - `Story` (etapas en `data/historia.json`, `Progress.story`) y `StoryDirector` (Simón, el murciélago de la plaza, la leyenda, la brújula, el regreso).
    - "Ahora:" y aguja en el HUD (`Hud.set_goal`, `set_compass`). Misiones, tablero y pesca recién con `Story.side_open()`.
    - Textos según el cuerpo: `Story.tr_key` (`CLAVE_GIRL`). Jerarquía: `Interactable.tier`, `Village.sign_color`. La boca: `MouthLandmark`.
    - `tests/story_test.gd`.
  - **R2.2, claridad:** HUD transparente sobre lo importante (`Hud.see_through`), cartel de llegada abajo, mapa (anillo de dónde estás, contornos de salas marcadas, élite tachado, llaves, leyenda), llaves en puertas y cofres, el jugador herido se tiñe de rojo y el daño recibido va con "-", contorno de 1 px en el shader (`SheetVisual.set_outline`). `tests/clarity_test.gd`.
  - **R2.3, mazmorra:**
    - desgaste por semilla de sala (`FloorWear`, receta `desgaste`, sin luces);
    - antorchas laterales (brillo aditivo, no `PointLight2D`);
    - `identidad` por sala en `piso1.json`;
    - ruta nueva que enseña cada mecánica sola (entrada → cerrojo este → palancas → barriles → antorchas);
    - fuente que cura al acercarse;
    - explosión sin blanco;
    - escudo del Capitán: un bloqueo por segundo y empujón tras 3;
    - nada sólido bajo los botones (`sin_solidos`).
    - Pulido en `docs/capturas-pulido/mazmorra-piso1/`.
  - **R2.4, sensación:**
    - pasos por piso (`Player.footstep`, `Main._ground_kind`) y silbido al fallar (`Player.whiff`), sonidos propios de `musica.js`;
    - monedas que vuelan al contador (`Hud.fly_coin`);
    - remate del Capitán (`Main._captain_finale`, `BoneBurst`, `VictoryBanner`, `feel.remate`).
    - `tests/feel_test.gd`.
  - **R2.5, últimos detalles (v0.12.5):** "!" de historia y secundario con forma y color propios (`QuestIcon`), vida y "Ahora:" al 80 % como mínimo (`Hud.VITAL_MIN`), el "+N" solo en la mazmorra y explicado la primera vez, y la etapa `fondo` después del Capitán. `tests/details_test.gd`; capturas con `tools/capturas_r2.gd -- 5`.
  - **R2.6, voz del prólogo (v0.12.6):** una narración por idioma (`assets/voz/prologo_{es,en}.wav`, PROVISORIA) y planos sincronizados por pausas: `data/prologo.json` (planos con capas y movimiento) y `data/prologo_tiempos.json`, que hoy genera `node tools/voz/generar.js` (R3.10b). `tests/prologue_test.gd`; arranque con `tools/medir_prologo.gd`.
  - **Cierre de R2:** recorrido en `docs/revision/recorrido-r2/` y ojos nuevos en `docs/revision/ojos-nuevos-r2.md` (qué mejoró y qué queda antes del M5).
- **M5.1, piso 2 La Gruta de los Hongos (v0.13.0):** decisiones en `docs/decisiones-m5.md`.
  - `data/rooms/zona1/piso2.json` (lugar `zona1_piso2`), plantillas `g2_*` de `tools/mapas/plantillas_piso2.js` (comprueba que el puzzle de bloques pida 8 empujones) y receta `recetas/gruta.json` (`atlas_extra`: arte propio fuera del importador; `columna.piezas`: estalagmitas sorteadas; `"brillo"` en la decoración: hongos que brillan).
  - Letras nuevas: `q` placa de baba (`PressurePlate.slime_only`, `Slime.stick`), `o` nido (`RoomPuzzle.SlimeNest`; su baba, letra interna `n`, no da oro), `I` Baba Reina (`QueenSlime`; babitas, letra `b`).
  - Sala: `"penumbra"` (luz fija), `"apagon"` (los hongos se apagan en la pelea; `Room.set_light_level`), `"pista": {"polvo": lado}` (polvo del muro falso).
  - Remate de la Reina: `Main._queen_finale`, `GooBurst`; `BossBar` acepta cualquier `Enemy`.
  - Arte: `tools/arte/baba.js --reina`, `tools/arte/gruta.js`. Tests: `floor2_test`, `queen_test`. Capturas: `tools/capturas_piso2.gd`; FPS: `tools/medir_fps_piso2.gd`; pulido en `docs/capturas-pulido/mazmorra-piso2/`.
- **M5.2, piso 3 Las Minas (v0.14.0):** decisiones en `docs/decisiones-m5.md` (sección M5.2).
  - `data/rooms/zona1/piso3.json` (lugar `zona1_piso3`), plantillas `g3_*` de `tools/mapas/plantillas_piso3.js` (comprueba con `tapa` que las rocas encierren lo que tienen que encerrar) y receta `recetas/minas.json` (`"tinte"` de la pared, `"lejos_de_botones"` en la decoración).
  - **Bombas:** `Bomb`, botón propio (`TouchControls.sync_bomb`, teclas Q y B), `Progress.bombs` y `bomb_bag` (no se pierden al morir), `DungeonFloor.explode(pos, "bomba")` (rompe rocas y paredes agrietadas, prende antorchas; `DungeonFx.blast_marks`). Valores en `data/puzzles.json` → `bomba`, `data/combat.json` → `bomb` y `data/economia.json` → `bombas`.
  - Letras nuevas: `r` roca (`Rock`), `g` gusano (`RockWorm`), `w` Gusano de Roca (`BigWorm`, `RockShot`), `c` baba coronada (`CrownedSlime`). `bombed(at)` en los enemigos que reaccionan a la bomba.
  - Sala: `"rieles"` (`Room._build_rails`: rectas, curvas, cruces, topes), `"sin_sorteo"` (sus enemigos no cambian con el sorteo).
  - Remate del gusano: `Main._worm_finale`, `RockBurst`. Botín: Coraza de Cristal.
  - Arte: `tools/arte/minas.js`. Tests: `bombs_test`, `worm_test`, `floor3_test`. Capturas: `tools/capturas_piso3.gd`; FPS: `tools/medir_fps_piso3.gd`; pulido en `docs/capturas-pulido/mazmorra-piso3/`.
- **M5.3, piso 4 El Osario (v0.15.0):** decisiones en `docs/decisiones-m5.md` (sección M5.3).
  - `data/rooms/zona1/piso4.json` (lugar `zona1_piso4`), plantillas `g4_*` de `tools/mapas/plantillas_piso4.js` (comprueba que los rayos lleguen al ojo y que la reja encierre a los arqueros) y receta `recetas/osario.json` (`"color"` en la columna).
  - **Vasijas en todos los pisos** (`Pot`, letra `v` y sorteadas contra las paredes): se rompen con espada, explosión o flecha; botín chico en `data/economia.json` → `vasija`; rotas hasta la próxima bajada.
  - Letras nuevas:
    - `a` esqueleto arquero (`ArcherSkeleton`, `Arrow`; arco OGA-BY del generador);
    - `t` Capitán gemelo (`TwinCaptain`: se turnan para embestir; `BossBar.bind_group`; `Main._twin_finale`; botín: Hoja Gemela);
    - `h` la Encapuchada (`HoodedFigure`; `DungeonFloor._hooded_ambush`; Simón lo comenta con `Progress.story["encapuchada"]`);
    - `d` pozo de los deseos (`WishingWell`, `Main._wish`, `data/secretos.json` → `pozo_deseos`).
  - Sala: `"nichos"` (nicho encima de cada lugar de oleada pegado a la pared norte). Puzzle: `"vitral"` (el rayo entra por un vitral roto) y `"mural_x"`. La Bolsa grande de bombas está en la cripta de la bolsa.
  - Arte: `tools/arte/osario.js`, `tools/arte/vasijas.js`. Tests: `pots_test`, `archer_test`, `twins_test`, `floor4_test`. Capturas: `tools/capturas_piso4.gd`; FPS: `tools/medir_fps_piso4.gd`; pulido en `docs/capturas-pulido/mazmorra-piso4/`.
- **M5.4a, piso 5 La Cámara del Juramento, sin el Rey (v0.16.0):** decisiones en `docs/decisiones-m5.md` (sección M5.4a).
  - `data/rooms/zona1/piso5.json` (lugar `zona1_piso5`, música `"camara"`), plantillas `g5_*` de `tools/mapas/plantillas_piso5.js` (comprueba con `luz` que el bloque corte el rayo y que, movido, lo deje pasar) y receta `recetas/camara.json` (`"tinte"` en el piso, `"emblema_puertas"`, `"centrado"` en las manchas).
  - "Ahora:" por piso: `data/historia.json` → `"ahora_piso"`.
  - Letras nuevas: `j` Caballero del Juramento (`OathKnight`: el escudo solo lo parte una bomba; botín: Coraza del Juramento), `m` mochila de Simón y `f` firma (`ReadingSpot`, `Main._read_spot`).
  - Sala: `"alfombra": [x, y0, y1]`, `"mosaico": [x, y]`, `"musica"` en `salas.json`. La puerta grande abre a la Sala del Rey, vacía hasta el M5.4b.
  - Arte: `tools/arte/camara.js`; piso Tile C de LPC Revised. Tests: `floor5_test`, `knight_test`, `hooded_gate_test`. Capturas: `tools/capturas_piso5.gd`; FPS: `tools/medir_fps_piso5.gd`; pulido en `docs/capturas-pulido/mazmorra-piso5/`.
- **M5.4b, el Rey Esqueleto y el cierre de la zona 1 (v0.17.0):** decisiones en `docs/decisiones-m5.md` (sección M5.4b). Con esto, el contenido de la zona 1 está completo.
  - `SkeletonKing` (letra `k`, `data/enemies.json` → `rey`): fase 1 escudo (solo la bomba lo aturde de verdad), fase 2 tumbas (`"e"`, grupo `rey_esbirros`) y huesos (`BoneShot`), fase 3 sin escudo, combo y salto con piedras (`FallingRock`). Transiciones invulnerables con el daño cortado en el umbral.
  - `KingHall` (`game/dungeon/king_hall.gd`): trono, tumbas, sello y luz, desde `"trono"`, `"tumbas"`, `"mosaico"` y `"portal"` de la sala. La puerta `grande` de una sala `jefe` se cierra en la pelea (`DungeonFloor._boss_door`).
  - Remate: `Main._king_finale` (sello que se parte, Espada y Corona del Rey, "Zona 1 completada", portal). `GameCamera.focus` encuadra al Rey y al sello.
  - Historia: `Progress.story["rey"]` 0 a 3; la fiesta (`StoryDirector._party`) y Elías (`_king_elias`, misión `flor`). `Clock.seals()` cuenta jefes de zona vencidos.
  - Arte: `tools/arte/rey.js`; música `king()` en `musica.js`. Tests: `king_test`, `king_story_test`. Capturas: `tools/capturas_rey.gd`; FPS: `tools/medir_fps_rey.gd`; pulido en `docs/capturas-pulido/rey/`.
- **Luz 2D en la mazmorra (R3.4a, v0.18.0):** `Lighting` (`game/view/lighting.gd`, `data/luz.json`) y el bloque `"luz2d"` de cada receta de la zona 1. Los mapas de normales los hace `importar.js` con `tools/arte/normales.js` en `assets/normales/`. Solo se ven las luces de la sala actual (`Lighting.show_lights_in`; meta `luz_sala` para luces de una sala fuera de su nodo). `tests/lighting_test.gd`; FPS y capturas con `tools/medir_luz.gd`.
- **R3.5 (v0.18.1):** decisiones en `docs/decisiones-r3.md`.
  - Lo dibujado por código recibe la luz con normal plana (`data/luz.json` → `normal_plana`, o meta `normal_plana`); `"columna": {"color"}` en `"luz2d"`; `normales_fuerza` por archivo en `seleccion.json`.
  - Interiores con luz 2D (`luz.json` → `interiores`; `Lighting.show_lights_near` prende solo lo que toca la vista; el fondo va con `light_mask` 0).
  - Plaza despejada y plazoleta del tablero al sur del puente (`recipe.tablero`); casas mudadas al sur colocadas después de la flora para no correr el sorteo (`LATE_BUILDINGS` y vecinos `late` en `region.js`); piezas sueltas fuera de la grilla (`recipe.sueltos`, `Village._build_loose`).
  - Capturas y FPS: `tools/capturas_r3_5.gd` (modos `luz`, `interiores`, `fps_interiores`, `plaza`); pulido en `docs/capturas-pulido/plaza/`.
- **R3.6a, ojos nuevos (v0.18.2):** `tools/recorrido.gd` llega hasta el Rey y la fiesta (pisos por atajo); opinión en `docs/revision/ojos-nuevos-r3.md`; los avisos esperan el remate de un jefe (`Main._hold_messages`, `feel.remate.mensajes`). `tests/eyes_r3_test.gd`.
- **R3.6b, menú del jugador (v0.18.3):** decisiones en `docs/decisiones-r3.md`.
  - Un solo menú: `InventoryPanel` (`main.inventory`) con seis pestañas (`data/menu.json`): `EquipPage`, `BagPage`, `JournalPage`, `MapPage`, `CollectionPage` y Opciones (`OptionsPanel.embedded`), en `game/ui/menu/`. `GameMenu` (botón Menú con "+N", Esc, Start) y `MapPanel` (botón Mapa) lo abren (`hub`); "personaje" y "puntos" van a Equipo y "pesca" a Colección.
  - Piezas y estilos: `MenuArt` (`assets/propio/menu.png` de `tools/arte/menu.js`; 9 cortes por mosaico, íconos, `MISSING` para lo que falta). Sonidos `menu_open`, `menu_close`, `menu_tab`.
  - Mando y teclado: LB/RB o Q/E cambian de pestaña, la cruz mueve el foco, B cierra, Start abre.
  - `tests/player_menu_test.gd`; capturas con `tools/capturas_menu.gd`; pulido en `docs/capturas-pulido/menu/`.
- **R3.6c (v0.18.4):** abre siempre en Equipo; Herramientas solo con lo exclusivo (caña, bombas, brújula); pociones y pergamino en la Bolsa (Tomar: `InventoryPanel.potion_block`, `Main.drink_potion`); al cerrar, la pausa vuelve a como estaba y se sueltan las acciones (`TouchControls.release_stick`).
- **R3.7a, corazones (v0.19.0):** decisiones en `docs/decisiones-r3.7.md`.
  - `Hearts` (`game/combat/hearts.gd`: cuartos de 5, `damage`, `round_amount`, `text`), `HeartArt` (dibujo de los corazones), `HeartPickup`. Valores en `data/progresion.json` → `corazones` (pedazos y enteros con id).
  - `Progress.heart_pieces`, `heart_whole`, `max_hearts()`; `Main.give_heart(id)`. La coraza resta cuartos (`defensa`); la poción cura corazones (`combat.json` → `potion.corazones`).
  - Partidas viejas: `Progress.PARTIDA_V`; si no coincide, se descarta con aviso en el título (`TitleScreen.old_save`), sin migrar.
  - `tests/hearts_test.gd`; capturas con `tools/capturas_r3_7.gd -- a`.
- **R3.7b, atributos (v0.19.1):** Fuerza, Agilidad y Suerte (`Progress.STATS`), valores y topes en `data/atributos.json` (`Attributes`: `value`, `bonus`, `extra` de las bendiciones, `show`). `Progress.player_stats` da `fuerza`, `velocidad`, `ataque`, `recarga_dash`, `critico` y `botin`. Crítico: `Player.roll_crit`/`last_crit`, `HitFx.crit_impact`. Habilidades aprendidas: `Progress.skills` (`has_skill`, `learn_skill`). Vista previa del punto en `EquipPage` (`pending`). Aviso de puntos: `Main.check_points_hint` (apagado en headless: `Main.points_hint`). `tests/attributes_test.gd`; capturas `-- b`.
- **R3.7c, dash aprendido (v0.19.2):** decisiones en `docs/decisiones-r3.7.md`.
  - `Skills` (`game/combat/skills.gd`, `data/habilidades.json`: `aprende_al_vencer`, `escena`, `practica`). Al vencer a ese enemigo, `Main._teach_skill` (mochila `DashLesson.Pack`, escena) y `Main._learn_skill` (cartel, botón marcado y práctica `DashLesson`). `Main.teaching` frena los avisos.
  - Sin el dash: `TouchControls.sync_dash` esconde el botón y `Player.try_dodge` no hace nada. Números en `combat.json` → `dodge` (`invuln`, `cooldown`; `Player.dash_cooldown` con la Agilidad). Los tests que esquivan llaman antes a `Progress.learn_skill("dash")`.
  - Pisos 1 a 3 sin dash: `tests/avoid_test.gd` (aviso contra tiempo de salir caminando). Dificultad con daño real: `tools/simular_dificultad.gd`. Guardado v4.
  - `tests/dash_test.gd`; capturas `-- c`.
- **Arreglo 0.19.3, menú con el dedo:** decisiones al final de `docs/decisiones-r3.7.md`.
  - Nunca soltar el foco al tocar: el botón lo toma al apretar y, si lo pierde antes de soltar, no se aprieta. Godot ya esconde el contorno del foco que llega por toque o clic; para el mando, `InventoryPanel._focus_shown` (`has_focus(true)`).
  - Con un `DialogBox` abierto (grupo `dialog_box`) el menú no se abre.
  - Los botones de la interfaz se prueban con toques de verdad (`Input.parse_input_event` de `InputEventScreenTouch`), no con `pressed.emit()`: `tests/menu_touch_test.gd` (también en ventana: `--windowed --resolution 1560x720`).
- **R3.8a, errores e interfaz (v0.19.4):** decisiones en `docs/decisiones-r3.8.md`.
  - Línea de vista: `Interaction.in_sight` y la capa `Interaction.SIGHT_LAYER` (8) en paredes, rejas, puertas, pozos y barrancos; lo nuevo que corte la vista lleva esa capa. `tests/sight_test.gd`.
  - Daño con resto (`Player.deal_damage`, `strike_damage_raw`); Equipo con totales y desglose (`EquipPage.stat_rows`, `Attributes.num`); lo no descubierto con `MenuArt.unknown_mark`.
  - Herrería: la coraza no tiene niveles (`Progress.has_levels`, `upgrade_gain`); `tests/smith_costs_test.gd` comprueba que los costos se junten.
  - Base de tests con toques: `tests/touch_base.gd`. Capturas: `tools/capturas_r3_8.gd -- a`.
- **R3.8b, mundo (v0.19.5):** decisiones en `docs/decisiones-r3.8.md`.
  - Puentes con remate de piedra (`BridgeEnd`).
  - Muros falsos y paredes agrietadas: los dibuja la sala (`Room.sealed`, `unseal`); aspecto por `"pared"` en la puerta del JSON (`clara`, `visible`, `secreta`); detalle fuera de lugar `WallDetail` y señuelos (`puzzles.json` → `pared.senuelos`). La brújula no las delata (`DungeonFloor.hidden_rooms`). Golpe a pared maciza: `Player.wall_struck`.
  - Empujar: `Interactable.Verb.PUSH`, `Player.State.PUSH` (`start_push`, `stop_push`), `PushBlock._on_use` y `_step` (valores en `puzzles.json` → `bloque`); animación prestada `CharacterVisual.BORROWED` (`push` usa `thrust`). Un bloque no entra frente a una puerta (`RoomPuzzle.door_front`). `tests/push_stuck_test.gd` recorre todos los estados de cada sala con bloques.
  - Colgados rotos (`Room._hang_broken`). Test: `r38b_world_test`. Capturas: `tools/capturas_r3_8.gd -- b [puentes|paredes|golpes|empujar|colgados]`.
- **R3.8c, historia en la mazmorra (v0.19.6):** decisiones en `docs/decisiones-r3.8.md`.
  - Lecturas en `data/lecturas.json` (`Lore`: `of_floor`, `mark`, `all_read`; `LoreSpot`, dibujado por código: placa, nota o rayado). `DungeonFloor._build_lore` las pone en la fila de abajo de la pared norte; `Room.lore_columns` aparta la decoración. Se leen con el botón de acción (`Main._read_lore`), nunca con enemigos vivos.
  - Lo leído: `Progress.lore` (clave `lecturas`), Diario > Notas (`JournalPage._fill_notes`, `_show_note`). Elías: `Main.talk` con `story.rey` 3 y `Lore.all_read()` (`story.once`).
  - `DialogBox._fit`: sin retrato, todo el ancho; con 3 renglones, crece para arriba.
  - Test: `lore_test`. Capturas: `tools/capturas_r3_8.gd -- c`.
- **Ajuste de R3.8 (v0.19.7):** el once es un chico recién desde el piso 3; la historia se reparte entre las zonas (`docs/decisiones-r3.8.md`, Ajuste). Las piedras al salir con el puzzle a medias: `tests/block_reset_test.gd`. Capturas: `tools/capturas_r3_8.gd -- d`.
- **Último ajuste de textos (v0.19.8):** la mochila del aventurero y su nota clavada salen de `"mochila"` en la sala del JSON del piso (`DungeonFloor.pack_spot`; `LoreSpot.readable`). `DialogBox.open` mide los renglones con el texto entero. Capturas: `tools/capturas_r3_8.gd -- e`.
- **Hito iPhone (v0.20.0):** decisiones y diagnóstico en `docs/decisiones-iphone.md`.
  - Godot 4.7.2 exige WebAssembly SIMD: Safari desde iOS 16.4. La página lo detecta y lo dice.
  - **Página propia** `web/shell.html` (preset `custom_html_shell`, `canvas_resize_policy=0`): requisitos, error en texto con el paso (`WebShell.step` en `core/web_shell.gd`), vigilantes de tiempo, área segura, "Girá el celular", cartel de instalar, wasm y pck en `.gz` y audio a 24 kHz en iPhone (`AUDIO_RATE`).
  - **Memoria:** el título carga solo su ilustración; el prólogo, de a dos planos (`Prologue.AHEAD`, `prefetch`, `drop_prefetch`); la música, al sonar y nunca se suelta (Godot 4.7.2 no libera los samples de la web: no recargar un sonido); `Lighting.release()` en cada cambio de lugar.
  - Los botones de piso del menú de desarrollo bajan de verdad (`floor_requested` → `Main._new_incursion`).
  - Ícono: `tools/arte/icono.js`. Test: `web_iphone_test`.
- **R3.9a, pantalla de personaje y HUD (v0.21.0):** decisiones en `docs/decisiones-r3.9.md`.
  - HUD: retrato `HudPortrait` (abre Personaje; "+N" con puntos; área de toque de 48 px), corazones ×2 (`HEART_SCALE`, 10 por fila) y la fila de nivel, oro y hora apagada en el lienzo de la vida. `BossBar` arriba a la derecha; `Toast.TOP` 78.
  - `CharacterScreen` (`game/ui/character/`, `Main.character`, `Main.open_character(vista)`): vistas `GearView` (Equipo) y `StatsView` (Atributos), `HeroStage`, `DetailCard`. C y Select la abren. El menú (`InventoryPanel`) tiene cinco pestañas y abre en la Bolsa; "equipo", "personaje" y "puntos" van a Personaje.
  - `HoldButton`: tocar muestra antes → después, mantener 0,5 s gasta. A del mando está en `ui_accept` (`Controls`). Sonido `nota` (`musica.js`).
  - Tests: `character_screen_test` (toques de verdad). Capturas: `tools/capturas_r3_9.gd -- a <antes|despues> [ronda] [en]`; pulido en `docs/capturas-pulido/personaje/`.
- **R3.9b, momentos de premio (v0.21.1):** decisiones en `docs/decisiones-r3.9.md`. Valores en `data/premios.json`.
  - `LevelUpFx` (sin pausa): "¡Nivel N!" y el punto que vuela al retrato (`Hud.points_lag`); varios niveles, un festejo (`Main.level_fx`, `bump`).
  - `RewardScene` (`game/fx/reward_scene.gd`, en pausa): pedazo y corazón nuevo. `Main.give_heart` guarda y llama a `celebrate_heart`, que espera su turno (`_reward_busy`). El HUD se congela y se llena paso a paso (`Hud.hold_hearts`, `reveal_heart`, `fill_heart`, `release_hearts`); cámara cerca con `GameCamera.set_close_up`; música con `Audio.duck`/`unduck`. Se saltea desde 1 s (`Main.skip_reward`).
  - Sonidos `nota`, `fanfare_level`, `fanfare_piece`, `fanfare_heart` (`musica.js`). Menú de desarrollo: `Main.dev_reward`.
  - Tests: `rewards_test`. Capturas: `tools/capturas_r3_9.gd -- b despues [ronda] [en]`; FPS: `tools/medir_fps_premios.gd`; pulido en `docs/capturas-pulido/premios/`.

- **R3.10a, nombre y título (v0.22.0):** decisiones en `docs/decisiones-r3.10.md`.
  - `GameTitle` (`game/start/game_title.gd`): nombre por `tr`, logo del idioma (`logo_rect`), título de la ventana (`apply_window_title`, al arrancar y al cambiar el idioma).
  - Logo, botones del título y copias para la web: `node tools/arte/logo.js` (lee el nombre del CSV); ícono: `tools/arte/icono.js`.
  - Título: `TitleScreen.title_button` (cuero y oro viejo; el principal, Continuar o Nueva partida, con el ribete claro).
  - Web: `export_web.ps1` reemplaza `__NOMBRE_ES__` y los demás en `web/shell.html` y copia `web/logo_*.png`; un manifest por idioma en `publish_pages.ps1`.
  - Test: `game_name_test`. Capturas: `tools/capturas_r3_10.gd -- a`.
- **R3.10b, prólogo (v0.22.1):** decisiones (medición, guion con segundos, qué se sacó y dónde se cuenta) en `docs/decisiones-r3.10.md`.
  - `Prologue`: el reloj real manda y la voz lo sigue (`VOICE_DRIFT`; `audio_blocked` en tests); carga por pasos (`_prepare_step`: un recurso pesado por cuadro, indicador `Spinner`); `next()` (toque), `skip()` (al logo), puntitos, subtítulos (`PROLOGUE_<plano>_<frase>`), "Tocá para seguir" (`Settings.has_seen`/`mark_seen`, clave `seen` de las opciones), logo final con "Cargando…" y `finished` dos cuadros después. Pasos `prologo:N` para la página (`WebShell.step`).
  - Durante el prólogo, `snap_2d_transforms_to_pixel` va apagado en la ventana (si no, el zoom tiembla); se devuelve al salir.
  - `data/prologo.json`: planos con capas, zoom, paneo y `particulas` (brasas, polvo, luz, niebla, niebla_oscura); `fundido`, `salto`, `logo`, `logo_saltado`.
  - Voz: `node tools/voz/generar.js` (Piper en `%LOCALAPPDATA%\piper`; cada plano de 7 a 8,5 s o falla) → `assets/voz/prologo_{es,en}.wav` y `data/prologo_tiempos.json`.
  - Medir en la web: `node tools/web/medir_prologo.js [build] [salida] [--red kbps] [--cpu N] [--espera s]`.
  - Test: `prologue_test` (toques, saltar, sin sonido, audio bloqueado). Capturas: `tools/capturas_r3_10.gd -- b`.
- **R3.11a, canon y logo (v0.23.0):** decisiones en `docs/decisiones-r3.11.md`.
  - Canon de los sellos (`docs/diseno/historia.md` §2): diez sellos abajo; la piedra de la boca es "la piedra" hasta la página arrancada (prefijo de claves `TORN_PAGE_`). Solo `GAME_NAME`, `GAME_SHORT` y `PROLOGUE_2_1` dicen "sello": `tests/canon_test.gd`.
  - Logo: `tools/arte/logo.js` (`VARIANT`: a dintel, b placa rota, c sello grande; `--variantes` las deja en `docs/capturas-r3/r3-11/a/logos/`). El sello es uno solo para el logo y el ícono: `tools/arte/sello.js`. `game_name_test` cuenta diez sellos (manchas redondas con oro).
  - Voz: `generar.js` usa `--noise_w 0` (tiempos reproducibles). Capturas: `tools/capturas_r3_11.gd -- a` y `-- canon`.
- **R3.11b, pendientes de "ojos nuevos" (v0.23.1):** decisiones en `docs/decisiones-r3.11.md`.
  - Objetivo: solo arriba a la izquierda; `StoryDirector` avisa en el centro (`Toast.show_text` con `hold`, `NOW_HOLD`) solo cuando el texto cambia.
  - `TouchControls`: joystick en reposo (`stick_rest`, `REST_ALPHA`), `button_layout(size)` y botones transparentes sobre lo importante (`SEE_THROUGH`, `Hud.world_rects(tree, true)`).
  - Cámara de la mazmorra con margen para los botones: `combat.json` → `feel.camera_button_margin`, `DungeonFloor.camera_area` / `button_margin`, `GameCamera.clamp_to`. `tests/buttons_clear_test.gd` exige que ninguna pieza importante quede bajo los botones.
  - Entrada a la casa: `EntryPreload` (`data/precarga.json`, que genera `tools/precarga.gd`) y `ShaderWarmup` (`Prologue.logo_still`), desde `Boot._preload_entry`. Medir: `tools/medir_entrada.gd`, `tools/web/medir_prologo.js --despues s`.
  - Muerte: `Progress.die()` pierde solo lo de la bajada (`run_mats`, objetos de bolsa) y el 30 % de `run_gold`; pociones, pergaminos, bombas y `banked` quedan.
  - Tests: `entry_preload_test`, `r311b_ui_test` (toques de verdad), `buttons_clear_test`. Capturas: `tools/capturas_r3_11.gd -- b`.
- **R3.12a, errores de mazmorra (v0.24.0):** decisiones en `docs/decisiones-r3.12.md`.
  - Orden de dibujo: los topes de pared van arriba de los personajes (`Room.TOPS_Z`) y lo que cuelga de ellos, en `Room.ON_TOPS_Z`. Lo que se para en el piso se ordena por Y.
  - El jugador tiene dos cuerpos: los pies (círculo de 14 px, contra enemigos) y `Sides` (cápsula de 24 px, solo contra paredes; `Player._keep_off_walls`). Todo choque mide lo que se dibuja.
  - Reja abierta: se hunde en su ranura (`InnerGate`) y no se cierra con alguien encima. Gemas con luz propia: `DungeonBits.gem_layer`.
  - Tests: `edges_test` (bordes de todas las salas) y `push_stuck_test` (palancas, rejas, placas y bloques). Capturas: `tools/capturas_r3_12.gd -- a <antes|despues>`.
- **R3.12b, casa y botones (v0.24.1):** decisiones en `docs/decisiones-r3.12.md`.
  - Arte propio por código con volumen: `tools/arte/pincel.js` (piezas comunes: madera, hierro, sombreado, contorno), `casa.js` → `casa.png` + `data/art/casa.json`, `botones.js` → `botones.png` + `data/art/botones.json`.
  - Botones: `ButtonArt` (cuerpo, ícono por verbo, recarga, cantidad, joystick). Un verbo nuevo de `Interactable.Verb` necesita su ícono (`buttons_art_test`).
  - Interiores: `atlas_extra`, `pared_dibujo`, `segun_hora`, `marco`, `llamas` (`CandleFlames`) y `brasas` en `tools/mapas/interiores.js`; `Interior.wake_spot`, `set_chest_open`.
  - Margen de los botones: `Village.camera_area(view)` e `Interior.camera_area(view)`; `Interactable.area` = lo que ocupa dibujado.
  - Capturas: `tools/capturas_r3_12.gd -- b`; pulido en `docs/capturas-pulido/casa/`.
- **R3.12c, la aldea (v0.24.2):** decisiones en `docs/decisiones-r3.12.md`.
  - Arte propio de la aldea: `tools/arte/cercas.js`, `cultivos.js` y `ribera.js` (secadero) escriben su PNG y su `data/art/*.json` con la forma de `tiles.json`; `Village.OWN_ART` los suma al atlas (`_standing`, `_solid`).
  - Cercas (letra `f`): una pieza por vecinas (`Village._fence`); un hueco de una celda en un tramo horizontal es una entrada (`_is_gate`: dos postes altos y la tranquera). Cultivos (letra `g`): `_crop`, camellón y planta que choca, grupo `crops`; los pasillos van con `c`; qué se siembra, en `recipe.campos`.
  - Altar: `AltarOfTen` (`game/world/altar_of_ten.gd`, arte de `tools/arte/altar.js`), secreto `altar` de `region.js` con su sendero. Diez sellos, diez rayos y diez velas: `altar_test` los cuenta. En el mapa, `RegionMap.altar_cell()`. El encuentro del primer día es en `StoryDirector.meeting_point()`, junto a la fuente.
  - Carpir: animación `hoe` (`CharacterVisual.BORROWED`), `WorkTool.HOE_HANDS` (las manos de cada cuadro) y `"puntos"` en `data/rutinas.json`.
  - Tests: `village_edges_test` (cercas, choques, cultivos, granjero) y `altar_test`. Capturas: `tools/capturas_r3_12.gd -- c`; pulido en `docs/capturas-pulido/aldea-altar/`.

## Pendiente de decidir

1. Iconos de objetos y efectos: el pack es CC-BY-SA, así que con la regla nueva no se usa; se dibujan por código o se buscan CC0/OGA-BY.
2. Lanza: derivarla del bastón CC0 (todas las armas de asta del generador son CC-BY-SA).
3. Bomba, gancho y otras piezas chicas dibujadas por código (inventario §6).

Pendiente de verificar: la licencia exacta de LPC Monsters, Items and game effects y Dungeon Elements; las hojas de 192 px.
