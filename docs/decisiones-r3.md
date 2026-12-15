# Decisiones de R3 (mejoras grandes antes de la zona 2)

**El pedido (2026-12-11), para retomar:** cada sub-hito con decisiones acá, estado.md, suite completa, commit, push e itch.
- R3.0 bugs y deudas (hecho). R3.1 progresión y dificultad (hecho).
- **R3.2 (v0.17.3):** separar ataque y acción (botón de ataque fijo y botón de acción contextual con ícono: hablar, abrir, levantar, pescar; mirando el agua es pescar, nunca un espadazo; táctil y mando). Pesca nueva: lanzar con carga (distancia), boya con ondas, picada con aviso (sonido, vibración, "!"), ventana de reacción, minijuego de tensión corto para celular; especies por lugar, hora y clima; tamaños, colección en el diario, récords y venta; salpicadura, caña que se dobla, línea que se tensa. Tests y una ronda de `/pulido-visual` (leer su SKILL.md).
- **R3.3 (solo investigación y MUESTRA):** volumen casi 3D sin dejar el pixel art (Eastward, Octopath, Dead Cells, Hyper Light Drifter). A) luz 2D sobre todo (normales, sombras, glow, gradación, haces, oclusión falsa); B) Blender a sprites con normales por scripts de Python (si no está instalado, decir cómo y seguir con A y C); C) lo orgánico con IA (PROVISORIA) o packs COMERCIAL-VERIFICADA, a la paleta. Decir con honestidad qué se puede con cada camino; escena aparte que no toque el juego (1 casa, un pedazo de plaza, 1 sala con pared) y una versión con solo A; capturas antes y después en `docs/capturas-muestra-grafica/`, costo estimado y FPS. **Parar ahí.**
- No tocar `.claude/settings.json` ni la regla del oro de la aldea.

## R3.0, bugs y deudas (v0.17.1)

- **Cada enemigo es de su sala** (la sala donde aparece). `DungeonFloor.register_enemy` le da `home_rect` (la sala sin las paredes: 3 filas arriba, un tile a los costados y abajo, `inner_rect`) y `home_pos`. `Enemy._confine()` lo deja siempre adentro después de moverse, también a los voladores y con el retroceso. Solo se mueven los de la sala actual, contados por su sala y no por dónde están.
- **Aparición:** un cuadro de física después de anotarlo (con todo lo sólido ya puesto: paredes, columnas, vasijas, bloques, rocas, rejas), `DungeonFloor._check_spawns` mira con una consulta de física si el pie, con 4 px de aire (`combat.json` → `sala.margen`), toca algo de la capa de paredes. Si toca, lo pasa al lugar libre más cercano, buscando en anillos de 4 px hasta 160 px (`sala.busqueda`). Vale para todos: los del plano, las oleadas, los que llaman los jefes y los del nido.
- **Trabados:** si un enemigo quiere moverse (más de 12 px/s) y avanza menos de un cuarto de lo que debería durante 0,6 s (`sala.trabado`), pide un camino por la sala (`DungeonFloor.path_between`: grilla A* de medio tile, armada a pedido con la misma consulta de física, guardada 1 s) y lo sigue hasta 1,6 s (`sala.desvio`), con la velocidad que elige el enemigo. Los jefes que embisten (`SkeletonBoss` y sus hijos) no: chocar contra columnas es parte de su pelea.
- **Al salir de una sala**, sus enemigos vuelven a su lugar, dejan de perseguir (primer estado de su enum, sin el tinte del aviso; el murciélago vuelve a colgarse y el gusano, bajo tierra) y conservan la vida. Al volver, siguen ahí con esa vida (estilo Zelda). No cambia nada de lo que se guarda: la regla de cerrar en medio de una pelea (M4.5) sigue igual.
- **El trono y el HUD:** en la Sala del Rey la cámara se inclina hacia arriba para dejar el tope del trono debajo de la barra del jefe (`GameCamera.keep_below_hud`, `KingHall.throne_top`), sin que el jugador quede a más de 120 px debajo del centro; y puede subir 72 px por encima de la pared (`DungeonFloor.camera_rect`), así que arriba queda la franja oscura del HUD. Se eligió esto antes que bajar la barra del jefe (abajo están el cartel de llegada y los avisos) o volver transparente el HUD (seguiría tapando). Capturas en `docs/capturas-r3/r3-0/`.
- **Simón en la fiesta** confiesa: "Tenía tanto miedo de que no volvieras. No le digas a nadie." Está así en `historia.md` §11.11 (canon). La puesta de la fiesta (Bruno canta, Leo con la olla, el brindis) es mía y ya estaba marcada PROPUESTA en `decisiones-m5.md`.
- `tests/enemy_room_test.gd`: tres sorteos por piso (1 a 5) sin enemigos en algo sólido ni fuera de su sala, 3 s junto a la puerta sin que nadie salga (con uno empujado afuera a la fuerza), la vuelta a casa con su vida y el desvío del trabado.

