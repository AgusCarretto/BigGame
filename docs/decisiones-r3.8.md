# Decisiones R3.8

Pedido del 2026-12-16, en tres sub-hitos:
- **R3.8a:** errores e interfaz.
- **R3.8b:** mundo.
- **R3.8c:** historia en la mazmorra.

Cada uno se cierra con estas decisiones, `docs/estado.md`, la suite completa, commit, push, itch y capturas a tamaño de celular (2340×1080) en `docs/capturas-r3/r3-8/<a|b|c>/` (`tools/capturas_r3_8.gd -- <a|b|c>`). No se tocó `.claude/settings.json` ni la regla del oro de la aldea.

## R3.8a, errores e interfaz (v0.19.4)

### 1. Nada se usa a través de una reja, pared o desnivel

- **Causa:** `Interaction` elegía lo más cercano dentro de su alcance, sin mirar qué había en el medio. El cofre enrejado de la encrucijada (piso 1) estaba pegado a la pared lateral del nicho, y desde la sala de al lado entraba en el alcance.
- **Arreglo, en dos partes:**
  - **Línea de vista:** capa nueva `Interaction.SIGHT_LAYER` (8), que tienen las paredes de la sala, las rejas de adentro, las puertas, los pozos y los barrancos de la aldea. `Interaction.in_sight` tira un rayo del jugador al objeto (frena 6 px antes y no cuenta los cuerpos del propio objeto).
  - **Nichos cerrados:** los nichos de la encrucijada y de la llave grande tenían un hueco al costado (`P` en la plantilla). Ahora es pared (`tools/mapas/plantillas_piso1.js`), así que solo se llega por la reja.
- **Revisión de todos los cofres y objetos:** `tests/sight_test.gd` recorre los pisos 1 a 5.
  - Cada objeto se puede usar desde algún lugar al que llega el jugador.
  - Ningún cofre se abre a través de una reja cerrada ni de un pozo.
  - El cofre de la encrucijada no se abre desde el costado (ni hay foco), y con la reja abierta sí.
- **En la aldea**, el "desnivel" es el barranco (`CliffWall`). Las paredes de las casas y los muebles de los interiores no cortan la vista, a propósito: los mostradores se usan por encima.

### 2. Daño, Defensa, Velocidad y Suerte reales

- **Causa del "+0":** el punto sí se aplicaba, pero se perdía al redondear. Con 1 de Fuerza, el primer tajo hace 10 × 1,03 = 10,3, que se redondeaba a 10. Hasta varios puntos, la Fuerza casi nunca cambiaba un golpe.
- **Arreglo:** el jugador guarda el resto de cada golpe y lo suma al siguiente (`Player.deal_damage`). En promedio, el daño es exacto: diez tajos de 10,3 hacen 103. El simulador de dificultad usa el daño sin redondear (`strike_damage_raw`).
- **Equipo:** muestra el total real, por tajo. Por ejemplo, Daño 10,3, con coma decimal en español (`Attributes.num`). Al tocar un dato aparece su desglose abajo, en dos renglones:
  - Daño: arma + Fuerza (en %).
  - Defensa: lo que resta la coraza.
  - Velocidad: base + Agilidad.
  - Suerte: crítico y botín.
- **Arma:** la tarjeta del arma dice "Daño N", el daño de un tajo con esa arma. Ya no dice "+N" suelto.

### 3. Lo que no se consiguió

- En Herramientas, Accesorio y Colección (peces, trofeos y jefes), lo que falta es un "?". No tiene silueta, nombre ni descripción.
- Al tocarlo: "Todavía no lo descubriste".
- Si la ranura está vacía pero el jugador tiene algo para ponerse, se muestra apagado y con la pista de cómo equiparlo.
- Los pedazos de corazón pasaron a la fila de Corazones de Equipo, con su dibujo.
- Las filas de jefes siguen diciendo "Piso N": es el lugar, no una descripción.

### 4. Diario

- Sin el mapa, que ya tiene su pestaña.
- Arriba, el objetivo ("Ahora:"). Abajo, a la izquierda las misiones y a la derecha **Notas**, vacía hasta R3.8c.
- Las marcas de misión del mapa se ven en la pestaña Mapa (`JournalPage.quest_marks`).

### 5. HUD

