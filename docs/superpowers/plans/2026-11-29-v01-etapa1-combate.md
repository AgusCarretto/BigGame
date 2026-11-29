# v0.1 etapa 1: combate con esqueleto (plan de implementación)

> **Para agentes:** se ejecuta en esta sesión con superpowers:executing-plans (sin subagentes: modo ahorro). Los pasos usan casillas `- [ ]`.

**Objetivo:** una sala de mazmorra jugable en la web: el chico con espada contra esqueletos, con esquive, poción, sensación de golpe y reinicio al morir.

**Arquitectura:**
- `core/` es el de Pozo Profundo, copiado sin cambios (no conoce `game/`).
- En `game/` va el juego:
  - `combat/`: reglas puras (vida, blanco, recargas), testeables sin escena;
  - `character/`: paper doll;
  - `player/`, `enemies/`, `room/`, `fx/`, `ui/`.
- Balance en `data/`, arte importado por `tools/arte/importar.js`.

**Tech:** Godot 4.7.2 (GDScript tipado, gl_compatibility), Node 22 para las herramientas de arte, PowerShell para los scripts.

**Spec:** [docs/superpowers/specs/2026-11-29-v01-combate-design.md](../specs/2026-11-29-v01-combate-design.md)

## Restricciones globales
- 640×360, stretch `viewport` + `expand`, filtro Nearest, horizontal.
- Texto visible solo con `tr("CLAVE")`; cada clave en `i18n/textos.csv` (`keys,en,es`).
- Ningún número de balance en el código: todo sale de `data/combat.json` o `data/enemies.json`.
- Piezas de personaje solo CC0 u OGA-BY. Todo PNG de `assets/` con fila en `data/credits.json`.
- El export falla si un asset usado tiene `verificacion` que empieza con "sin confirmar".
- Sin `z_index` en personajes: el orden lo dan los hijos y `y_sort`.
- No tocar `.import` ni `.godot/`.
- Godot se busca en `C:\Godot\*console*.exe`, después en `$env:GODOT` y por último en Descargas.

## Puntos de revisión
1. **Toque múltiple:** joystick y ataque a la vez con dos dedos. Los dos responden; un toque sobre un botón no mueve el joystick.
2. **Ataque sin enemigos cerca:** corta hacia donde mira el jugador, sin girar hacia un enemigo lejano.
3. **Esquive contra la pared:** se frena en la pared y no la atraviesa.
4. **Golpes en el mismo cuadro:** dos golpes en el mismo cuadro (o la muerte durante la pausa del golpe) disparan la muerte una sola vez.
5. **Poción:** con la vida llena o sin pociones no se gasta ni cura.

Cada punto tiene su test en la tarea que corresponde.

---

### Tarea 1: Proyecto base
**Archivos:**
- Crear: `project.godot`, `.gitattributes` (el de Pozo), `.gitignore` (sumar `.godot/`, `build/`, `data/online.json`).
- Copiar de Pozo: `core/{save,settings,audio,web_platform,web_storage_mirror,web_text_dialog}.gd`, `tests/test_base.gd` y `tools/{run_tests.ps1,export_web.ps1,serve_web.mjs}`. En los scripts se cambia el nombre del juego y la búsqueda de Godot.
- Crear: `data/sounds.json` (vacío válido), `i18n/textos.csv`, `game/main.tscn` (vacío por ahora).
- Tests: `tests/smoke_test.gd`, `tests/i18n_test.gd`.

Pasos:
- [ ] `project.godot`:
  - autoloads Save, Settings, Audio;
  - `config/name="Underlight"`, `config/version="0.1.0"`;
  - traducciones `res://i18n/textos.en.translation` y `textos.es.translation`;
  - acciones `move_*` (WASD y flechas), `attack` (J y espacio), `dodge` (K y Shift), `item` (L y E).