## R3.1, progresión de objetos y dificultad (v0.17.2)

La regla y los nombres están en `docs/diseno/progresion.md` (escrito en este sub-hito). Lo que se decidió al aplicarla:

- **Una espada y una coraza** con `linea` y `tier` en `data/progresion.json` → `objetos`. Subir de tier cambia el `id` del mismo objeto (`Progress.set_tier`): conserva las mejoras de Bruno (+1 a +6), que quedan como mejoras chicas dentro del tier.
- **Espada:** tier 1, la Hoja del Juramento (cofre del Rey; `espada_por_jefe`), dorada con estela dorada (`estela` en el objeto; `Player._spawn_trail`). Por ahora el ícono es el de la vieja Espada del Rey y el dibujo en la mano es el mismo con tinte.
- **Coraza:** Cota de Hueso (Placa del Capitán) y Coraza Honda (Cristal de la Mina y Placa del Juramento), con sus íconos de antes (Capitán y Juramento). Forja en la herrería (`SmithPanel`, tercera opción "Forjar", visible solo con el material de élite en la mano; `Progress.forge_next/forge_shown/can_forge/forge`; costos en `forja`). Bruno ya era el herrero: no hizo falta otro NPC.
- **Élites:** Capitán, Gusano y Caballero dan su material de élite (no se vende: `precio` 0, `elite`); la Reina y los gemelos, un fragmento de corazón. El oro de esos cofres sigue igual. Contenidos nuevos de cofre: `material`, `corazon`, `tier` (`DungeonFloor.reward_found`, `Main._on_reward`).
- **Corazones:** 4 fragmentos = +20 de vida (`corazones`). En la zona 1 hay tres (Reina, gemelos, Leo); el cuarto, en la zona 2.
- **Corona del Rey:** trofeo (`Progress.trophies`), fuera de los materiales y de la venta. Todavía no se muestra en ningún lado (menú sin rehacer).
- **Accesorio:** una ranura nueva (`accesorio`). El Amuleto de Marta (premio de la flor de luna, antes cosmético): pociones +30 %.
- **Cadena larga:** El cuaderno de Leo. Parte 1 (`cuaderno_1` en `data/misiones.json`, requisito nuevo `rey`: después de la charla con Elías): un hueso, un ala y gelatina; premio, 30 de oro y un fragmento. Premios nuevos de misión: `objeto` y `corazon`.
- **Partidas viejas** (`Progress.migrate_gear`, `equipo_v` 2): los cofres de élite ya abiertos dan lo de ahora; con esos materiales la coraza se forja gratis hasta donde alcancen; espada y coraza se quedan con la mejor mejora de su ranura; las piezas viejas se van (también del cofre de guardado); la Corona pasa a trofeo y el amuleto, a accesorio. Quien tenía la Hoja Gemela pierde daño base (22 → 0 + mejoras), pero la curva nueva está hecha para el tier 0 en toda la zona 1: no queda más difícil que para un jugador nuevo, y gana los fragmentos.
- **Dificultad** (`data/dificultad.json`, `Difficulty`): cada enemigo de un piso de la mazmorra sale con su vida y daño multiplicados (comunes y élites aparte) y sus avisos y esperas acortados por la agresividad (nunca menos de 0,28 s). Con el equipo esperado de cada piso: débiles 1 a 3 golpes, ligeros 3 a 6, comunes 5 a 9, élites 20 a 40 (gemelos 12 a 24 cada uno), el Rey 45 a 75; un golpe saca del 1 al 28 % de la vida según la clase; a lo sumo 3, 4, 5, 5 y 5 enemigos a la vez. La sala de pruebas y la aldea no escalan.
  - Efecto en el juego: el piso 1 queda más corto (el esqueleto pasa de 12 golpes a 9) y el 5, más peligroso (un esqueleto saca 11 de vida, antes 1 con la Coraza del Juramento).
