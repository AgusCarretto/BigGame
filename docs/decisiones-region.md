# Decisiones: región (hito 0 en adelante)

Decisiones que tomé sin consultarte en la etapa de la región. Cada hito suma las suyas.

## Hito 0: bugs del celu (v0.4.5)

**Rectángulo claro con "Casa: descansar".** Era el globo de frases de los aldeanos (fondo claro casi opaco). Se medía mientras estaba oculto, con una palabra por renglón: una frase larga daba un panel de 419 px de alto, más que la pantalla. El cartel de la casa se veía a través. Ahora se mide visible y se vuelve a ajustar en el cuadro siguiente (`tests/speech_bubble_test.gd`).

**Agua al lado del puente.** Las celdas del puente tienen 128 px y el tablero 96: a cada costado quedaban 16 px de agua sin colisión. Ahora frenan, igual que el arroyo; también los postes (6 px).

**NPCs que atravesaban las casas.** Había dos causas:
- Las huellas de colisión de las casas terminaban más arriba que la línea que las ordena por profundidad (hasta 12 px en la casa con porche). En esa franja, cualquiera quedaba dibujado detrás de la casa con los pies a la vista.
- El recorrido del mozo iba en línea recta a través de la casa G. Ahora la rodea por la columna 15.

`tests/footprint_test.gd` revisa las dos cosas para cada casa y cada tramo de cada aldeano.

**Jugador dentro de barriles y esquinas.**
- Barriles: chocaban con 12 px de fondo y miden unos 37 de alto, así que desde atrás los pies quedaban dentro del dibujo. Ahora tienen 22 px en la aldea y 20 en la mazmorra.
- La regla, que también está en los tests: en las cosas bajas (hasta 40 px de alto), los pies frenan como mucho 8 px debajo del borde de arriba del dibujo. Detrás de algo alto, como una pila de barriles, quedar tapado es lo correcto.
- La casa con porche ahora cubre sus muros hasta el borde (antes quedaba 2 px corta de cada lado).
- En la mazmorra, los objetos flotaban: se apoyaban donde terminaba el recorte y no el dibujo. El barril quedaba 15 px arriba de su sombra.

**Sombras en X en la mazmorra.**
- Las sombras de Light2D se estiran hasta el borde de la luz. Las apagué: con sombras apagadas no se crean oclusores.
- Cada columna y objeto lleva su sombra ovalada en el piso, como en la aldea.
- `"sombras": true` en la receta las vuelve a prender.

**Luz cálida en la mazmorra.**
- El ambiente pasó de violeta a ámbar, con un `brillo` nuevo en la receta (1,3). El piso de piedra es oscuro y multiplicarlo solo lo apagaba.
- Antorchas un poco más suaves (1,15) y viñeta más leve (0,35).
- Es lo mínimo para el hito 0; la luz por piso del diseño de la zona 1 viene con la mazmorra.

**Carteles debajo de los botones.** Ahora desaparecen del todo (antes quedaban al 10%), y también debajo de los botones táctiles: antes solo contaban Bolsa, Menú y el HUD.

**La letra ("Maznorra").**
- En el motor no se deforma: la dibujé a escala ×1 y ×2 en posiciones de 0; 0,25; 0,5 y 0,75 px y sale idéntica.
- La "m" de Pixel Operator HB tiene el palo del medio de 1 px. A escala entera se ve fina pero entera.
- Para que se convierta en "n" según dónde esté, el navegador tiene que estar estirando el lienzo por un factor no entero. Lo más probable es que itch muestre el juego embebido en un tamaño fijo y el celular lo achique.
- Agregué al Menú una línea "Pantalla AxB · escala N · 1:1 sí/no".
- **Probá esto:** abrí el Menú en el celu. Si dice "1:1 No", en la página de itch (Edit game → Embed options) conviene marcar "Mobile friendly" y "Click to launch in fullscreen".
- No cambié la letra.

**La música se cortaba.** El export web no usa hilos y la música iba en modo stream, que mezcla en el hilo principal: cuando un cuadro tardaba, el audio se quedaba sin datos. En la web ahora va en modo sample, que el navegador reproduce solo. Lo único que se pierde es `loop_offset`, que ningún tema usa (`tests/music_test.gd` lo vigila).

**De paso:**
- La pantalla de creación pintaba su fondo a 640 px fijos y en un celular ancho quedaba una franja del mundo a la derecha. Lo vi probando la web en Chrome.
- `GroundShadow` se redibuja solo cuando cambia: en la región van a ser cientos.

**Tu lista.** El mensaje traía "[acá agrego mi lista]" sin la lista. Arreglé lo que estaba escrito; si querés sumar algo, mandámelo.

## Hito 0.5: el inicio del juego (v0.4.6)

**Orden:** carga → título → prólogo (solo en partida nueva) → creación de personaje dentro de tu casa → despertar. La escena principal ahora es `game/start/boot.tscn`; Main sigue igual para los tests.

**Carga:** la ilustración de carga, "BigGame" y una barra que sigue a la carga real de Main. Se ve al menos 0,9 s.

**Título:**
- `titulo_dia` o `titulo_noche` según la hora de la partida guardada: de noche entre las 20 y las 6. La partida nueva arranca de día.
- La hora se guarda en la partida (`Progress.hour`) y por ahora queda fija en las 8: el ciclo de día y noche llega en el hito 3.
- Entra con un fundido desde negro; encima, polen de día o luciérnagas que titilan de noche.
- Continuar aparece solo si hay partida guardada. Nueva partida con una guardada pide confirmación ("Se borra la partida guardada").
- Música: la de la aldea.

**Opciones:** música y "sonidos y voz" de a 10%, "Reducir efectos" e idioma (español o inglés). El idioma es nuevo en `Settings` y se guarda. Los textos ya abiertos cambian de idioma la próxima vez que se abre la pantalla.

**Prólogo:**
- Cinco cuadros con fundido de 1,2 s y un acercamiento lento hasta 1,07×. Cada cuadro dura lo que su voz más 1,4 s, con un mínimo de 4,5 s.
- El subtítulo aparece letra a letra al ritmo de la voz, sobre una franja oscura para que se lea.
- Música nueva y suave (`musica_prologo.wav`, propia, de `musica.js`).
- "Saltar" arriba a la derecha todo el tiempo.
- Valores en `data/prologo.json`.