- [ ] `i18n_test`: cada fila del CSV tiene `en` y `es` no vacíos, y cada `tr("X")` literal en `game/**/*.gd` existe en el CSV.
- [ ] `smoke_test`: la escena principal carga sin errores, con 640×360 y filtro Nearest.
- [ ] Correr `powershell -File tools/run_tests.ps1` → `OK` en los dos.

### Tarea 2: Herramienta de arte y licencias
**Archivos:**
- Crear: `tools/arte/importar.js` (reusa `png.js` y la lectura de `registry.js`) y `data/art/seleccion.json`.
- Generados: `assets/lpc/**`, `data/art/parts.json`, `data/credits.json`, `CREDITS.md`.
- Test: `tests/licenses_test.gd`.

**Interfaces:**
- `seleccion.json`:
  - `{ "personajes": { "<id>": { "cuerpo": "male", "capas": [ { "pieza": "<id del registro>", "material": "skin|hair|cloth|metal", "color": "<paleta>" } ] } }, "animaciones": [...], "recortes": [ { "id", "archivo", "rect": [x, y, w, h] } ] }`
  - Animaciones de la etapa 1: `combat_idle`, `run`, `walk`, `slash`, `backslash`, `halfslash`, `jump`, `hurt`.
- `parts.json`:
  - `{ "<personaje>": { "capas": [ { "id", "z", "anims": { "<anim>": { "png", "frame": 64|128|192, "frames": N } }, "rampa": { "de": [...], "a": [...] } } ] } }`
  - `frames` es la cantidad por fila; las filas son arriba, izquierda, abajo y derecha.
- `credits.json`: `[ { "archivo", "pieza", "licencia", "verificacion", "autores", "fuentes" } ]`

Pasos:
- [ ] Contenido de `seleccion.json`:
  - **Chico:** `body:light`, `heads_human_male`, `face_neutral`, `eyebrows_thick`, `hair_plain:chestnut`, `torso_clothes_longsleeve2:blue`, `legs_pants:brown`, `feet_boots_basic:brown`, `weapon_sword_arming`, `shadow`.
  - **Esqueleto:** `body_skeleton`, `heads_skeleton`, `weapon_sword_arming` en metal oxidado.
  - **Recortes del tile atlas:** piso, pared, borde y antorcha. Primero se mira `terrain_atlas.png` y `base_out_atlas.png` en `_previews/tiles-recorte.png`.
- [ ] `importar.js`:
  - copia solo lo elegido;
  - corta con `exit 1` si una capa de personaje del protagonista no es CC0 u OGA-BY;
  - escribe los créditos y `CREDITS.md` agrupado por licencia.
- [ ] El icono de la poción lo dibuja `tools/arte/propio.js` (arte propio) en `assets/propio/pocion.png`, con crédito "propio".
- [ ] `licenses_test`:
  - cada PNG de `assets/` tiene fila en `credits.json`;
  - las capas de `chico` son CC0 u OGA-BY;
  - con un `credits.json` de prueba que trae una fila "sin confirmar", `Credits.unconfirmed()` devuelve esa fila.
- [ ] Correr `node tools/arte/importar.js` y después `run_tests -Filter licenses*` → OK.

### Tarea 3: Datos de combate
**Archivos:**
- Crear: `data/combat.json`, `data/enemies.json`, `game/combat/combat_data.gd` (class_name `CombatData`).
- Test: `tests/combat_data_test.gd`.

**Interfaces:**
- `CombatData.load_file(path: String) -> Dictionary` devuelve `{}` y hace `push_error` si es inválido.
- `CombatData.player() -> Dictionary` y `CombatData.enemy(id: String) -> Dictionary`.

Pasos:
- [ ] `combat.json` (valores iniciales):
  - **Jugador:** `max_hp` 100, `speed` 110, `hurt_invuln` 0.6.
  - **Ataque:** `damage` [10, 10, 16], `range` 28, `arc_deg` 120, `aim_radius` 90, `chain_window` 0.35, `knockback` 140.
  - **Esquive:** `distance` 64, `duration` 0.18, `invuln` 0.30, `cooldown` 0.8.
  - **Poción:** `count` 3, `heal` 40, `cooldown` 1.5.
  - **Sensación de golpe:** `hitstop` 0.06, `shake` 2.0, `shake_time` 0.12.