- `tests/gear_test.gd` y `tests/difficulty_test.gd`.

## R3.2, pesca nueva y botón contextual (v0.17.3)

- **Dos botones:** el de ataque siempre pega (la espada, fija). El de acción (a la izquierda del esquive) aparece solo si hay algo a tiro o mientras se pesca, con un ícono por verbo (`ActionIcon`: globo, puerta, flechas, cofre, mano, anzuelo, carrete, libro, palanca, Z) y el verbo arriba. Mirando el agua, la acción es Pescar: nunca sale un espadazo.
- **Teclas y mando:** acción E y Enter; poción pasa a L y R (la E era la poción). Mando (disposición Xbox): A acción, X ataque, B esquive, Y poción, RB bomba; cruceta y palanca izquierda, zona muerta 0,25 (`Controls.PAD_BUTTONS`, `PAD_AXES`).
- **Minijuego de tensión** (reemplaza la zona que había que seguir): mantener acerca al pez y tensa la línea; soltar la afloja y el pez se aleja un poco. Cada pez tira cada tanto según su tipo (`tirones`: tranquilo, nervioso, tirones; los raros, más fuerte); antes de cada tirón la línea tiembla (`aviso`). Tensión al máximo: se corta la línea. Si el pez vuelve hasta el corcho o pasa el tope (12 s), se escapa. La caña aguanta más según cuál sea (bambú 1, Ramiro 1,3, isla 1,6). Valores en `data/pesca.json` → `recoger`, `tirones`, `canas`.
- **Clima** (`Weather`, `data/clima.json`): despejado, nublado o lluvia, sorteado con el número de día (el mismo día, siempre igual). Lluvia: gotas, velo y onditas en el agua; nublado: un velo suave. Cambia qué pica (`clima` en cada pez: la trucha sube con lluvia, el pejerrey con sol, el lucio con nubes).
- **Sensación:** salpicadura al lanzar, en la picada, en cada tirón y al sacar el pez; sonidos (pebble, hollow, swish, click); vibración en la picada, los tirones y al cortarse; la caña se dobla hacia el pez; la línea floja tiene panza y tensa va recta y se pone roja; el corcho sigue al pez con estela.
- **Pulido (una ronda):** la espada se esconde mientras se pesca; Simón se para detrás, del lado de tierra; corcho grande; barras con marco y zonas al costado del cuerpo; carrete nuevo; el botón dice Pescar hasta la picada y Recoger en la pelea. → `docs/capturas-pulido/pesca/`.
- Tests: `fishing_test` (pelea: mantener siempre corta, no recoger escapa, jugar bien saca; la caña mejor aguanta más; el aviso antes del tirón; el botón; el clima determinista y que cambie los pesos), `interaction_test` (verbo e ícono; mantener la acción no pega; el ataque pega con alguien a tiro).

## R3.3, muestra del salto gráfico (sin versión nueva del juego)

- Solo investigación y muestra: `docs/capturas-muestra-grafica/README.md` (qué se puede y qué no con A, B y C, capturas lado a lado, FPS y costo). No se cambió nada del juego; por eso no hay versión nueva ni publicación en itch.
- La muestra se arma en caliente sobre los lugares reales (`tools/muestra/muestra_grafica.gd` y `luz2d.gd`), en lugar de una escena copiada: así la comparación es con el mismo arte y el mismo encuadre.
- Solo se pudo mostrar A: Blender no está instalado (cómo instalarlo, en el informe), no hay packs comerciales verificados y en la sesión no hay cómo generar imágenes con IA.
- Normales: calcularlas en un shader dejaba los tiles sin luz en Godot 4.7, así que se hacen en la CPU desde el dibujo, con `CanvasTexture`. En el juego se harían de antemano, en `importar.js`.
- Resultado: la mazmorra gana mucho; la aldea casi nada de día y queda distinta, no mejor, al atardecer. Costo estimado de llevar A a todo el juego: 2 o 3 semanas. Recomendación: A en la mazmorra y los interiores primero. **Decide el usuario.**