**Despertar:** tres piedritas contra la ventana (un tintineo corto con una sacudida mínima), después las tres frases de Simón en el cuadro de diálogo, con su retrato. "…" pasa a la siguiente y la última termina en "Dale".
- Simón es nuevo en `seleccion.json`: ropa clara y pelo castaño, nada oscuro, como pide el diseño.

**Imágenes:**
- Las achiqué a 1920×1072 (eran de 2752×1536) con `tools/achicar_imagenes.gd`, en JPG calidad 85: de 22 MB pasaron a 2 MB.
- **Toqué 8 archivos `.import`** (los de `assets/prologo/`): Godot los importaba sin pérdida y sumaban 12 MB al juego web; con pérdida (calidad 0,8) suman 1 MB. Son importaciones nuevas, de fotos y no de pixel art. No toqué ningún otro `.import`.

**Voz (Piper):**
- Piper 2023.11.14-2 (MIT), en `%LOCALAPPDATA%\piper`. Se usa solo para generar los audios con `node tools/voz/generar.js`; no va dentro del juego.
- Inglés: `en_US-ljspeech-high`, entrenada con LJ Speech, que es de dominio público.
- Español: `es_MX-ald-medium`, con dataset Unlicense (dominio público), acento mexicano.
  - Probé primero `es_ES-davefx` (CC0), pero las fichas nuevas de las voces traen fonemas de dos letras que este Piper no lee. El script los saca de la copia local, porque al español no le sirven.
  - La voz rioplatense (`es_AR-daniela`) es CC BY-SA y queda afuera por la regla del proyecto, aunque sea provisoria.
- La narración va un poco más lenta (1,18) y con pausas entre oraciones. Suena en el bus de efectos, así que "Sonidos y voz" la controla.

**PROVISORIA:**
- Nueva categoría de licencia para las 8 imágenes y las 10 voces (`seleccion.json` → `provisorios`). Solo puede estar en `assets/prologo/` y `assets/voz/`.
- `importar.js --check` avisa y deja pasar; `--check --final` falla.
- El export de prueba (itch) sigue andando. **`export_web.ps1 -Final`** es el que falla mientras quede algún provisorio. Interpreté "release" como la versión final para la tienda: si fuera cualquier export, no podría publicar en itch en cada hito.
- `tests/licenses_test.gd` comprueba que el chequeo final falla mientras haya provisorios.

**Easter egg:** anotado en `historia.md` 11.1 (los once viajeros del cuadro 1).

**De paso:** `assets_src/` estaba incompleta en esta PC; la completé con `bajar_fuentes.ps1`.

## Hito 1: mapa base de la región (v0.4.7)

**Cómo se arma:** `node tools/mapas/region.js` genera `data/rooms/region.txt` (128×96) y `recetas/region.json`. Usa una semilla fija, así que siempre sale igual. La aldea de `aldea.txt` queda en el centro, en la celda (40, 34), copiada tal cual salvo su borde de árboles. `Village` arma ahora la región: el lugar sigue llamándose "aldea" en `salas.json` y apunta al plano nuevo. Para cambiar algo del mapa se toca el generador, no el `.txt` a mano.

**Zonas:**
- **Bosque Viejo** (filas 3 a 33): unos 1.100 árboles y 360 arbustos, sin enemigos.
  - Camino ancho de la plaza a la boca, con curvas.
  - Cinco claros para lo que viene: entrenamiento, aserradero, círculo de hongos, árbol hueco y una piedra rúnica.
- **Acantilado norte:** cara de roca de 3 filas (LPC Revised, `cliff_summer`).
  - La **boca de la mazmorra** es el arco de cueva de esa misma hoja, en el medio, con su cartel; la entrada vieja de la aldea ya no está.
  - La **cascada** (`Waterfall`, 4 cuadros a 8 por segundo) cae al noreste a un pozón.
- **Arroyo:** baja por el este con un par de curvas, cruza la aldea por donde ya cruzaba y desemboca en el lago. Para ir a la colina se cruza por un **puente de troncos** de este a oeste: el tablero del puente girado.
- **Lago Espejo** (oeste): una elipse de unas 30×42 celdas, con la isla y su sauce en el medio, nenúfares y juncos en la orilla. Un camino lleva desde la aldea hasta la orilla, donde irá el muelle.
- **Colina de Don Elías** (este): camino en zigzag, cementerio cercado arriba y prado de flores al pie. La casa con torre llega en el hito 2.
- **Campos del sur:** siete parcelas sembradas con cerca, fardos y un camino de este a oeste. Las tres salidas X, Z e Y llegan al borde del mapa y ahí se cortan.

**Arte nuevo:**
- `Terrain/cliff_summer.png` y `Terrain/Waterfall.png` de LPC Revised, los dos OGA-BY 3.0 según su `Credits.txt`. Quedaron en el manifiesto de `arte-fuentes.md` con su sha256 y en `arte-licencias.csv`.
- El agua usa ahora las 9 piezas de orilla y las 4 esquinas de adentro de `terrain_summer`. Antes solo había orillas arriba y abajo.

**Rendimiento:**
- Unos 8.150 nodos.
- Las colisiones del agua se juntan por tramos: 162 formas para 1.368 celdas.
- Las 1.500 sombras de cosas quietas no procesan nada. Godot ya no dibuja lo que queda fuera de pantalla.
- No lo pude medir en un celular. Si anda pesado, el paso siguiente es pasar los árboles del bosque a un TileMapLayer con orden por profundidad.

**Letras:** el puente de troncos es "Q" porque "B" ya era el banco de la plaza. El bosque, mientras se genera, se marca con "X": la primera vez usé "F" y se comió la fuente. `tests/region_test.gd` ahora comprueba que la aldea quede igual adentro de la región.

**Al volver de la mazmorra** se sigue apareciendo en la salida de la aldea (frente a tu casa). Lo de aparecer en la plaza va con las reglas nuevas de la mazmorra.

