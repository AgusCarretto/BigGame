# Decisiones de R3.10 (nombre, título y prólogo)

Pedido del 2026-12-17, en dos sub-hitos: R3.10a (nombre y título) y R3.10b (prólogo). Rama `hito-r3-10`. No se tocó `.claude/settings.json` ni la regla del oro de la aldea.

## R3.10a: nombre y título (v0.22.0)

### El nombre

- El juego se llama **Los Diez Sellos** en español y **The Ten Seals** en inglés. Debajo del ícono instalado: **Diez Sellos** / **Ten Seals**.
- **Un solo lugar:** `i18n/textos.csv`, claves `GAME_NAME` y `GAME_SHORT`. De ahí lo leen:
  - el juego, con `tr` (`GameTitle`, en `game/start/game_title.gd`): el título de la ventana, que en la web es el de la pestaña, se pone al arrancar y al cambiar el idioma en Opciones;
  - el logo (`tools/arte/logo.js` dibuja las letras desde el CSV);
  - la página web: `tools/export_web.ps1` reemplaza `__NOMBRE_ES__`, `__NOMBRE_EN__`, `__CORTO_ES__` y `__CORTO_EN__` en `web/shell.html` (lo lee `tools/nombre_juego.ps1`);
  - el manifest de la versión instalable (`tools/publish_pages.ps1`) y `CREDITS.md` (`importar.js`).
- **BigGame queda como nombre interno**, igual que el repo y la carpeta: `application/config/name` decide la carpeta del guardado (`user://`) y la clave de la copia en el localStorage (`core/save.gd`). Si cambiara, se perderían las opciones y la partida. El jugador no lo ve en ningún lado:
  - la pestaña la pone la página con el nombre del idioma;
  - cuando el motor pone el nombre interno al arrancar, la página lo cambia en el acto (un `MutationObserver` sobre `<title>`). Se midió en Edge: la pestaña nunca mostró otra cosa que el nombre del juego.
- Lo cambiado donde lo ve el jugador: título, pantalla de carga del juego, página de carga, pantalla de error (el informe dice "Juego: Los Diez Sellos v0.22.0"), "Girá el celular", pestaña, nombre bajo el ícono en iPhone (`apple-mobile-web-app-title`) y Android (manifest), ícono y créditos.
- **Manifest:** uno por idioma (`manifest-es.webmanifest` y `manifest-en.webmanifest`); la página elige el del idioma del navegador.
- `tests/game_name_test.gd` comprueba que ningún script del juego, la página ni las herramientas escriban el nombre, y que `user://` siga en `app_userdata/BigGame`.

### El logo

- Pixel art propio a 1× (292×142 en español, 270×142 en inglés), de `tools/arte/logo.js`:
  - letras de piedra gastada, con bisel, esquinas comidas y alguna grieta, y un ribete de oro viejo con manchas;
  - **diez sellos de piedra** en ronda, unidos por un surco dorado. Cada uno tiene su marca tallada con oro adentro: escudo, brote, martillo, ola, pluma, gota, prisma, espada, llama y estrella;
  - el nombre va en dos renglones dentro de la ronda.
- **Nada sugiere un undécimo:** el centro de la ronda está ocupado por las letras, no hay otro sello, punto ni marca suelta, y la ronda no tiene huecos. El test cuenta los sellos del dibujo: diez en los dos idiomas.
- Las marcas son las de los objetos de los diez jefes (historia.md §5), como el mural de la cascada. Solo las une quien ya sabe; no dicen nada del giro.
- Se lee en el celular: a 1560×720 el logo ocupa un tercio del ancho y las letras miden 56 px.
- Detrás del logo, en el título, hay una sombra oscura suave (degradé radial) para que se lea sobre el cielo de día.

### Título

- El logo arriba y debajo tres botones de cuero con ribete de oro viejo y remaches de piedra (`assets/propio/titulo_botones.png`, del mismo script): el estilo del logo y del menú. La acción principal va con el ribete claro y la letra dorada: **Continuar** si hay partida y **Nueva partida** si no. Continuar pasó arriba.
- La confirmación y el aviso de partida vieja usan el marco de cuero del menú. El aviso pasó abajo de los botones, porque arriba está el logo.
- Al volver de Opciones se actualizan el logo, los botones y el título de la ventana si cambió el idioma.

### Ícono

- Un solo sello de piedra con una estrella tallada que brilla en oro, sobre la noche y con un halo (`tools/arte/icono.js`, 32×32 escalado). A 60 px se ve el disco de piedra y la estrella. Reemplaza la espada y la cueva.

### Pantallas de carga

- **La del juego** (Godot): el logo sobre la ilustración del farol.
- **La de la página:** el logo en PNG (`web/logo_es.png` y `web/logo_en.png`, que el export copia), a escala entera de píxeles reales para que sea nítido: hasta el 60 % del ancho y el 40 % del alto.

### GitHub Pages

- El repo del build pasa a ser `the-ten-seals`. `publish_pages.ps1` lo usa por defecto (`https://github.com/AgusCarretto/the-ten-seals.git`); `tools/pages_target.txt` o `-Repo` lo cambian. El sitio queda en `https://aguscarretto.github.io/the-ten-seals/`. Los pasos para crearlo están en `docs/decisiones-iphone.md` §6.

### Peso y memoria

- pck: +21 KB (9,98 → 10,00 MB; en `.gz`, +19 KB). La página baja dos logos de 7 KB.
- Memoria: en el título, una textura de 292×142 (166 KB) en vez de la letra, y la pieza de los botones (72×24). No cambia nada medible respecto de `docs/decisiones-iphone.md`.

### Capturas

`docs/capturas-r3/r3-10/a/`, a 1560×720 (celular):
- título en español y en inglés, de día y de noche, con y sin partida, la confirmación y el aviso de partida vieja;
- carga del juego;
- en Edge, con la pantalla de un iPhone 13: la página de carga (`web_pagina_carga_*`), el error (`web_error_es-AR`), la carga del juego y el título.

Herramienta: `tools/capturas_r3_10.gd -- a`.

### Decisiones chicas

1. El nombre interno sigue siendo BigGame. Cambiarlo hubiera obligado a mudar el guardado, y la pestaña ya no lo muestra.
2. Continuar va primero y es el principal cuando hay partida.
3. Las marcas de los sellos son las de los jefes, como en el mural.
4. Un manifest por idioma, elegido por la página.
5. El zip de itch sigue llamándose `biggame-web-vX.zip`: solo lo ve quien sube.