## R3.4a, luz 2D en la mazmorra (v0.18.0)

- Camino A solo en los pisos 1 a 5, con sus salas de jefe; la aldea queda igual. Todo pasa por `Lighting` (`game/view/lighting.gd`).
- **Normales de antemano:** `importar.js` llama a `tools/arte/normales.js` y deja un `_n.png` por textura en `assets/normales/` (misma ruta, sin `assets/`).
  - Entran los tiles, los `atlas_extra` de las recetas de la zona 1 y la lista `normales` de `seleccion.json`.
  - Cada mapa tiene el mismo crédito que su original (campo `derivado`).
  - En el juego se arman como `CanvasTexture`. Sprites con material propio (personajes, shaders) quedan sin normales.
- **Valores por receta:** bloque `"luz2d"` en cada receta, que pisa `luz`, `antorcha.luz` y `antorcha.laterales`. Las antorchas laterales suman una luz chica propia (`SideTorchLight`). La altura de la luz (56) da relieve sin cortar el alcance.
- **Ambiente:** el mismo tono que sin luz 2D, apenas más oscuro. La primera versión, con grises fríos, volvía violetas las baldosas (ronda 1 de pulido).
- **Rendimiento:** solo se ven las luces de la sala actual. Durante el deslizamiento de cámara también se ven las de la sala que queda atrás.
  - La luz es de la sala que la contiene, o de la que marca la meta `luz_sala` (el sello del Rey).
  - Las sueltas se prenden si caen en la sala, con un margen de 16 px.
  - Solo se vuelven a prender las que ocultó `Lighting` (meta `_luz_oculta`): las que el juego apaga a propósito siguen apagadas.
- **FPS:** con luz 2D, todos los pisos van igual o más rápido, de −7 % a −23 % de "caída" (`docs/capturas-r3/r3-4a/fps.txt`). Por eso no se agregó la opción "Calidad de luz".
  - Queda preparada: `data/luz.json` → `por_defecto` (pc y celular en "alta") y `Lighting.quality()`, que lee `Settings.light_quality` si existe.
  - La calidad "baja" deja la mazmorra como antes (la usan las mediciones).
- Pulido: `docs/capturas-pulido/luz-mazmorra/` (12 defectos: 9 arreglados o mejorados y 3 pendientes: columnas verdosas, centro más oscuro y puertas algo quemadas en las minas).
- Herramientas: `tools/medir_luz.gd` (busca la sala más cargada de cada piso, mide antes y después y captura) y `tools/lado_a_lado.gd`. Test: `tests/lighting_test.gd`.

## R3.4b, muestra del camino B (sin versión nueva del juego)

- Blender 5.3, sin ventana, por script: `tools/blender/muestra_b.py`. Arma la casa H de la aldea y un tramo de pared del piso 1 con columna.
  - Perspectiva: vacío escalado (1, √2, √2) y cámara ortográfica a 45°, así 1 tile mide 32 px en el piso y en la pared.
  - Luz del estilo LPC (sol arriba a la izquierda) y 512 muestras de Cycles, para que no salgan granos.
  - Normales desde la geometría, en el espacio de la cámara y giradas 22,5°.
- `tools/blender/pixelar.js` pasa el render al estilo del juego: alfa de todo o nada, paleta del arte original (32 colores de la casa H; los 9 de la pared y la columna de las galerías), píxeles sueltos limpios y contorno de 1 px con el tono más oscuro del material.
- `tools/muestra/muestra_b.gd` pone las piezas en el lugar de las originales:
  - la casa B reemplaza a la casa H, con la misma puerta, el mismo orden por profundidad y las ventanas que se prenden;
  - la pared B va sobre la pared norte de la entrada del piso 1.

  Captura de día, al atardecer, de noche y en la mazmorra, en tres paneles: hoy, solo A, A con B. `luz2d.gd` suma el modo "noche" (luna fría y baja).