## Hito 2: edificios con identidad (v0.4.8)

**Cómo se arma:** cada edificio se describe en `tools/mapas/edificios.json`, que el generador mete en la receta de la región: modelo, tinte, espejo, cartel, objetos (`decor`) y efectos dibujados por código (`efectos`). Las posiciones van en píxeles desde el pie de la puerta. Lo que se dibuja o se anima por código está en `game/world/props.gd`. Los objetos nuevos salen de hojas de LPC Revised que ya estaban en `assets_src/`, todas OGA-BY 3.0: fuelle, piedra de afilar, herramientas, carbón, carteles, macetas, maderas, canastas y el puente sin baranda para el muelle.

**Herrería de Bruno:**
- Alero sobre postes entre tu casa y la herrería, con carbón, fuelle, herramientas, yunque, piedra de afilar y pileta.
- **Bruno trabaja afuera, en el yunque:** cada 0,9 s da un martillazo (animación de golpe, nueva para él), saltan chispas y suena un "tang" que se oye más fuerte de cerca (sonido con posición, hasta unos 520 px). Se habla con él ahí y abre la herrería.
- Mientras no haya rutinas por horario (hito 3), Bruno también está adentro. Cuando lleguen los horarios, va a estar en un solo lugar según la hora.
- Vapor en la pileta cada 20 a 30 s y cartel colgante con una espada que se mece. El humo y la luz de la fragua ya estaban.

**Tienda de Rosa:** cartel colgante con un frasco, estante afuera con cinco frascos de colores que destellan cada tanto, macetas y un banco. **Falta el toldo a rayas:** la hoja de toldos no está bajada; lo agrego con la "vida" (hito 4) o lo dibujo por código.

**Posada El Farol** (nueva, al este de la aldea): la casa grande con un tinte más cálido, un farol enorme sobre la puerta que se mece y da luz, faroles a los lados, una mesa con banquetas y barriles.

**Casa de Don Elías** (en la colina): la casa de ladrillo con un tinte de piedra. A la izquierda, una torre de piedra dibujada por código, con ventana iluminada, techo cónico y telescopio. La puse a la izquierda porque a la derecha quedaba contra el borde del mapa y la cámara no llegaba a mostrarla; rehíce el caminito para que la rodee.

**Otros:**
- **Carpintería de Fermín** (oeste): banco de trabajo, pila de maderas y tablas.
- **Cabaña de Ramiro**, en la orilla del lago, con canasta y barril. **Los pilotes y las redes quedan para el hito 4**: por ahora está apoyada en la orilla.
- **Casa de Clara:** tendedero con ropa que flamea.
- **Muelle:** dos filas de tablones que entran al lago desde el final del camino del oeste, con la punta, un farol y un bote que se mece. Mide 2 de ancho en vez de los 3 del diseño, porque así es la pieza.

**Techos:** el dibujo de una casa se vuelve semitransparente cuando tapa al jugador por completo, al pasar por detrás. Se mira el píxel, no el rectángulo: al costado de una casa no se aclara nada.

**Volver de la mazmorra:** ahora se aparece en la plaza, frente a la fuente (por el portal; el pergamino todavía no existe).

**FPS:** botón nuevo en el Menú, "FPS: a la vista / ocultos". Abajo a la izquierda muestra los cuadros por segundo, los milisegundos por cuadro y el peor momento de los últimos 3 segundos. Funciona aunque el juego esté en pausa.

## Hito 2.5: interiores y edificios en profundidad (v0.4.9)

**Nueve interiores**, armados por `node tools/mapas/interiores.js` (genera `data/rooms/interiores.json`):
- **Posada El Farol** (20×12, la más grande): barra con aparador de platos y botellas, Marga detrás, taburetes, tres mesas con velas, chimenea con fuego animado, reloj de pie, escalera a las habitaciones, candelabros, apliques en la pared y dos clientes sentados (un parroquiano y una viajera, nuevos).
- **Casa de Don Elías** (16×11, piso de piedra): tres bibliotecas llenas de libros, chimenea de piedra, el retrato, la escalera a la torre y **el Libro de los Diez** abierto en su atril, con un brillo que respira y la página arrancada a la vista. También el gato durmiendo en el sillón (el de "No, ahí no, que está el gato"), mesita con papeles y vela, reloj y biblioteca baja.
- **Carpintería de Fermín:** bancos de carpintero, tableros de herramientas, caballetes con tablas, pilas de madera, aserrín en el piso, escalera de mano y Fermín trabajando.
- **Casa de Simón y Fermín** (la casa G, al sur del arroyo): dos camas, chimenea, cuadros, las cañas de pescar y la mesa con **el mapa a medio dibujar** de Simón; él está ahí. Mundo.md juntaba la casa con la carpintería; las separé porque pediste las dos.
- **Casa de Doña Inés** (la casa E, junto a la plaza): telar, rueca, chimenea, mesa con platos y verduras, ollas colgadas e Inés sentada tejiendo con su canasta.
- **Cabaña de Ramiro:** redes con flotadores en la pared, **la placa vacía para el Viejo Bigotes**, cañas, cama, baldes y canasta, y Ramiro.

**Los que ya existían**, al mismo nivel:
- **Tu casa:** ventana con cortinas, el dibujo de los dos chicos, chimenea con fuego, ropero, baúl, mesita con vela, canasta y planta.
- **La tienda:** frascos de colores en los estantes, hierbas colgadas, caldero burbujeando con luz verde, vitrina, ventanas y plantas.
- **La herrería:** fuelle, carbón, piedra de afilar, balde, tablero de herramientas, ventana y candelabro.

**Cómo se ven:**
- Todos tienen luz cálida: fuego animado en las chimeneas, velas, apliques que titilan, ambiente ámbar y polvo flotando en la luz.
- Lo que no existe en LPC se dibuja por código (`Props`): el Libro, el mapa, las redes, las cañas, el gato, el dibujo de los chicos, las hierbas, la placa y los pilotes.