- [ ] `enemies.json`, esqueleto:
  - `max_hp` 50, `speed` 45, `damage` 15;
  - `sight` 180, `attack_range` 26;
  - `windup` 0.45, `recover` 0.7;
  - `knockback_resist` 0.4, `count_in_room` 3.
- [ ] Test: una clave faltante o un número negativo da `{}`, y los archivos reales cargan.

### Tarea 4: Reglas de combate puras
**Archivos:**
- Crear: `game/combat/health.gd` (class_name `Health`, extends Node), `game/combat/targeting.gd` (`Targeting`) y `game/combat/cooldown.gd` (`Cooldown`, RefCounted).
- Test: `tests/combat_rules_test.gd`.

**Interfaces:**
- `Health`:
  - señales `damaged(amount: int, from: Vector2)`, `healed(amount: int)`, `died`;
  - `setup(max_hp: int)`, `apply_damage(amount: int, from: Vector2) -> bool` (false si está invulnerable o muerto), `heal(amount: int) -> int` (lo curado de verdad), `make_invulnerable(seconds: float)`, `is_dead() -> bool`;
  - `hp` y `max_hp` se pueden leer.
- `Targeting.nearest(origin: Vector2, candidates: Array[Node2D], radius: float) -> Node2D` (null si no hay ninguno).
- `Cooldown`: `start(seconds)`, `tick(delta)`, `ready() -> bool`, `progress() -> float`.

Pasos:
- [ ] Tests:
  - el daño no baja de 0;
  - `died` se emite una sola vez aunque lleguen dos golpes el mismo cuadro (punto de revisión 4);
  - estando invulnerable no recibe daño;
  - `heal` no pasa de `max_hp` y con la vida llena devuelve 0;
  - `nearest` ignora a los muertos y a los que están fuera del radio, y sin nadie devuelve null (punto 2).
- [ ] Implementar y correr `-Filter combat_rules*` → OK.

### Tarea 5: Paper doll
**Archivos:**
- Crear: `game/character/character_visual.gd` (class_name `CharacterVisual`, Node2D), `game/character/palette_flash.gdshader`.
- Test: `tests/character_visual_test.gd`.

**Interfaces:**
- `CharacterVisual.build(character_id: String)` lee `parts.json`.
- `play(anim: String, dir: Vector2, speed_scale: float = 1.0, loop: bool = true)`.
- Señal `anim_finished(anim)`; propiedades `frame: int` y `facing: int` (0 arriba, 1 izquierda, 2 abajo, 3 derecha).
- `flash(seconds: float)`.

Pasos:
- [ ] El shader recibe `rampa_de[6]` y `rampa_a[6]` (vec3) y `flash: float`, y mezcla hacia blanco.
- [ ] Las capas son hijos ordenados por `z`. Cada una pone `hframes`/`vframes` según su hoja, y si no tiene la animación se oculta (con aviso en debug).
- [ ] Tests:
  - el orden de los hijos sigue a `z`;
  - todas las capas visibles tienen el mismo `frame` después de avanzar;
  - una animación sin loop emite `anim_finished` una vez;
  - las hojas de 128 quedan centradas en el mismo origen.

### Tarea 6: Sala
**Archivos:**
- Crear: `game/room/room.tscn` y `room.gd`, `assets/lpc/tiles/dungeon_tiles.tres` (TileSet con física en las paredes), `game/room/torch.tscn`.
- Test: `tests/room_test.gd`.