- Corazones, nivel, oro y hora van dentro de un mismo marco, con borde de 1 px.
- La hora va a la derecha de la fila del oro (`Hud.clock_rect`). El ancho del marco sale de la fila más larga (`row_widths`), así que entran los 20 corazones.
- Probado en la aldea y en la mazmorra, con 5 y con 20 corazones.

### 6. FPS

- Ya estaba apagado por defecto y con su opción en Opciones (`show_fps`).
- Lo que faltaba: el contador se dibujaba encima del menú. Ahora tiene su propia capa (6), debajo de los menús (8 o más).

### 7. Globos de diálogo

- El globo se acomoda dentro de la pantalla, con 4 px de margen (`SpeechBubble.fit_on_screen`).
- Si tapa el HUD, el "Ahora:" o los botones de arriba, prueba debajo, a la derecha o a la izquierda de lo que tapa, y elige el lugar libre más cercano.

### 8. Herrería

- **Fila de costos:**
  - Una celda por material, más la del oro. Cada celda lleva ícono, nombre y "tenés/necesitás". El número va en rojo solo si falta.
  - Las celdas van en una grilla centrada, de hasta 3 columnas y con la misma altura.
  - Cada columna crece hasta el nombre más largo, así que "Placa del Juramento" no se corta.
- **Qué cambia, antes de pagar:**
  - Espada: "Cada tajo pega 4 más: 10 → 14."
  - Coraza: "Resta 1/4 de corazón a cada golpe (la tuya: 0)."
- **La coraza no tiene niveles:** antes, +1 y +2 no daban nada (el cuarto llegaba recién cada 3 niveles), así que se cobraban mejoras vacías.
  - Ahora del Jubón se pasa directo a la Cota de Hueso, y de ahí a la Coraza Honda.
  - Se sacaron `herreria.armadura`, `sexto.armadura` y `cuarto_cada` de `data/progresion.json`.
  - `Progress.upgrade_cost` no cobra nada que no sume (`upgrade_gain`).
  - Los niveles de coraza de partidas viejas se ignoran. No hizo falta subir `PARTIDA_V`.
- **Costos alcanzables:** `tests/smith_costs_test.gd` suma el botín esperado de cada piso (enemigos, oleadas, oro medio, cofres comunes) y lo compara con el equipo que espera `data/dificultad.json` en cada piso.
  - Con los costos viejos no alcanzaba: la espada +1 y la Cota pedían 11 huesos al llegar al piso 2, y el piso 1 da uno por pasada.
  - Por eso se rebalancearon. Detalle en `docs/diseno/progresion.md`, "La herrería (R3.8a)".

| Mejora | Oro | Materiales |
|---|---|---|
| Espada +1 | 30 | 2 alas, 2 gelatinas |
| Espada +2 | 60 | 3 alas, 4 gelatinas |
| Espada +3 | 100 | 8 huesos, 2 alas |
| Espada +4 | 160 | 12 huesos, 4 alas, 4 gelatinas |
| Espada +5 | 240 | 16 huesos, 6 alas, 6 gelatinas |
| Cota de Hueso | 80 | Placa del Capitán, 1 hueso, 1 ala |
| Coraza Honda | 200 | Cristal de la Mina, Placa del Juramento, 4 gelatinas, 4 alas |

Lo que junta una pasada, en promedio:

| Piso | Oro | Huesos | Alas | Gelatina |
|---|---|---|---|---|
| 1 | 216 | 1 | 3 | 3 |
| 2 | 265 | 1 | 5 | 7 |
| 3 | 435 | 4 | 3 | 1 |
| 4 | 642 | 15 | 2 | 0 |
| 5 | 952 | 5 | 1 | 1 |

### Tests de R3.8a

- `r38a_ui_test` usa toques reales (`tests/touch_base.gd`, con `InputEventScreenTouch`). Prueba:
  - el FPS;
  - los datos y su desglose (que entra en la columna);
  - el "?";
  - el marco del HUD;
  - los globos;
  - la herrería: costos centrados, sin nombres cortados y dentro del panel.
- `sight_test` y `smith_costs_test`.
- `floor1_extras_test` esperaba que la bendición "vigor" sumara 25 de vida. Desde R3.7a suma un corazón (20). Fallaba solo cuando el altar la ofrecía, que es al azar.
- Se ajustaron los tests que miraban lo viejo:
  - `player_menu`
  - `fishing`
  - `quests`
  - `screens`
  - `inventory`
  - `gear`
  - `progression`
  - `speech_bubble`

## R3.8b, mundo (v0.19.5)

