# Estado del proyecto

Actualizado: 2026-12-18, al cerrar R3.12c. Versión **0.24.2** (`project.godot`). Publicada en itch (canal `html5`) y en GitHub Pages (https://aguscarretto.github.io/the-ten-seals/).

**Regla general de publicación:** cada vez que se publica en itch, se publica también el mismo build en el repo `the-ten-seals`, así la última versión queda jugable para todos en esa página:

1. `powershell -File tools/publish_itch.ps1` (exporta y sube a itch).
2. `powershell -File tools/publish_pages.ps1 -SkipExport` (sube ese mismo build a GitHub Pages; tarda 1 o 2 minutos en verse).
3. Abrir la página y confirmar que carga la versión nueva.

El juego se llama **Los Diez Sellos** (**The Ten Seals**); BigGame es el nombre del repo y el interno (carpeta del guardado). El nombre está solo en `i18n/textos.csv` (`GAME_NAME`, `GAME_SHORT`).

Para arrancar una sesión nueva alcanza con leer `CLAUDE.md` y este archivo. Lo demás se abre cuando hace falta.

## Qué está terminado

- **Combate (v0.1):** jugador, combo de tres tajos, esquive, poción, puntería, sensación de golpe, cámara y fluidez. Enemigos: esqueleto, murciélago, baba, muñeco de práctica.
- **Ciclo y progresión (v0.2–v0.3):** aldea, bajadas, oro, tienda, herrería (+1..+5), inventario, nivel de cuenta, creación de personaje.
- **Región viva (v0.4–v0.7):** región de 128×96, casas por partes, nueve interiores, reloj y día y noche, rutinas de 12 NPCs, horarios, flora y fauna, secretos, pesca y misiones.
- **Mazmorra (M1–M4.5, v0.8–v0.11.1):** motor de salas, nueve tipos de puerta, puzzles (placas, bloques, barriles, rejas, fuego, luz, pozos, palancas, oleadas), **piso 1 Las Galerías completo** con el Capitán Esqueleto, reglas de bajada (bolsa, muerte, revivir, pergamino, cofre de guardado), altar de bendiciones, eco.
- **Rearmado R2 (v0.12.0–v0.12.6):** herramientas sin guardado y recorrido de jugador nuevo, menú del jugador, primer día guiado (Simón, murciélago, leyenda, brújula, regreso), claridad de HUD y mapa, identidad del piso 1, sonido y recompensa, los últimos detalles (R2.5) y la voz del prólogo en español e inglés, sincronizada por pausas (R2.6).
- **Piso 2, La Gruta de los Hongos (M5.1, v0.13.0):** diez salas, gruta secreta y dos nichos; placa de baba con nido, muro falso con polvo, penumbra y apagón, puzzle largo de bloques (8 empujones), la Baba Reina con su remate y la Hoja de la Reina; dos rondas de pulido visual. → `docs/decisiones-m5.md`.
- **Piso 3, Las Minas (M5.2, v0.14.0):** trece salas, la guarida de la baba coronada y un nicho; las **bombas** (bolsa, botón propio, rocas y paredes agrietadas, también en los pisos 1 y 2), los gusanos de roca y el Gusano de Roca con su remate y la Coraza de Cristal; vías con curvas, cruces y topes; dos rondas de pulido visual. → `docs/decisiones-m5.md`.
- **Piso 4, El Osario (M5.3, v0.15.0):** trece salas, el pozo de los deseos y un nicho:
  - el esqueleto arquero, enseñado solo y después detrás de una reja con palanca;
  - dos vitrales con caminos de luz (1 y 2 cristales) y nichos de donde salen las oleadas;
  - la Encapuchada (baja las rejas, llama esqueletos y se desvanece; Simón lo comenta al volver);
  - el relicario de antorchas en orden;
  - la **Bolsa grande de bombas** en la cripta de las antorchas que se apagan;
  - los Capitanes gemelos (se turnan para embestir) y la Hoja Gemela;
  - **vasijas que se rompen en todos los pisos**;
  - dos rondas de pulido visual.

  → `docs/decisiones-m5.md`.
- **Piso 5, La Cámara del Juramento, sin el Rey (M5.4a, v0.16.0):**
  - trece salas: el examen final de la zona (bombas, arqueros, gusanos, palancas, cristales y llaves combinados) y lo único nuevo, un bloque que corta el rayo, enseñado solo;
  - el Caballero del Juramento (su escudo solo lo parte una bomba) y la Coraza del Juramento;
  - la antesala con la nota de Simón, la firma secreta y la puerta grande cerrada con la llave grande; la Sala del Rey, vacía;
  - más oscura, con música propia, alfombra, mosaico y el emblema en las puertas;
  - el "Ahora:" por piso (B en los pisos 2 a 4, A en el 5) y el test de la reja de la Encapuchada (arregló una trampa real);
  - dos rondas de pulido visual.

  → `docs/decisiones-m5.md`.
- **El Rey Esqueleto y el cierre de la zona 1 (M5.4b, v0.17.0):**
  - el Rey en tres fases (escudo; tumbas, esqueletos y huesos; sin escudo, combo y salto con piedras), con transiciones claras;
  - el remate: cámara lenta, el sello que se parte, la Espada y la Corona del Rey, "Zona 1 completada" y el portal de vuelta;
  - al volver, la fiesta en la posada, Simón, Elías y la flor de luna; el "Ahora:" final;
  - dos rondas de pulido visual (`docs/capturas-pulido/rey/`).

  → `docs/decisiones-m5.md`.
- **El contenido de la zona 1 está completo:** cinco pisos, cinco jefes o élites, el Rey y el cierre de la historia de la zona.
- **R3.0, bugs y deudas (v0.17.1):** cada enemigo es de su sala (aparece en un lugar libre, nunca sale, se destraba con un camino nuevo y vuelve a su lugar con su vida al salir el jugador); el trono del Rey se ve entero debajo del HUD. → `docs/decisiones-r3.md`.
- **R3.1, progresión de objetos y dificultad (v0.17.2):** una espada que sube de tier con cada jefe de zona y una coraza que se forja con Bruno; los élites dan materiales de forja y fragmentos de corazón, nunca equipo; la Corona es un trofeo; el Amuleto de Marta (accesorio); la primera parte de la cadena larga (El cuaderno de Leo); las partidas viejas se adaptan solas; curva de dificultad por piso (`data/dificultad.json`). Regla: `docs/diseno/progresion.md`. → `docs/decisiones-r3.md`.
- **Encargos de assets (E1):** pedidos de música, efectos, arte y cinemática de la leyenda en `docs/encargos/`.

- **R3.2, pesca nueva y botón contextual (v0.17.3):** botón de acción aparte con ícono por verbo (el ataque siempre pega), mando, pesca con tensión y tirones, clima del día que cambia los peces, sensación (salpicaduras, caña que se dobla, línea que se tensa) y una ronda de pulido (`docs/capturas-pulido/pesca/`). → `docs/decisiones-r3.md`.
- **R3.3, muestra del salto gráfico (sin cambios en el juego):** luz 2D en todo (camino A) aplicada en caliente sobre la aldea y la mazmorra, con capturas lado a lado, FPS y costo; Blender, IA y packs, explicados pero no probados. → `docs/capturas-muestra-grafica/README.md`.
- **R3.4a, luz 2D en la mazmorra (v0.18.0):** los pisos 1 a 5 con mapas de normales hechos de antemano (`importar.js` → `assets/normales/`), antorchas con relieve y solo las luces de la sala que se ve; con luz 2D va igual o más rápido que antes, así que no hizo falta la opción de calidad. La aldea no cambia. → `docs/decisiones-r3.md`, `docs/capturas-pulido/luz-mazmorra/`.
- **R3.4b, muestra del camino B (sin cambios en el juego):** la casa H y un tramo de pared con columna modelados en Blender por script, pasados a la paleta del juego con contorno y comparados con el juego y con A de día, al atardecer, de noche y en la mazmorra; veredicto y costo de las 22 casas. → `docs/capturas-muestra-grafica/README.md`.
- **R3.5, cierre de la luz, interiores y plaza separada (v0.18.1):** la luz de la mazmorra sin sus tres pendientes (centro que se lee, columnas sin verde, puertas sin quemar), luz 2D en los nueve interiores (más rápidos que antes), la plaza despejada con una plazoleta del tablero cruzando el puente y seis casas al sur del arroyo; una ronda de pulido y el primer día igual o más corto. → `docs/decisiones-r3.md`, `docs/capturas-pulido/plaza/`, `docs/capturas-r3/r3-5/`.
- **R3.6a, ojos nuevos (v0.18.2):** el recorrido automático llega hasta el Rey y la fiesta sin trabarse, el cofre de la plaza se ve de noche y un subagente opinó viendo solo las 80 capturas; se arreglaron las cosas chicas (avisos encimados, HUD que no se leía, carteles de victoria, objetivos, lluvia del primer día). → `docs/revision/ojos-nuevos-r3.md`, `docs/decisiones-r3.md`.
- **R3.6b, menú nuevo (v0.18.3):** un solo menú del jugador con seis pestañas grandes (Equipo con lo puesto, su tier y las herramientas; Bolsa; Diario con "estás acá"; Mapa de la mazmorra o de la región; Colección con peces y trofeos; Opciones), marco de cuero y oro dibujado por código, abre y cierra con desliz y sonido, y se maneja con el dedo, el mando y el teclado. Dos rondas de pulido. → `docs/decisiones-r3.md`, `docs/capturas-pulido/menu/`.
- **R3.6c, el menú en el juego (v0.18.4):** abre siempre en Equipo; Herramientas solo con caña, bombas y brújula; Tomar poción desde la Bolsa; cerrar respeta la pausa y suelta los botones; tocar al personaje prueba la espada; tocar un pez muestra su nombre y récord; palanca derecha para las listas. → `docs/decisiones-r3.md` (R3.6c), `docs/capturas-pulido/menu/ronda-3/`.
- **R3.7a, corazones (v0.19.0):** la vida es en corazones partidos en cuartos (1 corazón = 20, un cuarto = 5; todo daño y cura al jugador va en cuartos); se arranca con 5 y el tope es 20 (dos filas de 10); animaciones al perder, curar, completar y ganar un corazón, y latido con 1 o menos. Pedazos únicos (4 = un corazón y cura completa): en la zona 1, la Baba Reina, los Capitanes gemelos, un nicho del piso 3 tras una pared que late y el estanque de las runas; el Rey da un corazón entero. La coraza resta cuartos, la poción cura 3 corazones (4 con el amuleto). Partidas viejas: se descartan con aviso (`Progress.PARTIDA_V`). → `docs/decisiones-r3.7.md`, `docs/capturas-r3/r3-7/a/`.
- **R3.7b, atributos (v0.19.1):** Fuerza (daño, sube poco), Agilidad (velocidad al caminar y de ataque; la recarga del dash cuando se aprenda) y Suerte (crítico dorado y mejor botín), sin Vida, con topes en `data/atributos.json`; el "+" muestra qué cambia antes de confirmar; la primera vez que hay puntos, un cartel lleva a Equipo en un momento tranquilo. La magia queda para la zona 2 o 3 (`docs/diseno/progresion.md` §11). → `docs/decisiones-r3.7.md`, `docs/capturas-r3/r3-7/b/`.
- **R3.7c, dash aprendido (v0.19.2):** el esquive no está al empezar (ni botón ni textos); se aprende como dash al vencer al Gusano de Roca (`data/habilidades.json`), con la mochila y la nota del aventurero y una práctica de tres marcas. Invulnerable 0,15 s, recarga de 1 s en el botón, sin encadenar. En los pisos 1 a 3 todo ataque se evita caminando (`tests/avoid_test.gd`; los mordiscos de los gusanos avisan más); `data/dificultad.json` rebalanceada (puntos de Fuerza, agresividad 1,2 y 1,25 en los pisos 4 y 5) y simulada con daño real (`tools/simular_dificultad.gd`). Guardado v4. → `docs/decisiones-r3.7.md`, `docs/capturas-r3/r3-7/c/`.
- **Arreglo urgente (v0.19.3), el menú con el dedo:** en el celular el menú del jugador quedaba trabado (solo respondía el personaje de Equipo). Causa: el menú soltaba el foco con cada toque y el botón perdía la pulsación antes de levantar el dedo (desde R3.6b, v0.18.3). Además, el aviso de puntos podía abrir el menú debajo del cartel y dejar el juego en pausa. Test solo con toques (`tests/menu_touch_test.gd`), probado en ventanas de celular y en la web con emulación táctil. → `docs/decisiones-r3.7.md` (al final), `docs/capturas-r3/r3-7/arreglo-0.19.3/`.
- **R3.8a, errores e interfaz (v0.19.4):** nada se usa a través de una reja, pared o desnivel (línea de vista y los nichos del piso 1 cerrados); la Fuerza se aplica de verdad (el resto del redondeo pasa al golpe siguiente) y Equipo muestra el total real con su desglose; lo no descubierto es un "?"; el Diario sin mapa y con lugar para Notas; el HUD en un solo marco (hasta 20 corazones y la hora); el FPS debajo del menú; los globos siempre enteros y sin tapar el HUD; la herrería con la fila de costos alineada, qué cambia antes de pagar, la coraza sin niveles vacíos y costos alcanzables (test). → `docs/decisiones-r3.8.md`, `docs/capturas-r3/r3-8/a/`.
- **R3.8b, mundo (v0.19.5):** remates de piedra en las puntas de los dos puentes (nunca agua entre el camino y las tablas); los muros falsos y las paredes agrietadas los dibuja la sala con su propia pared (la primera obligatoria con grietas claras, las otras obligatorias con una grieta discreta, las secretas con un solo detalle fuera de lugar y algunos señuelos en paredes macizas; sin latido; la brújula no las delata); la espada suena hueca y suelta polvo en un muro falso y saca chispa de la pared maciza; empujar piedras con el botón "Empujar" (de a un tile mientras se mantiene, con animación propia, polvo y sonido; un bloque nunca tapa una puerta, con un test que recorre todos los estados); esqueletos colgados rotos y oscuros. → `docs/decisiones-r3.8.md`, `docs/capturas-r3/r3-8/b/`.
- **R3.8c, historia en la mazmorra (v0.19.6):** el hilo "los Diez eran once": trece lecturas en los cinco pisos (inscripciones de los fundadores, notas de alguien que bajó después y un rayado de Leo), al menos una en el camino y una escondida por piso, dos que delatan una pared secreta; se leen con el botón de acción y nunca en pelea; Diario > Notas por piso con "?" lo que falta; Elías tiene una línea nueva con todo leído y el Rey vencido. El cuadro de diálogo crece con 3 renglones. → `docs/decisiones-r3.8.md`, `docs/capturas-r3/r3-8/c/`.
- **Ajuste de R3.8 (v0.19.7):** que el once es un chico se descubre recién en el piso 3 (cambian las rayas del piso 1 y los platos del piso 2); el renglón lo raspó uno de los Diez, por culpa, y la zona 2 sigue con "cómo se llamaba el once"; la historia se reparte entre las zonas. El FPS ya estaba apagado por defecto (test); las piedras vuelven a su lugar al salir con el puzzle a medias (test nuevo en las 8 salas, sin arreglo). → `docs/decisiones-r3.8.md` (Ajuste), `docs/capturas-r3/r3-8/d/`.
- **Último ajuste de textos de la zona 1 (v0.19.8):** las notas de letra apurada y la de la mochila son del aventurero que le enseñó a Ramiro (no de Alma); la nota está clavada en la pared al lado de la mochila, al pie de la pared norte de la sala del Gusano; Elías no acepta que fueran once y apoya la mano en el libro sin abrirlo; los platos, "en la pared, entre los hongos". Arreglo: el cuadro de 3 renglones no crecía si el anterior se cerraba a medio aparecer. → `docs/decisiones-r3.8.md` (Último ajuste), `docs/capturas-r3/r3-8/e/`.
- **Hito iPhone (v0.20.0):** la causa más probable de que no cargue en iPhone es el iOS: Godot 4.7.2 exige WebAssembly SIMD, que Safari tiene desde iOS 16.4; ahora la página lo detecta y lo dice. Página propia con carga en porcentaje, error en texto (paso, mensaje, navegador, versión y memoria) en vez de girar para siempre, área segura, "Girá el celular" y cartel "Compartir › Agregar a inicio". Menos memoria sin que se note: el título y el prólogo cargan solo lo que muestran, la música al sonar, las normales se sueltan al cambiar de lugar y el audio en iPhone mezcla a 24 kHz. Se baja la mitad (wasm y pck en `.gz`). Versión instalable para GitHub Pages en un repo aparte (`tools/publish_pages.ps1`). → `docs/decisiones-iphone.md`, `docs/capturas-iphone/`.
- **R3.9a, pantalla de personaje y HUD (v0.21.0):** retrato del personaje en el HUD (abre Personaje; "+N" que late con puntos; también C y Select), corazones al doble en escala entera (20 en dos filas) y nivel, oro y hora en segundo plano; la barra del jefe pasa arriba a la derecha. Personaje es su propia pantalla con Equipo (personaje grande, corazones y pedazos, lo puesto, herramientas, detalle al tocar) y Atributos (nivel, experiencia, puntos, tres filas grandes y totales con desglose); el menú queda con cinco pestañas y abre en la Bolsa. Un punto se gasta manteniendo el "+" 0,5 s (anillo; soltar antes no gasta), con festejo y una nota que sube. A del mando aprieta los botones de los menús. Dos rondas de pulido. → `docs/decisiones-r3.9.md`, `docs/capturas-pulido/personaje/`.
- **R3.9b, momentos de premio (v0.21.1):** subir de nivel (1,4 s, sin pausa) suma "¡Nivel N!" con letras que caen y el punto que vuela al retrato; varios niveles juntos son un solo festejo. Pedazo de corazón (2,5 s, en pausa): el héroe lo alza con rayos, la música baja y encaja en un corazón grande que muestra cuántos llevás. Corazón nuevo (~5 s): la sala se oscurece, la cámara se acerca, los pedazos se juntan con un destello, late y vuela al HUD, aparece el lugar y se llenan uno a uno con una nota cada uno. Fanfarrias propias con un mismo motivo. Se saltean desde 1 s, se guarda antes de festejar, esperan su turno (el del Rey, después del cartel) y respetan "Reducir efectos". Sin baja de FPS; texturas +1,5 MB y sonido +0,6 MB como mucho. Atajos en el menú de desarrollo. → `docs/decisiones-r3.9.md`, `docs/capturas-pulido/premios/`.

- **R3.10a, nombre y título (v0.22.0):** el juego pasa a llamarse Los Diez Sellos / The Ten Seals, con el nombre en un solo lugar (el CSV) y leído desde ahí por el juego, la página, el manifest y los créditos; la carpeta del guardado no cambia. Logo propio en pixel art en los dos idiomas (letras de piedra gastada con oro viejo dentro de una ronda de diez sellos tallados, cada uno con su marca), botones de cuero con ribete de oro viejo, ícono de un sello que brilla y la página de carga con el logo. Pages usa el repo `the-ten-seals`. → `docs/decisiones-r3.10.md`, `docs/capturas-r3/r3-10/a/`.
- **R3.10b, prólogo (v0.22.1):** medido en la web con red lenta: no había cuelgue, pero sí 1 s en negro al empezar y casi 3 s quietos al final. Ahora dura 40 s (cinco planos de 7 a 8 s y el logo), con un guion nuevo de una o dos frases por plano (solo "los Diez"), subtítulos grandes sobre una franja oscura, zoom y paneo fluidos (sin el temblor del pegado al píxel), partículas, puntitos, "Saltar" desde el primer cuadro, un toque pasa de plano, "Tocá para seguir" la primera vez, voz regenerada con Piper (PROVISORIA) que sigue al reloj (avanza igual sin sonido o con el audio bloqueado) y el logo con "Cargando…" mientras se arma la casa. → `docs/decisiones-r3.10.md`, `docs/capturas-r3/r3-10/b/`.
- **R3.11a, canon y logo (v0.23.0):** canon de los sellos (opción A): diez sellos abajo, uno por fundador; a la piedra de la boca nadie la llama sello, y recién la página arrancada revela que era el undécimo, el de Amparo. Cambiaron el plano 4 del prólogo (con la voz regenerada, ahora con tiempos que no cambian entre corridas) y las dos frases de Elías con la profecía; un test cuida que nada más diga "sello". Logo nuevo (de tres variantes comparadas sobre el título): letras de piedra cálida con contorno oscuro, canto y sombra, y un dintel con los diez sellos en fila; el ícono es el sello de la estrella del logo. → `docs/decisiones-r3.11.md`, `docs/capturas-r3/r3-11/a/`.
- **R3.11b, pendientes de "ojos nuevos" (v0.23.1):** un solo objetivo arriba a la izquierda (el del centro, solo 1,1 s cuando cambia); joystick visible en reposo; "▶" en los diálogos; margen de cámara en la mazmorra para que nada importante quede bajo los botones (un test recorre las 279 piezas de los pisos en cuatro tamaños de pantalla) y botones transparentes sobre lo importante; la casa ya no traba al entrar (precarga de texturas y shaders precalentados con el logo quieto: de 1,6 s a ningún cuadro de más de 250 ms en la web); reglas de muerte nuevas. → `docs/decisiones-r3.11.md`, `docs/capturas-r3/r3-11/b/`.
- **R3.12a, errores de mazmorra (v0.24.0):** el personaje frena antes de las paredes y nunca queda dibujado encima (cuerpo ancho solo contra paredes, topes arriba de los personajes); todo lo que tiene altura choca por lo que se dibuja; la reja abierta se hunde en el piso; el cofre de las dos palancas quedó encerrado entre paredes; todo cofre es sólido; ninguna combinación de palancas, rejas, placas y bloques encierra (palanca azul de los dos lados); la gema de las palancas se lee con cualquier luz. Tests: `edges_test` (bordes de todas las salas) y `push_stuck_test` (30 salas). → `docs/decisiones-r3.12.md`, `docs/capturas-r3/r3-12/a/`.
- **R3.12b, casa y botones (v0.24.1):** la casa del protagonista, rehecha entera con arte propio (cama con colcha, cofre completo que se abre, hogar, mesa servida; la luz sigue la hora); botones táctiles con volumen e íconos nítidos, y nada importante debajo de ellos tampoco en la aldea y los interiores. Decisiones en `docs/decisiones-r3.12.md`.
- **R3.12c, la aldea (v0.24.2):** cercas nuevas sin huecos que no se cruzan ni se pisan, con tranquera en cada entrada; todo lo duro choca lo que mide; el secadero de Ramiro en lugar de los pilotes que no se entendían; el **altar de los Diez** en un claro del bosque, con su sendero (la estatua salió de la plaza; historia, secreto de las runas y mapa al día); la huerta con plantas en camellones, seis cultivos que chocan y Tomás carpiendo de verdad. → `docs/decisiones-r3.12.md`, `docs/capturas-r3/r3-12/c/`, `docs/capturas-pulido/aldea-altar/`.

## Decisiones vigentes más importantes

Resumidas; el detalle está en el doc de cada una.

- **Licencias:** todo el arte y sonido es CC0, OGA-BY o COMERCIAL-VERIFICADA; nada CC-BY, CC-BY-SA ni GPL. El protagonista, solo CC0/OGA-BY. El export falla si algo no tiene crédito. → `CLAUDE.md` (Arte), `docs/licencias/README.md`.
- **Lo generado con IA es PROVISORIO** (prólogo, título, carga y voces) y bloquea el export final hasta decidir. → `docs/encargos/README.md` §5.
- **Ya no es roguelite:** acción y aventura con bajadas. Lo resuelto en la mazmorra queda resuelto (`DungeonState`); cada bajada tiene su semilla y su bolsa (`Incursion`). → `docs/decisiones-mazmorra.md`, `docs/decisiones-m4.md`.
- **Morir (R3.11b, decisión del usuario):** se pierde solo lo juntado en esa bajada (materiales y objetos levantados abajo) y el 30 % del oro de la bajada; las pociones, los pergaminos, las bombas y el oro guardado en la aldea quedan. Se puede revivir pagando. → `docs/decisiones-r3.11.md`, `docs/decisiones-m4.md`. Los pedazos de corazón nunca se pierden.
- **Partidas guardadas:** no se migran; si cambia el formato, sube `Progress.PARTIDA_V` y la vieja se descarta con aviso en el título (las opciones quedan). → `docs/decisiones-r3.7.md`.
- **Habilidades (R3.7c):** se aprenden en la historia, no con puntos (`data/habilidades.json`); el dash, al vencer al Gusano de Roca. Antes de cada habilidad, todo se tiene que poder evitar sin ella (`tests/avoid_test.gd`). → `docs/decisiones-r3.7.md`.
- **Progresión (R3.1, R3.7):** una espada (sube con cada jefe de zona) y una coraza (se forja con Bruno), con tiers de nombre propio; accesorios pocos; élites: pedazos de corazón o materiales; vida en corazones (dos por zona: cuatro pedazos y el corazón del jefe); dificultad por piso en `data/dificultad.json`. → `docs/diseno/progresion.md`.
- **Pisos:** grilla de 20×12 tiles por sala, plantillas hechas a mano, orden fijo, lo que varía es por semilla. Cada piso termina en élite (o jefe en el 5), puerta grande y descanso con escalera. → `docs/diseno/mazmorra-zona1.md` §1.
- **Enseñar antes de exigir:** cada mecánica aparece sola en una sala antes de combinarse. → `docs/decisiones-r2.md` (R2.3).
- **Presentación gradual:** misiones, tablero, pesca y "!" secundarios recién después de la primera vuelta (etapa `libre`). → `docs/decisiones-r2.md` (R2.1).
- **Jerarquía del "!":** historia dorada, alta, con piquito; secundaria celeste y redonda; igual en el mundo, el HUD y el diario (`QuestIcon`). → `docs/decisiones-r2.md` (R2.1 y R2.5).
- **HUD:** se vuelve transparente sobre lo importante, pero la vida y "Ahora:" nunca bajan del 80 %. → `docs/decisiones-r2.md` (R2.2 y R2.5).
- **Oro:** el "+N" verde es solo el de la bajada (en la superficie el oro va al guardado) y se explica la primera vez. → `docs/decisiones-r2.md` (R2.5).
- **Historia:** etapas en `data/historia.json` (`Story`, `StoryDirector`); nada que adelante el giro. La biblia es `docs/diseno/historia.md` (tiene el giro: no mostrar a testers).
- **Canon de los sellos (R3.11a):** diez sellos abajo, uno por fundador. La piedra de la boca es "la piedra", nunca "sello", hasta la página arrancada (el undécimo, el de Amparo). Solo el nombre del juego y el plano 2 del prólogo dicen "sello" (`tests/canon_test.gd`). → `docs/diseno/historia.md` §2.
- **Letra:** Pixel Operator HB, solo 16 y 32 px; todo texto por `tr()`. → `CLAUDE.md` (Letra).
- **Pantalla:** 640×360, escala entera, Nearest; interpolación de física activa. → `CLAUDE.md` (Combate).
- **Web:** sin hilos, página propia (`web/shell.html`), iPhone con iOS 16.4 o más. Lo grande se carga al usarse y se suelta después; los sonidos, no: en la web nunca se liberan, así que no se recargan. Sin service worker: cada versión en su carpeta. → `docs/decisiones-iphone.md`.

## Pendientes fuera del código

1. **Prueba de un tester desde partida nueva** (sin explicarle nada), con la versión publicada en itch. Anotar dónde se traba y qué no entiende.
2. **Pruebas en el celular:** controles táctiles, legibilidad del HUD al sol, rendimiento (FPS) en la región y en el piso 1, el campo de nombre del navegador.
3. **Decisión sobre los assets de IA:** elegir A, B, C o D en `docs/encargos/README.md` §5. Hasta entonces el export final queda bloqueado.
4. **Voz del prólogo definitiva:** la de `tools/voz/generar.js` (Piper) es PROVISORIA. Va en WAV (Godot la guarda en QOA), 1,6 MB por idioma. Una voz grabada tiene que respetar los tiempos de `data/prologo_tiempos.json` o regenerarlos (R3.10b).
5. ~~**Pasar a la casa traba 1,2 s en la web**~~ **Cerrado en R3.11b:** precarga de texturas y shaders precalentados mientras se ve el logo; al entrar ya no hay cuadros de más de 250 ms en la web, sin subir la memoria real (`docs/decisiones-r3.11.md`). Falta verlo en el iPhone.
6. **`.claude/settings.json`** (sin seguimiento; solo activa el plugin de Playwright, nada secreto): decidir si se sube. No se toca hasta entonces.
7. ~~**El oro de la aldea**~~ **Cerrado en R3.11b (decisión del usuario):** el oro guardado nunca se pierde; al caer se pierde el 30 % del oro de la bajada. Tampoco se pierden las pociones, los pergaminos ni las bombas: solo lo juntado en esa bajada. Textos del cartel de muerte, de Doña Inés y de la Bolsa actualizados.
8. Los "Pendiente de decidir" de `CLAUDE.md` (iconos de objetos, lanza, bomba y piezas chicas).

## Próximo paso

**R3.12 está completo** (pedido del 2026-12-18, en `docs/decisiones-r3.12.md`): errores de mazmorra (v0.24.0), casa y botones (v0.24.1) y la aldea (v0.24.2). Falta que el usuario lo pruebe en su celular.

**R3.11 cerrado** (pedido del 2026-12-18, en `docs/decisiones-r3.11.md`): R3.11a (canon y logo, v0.23.0) y R3.11b (pendientes de "ojos nuevos", v0.23.1). Falta a mano: cambiar la portada de itch por el logo nuevo, y en el celular probar el joystick en reposo, los botones transparentes y la entrada a la casa en el iPhone (mirar ahí la memoria de texturas: en la web de la PC el contador de Godot marca +7,5 MB aunque el navegador pide lo mismo).

**R3.10 cerrado** (pedido del 2026-12-17, en `docs/decisiones-r3.10.md`): R3.10a (nombre y título) y R3.10b (prólogo). Falta a mano: cambiar el título, la portada y el texto de la página de itch (sin tocar su dirección), crear el repo `the-ten-seals` y publicar en Pages la primera vez (`docs/decisiones-iphone.md` §6), y ver el prólogo en el iPhone (que la voz arranque con el primer toque y el zoom se vea suave).

**R3.9 cerrado** (pedido del 2026-12-17, en `docs/decisiones-r3.9.md`): R3.9a (pantalla de personaje y HUD) y R3.9b (momentos de premio). Falta probar a mano en el celular: el retrato con el pulgar, mantener el "+" y cómo suenan las fanfarrias en el parlante del teléfono. Para ver cada festejo: menú de desarrollo (F10) → Subir nivel, Pedazo o Corazón.

**Hito iPhone cerrado (v0.20.0)** (pedido del 2026-12-16, en `docs/decisiones-iphone.md`). Falta lo que no se puede probar acá:
- que el hermano lo pruebe en su iPhone (lista de pasos en `docs/decisiones-iphone.md` §5; en itch necesita la contraseña de la página);
- crear el repo público del build y publicar la primera vez (pasos en el mismo doc, §6).
- Si en el iPhone sale el cartel de error, el texto que muestra (botón Copiar) dice en qué paso y con cuánta memoria: con eso se sigue.

**R3 en curso** (mejoras grandes antes de la zona 2; pedido completo en `docs/decisiones-r3.md`). Hecho: R3.0, R3.1, R3.2, la muestra de R3.3, R3.4a (luz 2D en la mazmorra), la muestra del camino B (R3.4b), R3.5 (luz, interiores y plaza), R3.6a (ojos nuevos), R3.6b (menú nuevo), R3.6c (el menú en el juego), R3.7a (corazones), R3.7b (atributos), R3.7c (dash aprendido), R3.8a (errores e interfaz), R3.8b (mundo) y R3.8c (historia en la mazmorra).

**R3.8 cerrado, con su ajuste (v0.19.7)** (pedido del 2026-12-16, en `docs/decisiones-r3.8.md`). Falta probarlo a mano en el celular: empujar piedras con el dedo, las paredes secretas (encontrarlas sin la brújula), leer en cada piso y Diario > Notas. Las preguntas de historia de R3.8c quedaron decididas en los dos ajustes.

**R3.7 cerrado** (pedido del 2026-12-15: corazones, stats nuevas y dash aprendido; detalle y tabla de dificultad en `docs/decisiones-r3.7.md`). Falta probarlo a mano en el celular (el menú con el dedo ya se arregló en la 0.19.3; confirmarlo en un celular real): el HUD de corazones, la vista previa de los puntos, la escena y la práctica del dash, y los pisos 1 a 3 caminando. No tocar `.claude/settings.json` ni la regla del oro.
- **Para que decida el usuario:** las grandes de `docs/revision/ojos-nuevos-r3.md` ("Para que decidas"); y, de antes, la luz 2D en la aldea y el camino B (`docs/capturas-muestra-grafica/`).
- Sin pedido nuevo, lo que sigue es lo de "Antes de R3" (abajo): una prueba de un tester de punta a punta o la zona 2.

Antes de R3:

**La zona 1 está completa (M5 cerrado).** Lo que sigue, a decidir:
- una prueba de un tester de punta a punta (desde partida nueva hasta el Rey), sobre todo para medir la dificultad del Rey (pensado para 2 a 4 intentos);
- los pendientes de abajo;
- la zona 2.

M5, un sub-hito por piso (todos hechos):

| Sub-hito | Piso | Nombre | Nuevo | Élite o jefe |
|---|---|---|---|---|
| ~~M5.1~~ | 2 | La Gruta de los Hongos (hecho) | más pelea: emboscadas en penumbra, placas que sostiene un enemigo, muros falsos | Baba Reina |
| ~~M5.2~~ | 3 | Las Minas (hecho) | cofre grande con las Bombas, rocas y paredes agrietadas, volver a los pisos 1 y 2 | Gusano de Roca |
| ~~M5.3~~ | 4 | El Osario (hecho) | más pelea: arqueros y oleadas, caminos con luz (espejos), la Encapuchada | Dos Capitanes Esqueleto |
| ~~M5.4a~~ | 5 | La Cámara del Juramento (hecho, sin el Rey) | todo combinado, llave grande del jefe | Caballero del Juramento (élite) |
| ~~M5.4b~~ | 5 | La Sala del Rey (hecho) | el jefe de la zona y el cierre de la historia | El Rey Esqueleto |

Cada sub-hito: piso en `data/rooms/zona1/pisoN.json` con sus plantillas (`tools/mapas/`), enemigos nuevos, test del piso, capturas, decisiones en su doc, versión y publicación. Diseño sala por sala: `docs/diseno/mazmorra-zona1.md`; assets que faltan: `docs/diseno/assets-faltantes.md`; historia de cada piso: `docs/diseno/historia.md`.

Pendientes que dejó el M5.1 (`docs/decisiones-m5.md`): el "Ahora:" del piso 2 sigue diciendo "Llegar al piso 3" (decidir con la historia si el piso tiene su etapa); el esqueleto de la nota (easter egg); el farol y su pasillo oscuro; babitas con hoja propia (hoy, la baba escalada a 0,65); lo que cuelga de la pared detrás de los botones de arriba, en todos los pisos.

Pendientes que dejó el M5.2: pared de mina propia (hoy, la de las galerías teñida) y curva amplia de la vía (no salieron baratas en el M5.3; ver `docs/decisiones-m5.md`).

Pendientes que dejó el M5.3:
- agua honda (aletas) y pasillo oscuro (farol), que esperan sus objetos;
- piso propio del osario y sonido del arco;
- el "Ahora:" de los pisos 2 a 5 (hecho en el M5.4a).

Pendientes que dejó el M5.4a: la pared y las columnas propias de la Cámara (hoy, las de las galerías teñidas), una hoja propia para el Caballero y la luz de las velas de los candelabros de pie (hoy, solo brillo).

Pendientes que dejó el M5.4b: hoja propia del Rey (hoy, el esqueleto LPC al doble con corona, capa y escudo propios); probar la dificultad con un tester; las PROPUESTAS de historia (la fiesta, Elías, el botín) en `docs/decisiones-m5.md`.

## "Ahora:" de los pisos 2 a 5 (aplicado en el M5.4a: B en los pisos 2 a 4, A en el 5)

Hoy, en el juego abierto, el "Ahora:" sale del piso más hondo: "Llegar al piso N" y, en el piso del jefe, "Vencer al jefe (piso 5)" (`NOW_DEEPER_SHORT`, `NOW_BOSS_SHORT`). Abajo van dos opciones por piso: lo que diría mientras el piso más hondo es ese.

Las propuestas siguen dos reglas:
- son coherentes con `docs/diseno/historia.md`;
- usan solo lo que sabe todo el mundo (la leyenda, §2) y lo que el jugador ya vio, sin nada del giro.

Las cortas entran en el HUD (unas 24 letras).

| Piso | Opción A (lugar) | Opción B (pista de lo que hay) | Por qué |
|---|---|---|---|
| 2, La Gruta | Cruzar la gruta de los hongos | Seguir la brújula entre los hongos | La brújula de Alma "siempre señala lo importante" (§11.4); B la vuelve a poner en juego |
| 3, Las Minas | Atravesar las minas viejas | Seguir las vías hasta el fondo | Las vías guían de verdad hacia la puerta grande; nadie de la aldea sabe quién cavó las minas |
| 4, El Osario | Atravesar el osario | Seguir la luz de los vitrales | B nombra lo que el jugador ve (los vitrales), no a la Encapuchada: ella tiene que sorprender |
| 5, La Cámara | Llegar al fondo de las Cuevas | ~~Encontrar el primer sello~~ (descartada: desde R3.11a nadie llama sello a la piedra) | — |

Mi recomendación: la **B** en los pisos 2 a 4 (dan una pista de juego) y la **A** en el 5 (la B del 5 anticipa demasiado justo antes del jefe).

## Dónde está cada cosa

- Decisiones por hito: `docs/decisiones-*.md` (la última, `docs/decisiones-r3.12.md`).
- Revisiones de jugador nuevo: `docs/revision/` (R1 y R2).
- Capturas: `docs/capturas-r2/<sub-hito>/`, `docs/capturas-mazmorra/`, `docs/capturas-pulido/`.
- Diseño: `docs/gdd-roguelite.md`, `docs/diseno/` (mundo, mazmorra, historia, biblia de arte, assets que faltan).
