# BigGame (nombre provisorio)

Roguelite de aldea y mazmorra, Godot 4.7, celular en horizontal, resolución base 640×360, pixel art nítido (filtro Nearest).

- Diseño: [docs/gdd-roguelite.md](docs/gdd-roguelite.md)
- Arte, qué se usa y qué falta: [docs/arte-inventario.md](docs/arte-inventario.md)
- Licencia de cada pieza: [docs/arte-licencias.csv](docs/arte-licencias.csv) (se edita en `tools/arte/registry.js`)
- Reconstruir `assets_src/` en otra máquina: [docs/arte-fuentes.md](docs/arte-fuentes.md)
- v0.1: diseño en [docs/superpowers/specs/2026-11-29-v01-combate-design.md](docs/superpowers/specs/2026-11-29-v01-combate-design.md), plan en `docs/superpowers/plans/`.

Se responde en español.

## Reglas para Claude

- **Modo ahorro de límite:**
  - Respuestas cortas.
  - Sin subagentes.
  - Leer los archivos por partes y solo lo necesario; no volver a leer lo que ya se leyó en la sesión.
  - Mientras se trabaja, correr solo los tests relacionados; la suite completa (`-All`) antes de cada commit de fase.
  - Preguntar antes de tareas grandes.
- Antes de cambios grandes, proponer el plan en pocas líneas y esperar el OK.
- **Decisiones chicas:** las toma Claude y las lista al final de la fase.
- Commits chicos y descriptivos, uno por funcionalidad. Al cerrar una fase: commit, push, captura y lista de decisiones.
- Después de cada cambio, correr los tests headless que corresponden y revisar errores en la salida.
- No editar archivos `.import` ni la carpeta `.godot/`.
- No agregar dependencias ni plugins sin preguntar.
- Los valores de balance viven en `data/`, no en el código.
- `core/` (copiado de Pozo Profundo) no depende de nada de `game/`.
- Todo texto visible usa `tr("CLAVE")`, con la clave en `i18n/textos.csv` (columnas `keys,en,es`). `tests/i18n_test.gd` lo exige.
- En los tests (`--script`) los autoloads no existen como identificadores al compilar. Lo que el juego necesita desde scripts usa `class_name` (por ejemplo `Controls`, `CombatData`, `HitFx`), y los autoloads se buscan con `get_node("/root/...")`.

## Arte, créditos y licencias

- `assets_src/` nunca se sube a GitHub; Godot la ignora con `.gdignore`.
- Protagonistas, NPCs y cosméticos: solo CC0 u OGA-BY. Monstruos y tiles: pueden ser CC-BY-SA si no hay alternativa. Nada que sea solo GPL ni sin atribución.
- **Lo único que entra al juego** se elige en `data/art/seleccion.json`.
  - `node tools/arte/importar.js` copia a `assets/` solo esas capas, animaciones y recortes, más las fuentes y sonidos de `externos`.
  - Genera `data/art/parts.json` (paper doll), `data/art/tiles.json`, `data/credits.json` y `CREDITS.md`.
  - Después hay que correr `godot --headless --path . --import`.
- El arte propio lo dibuja `node tools/arte/propio.js` (`assets/propio/`).
- `tests/licenses_test.gd` exige crédito para cada PNG y CC0 u OGA-BY para el protagonista.
- **El export web falla** si un asset no tiene crédito o tiene la licencia "sin confirmar" (`importar.js --check`). Hoy están sin confirmar LPC Monsters, Items and game effects y Dungeon Elements: confirmarlas a mano en el recuadro "License(s)" de cada página de OpenGameArt antes de usarlas en un export.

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
  room/          Room (plano de texto en data/rooms/*.txt + tiles) y antorchas
  fx/            HitFx (pausa del golpe, sacudida, números)
  ui/            Hud, TouchControls, EndPanel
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
- Captura: `godot --path . --windowed --script res://tools/screenshot.gd -- docs/capturas-v01/etapa1.png`.
- Web: `powershell -File tools/export_web.ps1` y después `node tools/serve_web.mjs`.

## Combate (v0.1)

- **Movimiento:** con `walk`, porque la espada del generador no tiene hoja de `run`.
- **Ataque:** la cadena es `slash` → `backslash` → `halfslash`, con los daños de `attack.damage`.
  - Apunta al enemigo vivo más cercano dentro de `aim_radius`; si no hay ninguno, corta hacia donde mira.
  - El golpe cae al 45% de la animación.
  - Mantener el botón re-ataca solo.
- **Esquive:** impulso con los cuadros de `jump`, estela de siluetas e invulnerabilidad. Atraviesa enemigos, nunca paredes.
- **Poción:** botón de objeto. No se gasta con la vida llena.
- **Esqueleto:** se acerca, avisa en rojo durante `windup` y pega si el jugador sigue en rango y delante de él. Un golpe no corta el aviso, pero el retroceso sí lo puede sacar de rango.
- **Sensación de golpe** (valores en `combat.json` → `feel`):
  - destello blanco, retroceso, pausa del golpe (`time_scale` 0, con reloj real), sacudida de cámara y números (VT323);
  - "Reducir efectos" (Settings) saca la sacudida y el destello.
- **Muerte:** cámara lenta, cartel "Caíste" y Reintentar (`Main.restart()` vuelve a armar la sala). Al limpiar la sala, "¡Sala limpia!".
- Los números de cada animación (cuadros por segundo) están en `CharacterVisual.FPS`. Todo el balance está en `data/`.

## Estado (2026-11-29)

- **v0.1, etapa 1 (hecha):** sala, jugador, esqueletos, poción, sensación de golpe, muerte y reinicio, tests y export web.
- **Siguiente, etapa 2:** murciélago y baba (LPC Monsters), sobre `Enemy`. Su licencia está sin confirmar: el export falla hasta confirmarla. Preguntar antes de empezar.

## Pendiente de decidir

1. Iconos de objetos y efectos: parecen CC-BY-SA y no son monstruos ni tiles. ¿Se aceptan o se dibujan?
2. Lanza: derivarla del bastón CC0 (todas las armas de asta del generador son CC-BY-SA).
3. Bomba, gancho y otras piezas chicas dibujadas por código (inventario §6).

Pendiente de verificar: la licencia exacta de LPC Monsters, Items and game effects y Dungeon Elements; las hojas de 192 px.