### 1. Puentes de la aldea

- **Causa:** el tablero del puente de la plaza se dibuja con un recorte de LPC cuyas tablas empiezan unos 11 px más abajo que el recorte (arriba están los postes). En la punta de arriba quedaba una franja de agua entre el camino y las tablas.
- **Arreglo:** un remate de piedra en cada punta (`BridgeEnd`, dibujado por código): dos hileras de piedras talladas con junta, luz de arriba a la izquierda y sombra sobre el tablero. Entra 12 px en la orilla y 5 px sobre las tablas, así que siempre apoya en tierra firme.
- **Los otros puentes:** el de troncos tenía el mismo problema en sus dos puntas (más leve). Lleva el mismo remate, de costado. No hay más puentes en la región.
- Capturas: `b/01` a `b/04`.

### 2. Paredes falsas y de bomba

- **Causa del "bloque marrón chato":** la puerta dibujaba la pared por su cuenta. Usaba un rectángulo del color del tope, sin ladrillo, sin el tinte de la receta y sin la luz 2D. En las paredes de los costados (que son topes) se notaba enseguida.
- **Arreglo:** ahora la pared la dibuja la sala.
  - Las celdas del hueco de un muro falso o de una pared agrietada cerrados quedan "selladas" (`Room.sealed`). La sala las pinta con su pared: mismo ladrillo, tinte, normales, tope, borde y sombra.
  - Al abrirse, `DungeonFloor._on_wall_opened` las devuelve (`Room.unseal`) y la sala se vuelve a pintar.
  - El choque sigue siendo el de la puerta.
- **Tres aspectos** (`"pared"` en la puerta del JSON del piso; por defecto, `"secreta"`):

| Aspecto | Dónde | Cómo se ve |
|---|---|---|
| `clara` | La primera obligatoria: piso 1, barriles → nicho de la llave. Enseña. | Grietas grandes de los dos lados y cascote al pie. |
| `visible` | Las otras obligatorias: piso 2, polvo → bloques (llave grande); piso 3, el atajo del cruce. | Una grieta discreta pero legible, sin cascote. |
| `secreta` | Las otras diez, incluida la del pedazo de corazón del piso 3. | Solo un detalle fuera de lugar (`WallDetail`), el mismo de los dos lados. |

- **Detalles de las secretas** (`WallDetail`): ladrillo corrido (asoma, con sombra), grieta fina (con borde claro, para que se lea sobre piedra oscura), musgo cortado en línea recta o una piedra de otro tono (más gris y fría).
  - Se elige por la semilla de la puerta, o con `"detalle"` en el JSON.
  - Se ajustaron con capturas (`b/*_cerca`): la primera versión era invisible sobre el ladrillo de los topes.
- **Sin latido:** se sacó el latido rojo de la pared del pedazo de corazón (R3.7a; `Door.set_beat` y la pista `"latido"` del piso 3).
- **Pistas que quedan:** la llama que se inclina hacia un muro falso y el hilo de polvo de la gruta. Son detalles del lugar, no íconos ni brillos.
- **Señuelos:** unos pocos detalles iguales en paredes macizas (`DungeonFloor._wall_decoys`, `"pared": {"senuelos": 0.6}` en `data/puzzles.json`, por sala en promedio). Van sorteados con la semilla del piso, lejos de puertas, antorchas y decoración. Quedan entre 5 y 12 por piso. Así, un detalle no es siempre un secreto.
- **Nada delata un secreto sin descubrir:**
  - **Botón de acción:** las paredes nunca fueron "usables" (se golpean); no cambia.
  - **Mapa:** ya no las mostraba hasta abrirlas.
  - **Brújula:** ya no tintinea por ellas (`has_secret` no las cuenta). Además, no marca cofres ni élite en salas a las que solo se llega por una pared secreta cerrada (`DungeonFloor.hidden_rooms`). Antes, la marca de un cofre dibujaba el contorno de la sala escondida.
- **Golpes:**
  - **Muro falso o pared agrietada:** suenan huecos (`hollow`), sueltan polvo y tiemblan. La agrietada no se rompe con la espada: hace falta una explosión.
  - **Pared maciza:** chispa chica y un "clinc" seco (`Player.wall_struck`, `Main._on_wall_struck`; el yunque agudo). Antes era el silbido de un corte al aire.
  - **Sin sonido** se distinguen igual: polvo que cae contra chispas.
  - El rayo del golpe atraviesa también el cuerpo de la puerta: un muro falso al que la espada llega así recibe el golpe como golpeable, nunca suena macizo.
  - Fuera de la mazmorra, un golpe contra una pared sigue siendo un corte al aire.

