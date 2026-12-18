# Decisiones de R3.11 (canon, logo y pendientes de "ojos nuevos")

Pedido del 2026-12-18, en dos sub-hitos: R3.11a (canon y logo) y R3.11b (pendientes de `docs/revision/ojos-nuevos-r3.md`). Rama `hito-r3-11`. No se tocó `.claude/settings.json`.

## R3.11a: canon y logo (v0.23.0)

### Canon de los sellos (opción A)

- **Son diez sellos abajo, uno por fundador.** A la piedra de la boca nadie la llama sello: es "la piedra" (la que cerraba la cueva). Recién la página arrancada revela que también lo era: **el undécimo, el de Amparo**.
- Anotado en `docs/diseno/historia.md`: §2 (el canon, con la regla), §3 (Amparo se ató a la piedra; el Devorador necesita los diez y la piedra; la página lo revela), §4 (Alma y la Encapuchada), §10 (Elías lee la página) y §11.1 y §11.3 (los textos nuevos).
- Se revisaron todos los textos del juego (`i18n/textos.csv`, en los dos idiomas) y los datos y el código por si algo visible no pasaba por el CSV: "sello" o "seal" aparecían en seis claves. Tres llamaban sello a la piedra o dejaban contar once (con "los diez sellos" del nombre y del prólogo, la piedra sumaba uno más); se cambiaron:

| Clave | Dónde se ve | Antes | Después |
|---|---|---|---|
| `PROLOGUE_4_2` (es) | prólogo, plano 4 (subtítulo y voz) | el sello de piedra se partió. | la piedra que cerraba la cueva se partió. |
| `PROLOGUE_4_2` (en) | | the stone seal cracked. | the stone that closed the cave cracked. |
| `STORY_Z1_04` (es) | Elías, la leyenda del día 1 (la profecía) | Dice que cuando se rompa el primer sello va a nacer quien baje donde nadie baja. Y que los que velan abajo van a caer ante su mano. | Dice que cuando se parta la piedra de la boca va a nacer quien baje donde nadie baja. Y que los que velan abajo van a caer ante su mano. |
| `STORY_Z1_04` (en) | | It says that when the first seal breaks, someone will be born who goes down where nobody goes. […] | It says that when the stone at the mouth breaks, someone will be born who goes down where nobody goes. […] |
| `STORY_Z1_05` (es) | Elías, enseguida | El sello se rompió la noche que naciste. […] | La piedra se partió la noche que naciste. […] |
| `STORY_Z1_05` (en) | | The seal broke the night you were born. […] | The stone cracked the night you were born. […] |

- **Quedan como estaban:**
  - `GAME_NAME` y `GAME_SHORT` (Los Diez Sellos): son los diez de abajo.
  - `PROLOGUE_2_1` ("Lo encerraron con sellos de piedra"): los de abajo, en plural y sin número.
  - `MOUTH_STONE_LOOK` (el cartel de la piedra de la boca): ya decía "una piedra redonda partida al medio" y nunca "sello".
  - Las lecturas de la mazmorra (once rayas, once raciones, once ganchos, once manos…): cuentan once personas, no once sellos. Era el pedido.
  - Diario, objetivos ("Ahora:"), carteles, diálogos de NPCs y misiones: ninguno nombraba sellos.
  - La profecía en boca de la gente (`historia.md` §2) pasó a "cuando se parta la piedra"; no tiene texto en el juego.
  - La opción "Encontrar el primer sello" del "Ahora:" del piso 5 (tabla de `estado.md`) nunca se usó (se eligió la A); quedó marcada como descartada por el canon.
- **Test:** `tests/canon_test.gd`.
  - Solo el nombre del juego y el plano 2 del prólogo pueden decir "sello" o "seal" (lista cerrada: uno nuevo se suma a conciencia).
  - Los cuatro textos de la piedra la llaman "piedra" / "stone" y nunca sello.
  - Ninguna clave dice "primer sello", "sello de piedra se…", "stone seal", "el sello se…", "the seal broke", "once sellos" o "undécimo sello".
  - Las claves de la página arrancada (prefijo `TORN_PAGE_`, todavía no existen) quedan afuera.
  - Las lecturas siguen diciendo once.

### Voz del prólogo

- Se regeneró con `tools/voz/generar.js` (sigue PROVISORIA). Plano 4: 7,4 s en español y 7,2 s en inglés.
- **Piper daba tiempos distintos en cada corrida** (la duración de cada fonema lleva ruido): con el mismo texto, el español había pasado de 37,3 a 38,2 s y el prólogo de 40,4 s con el logo, más que el máximo de 40. Ahora el script fija `--noise_w 0` (duraciones promedio) y dos corridas seguidas dan lo mismo con una diferencia de 0,1 s. Español: 37,2 s (39,4 con el logo). Inglés: 37,0 s (39,2).
- `tests/prologue_test.gd` comparaba el largo de un plano de 7,00 s con coma flotante (daba 6,9999 y fallaba); ahora tiene una tolerancia de 1 ms.

### Logo

