# Decisiones de la mazmorra nueva (zona 1)

Diseño: [diseno/mazmorra-zona1.md](diseno/mazmorra-zona1.md). Se hace en hitos (M1, M2...).

## Hito M1: motor de salas (v0.8.0, 2026-12-02)

Qué hay:

- **Grilla de celdas de 20 × 12 tiles** y salas S (1 × 1), M (2 × 1 o 1 × 2), L (2 × 2) y XL (3 × 2).
- **Plantillas y pisos:** cada plantilla es un plano de texto más un JSON con sus puertas posibles, etiquetas y variantes de decoración (`data/rooms/zona1/plantillas/`). Cada piso es un JSON con la celda de cada sala y el tipo de cada puerta (`data/rooms/zona1/prueba.json`).
- **Clases:**
  - `FloorPlan` (datos puros) lee el piso y las plantillas, y talla los huecos de las puertas.
  - `DungeonFloor` arma una `Room` por sala.
  - `Door` dibuja los nueve tipos de puerta.
  - `DungeonState` guarda lo resuelto.
  - `MapPanel` muestra el mapa con la brújula.
- **Piso de prueba:** seis salas que usan los nueve tipos de puerta. Se entra desde Menú → "Mazmorra de prueba", y "Abrir puertas acá" es el disparador de prueba.
- **Test y capturas:**
  - `tests/dungeon_test.gd`: 67 comprobaciones.
  - Capturas en `docs/capturas-mazmorra/m1/` (`tools/capturas_mazmorra.gd`).

Decisiones:

- **Cada sala es una `Room` propia con sus paredes**, en vez de un plano gigante del piso:
  - Reusa todo el armado de la región (piso, paredes, decoración, antorchas) y la decoración se reparte por sala.
  - Entre dos salas la pared es doble: 2 tiles a los costados; arriba y abajo, la pared de abajo de una más las tres filas de cara de la otra.
- **Forma de cada celda:**
  - arriba, tres filas de cara de pared, con las antorchas en la del medio;
  - piso de 18 × 8 tiles;
  - abajo y a los costados, una fila de pared.
- **Puertas en el centro del borde:**
  - las de arriba y abajo, en las columnas 9 y 10;
  - las de los costados, en las filas 6 y 7 (el medio del piso, no de la celda, para que no caigan en la cara de pared).
  - El hueco mide 2 tiles de ancho y lo talla `FloorPlan` en las dos salas.
  - Lo que se ve en el hueco lo dibuja la puerta. Delante de cada puerta no va decoración.
- **El id de una puerta** es la celda de abajo o de la derecha más el eje (`"1,1,W"`). Así se guarda en la partida.
- **Las puertas se dibujan por código** (arte propio, sin PNG nuevos):
  - Las del costado muestran a cada sala su mitad, con el frente girado hacia ella.
  - Los colores están pensados para la luz ámbar, que multiplica y aclara: piedra gris y madera apagada.
- **Muro falso y pared agrietada** se dibujan con las caras de pared de la receta. El muro falso no se distingue de la pared; la agrietada tiene grietas y, abierta, deja escombro.
- **Bloqueada por ítem:** pozo (gancho), oscuridad (farol) o agua honda (aletas), según `item`.
- **Cámara:** el área es la sala actual. Al cruzar una puerta, `GameCamera.slide_to()` va del lugar actual al nuevo en 0,3 s, con suavizado.
- **Enemigos:** solo se mueven los de la sala actual (los demás quedan en pausa).
- **Reja de combate:**
  - Arranca levantada y baja cuando el jugador ya salió del hueco de la puerta, para no encerrarlo en la pared.
  - Sube al matar a todos.
  - Se cierra solo la primera vez (`limpias`): los enemigos vuelven, pero la reja no.
  - Al limpiar la sala aparecen los cofres con `"aparece": "limpia"`.
- **Llaves:**
  - Las chicas se guardan por piso, así solo sirven en el suyo; se gastan en el cerrojo.
  - La grande no se gasta.
  - El HUD muestra la llave chica y el número al lado del oro, más la grande si la tenés. Solo en la mazmorra.