### 3. Empujar piedras

- **Botón:** junto a una piedra (o un barril), el botón de acción dice "Empujar", con su ícono (una piedra con una flecha). La pesada también lo dice: al probar, se ve que no se mueve.
- **Cómo se empuja:**
  - Al apretar, el jugador se alinea con la cara de su lado en 0,12 s. Si la cara de su lado está tapada, prueba la del otro eje.
  - Mientras mantiene el botón, empuja de a un tile. La piedra y el jugador se mueven juntos en 0,5 s, suave (seno, en el paso de física, con interpolación).
  - Al soltar, termina el tile y para.
  - Valores en `data/puzzles.json` → `bloque`: `paso` 0,5 s, `alinear` 0,12 s, `forcejeo` 0,4 s y `alcance` 30 px.
- **Animación propia, en las cuatro direcciones:** la estocada (`thrust`) del generador LPC, con el cuerpo inclinado y los brazos adelante (cuadros 3 a 5), sin la espada.
  - Se agregó `thrust` a las animaciones de chico y chica (`seleccion.json`). Usa las mismas piezas, con el mismo crédito.
  - Toma la apariencia y la ropa del jugador, porque son las mismas capas con su paleta.
  - Es una animación "prestada" (`CharacterVisual.BORROWED`). Con la piedra andando, el ciclo corre; trabada, queda en la pose de hacer fuerza.
- **Polvo y sonido:**
  - Al arrastrar, un poco de polvo bajo sale de la base hacia atrás.
  - Suena el arrastre (`push`, con un poco de variación de tono).
- **Si no se puede mover:**
  - La piedra tiembla, suena un golpe seco (`hit` grave) y larga un poco de polvo.
  - El jugador queda un momento en la pose de hacer fuerza.
  - La pesada además avisa "Es demasiado pesada".
- **Empujar hacia abajo:**
  - El jugador se apoya detrás de la piedra, con las piernas tapadas por ella, como en los clásicos.
  - Mientras empuja, no choca con esa piedra (`add_collision_exception_with`). Al soltar, primero sale de encima en 0,08 s y después vuelve a chocar, para que no lo despegue de golpe.
  - El choque de la piedra bajó de 26 a 22 px de alto, igual que el dibujo.
- **Interrupciones:**
  - Mientras empuja, la piedra sigue en foco y el botón no se esconde bajo el dedo (`Interaction.refresh`).
  - El globito se esconde un rato (`Interactable.hide_bubble`).
  - Un golpe corta el empuje: el jugador queda donde está y la piedra termina su tile.
- **Al salir de la sala**, si el puzzle no está resuelto, la piedra vuelve a su lugar. Ya pasaba al volver a entrar (`RoomPuzzle.on_enter`), y el jugador no ve la diferencia.
- **Ninguna salida tapada:** un bloque ya no entra a la celda pegada a una puerta (`RoomPuzzle.door_front`, incluidas las paredes secretas). Sin esto, el modelo encontró que en el piso de prueba se podían apilar barriles contra la única puerta.
- **Se sacó el empuje viejo** (caminar contra el bloque 0,4 s). `_slide` queda para los tests y las capturas que corren un bloque solo.

### 4. Esqueletos colgados

- El de decoración (`colgado`) llegaba con los pies hasta el piso, a la altura de un enemigo.
- Ahora está roto, sin piernas (el recorte llega a 40 px y deja costillas y cadera). Es más oscuro (0,4) y va 8 px más arriba, pegado a la pared (`Room._hang_broken`).
- No se puso en las columnas de las lecturas de R3.8c (`Room.lore_columns`).

### Tests de R3.8b

- `r38b_world_test` usa toques de verdad. Revisa:
  - los remates de los puentes, apoyados en tierra;
  - las trece paredes de los cinco pisos: selladas, aspecto y detalles, sin latido;
  - que la brújula no tintinee ni marque detrás de una pared secreta;
  - los señuelos;
  - la bomba, que abre y despinta;
  - los golpes contra el muro falso y la pared maciza, con el botón de ataque;
  - los colgados.
- `puzzles_test` empuja con el dedo sobre el botón "Empujar":
  - un tile;
  - tres seguidos manteniendo;
  - la pesada, que no se mueve y suelta al jugador;
  - el reinicio de la sala.