**Arte nuevo** (LPC Revised, todo OGA-BY 3.0, en el manifiesto con su sha256 y en `arte-licencias.csv`):
- Muebles: escritorio con espejo, reloj de pie, caballete, banco de carpintero, caldero, espejo, escalera de mano y chimenea de hierro.
- Asientos y textiles: sillas, sillones, telar y rueca.
- Objetos chicos: velas, papeles, herramientas de carpintero, aserrín, cosas de cocina, almohadas y atizador.
- Pared y estructura: cuadros, espejos y la escalera interior.
- Dos mesas y dos camas del repo no tienen entrada en su `Credits.txt`; no las usé y las borré.

**NPCs nuevos:** Marga, Fermín, Ramiro, un parroquiano y una viajera, con sus frases. Simón tiene frases propias. Simón e Inés ahora tienen la animación de sentarse.

**Lo que faltó del hito 2:**
- **Toldo de la tienda:** bajé la hoja, pero sus piezas son vistas de costado y no quedaban bien sobre la ventana. Lo dibujé por código a rayas naranja y crema, con el borde festoneado.
- **Cabaña de Ramiro:** pilotes de madera bajo el porche y redes con flotadores colgadas al costado.

**Distribución:**
- Saqué una captura de la región entera (`docs/capturas-v05/region_mapa.png`, modo `mapa` de `screenshot.gd`).
- La cabaña de Ramiro quedaba pegada a la carpintería: la corrí 5 tiles al oeste y le despejé el frente.
- El resto está bien repartido. El único problema es un vacío grande al sureste, entre el arroyo y la colina: lo lleno con flora en el hito 4 en vez de mover casas.

**Para las rutinas (hito 3):** los lugares quedaron definidos en `salas.json` (`posada`, `casa_elias`, `carpinteria`, `casa_simon`, `casa_ines`, `cabana`), con la posición de cada NPC en su interior.

## Hito 3: rutinas por horario y día y noche (v0.5.0)

**Reloj** (`game/world/clock.gd`, valores en `data/dia.json`):
- 1 hora del juego dura 40 s reales, así que el día completo son 16 minutos.
- Corre solo afuera, en la aldea: no en las casas, no en la mazmorra y no con el juego en pausa.
- La partida guarda la hora y el día; una partida nueva empieza el día 1 a las 8.
- El HUD muestra la hora en la línea del oro (en azul de noche) y solo afuera.
- Dormir lleva a las 6 del día siguiente.
- Volver de la mazmorra suma 2 h por piso, como mínimo hasta el mediodía y como máximo hasta las 6 del día siguiente.
- La noche dura 9 h (de 20 a 5) y se alarga 24 min por sello roto; por ahora cuenta un sello cada 5 pisos del piso más hondo.

**Día y noche** (`game/world/day_night.gd`):
- **Color:** el ambiente cambia por hora (amanecer rosado, día neutro, atardecer naranja, noche azul violácea) y nunca baja del 55% de brillo. Con más sellos, la noche se estira.
- **Luces:** al atardecer se prenden de a poco los faroles de la calle, los de la posada, el farol grande, el del muelle y las ventanas de todas las casas (rectángulos cálidos sobre los vidrios de cada modelo).
- **Partículas:** de día hay polen; de noche, luciérnagas alrededor de la cámara.
- **Sonido:** pájaros de día y grillos y ranas de noche, en dos loops propios. La música cambia a "aldea de noche", la misma melodía más lenta y suave. Todo nuevo y generado por `musica.js`.

**Rutinas** (`data/rutinas.json`, `game/world/townsfolk.gd`): los 12 NPCs de `mundo.md` §4.
- Cada tramo dice dónde están (afuera en un punto, adentro de un interior o entrando a una casa sin interior) y qué hacen: quietos, sentados, trabajando (golpe de herramienta) o paseando.
- Cuando cambia el tramo, salen por la puerta y caminan por un camino calculado (`AStarGrid2D` armado con las colisiones reales) hasta su punto, o hasta la puerta del lugar, y entran.
- Los guiados no chocan con las cosas, porque su camino ya las esquiva, ni entre ellos, para que nunca se traben dos en una puerta. Con el jugador sí chocan.
- Cada interior muestra solo a quien le toca estar ahí a esa hora. La posada de noche se llena: Marga, Bruno, Rosa, Clara, Julián, Simón (a la tarde) y los dos clientes.

**Decisiones de las rutinas:**
- **Bruno:** a la mañana martilla afuera, en el alero (las chispas saltan solo con él ahí y cada chispazo es su martillazo). Almuerza en el banco de la plaza. **De 13 a 17 trabaja adentro, en la fragua**, para que la herrería no esté vacía cuando entrás. De 17 a 19 vuelve al alero, de noche está en la posada y duerme en la herrería.
- **Rosa** atiende la tienda de 9 a 17; a la mañana barre afuera y a la tarde junta hierbas en el borde del bosque.
- **Clara, Tomás y Leo** son una familia y viven en la casa C. **Julián** vive en la posada.
- Ya no hay aldeanos fijos en la receta ni un Elías fijo en la plaza: todos van con su rutina.
- Hablar con cada uno donde esté hace lo de siempre: Rosa vende, Bruno mejora, Elías da los encargos.

> **Cambiado en la v0.5.1:** ya no se vende donde estén. Rosa y Bruno atienden en su local, en su horario (ver abajo).

**Tests nuevos:** `clock_test` y `routines_test`. `footprint_test` ahora comprueba que cada punto de cada rutina esté libre y que se llegue caminando desde la plaza. Los tests de antes fijan la hora en la que cada NPC está donde lo buscan.

## Arreglos de la prueba en el celu (v0.5.1)

**Muebles que se atravesaban:**
- El fuego de los hogares, las tablas sobre los caballetes y el gato usaban `z = 1`, así que tapaban al jugador aunque estuviera adelante. Ahora van **alzados** (`alzado` en `interiores.json`): se ordenan desde la base del mueble de abajo y se dibujan donde estaban.
- El banco alto de la carpintería choca con toda su tapa (36×56; antes, 44×20, y se podía caminar por debajo).
- Ahora chocan macetas, canastas, carbón, escalera de mano y sierra.
- `interiors_test` lo controla en todos los interiores: nada de pie usa `z`, lo grande tiene choque (o va alzado) y el choque no es más angosto que la base dibujada.