- Camino C: no hay `entrantes/registro.csv`, así que no había assets nuevos.
- Resultado: B se integra con el personaje (misma paleta, contorno, luz y escala), pero no mejora lo que hay sin más trabajo de detalle. Las 22 casas costarían unas 2 semanas.
  - Recomendación: B para las piezas grandes y únicas y para variantes; el salto lo da A.
  - **Decide el usuario** (`docs/capturas-muestra-grafica/README.md`, "Camino B probado").
- Lo hecho en Blender es arte propio hecho por código, no imagen de IA: no es PROVISORIO. Solo vive en `docs/` y no entra al juego.

## R3.5, cierre de la luz, interiores y plaza separada (v0.18.1)

**Luz de la mazmorra (los tres pendientes de R3.4a):**
- Centro de las salas: la luz de las antorchas baja menos sobre el piso y llega más lejos (`altura` 112, escala ×1,15, energía ×0,8 en el `"luz2d"` de las cinco recetas) y el brillo de la receta baja un poco. El centro quedó entre el 85 y el 98 % de la calidad baja (R3.4a: ~75 %). FPS igual que en R3.4a (`docs/capturas-r3/r3-5/mazmorra/fps.txt`).
- Columnas verdosas: el mapa de normales de la columna sale más suave (`normales_fuerza` 0,6 en `seleccion.json`, que `normales.js` lee por archivo) y el `"luz2d"` puede teñir la columna (`"columna": {"color"}`; galerías, osario y cámara).
- Puertas quemadas en las minas: lo dibujado por código (puertas, rejas, bloques, barriles, las paredes de la sala) no tenía normales y la luz le pegaba de lleno. Ahora lleva una normal plana (`flat_normal.gdshader`; lista `normal_plana` de `data/luz.json`) y recibe la luz como el piso.
- La columna "casi blanca" de B: la muestra de Blender solo vive en `docs/`; en el juego se ajustó la de las galerías con el tinte.

**Interiores con luz 2D (camino A):** mismos mapas de normales; valores en `data/luz.json` → `interiores` (altura 90, energía ×1,25, ambiente ×0,92). Más fuerte quemaba a los personajes junto al hogar (no tienen normales).
- Solo se prenden las luces que tocan la vista (`Lighting.show_lights_near`, cada 0,15 s).
- El fondo negro de afuera no recibe luz (`light_mask` 0): con eso los nueve interiores van entre 14 y 38 % más rápido que antes de R3.5 (`docs/capturas-r3/r3-5/interiores/fps_interiores.txt`).
- Capturas: casa, tienda y posada, de día y de noche (`docs/capturas-r3/r3-5/interiores/`).

**Plaza separada y pueblo al sur del arroyo:**
- Salen de la plaza las cajas, los barriles, el fardo, el bebedero y el tablero. Queda la fuente, los bancos, los faroles y el cofre.
- Plazoleta nueva cruzando el puente, en el eje de la fuente: tablero de pedidos (`recipe.tablero`), un puesto y su farol. Ahí van el mozo a la mañana, la aldeana que barre y el que pasea (`data/rutinas.json`) y el paso del cuaderno de la misión.
- La casa del granjero (C, sin interior) y la de Mirta (4) se mudan al sur, con callejón al camino; la I se corre al este para dejar lugar a la plazoleta. Hay 6 casas al sur del arroyo (`region_test`).
- Las casas mudadas se colocan después de los árboles y la flora (`LATE_BUILDINGS`, vecinos `late` en `region.js`), para no correr el sorteo: fuera de la aldea cambian solo 23 celdas.
- Camino de tierra de la calle al empedrado del norte, entre la herrería y la tienda: la ruta del primer día a la boca se lee desde la plaza.
- Piezas sueltas fuera de la grilla (`recipe.sueltos`, `Village._build_loose`): macetas, canasta y balde, del arte que ya había.
- Primer día (`tools/recorrido.gd`): la primera sala llega a los 160 s, contra 163 s con la plaza vieja en la misma versión. Los 96 s de R2 eran antes de la voz del prólogo (R2.6); la plaza no los empeora.
- Pulido: una ronda, como se pidió (`docs/capturas-pulido/plaza/`; 12 defectos, 2 pendientes). FPS de la región 264 → 271.