- `push_stuck_test` revisa las 12 salas con bloques de la zona 1 y del piso de prueba. Recorre en un modelo de grilla todos los estados alcanzables: hasta 9.453 en una sala, unos 10 s en total. Comprueba que el jugador siempre llega a una puerta.
  - Los barriles explosivos quedan afuera del modelo: siempre se pueden volar, y sin ellos hay más lugar, así que se revisa de más.
- `dungeon_test`: la brújula ya no tintinea en la sala del muro falso.

### Preguntas que quedan

- ¿Más tipos de detalle (una piedra con una marca de herramienta, una junta sin mortero)? Con cuatro alcanza para trece paredes, pero los señuelos repiten.

## R3.8c, la historia en la mazmorra (v0.19.6)

Hilo de la zona 1: "los Diez eran once". Cada piso suma un indicio y ninguno da la respuesta. Trece lecturas en `data/lecturas.json` (piso, sala, columna, tipo, si va en el camino o escondida, y la pared que delata, si delata alguna), con dos voces: las **inscripciones** de los fundadores (talladas en placa de piedra) y las **notas** de alguien que bajó después (papel clavado). Además está el **rayado** de Leo.

### Qué hay en cada piso

| Piso | Camino principal | Escondida |
|---|---|---|
| 1 | La lista de diez nombres con un renglón raspado (sala de las babas) y, al lado, el rayado de Leo | Once rayas de contar gente; alguien quiso borrar la última (sala del eco; cambiada en el ajuste) |
| 2 | Once raciones para diez (charcos); la nota de la pared hueca (murciélagos, **pista del muro falso oeste**) | Diez platos en ronda con un hueco para uno más (hongal; cambiada en el ajuste) |
| 3 | La tabla de turnos: once rayas por día, la última sin inicial (cruce); la nota del polvorín (**pista de la pared agrietada este**) | Once ganchos, el último a la altura de un chico (coronada) |
| 4 | Once nichos dibujados, "Para cuando terminemos", el último más chico y en blanco (pasillo) | Las velas: una por nombre y una más (nicho) |
| 5 | El juramento con las manos: once, la última chica (entrada) | La última nota: "que alguien le pregunte al viejo del libro por qué dice diez" (firma) |

### Decisiones

- **Se leen con el botón de acción** (verbo Leer), desde el piso de abajo de la pared norte. Con enemigos vivos en la sala el globito no aparece y el toque no hace nada (no hay cartel de "ahora no": la pelea ya lo dice).
- **Arte propio por código** (`LoreSpot`): placa de piedra con renglones tallados, papel con clavo rojo y rayado de tiza. Del tamaño de una baldosa, en la fila de abajo de la pared, para que se distinga en el celular. La sala no pone decoración, antorchas ni detalles de señuelo a una columna de una lectura (`Room.lore_columns`, también en las esquinas).
- **El cuadro de diálogo** sin retrato usa todo el ancho, y con 3 renglones crece para arriba (`DialogBox._fit`): antes el tercer renglón quedaba debajo de "Seguir" (también pasaba con otros textos largos).
- **Diario > Notas:** por piso, un lugar por lectura; lo leído con su ícono (se toca y se relee entero, con título y tipo), lo que falta con "?". Cuenta "N de 13". Sin nada leído, el texto de antes ("todavía no hay notas"). Se guarda en `Progress.lore` (clave `lecturas`; no se pierde al morir). El formato no se rompe: la partida sigue en la versión de antes.
- **Elías:** con la zona 1 terminada (`story.rey` 3) y las trece leídas, la próxima vez que se le habla se le cuenta lo leído y contesta una vez (`story.once`). Desde el último ajuste (v0.19.8) no lo acepta: "¿Once? No. El libro dice diez…" (abajo). No sabe más que eso, ni lo explica. Amparo no aparece (no puede hablar).
- **Los nombres de los Diez** se muestran (Aurelio, Osorio, Hiedra, Tadeo, Nerea, Ciro, Benigna, Vidal, Gualterio y Brasa). No se dice cuál fue jefe ni qué hizo cada uno.
- **Las tumbas del piso 4 son nichos dibujados**, "para cuando terminemos": ningún fundador está enterrado ahí (no se contradice dónde murieron) y no repite la piedra sin nombre de Alma.
- **Leo solo aparece en el piso 1:** a los 7 años llegó a la segunda sala, y su cuaderno es "para cuando baje yo". Su rayado pregunta lo que pregunta un chico.
- **El de las notas no tiene nombre** ("con letra apurada"). Desde el último ajuste (v0.19.8) es canon que es el aventurero de las botas (abajo).
- **La pared que delata cada nota es de verdad:** la nota del piso 2 está en la sala del muro falso oeste y la del piso 3 en la del polvorín, con la pared agrietada al este. Lo controla `lore_test`.
- Se evitó todo lo que acerque el secreto de Simón (ninguna lectura habla de quedarse, de volver ni del pozo).