- **Lo resuelto queda resuelto:** en la partida, la clave `mazmorra` guarda por piso las puertas abiertas, las palancas, las salas limpias y visitadas, los cofres abiertos y las llaves. El disparador de prueba también guarda lo que abre.
- **Brújula de Alma:**
  - Por ahora se tiene siempre (`DungeonState.has_compass()`), hasta que esté la escena en la que Simón la regala.
  - En el mapa marca los cofres sin abrir, la llave grande y el élite, también en salas sin visitar.
  - Tintinea (moneda aguda) al entrar a una sala con una pared agrietada, un muro falso o un cofre escondido sin descubrir, o con la etiqueta `secreto`.
- **Mapa automático:**
  - Muestra las salas visitadas, las puertas (las cerradas con su color) y los cofres abiertos.
  - Los muros falsos y las paredes agrietadas no aparecen hasta abrirlos.
  - El botón "Mapa" está arriba, al lado de Bolsa, y solo se ve en la mazmorra. El mapa pausa el juego.
- **Luz:**
  - Receta `data/rooms/zona1/recetas/galerias.json`: ambiente ámbar `#f4d2a2` × 1,3, con un brillo mayor al 60% (lo controla el test), y dos antorchas por celda.
  - Los topes y bordes de pared pasaron a marrones cálidos (los de antes eran violetas).
  - Un solo `CanvasModulate` para todo el piso (`Room.own_ambient`).
- **El portal del piso de prueba** (sala del tesoro) está abierto desde el principio y lleva a la aldea.
- **Las plantillas del piso de prueba** las genera `tools/mapas/plantillas_prueba.js`. Las de los pisos de verdad se van a hacer a mano.
- **Palanca nueva** (verbo "Tirar"): abre las rejas de puzzle de su mismo color de gema.
- **Menú de pruebas:** los botones van de a dos por fila para que entren.
- **Versión:** `project.godot` decía 0.5.0 desde hace varios hitos; pasa a 0.8.0.

### Ajuste después del M1: puertas enteras de cada lado (2026-12-02)

- Antes, las puertas de los costados mostraban a cada sala su mitad, y desde la sala de arriba solo se veía el canto. Como la cámara no pasa del borde de la sala, se veían partidas en el borde de la pantalla.
- Ahora **cada sala dibuja su puerta entera en su propia pared**; al cruzar, se sale por una y se entra por la otra. Las dos comparten el estado (abierta, cerrada, animación).
  - **Costados:** en la columna de pared de cada sala, un dintel y un umbral de piedra que asoman 5 px al piso, la sombra del hueco y la hoja de pie (20 × 64 px) con el candado, la gema o la manija derechos.
  - **Arriba y abajo:** la sala de abajo ve el frente en sus tres filas de cara (como antes). La de arriba ve la puerta entera, más baja (64 × 32), en su fila de pared de abajo, con sus jambas.
  - Las grietas, el escombro y lo bloqueado (pozo, oscuridad, agua) también van una vez por sala.
- Capturas de cada lado en `docs/capturas-mazmorra/puertas/` (`tools/capturas_puertas.gd`).

Para después (M2 en adelante):

- Bombas o barril para la pared agrietada, tres golpes para el muro falso e ítems para lo bloqueado.
- Placas, bloques y antorchas.
- Mapa de la zona y pestaña por zona.
- Escalera de subida y descanso con fuente.
- Pisos 1 a 5 de verdad, élites y que la mazmorra nueva reemplace a los pisos de una sala.

## Hito M2: puzzles y combate de sala (v0.9.0, 2026-12-02)

Qué hay (mazmorra-zona1.md §6), todo probado en el piso de prueba: debajo de la entrada, una galería con una sala por puzzle.

- **Oleadas** (`oleadas` en el JSON del piso): la primera son las letras del plano y las siguientes salen en los lugares marcados con `2` y `3`. Entre una y otra hay un respiro de 0,5 s y 1,2 s de humo de aviso; las rejas siguen bajadas. Al terminar la última se levantan y aparece el cofre `"aparece": "limpia"`. Solo la primera vez: después la sala tiene la primera oleada y nada más.
- **Palancas** (`palancas`): cambian con un golpe de espada (ya no con "Tirar").
  - `fija`: queda tirada y abre su color para siempre.
  - `tiempo`: abre su color 8 s; ocho marcas en la base muestran lo que queda y suena un tic por segundo.
  - `alterna`: cada golpe cambia cuál de sus dos colores está abierto. Las palancas que alternan los mismos colores quedan iguales.
  - `"palanca": color` (M1) sigue valiendo como una fija.