Pasos:
- [ ] Sala de 28×17 tiles de 32 px, con pared alrededor y dos columnas de obstáculo.
- [ ] `CanvasModulate` con `Color(0.45, 0.42, 0.55)` y 3 antorchas: `PointLight2D` cálida con textura radial generada y titileo por ruido.
- [ ] Puntos de aparición: `Marker2D` en el grupo `spawn_enemy` y uno `PlayerSpawn`.
- [ ] Tests:
  - un rayo desde el centro hacia cada lado choca con una pared;
  - hay 3 `PointLight2D`;
  - hay `count_in_room` marcadores de enemigo o más.

### Tarea 7: Jugador y controles
**Archivos:**
- Crear: `game/player/player.tscn` y `player.gd` (CharacterBody2D), `game/ui/touch_controls.tscn` y `touch_controls.gd`.
- Test: `tests/player_test.gd`.

**Interfaces:**
- `Player`:
  - señales `hp_changed(hp, max_hp)`, `potions_changed(n)`, `died`;
  - `get_health() -> Health`, `try_attack()`, `try_dodge()`, `try_potion() -> bool`, `move_input: Vector2`;
  - está en el grupo `player`.
- `TouchControls`: escribe `player.move_input` y llama a los `try_*`.

Pasos:
- [ ] **Movimiento:** `run` mientras se mueve y `combat_idle` quieto. El teclado suma a `move_input`.
- [ ] **Ataque:**
  - `Targeting.nearest` en `aim_radius` y, si encuentra a alguien, gira hacia él;
  - el golpe es un `Area2D` en arco frente al jugador en el cuadro 3 de la animación;
  - tocar dentro de `chain_window` encadena `slash`, `backslash` y `halfslash` con los daños de la lista;
  - mantener el botón ataca de nuevo solo.
- [ ] **Esquive:** usa `move_test` o `move_and_slide` (no atraviesa paredes), con `jump` acelerado, estela de 3 siluetas e invulnerabilidad.
- [ ] **Poción:** cura, descuenta y arranca la recarga. No hace nada con la vida llena, sin pociones o en recarga.
- [ ] **Controles táctiles:**
  - el joystick aparece donde toca el primer dedo en la mitad izquierda y sigue el `index` de ese dedo;
  - los botones (ataque 72 px, esquive y objeto 52 px de diseño) usan `TouchScreenButton`, así no se mezclan con el joystick.
- [ ] Tests:
  - el esquive contra la pared deja al jugador dentro de la sala (punto 3);
  - durante el esquive no recibe daño y después sí;
  - la poción con la vida llena o con 0 pociones devuelve false y no cambia nada (punto 5);
  - el ataque con un esqueleto a 20 px le saca `damage[0]`;
  - dos dedos: el joystick con `index` 0 y un toque en el botón de ataque con `index` 1 producen movimiento y ataque a la vez (punto 1).

### Tarea 8: Esqueleto
**Archivos:**
- Crear: `game/enemies/enemy_base.gd` (class_name `Enemy`, CharacterBody2D: vida, retroceso, muerte), `game/enemies/skeleton.tscn` y `skeleton.gd`.
- Test: `tests/skeleton_test.gd`.

**Interfaces:**
- `Enemy`: `enemy_id: String`, `get_health() -> Health`, `apply_hit(damage: int, from: Vector2, knockback: float)` y la señal `defeated`. Está en el grupo `enemies`.

Pasos:
- [ ] Estados `IDLE → CHASE → WINDUP → ATTACK → RECOVER`:
  - en `WINDUP` se queda quieto y brilla en rojo suave;
  - el tajo pega si el jugador está en `attack_range` al final del `windup`.
- [ ] Al morir: destello, fundido de 0,4 s, partículas de hueso (CPUParticles2D gris) y `queue_free`.
- [ ] Tests (física paso a paso):
  - persigue si el jugador está en `sight`;
  - no pega antes de `windup`;
  - un jugador que esquiva durante el `windup` no recibe daño;
  - el retroceso lo aleja del golpe, multiplicado por `1 - knockback_resist`.