### Preguntas que quedan (para decidir)

- ~~¿Quién raspó el undécimo renglón de la lista, y por qué?~~ Decidido en el ajuste (abajo).
- ~~¿Quién es el de las notas?~~ Decidido en el último ajuste: el aventurero que le enseñó a Ramiro.
- ~~¿Las lecturas de la zona 2 siguen el mismo hilo o abren otro?~~ Decidido en el ajuste: siguen el hilo con otra pregunta.

### Tests de R3.8c

- `lore_test` (nuevo, con toques de verdad): cada lectura en una pared maciza de su sala, sobre piso libre, sin decoración ni puerta al lado; una en el camino y una escondida por piso; las pistas apuntan a una pared secreta de verdad de ese lado; ningún texto pasa de 3 renglones ni queda debajo de "Seguir" (castellano e inglés); en pelea no se lee; el botón de acción abre y marca; Diario > Notas con "?" y relectura con el dedo; Elías solo con todo leído y el Rey vencido, una vez; guardado sin repetidas ni desconocidas.
- Capturas en `docs/capturas-r3/r3-8/c/` (`tools/capturas_r3_8.gd -- c`): cada lectura en su sala con un recorte al doble, el cuadro al leer, Notas, una nota abierta y Elías.

## Ajuste de R3.8 (v0.19.7)

Pedido del 2026-12-16, después de cerrar R3.8c. No se tocó `.claude/settings.json` ni la regla del oro de la aldea.

### 1. Que el once es un chico se descubre en el piso 3

Antes, dos lecturas de los pisos 1 y 2 ya lo daban a entender (la raya "cortita, como de alguien que no llegaba bien" y el "plato chico"). Ahora el primer indicio de que era un chico son los ganchos del piso 3 ("a la altura de un chico"); los pisos 1 y 2 solo dicen que había uno más.

| Lectura | Texto nuevo (ES) |
|---|---|
| Piso 1, "Once rayas" (`LORE_P1_LINES`) | Once rayas talladas en la roca, de las que se hacen para contar gente. Alguien quiso borrar la última, pero estaba tallada muy hondo. |
| Piso 2, "Los platos" (`LORE_P2_PLATES`) | Tallado sobre el charco: diez platos en ronda alrededor de un fuego, cada uno con su marca. Entre dos de ellos queda un hueco, justo para uno más. |

- Los demás textos quedan igual.
- El dibujo no cambia: la placa (`LoreSpot._plaque`) es la misma para todas las inscripciones, con renglones tallados, y no mostraba la raya corta ni el plato chico.
- Entran en el cuadro (2 y 3 renglones, también en inglés; `lore_test`). Capturas: `docs/capturas-r3/r3-8/d/` (`tools/capturas_r3_8.gd -- d`).

### 2. Historia: quién raspó el renglón y cómo sigue el hilo

- **El undécimo renglón de la lista lo raspó uno de los Diez, por culpa.** Cuál de ellos queda sin definir. Abierto: si las rayas del piso 1 ("alguien quiso borrar la última") las quiso borrar el mismo.
- **La zona 2 sigue el hilo con otra pregunta: cómo se llamaba el once.**
- **Regla (del usuario):** la historia se reparte entre las zonas; lo que se encuentra la va alimentando, pero no todo en una zona. Cada zona suma una pieza y deja una pregunta. La zona 1 deja: eran once, uno era un chico (piso 3) y alguien lo borró.

### 3. Contador de FPS

- Ya estaba apagado por defecto (`Settings.show_fps = false`; nunca estuvo prendido de fábrica) y se prende en Opciones ("Mostrar FPS"). Queda guardado en las opciones: si alguna vez se prendió en esa PC o ese navegador, sigue prendido hasta apagarlo.
- `r38a_ui_test` ahora también comprueba que una configuración nueva arranca sin FPS.

