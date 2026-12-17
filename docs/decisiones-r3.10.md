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

## R3.10b: prólogo (v0.22.1)

Un jugador creyó que el juego se había colgado: el prólogo duraba 100 s, con imágenes casi quietas y sin texto.

### Primero: ¿había una traba real?

`node tools/web/medir_prologo.js` (nuevo): Edge con la pantalla de un iPhone 13 en horizontal, red de 4 Mbit/s con 150 ms de latencia y la CPU 4 veces más lenta desde el título. Mide desde el toque en "Nueva partida" y anota los pasos que avisa el juego (`WebShell.step`: `prologo:voz`, `prologo:1` a `prologo:5`, `prologo:logo`, `prologo:fin`) y cada cuadro de más de 250 ms.

| | Antes (v0.22.0) | Después (v0.22.1) |
|---|---|---|
| Duración | 99,6 s | 40,3 s (con el logo) |
| Del toque a la primera imagen | 1 s en negro y quieto | 0,68 s, con el indicador de carga latiendo |
| Entre planos | ningún cuadro de más de 250 ms | ningún cuadro de más de 250 ms |
| Cuadro más largo dentro del prólogo | 974 ms (al empezar) | 293 ms (la primera imagen) |
| Del final a la casa | 2,8 s quieto, la imagen a medio fundir | 2,5 s con el logo y "Cargando…" |

Con la CPU sin frenar: del toque a la primera imagen, 0,15 s; del final a la casa, 1,2 s (2,1 s con la CPU ×2).

- **No había cuelgue.** La sensación venía de 100 s casi quietos y sin texto, más un segundo en negro al empezar (la voz de 97 s y la primera imagen se cargaban en el mismo cuadro) y casi 3 s quietos al final.
- **Al empezar:** el primer cuadro solo dibuja el negro, "Saltar", los puntitos y tres cuadraditos dorados que laten. La voz y la primera imagen se cargan en cuadros separados (en la web todo corre en un hilo y cada carga traba su cuadro).
- **Al final:** lo que traba es armar la casa (`Main`: la sala, la luz y la creación del personaje, más compilar los shaders de WebGL). En la PC, fuera del navegador, son 0,2 a 0,4 s. No es del prólogo y achicarlo es otro trabajo: queda en `estado.md`. Mientras tanto se ve que carga: el logo queda quieto con "Cargando…" debajo, y `finished` sale dos cuadros después, para que el texto llegue a dibujarse.

### El guion

Una o dos frases por plano. Los tiempos los genera `tools/voz/generar.js` en `data/prologo_tiempos.json`.

| Plano (imagen) | Español | s | English | s |
|---|---|---|---|---|
| 1 (los viajeros en la boca) | Hace trescientos años, los Diez bajaron a esta cueva. / Abajo había algo que se come la luz. | 8,0 | Three hundred years ago, the Ten went down into this cave. / Down there was something that eats the light. | 8,2 |
| 2 (la aldea alrededor del sello) | Lo encerraron con sellos de piedra / y juraron que nunca saldría. / Encima fundaron la aldea. | 8,2 | They locked it under seals of stone / and swore it would never get out. / They built the village on top. | 7,6 |
| 3 (el cuento junto al fuego) | La aldea creció. / De los Diez quedó una historia para contar junto al fuego. | 7,1 | The village grew. / Of the Ten, only a story was left, told by the fire. | 7,0 |
| 4 (el sello partido) | Hace diecisiete años, en la noche sin luz, / el sello de piedra se partió. | 7,0 | Seventeen years ago, on the night without light, / the stone seal cracked. | 7,0 |
| 5 (la oscuridad sobre la aldea) | Esa noche naciste vos. / Y allá abajo, algo se está despertando. | 7,0 | You were born that night. / And down below, something is waking up. | 7,0 |
| Logo | | 2,2 | | 2,2 |
| **Total** | | **39,5** | | **39,0** |