- **Rejas de adentro** (letra R): una tira horizontal se ve de frente y una vertical de costado. El color sale de `rejas` en orden de lectura.
- **Los colores son por sala:** una palanca o un puzzle abre las rejas de su color en las puertas de su sala y en sus rejas de adentro. Así dos salas pueden usar el mismo color.
- **Una reja que se cierra con el jugador en el hueco** espera a que salga.
- **Placas** (Q): las aprieta el jugador, un bloque, un barril o un enemigo que camina (los murciélagos vuelan y no). Se hunden 2 px con un clic. `placas_abren` abre un color mientras están todas apretadas.
- **Sala resuelta:** se cumple todo lo que tiene (todas las placas, todas las antorchas y el ojo con luz). Queda guardada (`resuelta:<sala>`), abre `abre` para siempre y hace aparecer los cofres `"aparece": "resuelta"`. Mientras no está resuelta, al entrar se reinicia: bloques, barriles y antorchas vuelven a su lugar. Los barriles que explotaron vuelven siempre.
- **Bloques** (K liviano, H pesado; N barril común): caminar contra uno 0,4 s, alineado con su cara, lo corre un tile en 0,18 s. No entra en paredes, columnas, pozos, rejas, otras piezas, decoración ni donde haya alguien. El pesado tiembla y avisa que no se mueve. La losa es de LPC Revised (OGA-BY); el pesado es la misma, más oscura y con zunchos de hierro.
- **Fuego:**
  - el brasero (F) prende la espada 4 s al tocarlo o pegarle;
  - las antorchas (A) se prenden con un golpe de la espada en llamas o con una explosión a 72 px;
  - `apagan`: cada una se apaga a los N s si la sala no está resuelta;
  - `orden`: cada antorcha lleva un símbolo grabado (círculo, triángulo, cuadrado) y la pared de arriba muestra la secuencia en tiza. Fuera de orden, o si una se apaga, se apagan todas.
  - El fuego es la fogata de LPC Revised; el cuenco y el pedestal son por código. La espada en llamas suma brasas, una luz naranja y la estela naranja, y titila en el último segundo.
- **Caminos con luz:**
  - el rayo (Y) baja del techo como una columna con motas de polvo y sale hacia `rayo`;
  - los cristales (G) se giran con un golpe, de "/" a "\";
  - el ojo de piedra (V) se abre y brilla;
  - sobre los pozos (U) aparecen puentes de luz donde pasa el rayo, y solo ahí se puede cruzar;
  - el rayo lo frenan las paredes, las columnas, los bloques, el fuego y las rejas cerradas;
  - todo se dibuja por código, con luz aditiva.
- **Barril explosivo** (Z): un golpe prende la mecha. Titila 2 s, cada vez más rápido y con un tic, y explota con la hoja "Explosion 7" (CC0), un destello y sacudida de cámara.
  - En 56 px: 60 de daño a los enemigos, 8 al jugador, y prende los otros barriles a 0,15 s.
  - Rompe las paredes agrietadas a 40 px del hueco (quedan rotas para siempre) y prende antorchas.
  - Se puede empujar mientras no esté prendido.
- **Muro falso:** cada golpe suena hueco, hace temblar la pared, agranda una rajadura y tira polvo. Al tercero se cae (guardado). A la pared agrietada la espada solo le saca un poco de polvo.
- **Golpes a objetos:** todo lo que se golpea sin ser enemigo está en el grupo `golpeables` (`hit_point_for`, `sword_hit`). El jugador lo prueba en cada corte con el mismo alcance y arco que a los enemigos. Cada pieza ignora un segundo golpe en 0,3 s, así un corte doble no la cambia dos veces.
- **Valores:** en `data/puzzles.json`.
- **Sonidos:** del pack "75 CC0 breaking / falling / hit sfx" (clic, palanca, empuje, hueco, derrumbe, explosión, cristal, fuego).
- **Las salas de prueba** las genera `tools/mapas/plantillas_prueba.js`. Las plantillas de prueba no llevan barriles ni cajas sueltas, para que no tapen los puzzles.
- **Puertas enteras de cada lado** (ajuste del M1, arriba).
- **Test y capturas:**
  - `tests/puzzles_test.gd`: 75 comprobaciones.
  - Capturas en `docs/capturas-mazmorra/m2/` (`tools/capturas_puzzles.gd`).