**Horario de atención** (`data/horarios.json`, `game/world/hours.gd`):
- Rosa atiende la tienda de 8 a 19 y Bruno la herrería de 8 a 18; los dos entran a las 7:30 para llegar a abrir.
- Fuera de horario la puerta está cerrada: no se entra y un aviso dice "Cerrado. Abre de 8 a 19.".
- Al lado de cada puerta hay una tablita de madera con el horario ("8 a 19"), en crema si está abierto y en rojo si está cerrado. Su lugar está en `horarios.json` (`cartel`), libre de los carteles colgantes.
- Rosa vende todo solo en su tienda; en la posada (de 19 a 23) vende **solo pociones** (la tienda sin la pestaña Vender). Bruno mejora solo en la herrería. En otro lado, los dos dicen su horario.
- **Rutinas:** Rosa pasea de 6 a 7:30, atiende hasta las 19, va a la posada y a las 23 vuelve a dormir a la tienda (ya no junta hierbas a la tarde). Bruno martilla en el alero de 6 a 7:30, trabaja adentro hasta las 18, se sienta en el banco de la plaza hasta las 19 y después va a la posada (ya no almuerza en la plaza).
- **Nadie en dos lugares:** `hours_test` revisa, cada cuarto de hora, que ningún NPC aparezca a la vez afuera y en un interior, ni en dos interiores. No encontré a Rosa duplicada en los datos. Lo más probable es que fuera la transición: el interior la muestra en cuanto le toca estar ahí, aunque afuera todavía esté caminando hacia la puerta.

## Hito 4: la vida de la región (v0.5.2)

Capturas en `docs/capturas-v05/hito4_*.png` (prado, bosque, lago, cascada, gallinas, horario de noche y el mapa entero).

**Flora** (`tools/mapas/region.js`, letras nuevas, arte de LPC Revised OGA-BY):
- Letras: `v` flores silvestres, `i` pasto alto, `y` hongos y `p` piedritas, que no chocan; `r` roca, `l` tronco caído, `u` tocón y `e` árbol seco, que chocan.
- **Sorteo propio:** la flora usa un sorteo aparte (y en el juego, uno por celda), así el resto del mapa sale idéntico. Solo cambiaron celdas de pasto.
- **Prado del sureste:** manchones de flores silvestres (cada celda de un color casi siempre, para que se lea como manchón), matas de pasto alto, cuatro bosquecitos con hongos a su sombra, rocas, troncos caídos, tocones y un árbol seco. Antes estaba vacío, ahora tiene unas 290 cosas.
- **Bordes:** hongos al pie de los árboles, pasto alto en las orillas del lago y del arroyo y en el borde del mapa, y troncos y tocones en el bosque. Los claros quedaron sin tocar porque son para lo que viene.
- **Tronco caído:** es el tronco suelto de la hoja de árboles, girado exacto 90°, así sigue nítido.

**Viento** (`Wind`, `wind_sway.gdshader`, `wind_grass.gdshader`):
- **Qué se mece:** árboles, arbustos, juncos, cultivos, pasto alto y el árbol seco. La base queda quieta y la punta se corre hasta 1,2 px, con ráfagas que cruzan el mapa de este a oeste y una fase por planta.
- **Rendimiento:** hay un material por alto de dibujo, así los árboles se siguen dibujando juntos.
- **Pasto:** lo cruza una franja apenas más clara, calculada por píxel del juego.
- **Hojas:** caen solo si hay 4 árboles o más cerca de la cámara, así que en la plaza no caen.

**Agua** (`WaterLife`, `water_shine.gdshader`):
- **Brillo:** destellos de un píxel con una crucecita tenue, pocos y titilando, y manchones de luz que pasan. Solo sobre los píxeles azules, así la orilla de pasto no brilla.
- **Onditas:** anillos achatados dibujados de a píxel, solo en el agua honda (la celda y sus 8 vecinas son agua) y cerca de la cámara.
- **Peces:** cada 5 a 11 s salta un pez en el lago, con arco, gotas y una onda al entrar y otra al salir.
- **Cascada:** gotas que saltan, bruma y espuma continua en el pozón.

**Animales** (`Critters`, arte propio de `tools/arte/animales.js`, cuadros de 16×16):
- **Gallinas:** cuatro al oeste de la huerta del granjero y tres al norte de la casa G. Caminan, picotean y se quedan quietas. Si el jugador se acerca a menos de 40 px corren para el otro lado (si ahí hay algo, en diagonal o de costado). De noche están adentro.
- **Patos:** tres en el lago. Nadan despacio con onditas detrás, se mecen y a veces meten la cabeza. Nunca salen del agua honda.
- **Mariposas:** seis de colores, de día y sobre las flores que se ven. De noche quedan las luciérnagas.
- Los animales nacen cuando la región ya armó su grilla de caminar.

**Bug encontrado por el test:** las gallinas tomaban como "llegué" que el paso de un cuadro fuera menor a 0,5 px. A 120 Hz eso pasa siempre y no caminaban nunca. Ahora la llegada se mide por la distancia al destino.

**Valores:** todo en `data/vida.json` (viento, agua y animales).

**Tests:** `life_test` (viento, agua y animales) y `region_test` (cantidad de flora y prado del sureste lleno). Las sombras de los animales se mueven, así que quedan fuera del control de "lo quieto no procesa".

**Para probar en el celu:** los FPS con el viento en el bosque (1.134 árboles con shader) y si los destellos del agua y la franja del pasto se ven bien o hay que bajarlos (en `vida.json`).

## Hito 4b: un mundo vivo y orgánico (v0.5.3)

Capturas: el mapa antes (`docs/capturas-v05/mundo_antes.png`) y después (`mundo_despues.png`), más `v052b_*.png` (calle, plaza, campos, lago, pesca y bosque). FPS medidos con `tools/medir_fps.gd` en la PC: **326** de promedio antes y **318** después (−2,5%). En el celu hay que volver a mirarlos.