Las letras grises se perdían contra el cielo claro y la ronda de sellos parecía una pulsera de monedas. Se hicieron tres variantes en pixel art, en los dos idiomas (`node tools/arte/logo.js --variantes`), capturadas sobre el título de día, que es el caso difícil:

| Variante | Qué es | Tamaño (1×) | Capturas |
|---|---|---|---|
| **A (puesta)** | letras de piedra cálida con contorno oscuro de 2 px, canto de 3 px y sombra; abajo, un dintel de piedra con los diez sellos en fila | 248×108 | `variante_a_{es,en}_dia.png` |
| B | lo mismo sobre una placa de piedra rota (bordes mellados, la esquina de arriba a la derecha partida y una rajadura); los sellos van tallados en la placa | 258×119 | `variante_b_{es,en}_dia.png` |
| C | solo las letras, con un sello grande y tenue detrás: el sol de los Diez (diez rayos y diez muescas) | 212×130 y 190×130 | `variante_c_{es,en}_dia.png` |

En `docs/capturas-r3/r3-11/a/`, a 1560×720; los PNG de cada variante, en `logos/`.

- **Letras:** el mismo esqueleto de 5×7 de R3.10a (56 px de alto en el celular), en arenisca vieja de cinco tonos con luz arriba a la izquierda, un canto más oscuro abajo (se ve el espesor de la piedra) y grietas. El contorno oscuro y la sombra las separan del cielo y de las nubes.
- **Los sellos:** un solo dibujo para el logo y el ícono (`tools/arte/sello.js`): disco de piedra cálida con contorno, canto claro y su marca tallada con oro viejo (las marcas de los jefes, como antes). En el logo miden 19 px.
- **El cielo:** no hizo falta oscurecerlo más. La sombra suave que ya estaba detrás del logo se ajustó a su forma nueva, y el logo bajó de 6 a 16 px del borde (`TitleScreen.LOGO_TOP`) para quedar centrado sobre los botones.
- **Nada sugiere un undécimo:** diez sellos en fila, sin hueco ni lugar vacío, sin otro disco ni marca suelta. En la C, el sello grande muestra diez rayos. `tests/game_name_test.gd` cuenta los sellos del dibujo: manchas redondas con su marca de oro, separadas por el contorno (las letras no tienen ese oro). Da diez en los dos idiomas (y en la B).
- **Ícono:** el sello de la estrella del logo, el mismo dibujo y la misma semilla (`tools/arte/icono.js`, 25×25 escalado), con el oro del centro más claro, sobre la noche y con su halo. A 64 px se ve el disco y la estrella (`node tools/arte/icono.js --muestra`).
- Página de carga y pantalla de carga del juego: usan el mismo logo (`web/logo_*.png`, ahora de 5 KB).
- Las tres variantes quedan en `logo.js` (`VARIANT`): cambiar de una a otra es una línea y volver a correr el script.

### Capturas

`docs/capturas-r3/r3-11/a/`, a 1560×720 (celular), en español y en inglés:
- las tres variantes sobre el título de día;
- el título como queda, de día y de noche, y la pantalla de carga;
- `canon/`: Elías con la profecía y la frase siguiente, el cartel de la piedra de la boca y el plano 4 del prólogo.

Herramienta: `tools/capturas_r3_11.gd -- a` y `-- canon`.

### Decisiones chicas

1. En el prólogo, "la piedra que cerraba la cueva" y no "la piedra de la boca": en el plano 4 el jugador todavía no sabe qué es "la boca". Elías sí dice "la piedra de la boca" (está a unos pasos).
2. Piper con `noise_w` en 0, para que los tiempos del prólogo no cambien solos al regenerar.
3. Los sellos del dintel van en relieve (como los del ícono) y no hundidos: se leen mejor a 19 px.
4. El test cuenta un sello si es una mancha redonda con oro adentro; la piedra cálida de las letras ya no se distinguía del sello por el color.
5. Las variantes B y C no entran al juego (no suman peso): viven en `docs/`.

## R3.11b: pendientes de "ojos nuevos" (v0.23.1)

### 1. Un solo objetivo

- El "Ahora:" vive arriba a la izquierda (`Hud.set_goal`). El aviso del centro (`Toast`) sale solo cuando el texto cambia, 1,1 s (`StoryDirector.NOW_HOLD`), con el destello del HUD. Ya no sale al volver de la mazmorra ni al cambiar de etapa si el texto es el mismo.
- Cambiar el idioma no cuenta como cambio (no avisa).

### 2. Joystick y "▶"

- El joystick se ve en reposo abajo a la izquierda, al 45 % (`TouchControls.REST_ALPHA`, `stick_rest`); al tocar se mueve adonde apoyás el dedo, como antes.
- "▶" en vez de "..." (`WAKE_NEXT`): glifo nuevo en `assets/propio/simbolos.fnt` (`tools/arte/simbolos.js`).

### 3. Botones táctiles