### 4. Las piedras vuelven a su lugar

- **Pasa, sin arreglo.** `RoomPuzzle.on_enter` vuelve a armar una sala sin resolver al entrar. Antes de volver no se ve la sala que quedó atrás, así que para el jugador es lo mismo.
- **Test nuevo, `block_reset_test`:** en las ocho salas con piedras o barriles que se empujan de los pisos 1 a 5 (el piso 4 no tiene):
  - corre cada uno un tile, sin resolver el puzzle;
  - sale de la sala, caminando por una puerta abierta cuando hay una (en 4 de las 8) o a la sala de al lado;
  - vuelve y comprueba que todos están en su lugar de salida.
  - También se va del piso y vuelve a bajar.
- En la sala "rayo" del piso 5, correr la piedra un tile ya resuelve el puzzle (el bloque corta el rayo): ahí no se reinicia, como corresponde.
- `puzzles_test` ya lo probaba en la sala de bloques del piso de prueba.

## Último ajuste de textos de la zona 1 (v0.19.8)

Pedido del 2026-12-16. No se tocó `.claude/settings.json` ni la regla del oro de la aldea.

### 1. Canon del aventurero

- Las notas de "letra apurada" (pisos 2 a 5) y la de la mochila del Gusano son del **aventurero que le enseñó a Ramiro**. Perdió la mochila escapando del Gusano, volvió en otra bajada, dejó la nota y siguió hasta el piso 5. Qué fue de él queda abierto.
- **Las notas no son de Alma.**
- Anotado en `docs/diseno/historia.md` §11.7b.

### 2. La nota de la mochila, clavada en la pared

- **Texto** (`DASH_SCENE_1` y `DASH_SCENE_2`): la escena dice dónde está la mochila y que la nota está clavada al lado, con letra apurada; la nota empieza con "Esa mochila es mía." y sigue igual (el tono y lo que enseña del dash).
- **Escena:** en la sala del Gusano (`"mochila": 29` en `piso3.json`), la mochila aparece al pie de la pared norte y la nota en la pared, una columna a la derecha (`DungeonFloor.pack_spot`; la nota es un `LoreSpot` que no se lee aparte, `readable = false`). Esas columnas quedan libres de decoración (`_lore_columns`). Durante la escena la cámara las mira (`camera.focus`) y al terminar vuelve al jugador.
- Fuera de esa sala (los tests en la plaza), la mochila sigue apareciendo donde cae el enemigo, sin nota.
- La mochila lleva unos cascotes dibujados alrededor ("entre las piedras que dejó el gusano"); con la luz 2D, la mochila y la nota usan la normal plana (sin ella, la antorcha quemaba la mochila a naranja).

### 3. Elías no lo acepta

- Con todo leído y el Rey vencido: la narración de antes, después "¿Once? No. El libro dice diez, y lo leí mil veces. La piedra vieja engaña." y la narración nueva "Apoya la mano en la tapa del libro. No lo abre." (`ELIAS_ELEVEN_HAND`).
- "Uno cuenta lo que le enseñaron a contar." queda como candidata para la escena de la página arrancada (`historia.md` §10). La escena entera, en `historia.md` §11.12.

### 4. Los platos

- "Tallado en la pared, entre los hongos" (EN: "Carved on the wall, among the mushrooms"): en la sala de los platos no hay charco.

### 5. Arreglo: el cuadro de diálogo de 3 renglones

- **Lo que pasaba:** si se tocaba "Seguir" antes de que el texto terminara de aparecer, el cuadro siguiente se medía con el texto a medio aparecer (el renglón se cuenta con lo que se ve). Uno de 3 renglones no crecía y el tercero quedaba a la altura del botón. Venía de R3.8c (`DialogBox._fit`).
- **Arreglo:** `DialogBox.open` mide con el texto entero.
- Lo encontró la captura de la nota en inglés. `lore_test` lo reproduce (fallaba sin el arreglo).

### Tests y capturas

- `dash_test`: los renglones de la escena en los dos idiomas; en la sala del Gusano, la mochila en el piso pegado a la pared norte, la nota en la pared al lado, sin decoración encima, que no se lee aparte, la cámara que las mira y que vuelve.
- `lore_test`: la narración de Elías y el cuadro que crece después de uno cerrado a medio aparecer.
- Capturas: `docs/capturas-r3/r3-8/e/` (`tools/capturas_r3_8.gd -- e`).