- **Versión 0.9.0.**

Para después (M3 en adelante):

- El segundo esqueleto que aparece al prender la segunda antorcha (sala 5 del piso 1) y la palanca de reinicio (sala 9).
- Pisos 1 a 5 de verdad con estas piezas. Las salas de prueba quedan en el piso de prueba.

## Hito M3: el piso 1, Las Galerías (v0.10.0, 2026-12-02)

Qué hay (mazmorra-zona1.md §11):

- **El piso:** `data/rooms/zona1/piso1.json`, lugar `zona1_piso1`.
  - Las doce salas del mapa del diseño, con sus puertas, llaves y puzzles, más dos nichos detrás de paredes agrietadas: el de la sala 6, con la llave de sobra, y el de la 9, que queda para las bombas.
  - Las plantillas (`g1_*`) las genera `tools/mapas/plantillas_piso1.js`, con las marcas puestas a mano sala por sala.
- **Entrada:** la boca de la mazmorra baja al piso 1 nuevo.
  - `Main._descend(n)` usa `zona1_pisoN` si existe; si no, el piso viejo de una sala. Así los pisos 2 a 5 siguen siendo los de antes hasta su hito.
  - El piso 1 viejo (`piso1`) queda para los tests que lo usan como sala de pelea.
- **Escalera de subida** (letra `^`, en la entrada): vuelve a pie a la boca de la mazmorra y guarda el oro de la bajada (`Main._walk_home`). Por ahora usa el dibujo de la escalera de bajada.
- **Descanso:** la fuente (`$`, la de la plaza, de LPC Revised) cura toda la vida una vez por entrada al piso. La escalera (X) baja al piso 2 viejo.
- **Capitán Esqueleto** (`CaptainSkeleton`, letra W, "capitan" en `data/enemies.json`): deriva del Rey Esqueleto, 1,4 veces más grande, con aura roja y una luz roja.
  - El escudo frena los golpes de frente: en 110°, 15% del daño y sin retroceso.
  - Usa el tajo y la embestida (aviso de 0,8 s), pero no el golpe al piso.
  - Si la embestida choca contra una columna o una pared, queda aturdido 2 s (con estrellitas) y recibe el doble de daño.
  - A media vida llama a dos esqueletos, con humo de aviso.
  - Su barra aparece al entrar a su sala, con su nombre.
  - **Falta el dibujo del escudo:** los escudos del generador hay que filtrarlos por licencia (assets-faltantes.md).
- **Piezas nuevas de puzzle:**
  - reja chica con cerrojo (`rejas: [{gema, cerrojo: true}]`), que se abre con una llave chica: el cofre extra de la encrucijada;
  - `placas_fijas`: una vez todas apretadas, lo que abren queda abierto hasta reiniciar la sala (sala 9: hay que bajarse de la placa para ir a buscar el fuego);
  - emboscada al prender N antorchas (`emboscada`), que sale en los lugares `2` con humo;
  - palanca de reinicio (`modo: reinicio`, con una flecha circular).
- **El pozo de la sala 2** es una saliente con un cofre que no se alcanza (promesa del gancho). Su contenido (`bolsa_bombas`) todavía no hace nada.
- **Los cofres de oro** del piso suman al oro de la bajada, como las monedas.
- **cycle_test:** la entrada ahora lleva al piso 1 nuevo; el resto del ciclo sigue por los pisos de una sala. El recorrido del piso nuevo lo prueba `floor1_test`.
- **Test y capturas:**
  - `tests/floor1_test.gd`: 33 comprobaciones.
  - Capturas en `docs/capturas-mazmorra/m3/` (`tools/capturas_piso1.gd`).

Para después:

- El escudo del Capitán.
- La sala del eco: quedarse quieto 20 s cambia la música a caja de música, y salen burbujas.
- La antorcha con la llama inclinada (pista del muro falso de la sala 7), el cartel de controles y los dibujos de la entrada, la fuente seca de la encrucijada y el altar de bendiciones del descanso.
- La pieza de equipo del botín del élite.
- Los pisos 2 a 5 de salas.