- **Margen de cámara en la mazmorra:** la cámara puede pasarse 88 px a la derecha y 24 px abajo del borde de la sala (`combat.json` → `feel.camera_button_margin`; `DungeonFloor.camera_area`, `GameCamera.clamp_to`). Así la pared este y la fila de abajo quedan a la izquierda y arriba de los botones.
- **Transparencia:** cada botón baja al 35 % (`TouchControls.SEE_THROUGH`) cuando tiene debajo al jugador, un enemigo, algo con que interactuar o algo golpeable (`Hud.world_rects(tree, true)`). Sigue respondiendo igual al toque.
- **Revisión de salas:** `tests/buttons_clear_test.gd` recorre los pisos de prueba y 1 a 5, cada palanca, cofre, escalera, portal, fuente, altar, mochila, firma, pozo y puerta, con la cámara apuntando a la pieza, en 640×360, 720×360, 780×360 (celular) y 844×390 (iPhone 13). Cuenta como tapada si un botón pisa el centro de la pieza (dejando 6 px de borde). Resultado: 279 piezas, ninguna tapada; sin el margen, 47 tapadas.

### 4. La traba al entrar a la casa

- Medido en la web (Edge, CPU sin frenar): R3.11a hacía un solo cuadro de **1640 ms** al pasar del logo a la casa. Eran dos cosas: cargar unas 70 texturas chicas (muebles, normales y hojas del personaje) y compilar los shaders de WebGL en el primer dibujo (la web no guarda shaders entre sesiones; la PC sí, por eso allá no se notaba).
- **Precarga** (`EntryPreload`, lista en `data/precarga.json` hecha por `tools/precarga.gd`): desde el último plano del prólogo (o al saltarlo) se cargan de a poco, 6 ms por cuadro como mucho, y se sueltan cuando Main armó la casa. Sola bajó la traba a 1467 ms: lo que quedaba eran los shaders.
- **Precalentado** (`ShaderWarmup`): con el logo entero y quieto (`Prologue.logo_still`), una vista fuera de pantalla arma la casa y muestra sus piezas de a una por cuadro, más el personaje, la viñeta y la interfaz. La compilación más grande (~0,95 s, el primer mueble con luz) cae mientras el logo está quieto y no se nota. Después se suelta.
- Resultado en la web: al entrar a la casa ya no hay cuadros de más de 250 ms. En la PC, el peor cuadro pasó de 83–98 ms a 45 ms.
- **Memoria:** el heap del wasm (138 MB) y las texturas vivas en WebGL (34,8 MB) en la casa son iguales a los de R3.11a. En la PC, con y sin precarga, la casa queda con las mismas 70 texturas y 27,0 MB. El contador interno de texturas de Godot en la web sí marca +7,5 MB (18,8 → 26,3 MB) con la precarga, pero sin cambio en lo que de verdad pide el navegador: se anota para mirarlo en el iPhone.

### 5. Reglas de muerte (decididas por el usuario)

- Lo de la Bolsa que no es de la bajada (pociones, pergaminos, bombas) **no se pierde**. Se pierde solo lo juntado en esa bajada: los materiales y los objetos levantados abajo (lo que la Bolsa marca en naranja; los equipados no).
- El oro guardado en la aldea **no se pierde**. Se pierde el 30 % del oro que llevabas encima, el de la bajada (`perdida_oro`, mismo valor); el resto pasa al guardado.
- `Progress.die()` sin parámetros; `Incursion` ya no anota pociones ni pergaminos en la bolsa.
- Textos nuevos: cartel de muerte ("Perdés lo de esta bajada (N cosas) y M de su oro." / "Lo demás queda: el oro guardado, las pociones y las bombas."), Doña Inés al despertar, el aviso de lo perdido y la ayuda de la Bolsa.

### Capturas

`docs/capturas-r3/r3-11/b/` (`tools/capturas_r3_11.gd -- b`), a 780×360: objetivo en la aldea (es, en) y el aviso al cambiar, diálogo con "▶" (es, en), palanca en la fila de abajo sin y con margen, botón transparente sobre una vasija, cartel de muerte (es, en) y el despertar con Doña Inés (es, en).

### Decisiones chicas

1. El aviso del objetivo dura 1,1 s y espera 0,15 s después del destello del HUD, para que el ojo vaya primero arriba a la izquierda.
2. El margen de cámara es 88 px a la derecha (el ancho de la columna de botones) y 24 abajo (alcanza para las palancas de la fila de abajo); el test usa un borde de 6 px porque el roce de las puertas del este con el botón de bomba (2 px) no tapa nada.
3. Joystick en reposo al 45 % y botones transparentes al 35 %: menos se pierde contra el pasto; más tapa.
4. El `DeathPanel` pone su título y su subtítulo al abrir (antes quedaban en el idioma de cuando se armó).
5. Los textos de muerte se acortaron para que el botón Volver entre entero en 640×360; `tests/r311b_ui_test.gd` lo controla en los dos idiomas.
6. La creación de personaje se abre dos cuadros después de armar Main, así el primer dibujo de la casa no carga además el panel.
7. La lista de precarga la genera una herramienta (no se escribe a mano) y `tests/entry_preload_test.gd` falla si armar Main carga algo que no está en la lista.
8. El precalentado espera el logo quieto (no el fundido) para que la compilación grande no frene una animación.