**Variedad:**
- **Árboles:** las 16 especies de `trees_summer` según la zona: pinos junto al acantilado, abedules cerca del agua y mezcla en el bosque y el campo.
  - Cada árbol tiene su tono, espejado y corrimiento dentro de la celda.
  - El abedul es el árbol alto recoloreado por shader (tronco blanco con manchas y copa más clara), así sigue siendo el sprite OGA-BY.
- **Arbustos y rocas:** 11 arbustos y las rocas en sus tres colores.
- **Nunca dos iguales juntos:** `_varied` elige una pieza distinta de las de radio 2 y, si se agotan, por lo menos distinta de las que la tocan. `life_test` exige cero pares iguales pegados.

**Piso** (`Ground`, `ground.gdshader`), también "el piso realista con transiciones":
- **Cómo se dibuja:** pasto, tierra, agua y empedrado salen de un solo shader, desde una máscara de una celda por texel, suavizada y torcida con ruido. Cada píxel es de un solo terreno, así que el borde es duro y sin suavizado.
- **Bordes:** con el estilo LPC (contorno oscuro del pasto, sombra en la tierra con el pasto al norte, labio de tierra y línea oscura en la orilla).
- **Caminos sin salida:** se angostan y se desarman en el pasto.
- **Agua:** olitas cortas que se arman y desarman, y muy pocos destellos, de a ratos.

**Caminos y arroyo:**
- **Trazado:** curvas Catmull-Rom con un sello redondo, sin giros en ángulo recto; el ancho se ensancha y se angosta a lo largo.
- **Arroyo:** baja con meandros y también curva adentro de la aldea; queda derecho solo bajo los puentes.
- **Colina:** se sube en curvas.
- **Bosque:** sendas finas a los claros, la piedra rúnica y la cascada, y menos árboles junto al camino al norte.

**Plaza:** empedrado propio (`tools/arte/empedrado.js`) de piedras irregulares, gastadas, con musgo, y pasto entre las juntas cerca del borde.

**Acantilado:**
- **Caras:** parches de hiedra de `cliff_summer`.
- **Detalles** (`CliffDetails`): grietas, salientes con musgo, manchones de musgo, y raíces y enredaderas que cuelgan y se mecen.
- **Pie:** rocas marrones (`Rocks, Cliffs`).

**Aldea de 22 casas** (`HouseGen`):
- **Cómo se arman:** por partes, con revestimiento de madera en 10 colores, ladrillo o piedra en 6, techo de tejas en 6 y 8 puertas. Las ventanas llevan postigos o maceteros, y por código se dibujan chimenea con humo, toldo, farol, esquinas de piedra y cimiento.
- **Casas nuevas:** 12 de vecinos, en el barrio alto (dos filas), el este y el sur. Cada una tiene su callejón y su jardín, huertita o macetas. No tienen interior: al **golpear** contesta el dueño con una frase.
- **Casas con historia:** las que eran el mismo modelo teñido (tu casa, Simón, la carpintería, Ramiro, Clara, Inés) también pasan a `HouseGen`, con la misma puerta y el mismo ancho que antes. La tienda, la herrería, la posada y la casa de Elías siguen con su arte LPC.
- **Techo:** siempre de 2 filas, así una casa de dos pisos mide lo mismo que las de ladrillo de LPC y no invade la calle.

**Campos y prado:**
- **Parcelas:** diez, de tamaños y cultivos distintos (8 cultivos propios, `tools/arte/cultivos.js`), sobre tierra arada de LPC Revised. Tienen hileras con pasillos y un pasillo derecho desde cada tranquera.
- **Gente:** lo sembrado es sólido para la grilla de la gente, así caminan por los pasillos.
- **Flores:** en manchones de un solo color, con pasto limpio entre medio.

**Trabajos** (`WorkTool`):
- **Herramienta en la mano:** dibujada de a píxel según hacia dónde mira el aldeano. Las herramientas del generador usan una animación propia que el importador no maneja, por eso van por código.
- **Quién hace qué:** Bruno martilla, Fermín y el aldeano cortan leña, el granjero riega, Marga y la aldeana barren, Ramiro pesca, Elías lee y Doña Inés teje.

**Arte nuevo:** `Rocks, Cliffs`, `tilled_soil` y `FX/WaterRipple` de LPC Revised (OGA-BY 3.0) entraron al manifiesto y al registro. También se usan, por primera vez, piezas de estructura que ya estaban: revestimientos, piedra, techos, ventanas y puertas.

**Tests nuevos:**
- `neighbors_test`: casas sin clones y puertas que se golpean.
- `life_test`: variedad, abedules y trabajos.
- `region_test`: 22 casas, campos variados y manchones.
- `interiors_test`: muebles bien plantados.

## Hito 5: secretos y lugares especiales (v0.5.4)

Capturas en `docs/capturas-v05/h5_*.png`, una por secreto más el mapa completo (`h5_mapa.png`). Todo en `game/world/secrets.gd` (`Secrets`). Los lugares los pone `region.js` (`recipe.secretos`), los valores están en `data/secretos.json` y el estado se guarda en la partida (`Progress.secrets`).

| Secreto | Pista visible | Cómo se resuelve | Premio |
|---|---|---|---|
| Árbol hueco (2) | raíz grande en arco con un hueco oscuro, al final de una senda en el bosque oeste | "Entrar" por la raíz | escondite con dibujos de tiza ("S y {nombre} estuvieron acá..."), dos chicos, el lago y el Viejo Bigotes; caja de chucherías con 100 de oro, una sola vez |
| Piedras rúnicas (3) | cinco piedras con un símbolo grabado, junto a las sendas; el orden está en la base de la estatua | tocarlas en ese orden (si te equivocás se apagan todas) | se abre el cerco de arbustos del estanque escondido; ahí se ve agua entre las ramas desde antes |
| Círculo de hongos (7) | ronda de nueve hongos en un claro, que de noche brillan verde | de noche, quedarse quieto 4 s en el medio | bendición: +25 de vida máxima durante la próxima bajada; se termina al volver |
| Baldosa suelta (10) | una baldosa levantada y agrietada en la plaza; de noche, cerca, a veces se oye "¿miau?" | pegarle dos veces con la espada (suena hueco) | un gato. Alimentado 3 días seguidos ("Dar de comer", una vez por día), se muda a tu casa y duerme en tu cama |