Cada frase es un subtítulo (claves `PROLOGUE_<plano>_<frase>` de `i18n/textos.csv`). Siempre dice "los Diez": nada de "diez viajeros" ni de un número que dude. `tests/prologue_test.gd` busca "once", "undécimo", "eleven", Simón y Alma en el guion.

### Qué se sacó y dónde se cuenta

El guion anterior es el de `historia.md` §11.1 (ahora actualizado).

| Lo que se sacó | Dónde ya se cuenta o conviene contarlo |
|---|---|
| La profecía: "cuando se rompa el primer sello, va a nacer alguien que va a salvar al mundo" | Elías, en la leyenda del día 1 (§11.3; `StoryDirector`). Contada por una persona y con su matiz ("quien baje donde nadie baja") pesa más que en off. |
| Que la piedra de la boca es "el primer sello" | Elías, en la misma escena. El prólogo dice "el sello de piedra", sin número, para no sugerir una cuenta. |
| "La gente dice que el mal va a volver" | Elías ("los bichos que suben de la cueva no paran") y el murciélago de la plaza el día 1 (R2.1). |
| Que los Diez eran "viajeros" que venían de una ciudad que se quedó sin luz | Lecturas de zonas más hondas y la página arrancada (§10), donde se sabe qué le hizo el Devorador a esa ciudad. Va con la regla de repartir la historia entre zonas. |
| Que el número de los Diez puede estar mal | Nunca en el prólogo. Sigue siendo el easter egg de la imagen 1 (11 viajeros, §11.1), las lecturas del piso 3 en adelante (R3.8) y la escena de Elías "Los once" (§11.12). |

Se agregó, porque el pedido lo nombra: "Esa noche naciste vos" (antes solo se insinuaba con la fecha) y "algo se está despertando" (el gancho para bajar).

### Pantalla

- **Subtítulos:** siempre, en los dos idiomas, a 32 px (`UiText.BIG`), sobre una franja oscura abajo (72 %), de una o dos líneas. Entran con la frase de la voz y quedan hasta la frase siguiente del plano (no parpadean entre frases).
- **Puntitos** arriba al centro, uno por plano: el actual en dorado y más grande, los vistos en dorado apagado.
- **"Saltar"** con el estilo de los botones del título, a la vista desde el primer cuadro. Lleva al logo, que se ve 1,2 s en vez de 2,2.
- **Toque:** en cualquier lado pasa al plano siguiente (fundido corto de 0,35 s; la voz salta con él). En el último plano va al logo, y en el logo termina. Teclado y mando: aceptar pasa, cancelar salta.
- **"Tocá para seguir":** la primera vez, abajo a la derecha, latiendo, desde el segundo 1,2 del primer plano hasta el primer toque. Queda guardado en las opciones (`Settings.has_seen`/`mark_seen`, clave `seen`), no en la partida: empezar otra partida no lo repite.
- **Logo** al final, sobre negro, antes de la creación del personaje.

### Movimiento

- **Cada plano se mueve de punta a punta:** acercamiento o alejamiento de 0,11 a 0,14 y paneo de 16 a 32 px. Fundido cruzado de 0,5 s entre planos.
- **Partículas en cada plano** (`CPUParticles2D`, ya simuladas al entrar):
  1. niebla y brasas (las antorchas);
  2. polvo (la obra);
  3. brasas y niebla (el fogón);
  4. motas de luz que salen de la grieta, y polvo;
  5. niebla oscura que cruza la aldea.
- **Capas:** no hay. Las 5 imágenes son planas y separarlas a mano no da sin arte nuevo. El formato las admite (`"capas"` con `"profundidad"`) para cuando lleguen ilustraciones por capas.
- **Sin temblor (pedido durante el hito):** el juego pega cada dibujo al píxel (`snap_2d_transforms_to_pixel`, para el pixel art). Al acercarse de a fracciones de píxel, la ilustración saltaba de a un píxel de pantalla mientras la escala cambiaba suave: temblaba. Durante el prólogo ese ajuste se apaga en la ventana y se devuelve al salir (`Prologue._ready`/`_exit_tree`; lo comprueba el test). El zoom queda fluido.