## R3.6a, ojos nuevos (v0.18.2)

**Recorrido (`tools/recorrido.gd`):**
- Se trababa frente a la estatua porque caminaba hasta el centro de Don Elías y lo empujaba. Ahora se frena cuando lo que busca muestra su globito o ya le queda a tiro, como un jugador, y usa eso aunque Simón esté más cerca (`_arrived`, `_use_at`). La caminata a Elías pasó de 6,4 s con 4 trabas a 0 s sin ninguna, y la primera sala llega a los 156 s (`datos_despues.txt`).
- Al volver le cuenta a Elías (lo que pide el "Ahora:"). Después recorre los pisos 2 a 5 por atajo (`Main._new_incursion`, como el menú de desarrollo): unas salas por piso, el jefe de cada uno, el Rey con su remate y la fiesta. Sin daño, pero sin tocar el máximo de vida (el HUD se ve como el de un jugador). Son 80 capturas, en unos 5 minutos.
- Si la ventana se minimiza deja de dibujar y las capturas salen congeladas: se restaura antes de cada captura, y una captura igual a la anterior se anota en `datos.txt`.

**Cofre de la plaza:** una luz cálida chica que se prende con los faroles (`Village.add_night_light`, `recipe.luz.cofre`). Lado a lado en `docs/capturas-r3/r3-6a/`.

**Ojos nuevos:** un subagente miró solo las 80 capturas, sin docs ni código. Su opinión y las tareas que salieron están en `docs/revision/ojos-nuevos-r3.md`. Se arreglaron las chicas:
- el "Ahora:" es un aviso suave y no se dibuja sobre un panel;
- durante el remate de un jefe esperan los avisos (nivel, sala limpia: se mira un cuadro después, porque la sala avisa antes de que empiece el remate) y al jugador no le pegan (`feel.remate.mensajes` 3,2 s y `mensajes_rey` 9,5 s);
- los globos se van al abrir un diálogo, y la caja del diálogo es opaca;
- el bloque del HUD baja al 60 % y no al 30 % sobre algo importante;
- los textos del objetivo de los pisos 2 y 5;
- el cartel de victoria va arriba del centro y en dos renglones si no entra;
- la explicación del "+N" se va sin oro de bajada, y el "+0" no se muestra;
- los días 1 y 2 de la partida, sin lluvia (`clima.json` → `dias_despejados`).

Las grandes quedan para el usuario (lista en el mismo archivo); las del menú van en R3.6b. Test: `tests/eyes_r3_test.gd`.

## R3.6b, menú nuevo (v0.18.3)

**Un solo menú** (`InventoryPanel`, `main.inventory`; mantiene el nombre para no romper lo que ya lo usaba): la pausa vieja y la pantalla de personaje se juntaron. Lo abre el botón "Menú" (con "+N" en dorado si hay puntos), Esc o Start; en la mazmorra, "Mapa" lo abre en su pestaña. El botón "Bolsa" se fue. `GameMenu` quedó con el botón y los FPS; `MapPanel`, con el botón del mapa. Los dos delegan en el menú (`hub`).