**Lugares:**
- **Claro de entrenamiento:** tres troncos con marcas de espada y el muñeco de práctica. Simón practica de 17 a 19 y el muñeco se sacude con cada golpe. Si llegás a esa hora, te saluda con una línea, una vez por día.
- **Aserradero de Julián:** troncos apilados, caballete con tablas, aserrín y el tocón donde corta leña de 6 a 12.
- **Estatua de los Diez:** en la plaza. Diez figuras de piedra en ronda alrededor de una llama que titila, y los cinco símbolos de las runas grabados en la base, en orden.

**Promesas** (se ven, pero todavía no se pueden usar):
- grieta detrás de la cascada (bombas);
- pared agrietada de la bodega de Elías (bombas);
- poste con argolla en la isla, que se mira desde el muelle (gancho);
- pozo de la plaza (farol).

Al mirarlas, una frase corta sugiere qué hace falta.

**Decisiones:**
- **Verbos nuevos:** Mirar, Tocar y Dar de comer (`Interactable`).
- **Textos:** los secretos se cuentan en el cuadro de diálogo, sin retrato, y al cerrarlo se guarda la partida.
- **Gato:** se alimenta sin ítem (todavía no hay pesca). Cuando llegue la pesca, se puede pedir un pescado.
- **Pozo:** no existía. Lo agregué al sur de la plaza, con techito y balde.
- **Estanque escondido:** queda listo para los peces raros, que llegan con la pesca. Las monedas del muelle quedan para ese hito.
- **Poste de la isla:** la isla no se alcanza sin gancho, así que la frase se dispara desde la punta del muelle.

**Test nuevo:** `secrets_test` recorre cada secreto (runas en orden y fuera de orden, baldosa, gato tres días, bendición en la bajada, caja del árbol una sola vez, promesas).

## Pulido visual (v0.5.5)

Capturas de antes y después de cada punto en `docs/capturas-v05/pulido/` (`antes_*.png` y `despues_*.png`, con el mismo número que el pedido). FPS en la PC (`tools/medir_fps.gd`): **295 antes y 297 después**, sin cambio.

**Arte buscado antes de dibujar:**
- **LPC Revised (OGA-BY 3.0):** entraron al manifiesto, con su sha256, el bebedero (`Objects/Furniture/Trough.png`), "Hay & Straw" y `FX/Water Reflections`. Se usa el bebedero con agua.
- **Sin arte que sirva:** "Hay & Straw" son dos parches chatos, no fardos. No hay bote, muelle ni animales con licencia que sirva (los animales LPC de OpenGameArt son CC-BY-SA o GPL). Esos se dibujan por código (`Craft`, `animales.js`).

**Por punto:**
1. **Muelle:** tablones cruzados compuestos píxel a píxel (`Craft.dock`), cada uno con tono, veta, nudos, clavos, juntas y desgaste, y alguno roto o más corto. La viga del frente queda en sombra y hay pilotes en el agua (`Props.DockPost`) con la parte mojada, reflejo y onditas.
2. **Bote:** popa recta, proa en punta, borda con luz, tablas del piso, dos bancos y remos con pala (`Craft.boat`), con reflejo ondulado y la línea del agua.
3. **Farol del muelle:** pasa a estar sobre las tablas.
4. **Cabaña:** techo con caída, aguas y alero, y tablas con tono y sombra (punto 13). La baranda del porche es más alta, con dos rieles, capuchón y amarres.
5. **Simetría:** en todas las casas armadas por partes la puerta va centrada y las ventanas van en pares espejados, más una sobre la puerta arriba. Las casas se acomodan alrededor de su puerta.
6. **Cercas:** cada celda dibuja medio riel hacia cada vecina y su poste en las esquinas y puntas. Las esquinas cierran y no quedan huecos.
7. **Fardos y bebedero:** fardos con volumen (`Craft.bale`): cara de arriba con luz, frente en sombra, hilos, paja suelta y sombra, y además chocan. El bebedero es el de LPC Revised, con agua.
8. **Pasto amarillo:** las variantes van en manchones orgánicos con borde tramado de a píxel, en lugar de cuadrados de 32.
9. **Tierra arada:** la dibuja el piso (alfa de la máscara), casi sin torcer, con contorno y una lomita. Las parcelas no tienen escalones ni margen de tierra suelta.
10. **Animales:** gallinas y patos se dibujan en cuadros de 32 (una gallina llega a la rodilla), con volumen, plumas, ojo con brillo y contorno.
11. **NPCs sentados:** "sit" son tres poses distintas, no una animación, y se reproducía en bucle; por eso titilaban. Ahora la pose queda fija: silla en bancos, leer y tejer; piso para pescar. Al caminar, solo pasan a "quieto" después de 0,25 s trabados. `life_test` lo controla.
12. **Bordes:** menos ruido fino y menos torcido corto. Solo donde un camino se termina se desarma en manchones.
13. **Techos:** caída (más claro hacia la cumbrera), aguas laterales en sombra, cumbrera, alero de madera y su sombra sobre la pared. Las paredes se oscurecen al pie, y las de madera tienen tablas con tono y desgaste.
14. **Empedrado:** menos contraste (tonos más parejos, luz y sombra más suaves, juntas más claras).
15. **Borde sur de la plaza:** el empedrado sigue hasta el puente y ya no queda la mancha de tierra.

## Hito 6: pesca (v0.6.0)

Capturas en `docs/capturas-v05/pesca/`, una por fase: Simón, cargar, esperar, picada, recoger, el pez que sale, el registro y el Viejo Bigotes. Las genera `tools/capturas_pesca.gd`. La lógica está en `game/world/fishing.gd` (`Fishing`) y los valores en `data/pesca.json`.