### Tarea 9: Sensación de golpe
**Archivos:**
- Crear: `game/fx/hit_fx.gd` (autoload `HitFx`), `game/fx/damage_number.tscn` y `damage_number.gd`.
- Test: `tests/hit_fx_test.gd` (`## @lento`).

**Interfaces:**
- `HitFx.impact(target: Node2D, amount: int, crit: bool = false)`: destello, número, pausa del golpe y sacudida.
- `HitFx.heal_number(target, amount)`.
- `HitFx.camera` se registra desde la sala.

Pasos:
- [ ] La pausa del golpe usa `Engine.time_scale = 0` con un timer de reloj real (`ignore_time_scale`). Si llega otra pausa durante una, se extiende y no se encima.
- [ ] La sacudida desplaza `Camera2D.offset` con caída. Con `Settings.reduce_effects` (nombre real en `core/settings.gd`) no hay sacudida ni destello.
- [ ] Los números de daño son `Label` con la fuente VT323: suben y se desvanecen. El blanco es daño a enemigos, el rojo daño al jugador y el verde curación.
- [ ] Tests:
  - después de la pausa `time_scale` vuelve a 1, también si hubo dos pausas seguidas;
  - con "reducir efectos" el `offset` queda en cero.

### Tarea 10: HUD, muerte y reinicio
**Archivos:**
- Crear: `game/ui/hud.tscn` y `hud.gd` (barra de vida con número, contador de pociones, recargas en los botones), `game/ui/death_panel.tscn`, `game/main.gd`.
- Test: `tests/main_scene_test.gd`.

Pasos:
- [ ] `main.tscn` instancia la sala, al jugador, los esqueletos (uno por marcador, hasta `count_in_room`), el HUD y los controles.
- [ ] **Morir:** `hurt`, la sala sigue en cámara lenta y se muestra el cartel `tr("DEATH_TITLE")` con el botón `tr("RETRY")`. Reintentar vuelve a armar la sala (`reload_current_scene`).
- [ ] **Sala limpia:** cartel chico `tr("ROOM_CLEAR")` y botón para jugar otra vez.
- [ ] Fuentes: Pixelify Sans y VT323 copiadas de Pozo, con sus filas en los créditos.
- [ ] Tests:
  - la barra sigue a `hp_changed`;
  - al morir el cartel aparece una vez;
  - reintentar deja la vida llena y los enemigos completos.

### Tarea 11: Export web y cierre de la etapa
**Archivos:**
- Crear: `export_presets.cfg` (preset `Web`).
- Modificar: `tools/export_web.ps1` (paso de licencias), `CLAUDE.md`.
- Crear: `tools/screenshot.gd` (adaptado de Pozo) y `docs/capturas-v01/`.

Pasos:
- [ ] `export_web.ps1` corre `node tools/arte/importar.js --check` antes de exportar. Si algún archivo usado tiene "sin confirmar", lo lista y sale con error.
- [ ] Exportar, servir con `node tools/serve_web.mjs` y probar en Chrome (también emulando un celular).
- [ ] Captura con `tools/screenshot.gd` → `docs/capturas-v01/etapa1.png`.
- [ ] `CLAUDE.md`:
  - reglas de Pozo: plan y OK antes de cambios grandes, commits chicos, tests después de cada cambio, no tocar `.import`, créditos, sin dependencias nuevas sin preguntar, balance en `data/`, `core/` independiente;
  - modo ahorro;
  - decisiones chicas: las tomo yo y las listo al final;
  - estructura, comandos y estado.
- [ ] `run_tests.ps1 -All` → todo OK.
- [ ] Commit y push a `origin/master`.

## Etapa 2 (se pregunta antes de empezarla)
Murciélago (vuelo errático y embestida) y baba (saltos y daño al caer), sobre `Enemy`, con sus valores en `enemies.json` y tests como los del esqueleto. Su licencia está sin confirmar: hasta que se confirme, el export falla a propósito.