### Voz y audio

- **Voz regenerada en los dos idiomas** con `tools/voz/generar.js`, sigue PROVISORIA:
  - Piper 2023.11.14-2 (MIT), que no va dentro del juego;
  - voces es_MX-ald-medium (Unlicense) y en_US-ljspeech-high (dominio público). La voz argentina de Piper (daniela) es CC BY-SA, que las reglas excluyen.
  - Cada frase se genera por separado, se recorta, se iguala el volumen y se arma la narración con pausas medidas. Cada plano dura de 7 a 8,5 s; si no entra, el script falla.
  - Los créditos están en `seleccion.json`.
- **El reloj manda:** el prólogo avanza por tiempo real y la voz lo sigue. Si arranca tarde, se trabó o se la saltó, se la corre adonde va el reloj (más de 0,3 s de diferencia, como mucho una vez por segundo).
  - Sin sonido, o si iOS no deja sonar el audio, avanza igual y con subtítulos.
  - Si el audio se destraba tarde, la voz entra donde va el reloj, no desde el principio.
  - En los tests, `Prologue.audio_blocked` simula el bloqueo.
- Se borró `tools/audio/prologo_voz.{ps1,js}`, que recortaba la narración entregada (MP3) y escribía otro formato de tiempos. Los MP3 quedan en `assets/audio/entrantes/`, fuera del juego.

### Peso y memoria

- **pck:** de 10,0 a 8,9 MB (gzip 6,7 MB). El zip de itch, de 34,7 a 32,3 MB. Las voces pasan de 4,3 y 4,6 MB a 1,6 MB cada una (WAV; Godot las guarda en QOA).
- **Audio en el navegador:** la voz que suena queda decodificada (24 kHz, estéreo, float): de unos 18,6 MB (97 s) a 7,1 MB (37 s).
- **Texturas:** como antes, dos ilustraciones a la vez como mucho (`AHEAD`). La niebla usa una sola textura de 64×64.
- `tools/medir_memoria.gd` da lo mismo que en `decisiones-iphone.md`. Título: 32,0 MB de texturas y 40,1 MB de video. Aldea: 37,7 y 84,9 MB. Mazmorra: 44,5 y 91,5 MB.

### Capturas

`docs/capturas-r3/r3-10/b/`, a 1560×720 (celular), en español y en inglés:
- el primer cuadro con el indicador de carga;
- cada plano con su subtítulo, los puntitos y Saltar; en el primero también "Tocá para seguir";
- el logo y el logo con "Cargando…".

Herramienta: `tools/capturas_r3_10.gd -- b`.

### Tests

`tests/prologue_test.gd`, con toques de verdad:
- **datos:** 40 s como máximo, planos de 7 a 8,5 s, frases dentro de su plano y en el CSV, partículas y zoom en cada plano, y nada de un undécimo;
- **arranque:** el indicador de carga y Saltar en el primer cuadro;
- **subtítulo:** sincronizado y abajo;
- **"Tocá para seguir":** aparece y se guarda;
- **toques:** un toque pasa de plano y la voz salta con él; Saltar lleva al logo y el final muestra "Cargando…";
- **inglés y sin sonido:** hasta el logo;
- **audio bloqueado:** avanza por tiempo y la voz entra tarde donde va el reloj;
- **movimiento:** cada plano se mueve en 1 s, sin pegarse al píxel, y el ajuste vuelve al salir.

`web_iphone_test` y `start_flow_test` siguen pasando sin cambios.

### Decisiones chicas

1. El "Cargando…" del final va debajo del logo, con la letra de 16 px y sin barra: la traba no deja animar nada.
2. El plano 2 se acortó para entrar en 8,5 s: "nunca saldría" y, en inglés, "They built the village on top".
3. Un toque en el logo termina enseguida; esperar no hace falta.
4. "Tocá para seguir" va abajo a la derecha, arriba de la franja, para no tapar el subtítulo ni la imagen.
5. Se mantiene la música del prólogo de antes, que arranca junto con la voz.