**Minijuego** (un botón: frente al agua, con caña, dice "Pescar"):
- **Cargar:** mantener llena la barra de fuerza en 1,1 s; al soltar, el corcho cae a entre 28 y 110 px. Más lejos, más grande.
- **Esperar:** de 3,2 a 6 s, con 0 a 2 picaditas falsas. Tocar antes de la picada espanta al pez.
- **Picada:** aparece el "!", el corcho se hunde y el celu vibra (`Input.vibrate_handheld`). Hay 0,5 s para tocar; 0,3 s los raros (0,9 s en el tutorial).
- **Recoger:** un arco al costado con la zona verde. Mantener sube el indicador y soltar lo baja. Adentro de la zona la captura se llena y afuera se vacía. La zona se mueve según el pez (tranquilo, nervioso o a tirones), y su tamaño depende de la caña.
- **El pez sale:** salta hasta el jugador con su nombre, el tamaño y "¡Nuevo!" la primera vez.
- **Duración:** entre 5 y 18,6 s por pez (tope de 11 s para recoger). `fishing_test` lo controla.

**Dónde:**
- **muelle:** lago, peces más grandes;
- **orilla:** peces chicos;
- **arroyo:** truchas;
- **estanque escondido:** raros, solo con las runas resueltas.

Cada pez tiene su hora: día, noche o siempre.

**Los 12 peces** (`tools/arte/peces.js`, el mismo dibujo es ícono y silueta):

| Grupo | Peces |
|---|---|
| Orilla | mojarra, pejerrey, bagrecito, dientudo |
| Lago | carpa, tararira, perca, lucio plateado |
| Arroyo | trucha arcoíris, trucha marrón |
| Estanque | pez luna (raro) |
| Leyenda | el Viejo Bigotes |

El Viejo Bigotes es una sombra enorme que de noche pasa despacio bajo el muelle. No entra en ningún sorteo: es para la misión.

**Cañas:**
- **Bambú:** te la da Simón la primera tarde en el muelle (de 13 a 17, sin caña), con la escena de historia.md 11.7. La primera pesca es el tutorial: pica una mojarra, y después Simón cuenta lo de su mamá.
- **Ramiro:** se le compra a él por 120.
- **Isla:** queda en los datos para el secreto 4.

**Usos:**
- **Ramiro** compra todos los pescados.
- **El gato** pide un pescado: el más barato que tengas.
- **Moneda vieja:** pescando justo debajo del muelle (carga corta), sale una por día (15 de oro).

**Registro** en la pantalla de personaje, pestaña "Pesca": los 12 peces, con silueta los que faltan, el nombre y el récord de tamaño.

**Decisiones:**
- **Estado del jugador:** pescar es un estado propio (`Player.State.FISH`): no se mueve y el botón lo lee el minijuego.
- **Dirección:** el jugador recuerda hacia dónde mira (`facing`) para saber si mira al agua.
- **Escena de Simón:** lo pone en el muelle solo mientras dura la escena. A esa hora su rutina lo tiene en la posada, así que no aparece dos veces.
- **Fallas:** si el pez se escapa o te apurás, aparece un aviso corto, no un diálogo.

## Hito 7: misiones (v0.7.0)

Capturas en `docs/capturas-v05/misiones/` (`tools/capturas_misiones.gd`): el ! sobre Doña Inés y su pedido, una gallina en el muelle, el tablero, el Viejo Bigotes de noche y la escena de Ramiro, la escena de Bruno, las marcas de tiza, la flor de luna y el diario.

**Decisiones del cierre:**
- **Tablero:** 2 pedidos por día, en vez de 3. Con tres, el último se encimaba con los botones del cuadro. Los pedidos van numerados en el texto, con su premio, y las opciones son cortas ("Tomar 1", "Entregar").
- **Pantalla de personaje:** las pestañas son más angostas (ahora son cuatro más Cerrar) y la lista del diario tiene scroll.
- **Tests que elegían opciones por número:** `cycle_test` ahora elige por texto, porque los NPCs con misión agregan su opción primero.

**Hecho:**
- **Datos** (`data/misiones.json`): máximo 5 activas; el tablero (3 pedidos por día, rotan con el día, de una lista de 7); los 10 encargos de Don Elías (salieron de `progresion.json` y se siguen cobrando en su panel); las 5 misiones de ejemplo; las marcas de tiza.
- **Motor** (`game/quests.gd`, `Quests`, estado en `Progress.quests`). Tipos de paso: hablar (con hora opcional), traer, ir (a una celda, con hora opcional), juntar, pescar, matar, piso, secreto, esperar días y bigotes. Las muertes y los peces suman solos.
- **En la región** (`game/world/quest_world.gd`):
  - el "!" sobre los NPCs que tienen algo para vos (también adentro de las casas);
  - el tablero de pedidos en la plaza (66, 47);
  - las gallinas escapadas: si llegás corriendo se espantan, hasta dos veces, y se agarran con "Agarrar";
  - la flor de luna entre los juncos, solo de noche;
  - las marcas de tiza en los troncos.
- **Diálogos en `Main`:** "¿Qué pasa? (misión)" en los NPCs, los pasos que se hacen hablando, las escenas finales con su retrato y el premio (oro, caña dorada, cosméticos y la mejora +6 de la herrería), y el tablero.
- **Viejo Bigotes:** con la carnada (gelatina) y la caña de Ramiro, de noche bajo el muelle pica. Al 85% de la captura corta la línea y nunca se pesca.
- **Diario:** pestaña nueva en la pantalla de personaje, con las misiones activas, el próximo paso con su contador y un mapa de la región con marcas numeradas. También avisa los encargos de Elías listos para cobrar.
- **Las 5 misiones:**
  - **las gallinas de Doña Inés:** desde el día 1; premio, la bufanda;
  - **el Viejo Bigotes:** Ramiro, después de pescar 5 peces; premio, la caña dorada;
  - **el fuelle de Bruno:** después del piso 3; pasa por Julián, Fermín y un día de espera; premio, el +6 y un martillo;
  - **las marcas de tiza:** Simón, después del piso 2; premio, la charla en el estanque;
  - **la flor de luna:** Elías, después del jefe; incluye la frase críptica nº 3; premio, el amuleto de Marta.
- **Cosméticos:** se guardan en `Progress.cosmetics` (bufanda, martillo, amuleto). Todavía no se ven en el personaje, y el amuleto no da suerte todavía.