**Forma, para el celular en horizontal:** riel de seis pestañas grandes a la izquierda (46 px de alto, ícono al doble y nombre; el ancho sobra y el alto falta) y la página a la derecha con su encabezado y la ✗ adentro del marco. El orden y la sensación van en `data/menu.json`.
- **Equipo** (`EquipPage`): el personaje en un pedestal de piedra con lo puesto, nombre, nivel, experiencia y atributos; arma, armadura y accesorio con nombre, mejora, tier ("Tier N", N = tier + 1) y lo que dan (tocar una lleva a la Bolsa con ella elegida); herramientas (la mejor caña, la bolsa de bombas, la brújula y los corazones; lo que falta, en silueta); "Repartir N" lleva a los + de los puntos ("puntos" como pestaña vieja también).
- **Bolsa** (`BagPage`): 5 columnas, dos filas como mínimo, y el detalle siempre al costado con su acción (Equipar, Usar el pergamino).
- **Diario** (`JournalPage`): el "Ahora:" a lo ancho, las misiones y el plano de la región con "estás acá" (`RegionMap`, `Village.cell_of`).
- **Mapa** (`MapPage`, el dibujo que era de MapPanel): en la mazmorra, el piso con la leyenda de las puertas (cerrojo, reja de puzzle, puerta grande) y el cofre dibujado como cofre; en la superficie, la región con estás acá y las misiones numeradas.
- **Colección** (`CollectionPage`): Peces (el registro y el más grande) y Trofeos (la Corona del Rey en su pedestal y los seis jefes de la zona, de `menu.json` → `jefes`, con su piso; cuenta como vencido si su sala quedó limpia).
- **Opciones:** las de siempre adentro (`OptionsPanel.embedded`), Volver al título y la versión (los 5 toques del menú de desarrollo siguen ahí).

**Sensación:** abre con un desliz de 8 px y un rebote chico, sin escalar (el pixel art temblaría), el fondo se oscurece y las pestañas entran de a una; cierra en 0,1 s. Cambiar de pestaña desliza la página desde el lado de la pestaña y hace saltar su ícono. El estado cambia enseguida (pausa, botones de arriba); la animación es solo de lo que se ve. Sonidos propios: `menu_open`, `menu_close`, `menu_tab`.

**Mando y teclado:** LB/RB y Q/E (o RePág/AvPág) cambian de pestaña; la cruz y las flechas mueven el foco (contorno dorado); A o Enter eligen; B cierra; Start abre y cierra. Con el dedo no queda el contorno del foco.

**Arte:** todo propio (`tools/arte/menu.js` → `assets/propio/menu.png`, `MenuArt`): marco de cuero ciruela con ribete dorado, costura y remaches; huecos, tarjetas, pestañas y botones de 9 cortes que se estiran por mosaico; pedestal; 14 íconos. Los botones Menú y Mapa del juego y las Opciones del título usan las mismas piezas.

**Pulido:** dos rondas en `docs/capturas-pulido/menu/` (`tools/capturas_menu.gd`). Tests: `player_menu_test` (nuevo) y los que usaban la pantalla vieja.

**Decidido por el usuario (2026-12-15):** el menú abre siempre en Equipo; el pergamino y las pociones van en la Bolsa; Herramientas queda exclusivo.

### R3.6c, el menú en el juego de verdad (v0.18.4)

- **Herramientas, solo lo exclusivo:** caña, bolsa de bombas y brújula. Los corazones salen de ahí (siguen en Colección → Trofeos). Tocar una dice qué es y para qué sirve ("Bombas 6/10: rompen rocas y grietas").
- **Poción desde la Bolsa:** botón Tomar. Con la vida llena o en recarga queda apagado y dice por qué. Tomarla cierra el menú y la toma en el juego, para que se vean la cura y el número (`InventoryPanel.potion_block`, `Main.drink_potion`).
- **Cerrar deja el juego como estaba:** si había otra pantalla en pausa, sigue en pausa; se sueltan las acciones del juego (el B que cierra no esquiva) y el joystick táctil (`TouchControls.release_stick`).
- **Tocar al personaje** del pedestal prueba la espada (con su silbido) y lo gira un cuarto.
- **Peces:** cada celda es un botón; tocarla (o pasar con el mando) muestra abajo el nombre entero, el récord y cuántos se pescaron. Así los nombres largos ya no se pierden.
- **Mando:** la palanca derecha desplaza la lista de la pestaña y las listas siguen al foco.
- El botón Mapa de la mazmorra sigue abriendo en Mapa: es un atajo con su nombre.
- Capturas: `docs/capturas-pulido/menu/ronda-3/`.
