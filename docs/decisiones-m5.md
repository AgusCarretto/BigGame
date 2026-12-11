# Decisiones del M5 (pisos 2 a 5)

## M5.1, piso 2: La Gruta de los Hongos (v0.13.0)

Diseño de base: `docs/diseno/mazmorra-zona1.md` §12 (piso 2) y §1 (reglas de los pisos). Capturas y pulido en `docs/capturas-pulido/mazmorra-piso2/`.

### El piso

- **Diez salas, una gruta secreta y dos nichos** (`data/rooms/zona1/piso2.json`, plantillas `g2_*` de `tools/mapas/plantillas_piso2.js`). Recorrido: entrada → placa de baba → murciélagos (llave A) → charcos (la sala del medio; atajo de un lado a la entrada) → cerrojo → polvo → muro falso → bloques (llave grande; atajo de un lado al apagón) → apagón (llave B; se puede hacer antes, desde los charcos) → cerrojo → combinación → puerta grande → la Reina → descanso.
- **Llaves justas:** dos chicas (las dan salas de pelea al limpiarlas) para dos cerrojos, y la grande detrás del único puzzle largo. `floor2_test` lo controla.
- **Cinco salas de pelea, no seis** (el diseño decía seis de diez): las dos salas que enseñan las mecánicas nuevas tienen que ser tranquilas (sin rejas de pelea). Para compensar, la combinación suma dos murciélagos y el nido.
- **Pasillo oscuro con farol: no va todavía.** El farol no existe; la penumbra fija (`"penumbra"` en la sala de los murciélagos) y el apagón cubren "zonas en penumbra". Queda anotado en `assets-faltantes.md`.
- **Sala L para el élite** (2 × 2 celdas, como pide §10 desde el piso 2). La cámara se mueve dentro de la sala.
- **Escalera al piso 3:** el descanso tiene la X; mientras no exista `zona1_piso3`, baja al piso 3 viejo de una sala (`Main.floor_place`).
- **Sin clones:** cada sala con su plantilla, su semilla de desgaste y su `identidad`.

### Mecánicas nuevas

- **Placa de baba (`q`):** losa verdosa con una gota grabada; solo la aprieta una baba. Una baba apoyada a menos de `placa.baba_atrae` px (20) se pega encima (`Slime.stick`) y tiembla; si muere, la placa se suelta. Pisarla el jugador avisa una vez por entrada ("Esta placa solo la aprieta una baba.").
- **Nido de babas (`o`):** mientras la sala no está resuelta y no queda ninguna baba viva, burbujea y larga otra cada `nido.cada` s (2,5). Así el puzzle nunca se traba. **La baba del nido no da oro ni experiencia** (letra interna `n`): si no, el nido sería una granja.
- **Muro falso con polvo:** `"pista": {"polvo": "oeste" | "este" | "norte"}` hace caer un hilo de polvo de la junta, con un montoncito al pie. En la gruta no hay llamas que se inclinen. La sala que lo enseña es un callejón sin salida: la única salida es el muro.
- **Penumbra y apagón:** `Room.set_light_level` oscurece piso y paredes con una capa negra (z −14) y baja las luces; los personajes, los avisos y las piezas quedan arriba de la sombra y se leen. El apagón (`"apagon": {cada, dura, nivel}`) solo corre con enemigos vivos y titila al volver.
- **Enseñar antes de exigir:** la placa de baba sola (placa de baba), el muro falso solo (polvo), y después juntos con lo del piso 1: placa de baba + bloque sobre placa con murciélagos (combinación).
- **Puzzle largo de bloques:** dos bloques y dos placas metidas entre estalagmitas; **8 empujones como mínimo**, comprobado por una búsqueda en `plantillas_piso2.js` (si cambia el plano y deja de pedir 8, el script falla) y por `floor2_test`, que empuja la solución con las reglas del juego (`RoomPuzzle._can_move`). Palanca de reinicio.

### La Baba Reina (élite)

- `QueenSlime` (letra `I`), 460 de vida, valores en `data/enemies.json` → `reina`.
- **Aviso de cada salto:** elipse roja en el piso donde va a caer, que se llena mientras se agacha y en el aire.
- **Salto grande (ataque especial):** cada 4 saltos (3 enojada). Tiembla y se pone roja 0,9 s, cae donde estaba el jugador; radio 58, onda en el piso (`DungeonFx.shockwave`), polvo y sacudida.
- **Se divide:** cada golpe fuerte (retroceso ≥ 120: el remate del combo) le arranca 2 babitas, hasta 4 vivas. Babitas: la baba al 0,65, 18 de vida, poco oro.
- **Enojo** a media vida: más rápida y salto grande más seguido; el aura pasa a rojiza.
- **Remate** como el del Capitán (`Main._queen_finale`): pausa, destello, sacudida, cámara lenta, revienta en gotas que quedan como charcos y la corona sale volando, rebota y destella (`GooBurst`), cartel "¡Baba Reina derrotada!", música de victoria. Las babitas que quedan se derriten con ella.
- **Botín:** cofre de equipo permanente con la **Hoja de la Reina** (arma, daño 16 +5 por nivel, tinte verde) y 90 de oro. No va a la bolsa. Vencida, no vuelve (`elite_beaten`).
- `BossBar` acepta cualquier `Enemy` (nombre según el tipo).

### Arte (todo propio, por código)

- Baba Reina: `tools/arte/baba.js --reina` dibuja la misma hoja al doble (no escalada), verde azulado y con corona.
- Hongos de pared, estalagmitas e ícono de la Hoja: `tools/arte/gruta.js`. Entran a la receta por `atlas_extra` (arte que no pasa por el importador).
- Hongos del piso: LR `mushrooms.png` (ya importado) con resplandor aditivo (`"brillo"` en la decoración).
- Provisorios anotados en `docs/diseno/assets-faltantes.md`: babitas escaladas a 0,65 (no entero), reflejo animado de los charcos, el esqueleto de la nota (easter egg del piso 2, no se hizo).

### Lo que no se tocó

- **"Ahora:" en el piso 2** sigue diciendo "Llegar al piso 3" (el objetivo general del juego abierto). Decidir con la historia si el piso 2 tiene una etapa propia ("Vencer a la Reina").
- `.claude/settings.json` y la regla del oro de la aldea: pendientes de tu decisión (`docs/estado.md`).

## M5.2, piso 3: Las Minas (v0.14.0)

Diseño de base: `docs/diseno/mazmorra-zona1.md` §12 (piso 3). Capturas y pulido en `docs/capturas-pulido/mazmorra-piso3/` (dos rondas, 25 defectos, FPS de 302 a 313).

### El piso

- **Trece salas, la guarida de la baba coronada y un nicho** (`data/rooms/zona1/piso3.json`, plantillas `g3_*` de `tools/mapas/plantillas_piso3.js`). El diseño pedía doce: se sumó el cruce de vías como sala del medio, con un atajo a la entrada por la pared rajada de la vía muerta.
- **Recorrido:**
  1. entrada → socavón (enseña el gusano, solo; llave A) → cruce (cerrojo);
  2. rama opcional: vagonetas (placa y placa de baba, reja verde) → pozo (cofre detrás del hueco: la promesa del gancho) → muro falso → coronada;
  3. antorchas (tres antorchas y emboscada de gusanos, reja amarilla) → emboscada (oleadas; **cofre de las bombas** al limpiarla);
  4. rocas (enseña la bomba, sin enemigos) → derrumbe (llave B) y vía muerta → polvorín (antorchas en islas, se prenden con bombas; llave grande) → puerta grande → el Gusano de Roca → descanso.
- **Enseñar antes de exigir:**
  - El gusano aparece solo en el socavón, sin apuro. Esa sala no entra al sorteo de enemigos (`"sin_sorteo": true`; `DungeonFloor.enemy_table`): antes, a veces el sorteo ponía un esqueleto en su lugar.
  - La bomba se enseña en una sala sin enemigos (las rocas tapan las dos salidas; la espada rebota y avisa una vez).
  - Después se combina todo: antorchas con bombas en el polvorín y gusanos en las emboscadas.
- **Las rocas tapan de verdad:** el script de plantillas busca un camino desde la entrada de cada sala y falla si las rocas no encierran lo que tienen que encerrar (`tapa`).
- **Volver a los pisos 1 y 2:** sus paredes agrietadas ya se abren con bombas (además de con barriles).
- **Rieles por sala** (`"rieles"` en el JSON del piso): `Room._build_rails` arma rectas, curvas, cruces, topes y la salida por las puertas.

### Bombas

- **Botón propio**, a la izquierda del de ataque, solo en la mazmorra y solo con la bolsa (teclas Q o B). No se mezcla con el de objeto (la poción): se usan en momentos distintos y el pulgar no tiene que elegir.
- Valores en `data/puzzles.json` → `bomba` y `data/combat.json` → `bomb`:
  - mecha de 1,5 s y radio de 48;
  - 45 de daño a enemigos y 6 al jugador;
  - prende antorchas, rompe rocas y paredes agrietadas y empuja;
  - hasta 2 vivas a la vez, con 0,5 s entre bombas.
- **No se pierden al morir.** Son herramienta, no botín: perderlas podía trabar un puzzle en la bajada siguiente.
- **Bolsa de 10.** En lo de Rosa, un paquete de 5 por 30 de oro (solo con la bolsa). Los cofres chicos dan 2 o 3, con un 30 % de chance, cuando ya tenés la bolsa. La **Bolsa grande** (+5) existe en el código pero todavía no está en ningún cofre: va en el piso 4 o 5.
- **El Capitán y la bomba:** la bomba lo aturde 3 s aunque tenga el escudo arriba.

### Gusanos de roca

- **Gusano chico** (`RockWorm`, letra `g`, 70 de vida):
  - Bajo tierra es intocable; un montículo con surco lo sigue.
  - Avisa con grietas rojas (0,75 s) y sale pegando en un radio de 20, empujando al jugador hacia afuera.
  - Muerde y se vuelve a hundir.
  - Una bomba lo saca aturdido 2 s, y aturdido recibe un 50 % más de daño.
- **El Gusano de Roca** (élite, `BigWorm`, letra `w`, 520 de vida):
  - Sale justo debajo del jugador.
  - Escupe un abanico de 3 piedras con aviso rojo donde caen (`RockShot`).
  - A media vida se enoja: aviso más corto, sale dos veces seguidas y llama a 2 gusanos chicos una vez.
  - Remate (`Main._worm_finale`): pausa, destello, se desarma en lajas y cristales (`RockBurst`), cámara lenta y cartel; los gusanos chicos que quedan mueren con él.
  - Botín: la **Coraza de Cristal** (armadura, defensa 10, +3 por nivel; cofre de equipo, fuera de la bolsa).

### La baba coronada

- Letra `c`, en la guarida secreta detrás del muro falso del pozo. No pelea: huye a saltos.
- Al vencerla suelta la corona (`GOT_SLIME_CROWN`), que queda en `Progress` como cosmético `corona_baba`. Con la corona ya ganada, no vuelve a aparecer.
- **Tamaño normal**, no gigante: la gracia es la corona y la persecución, y un tamaño escalado no entero se ve mal.

### Arte (todo propio, por código)

- `tools/arte/minas.js` dibuja:
  - la bomba, los faroles, los puntales y las piezas de la mina (vagonetas, vías con topes, curva y cruce, viga, carretilla, pico, mineral);
  - las rocas, los dos gusanos, el ícono de la coraza y el suelo de tierra (`suelo_mina.png`, ruido de valor sin costura).
- La receta `recetas/minas.json` usa la piedra de las galerías teñida (`"tinte"` nuevo en la pared) y `"lejos_de_botones"` en la decoración chica.
- Provisorios en `docs/diseno/assets-faltantes.md`: vasijas, material propio del gusano y sonido propio de la mecha.

### Lo que no se tocó

- **"Ahora:" en el piso 3** dice "Llegar al piso 4", como en el piso 2: decidirlo con la historia.
- `.claude/settings.json` y la regla del oro de la aldea siguen pendientes de tu decisión (`docs/estado.md`).

## M5.3, piso 4: El Osario (v0.15.0)

Diseño de base: `docs/diseno/mazmorra-zona1.md` §12 (piso 4) e `historia.md` §11.8 (la Encapuchada). Capturas en `docs/capturas-mazmorra/m5-3/`; pulido en `docs/capturas-pulido/mazmorra-piso4/` (dos rondas, 15 defectos, FPS de 273 a 285).

### El piso

- **Trece salas, el pozo de los deseos y un nicho** (`data/rooms/zona1/piso4.json`, plantillas `g4_*` de `tools/mapas/plantillas_piso4.js`). El diseño pedía once: se sumaron la capilla que enseña el arquero y la cripta de la bolsa grande.
- **Recorrido:**
  1. entrada → capilla del arquero (enseña el arquero, solo; llave A) → nave (la sala del medio);
  2. primer vitral al este (camino de luz con 1 cristal; reja azul) → galería de los arqueros (arqueros detrás de una reja que abre una palanca; llave B);
  3. rama opcional: la cripta de la bolsa, al este de los arqueros;
  4. cerrojo A al norte de la nave → sala de los nichos (oleadas de tres) → pasillo de las tumbas (largo, 2 × 1, con emboscadas) → cerrojo B → segundo vitral (2 cristales; reja verde);
  5. capilla de la Encapuchada → relicario (antorchas en el orden del mural; llave grande) → puerta grande → los Capitanes gemelos → descanso.
  6. Secretos: el pozo de los deseos (muro falso con la llama inclinada, al oeste del pasillo) y un osario escondido (pared agrietada de la nave, con bomba).
- **Seis salas de combate y tres de puzzle** (más pelea que puzzle, como pide el diseño).
- **Enseñar antes de exigir:**
  - el arquero aparece solo en su capilla, con dos columnas para cubrirse (`"sin_sorteo"`);
  - el camino de luz se enseña con un cristal antes de pedir dos.
  - Después se combina todo: arqueros con esqueletos y una palanca (piso 1), antorchas con bombas (piso 3) y el orden de las antorchas (M2).
- **Los rayos llegan:** el script de plantillas sigue el rayo con los cristales bien puestos y falla si no llega al ojo. También comprueba que la reja de los arqueros los encierre.
- **Nichos:** en las salas con `"nichos": true`, cada lugar de oleada pegado a la pared norte lleva un nicho de huesos encima (`DungeonFloor._build_niches`); de ahí salen los esqueletos.
- **Vitrales:** con `"vitral": true` en el puzzle, el rayo sale de un vitral roto en la pared, con un haz pálido hasta el piso (`DungeonFloor._build_window`).
- **Agua honda (aletas) y pasillo oscuro (farol): no van todavía.** Piden objetos que no existen y no eran baratos; quedan para cuando estén las aletas y el farol (`assets-faltantes.md`).

### La Bolsa grande de bombas (+5)

- En la **cripta de la bolsa**, un cofre único que aparece al resolver el puzzle:
  - tres antorchas en islas sobre una fosa, que se apagan solas a los 6 s;
  - dos están juntas, y una bomba en el medio prende las dos;
  - la tercera está lejos: hay que tirar dos bombas casi a la vez.
- Es opcional: el piso se termina sin ella.

### Vasijas (todos los pisos)

- **Letra `v`** en las plantillas, y además de 0 a 2 por sala, sorteadas contra las paredes:
  - nunca en salas con piezas de puzzle ni en la del élite;
  - nunca debajo de los botones táctiles.
- **Se rompen** con la espada, una explosión o una flecha. Quedan rotas hasta la próxima bajada (`Incursion`, como los cofres comunes).
- **Botín chico** (`data/economia.json` → `vasija`):
  - 1 a 4 de oro, más en los pisos hondos (65 %);
  - una bomba (15 %, solo con la bolsa);
  - una poción (4 %).
- Arte propio: `tools/arte/vasijas.js` (redonda, ánfora y jarra, con sus pedazos).

### El esqueleto arquero

- Letra `a` (`ArcherSkeleton`, 60 de vida). El arco es el normal del generador LPC (OGA-BY 3.0+); el recurvo y el largo son CC-BY-SA y no se usan.
- **Guarda distancia:** huye si te acercás a menos de 86 px y se acerca si no tiene tiro.
- **Aviso:** apunta 0,85 s, se tiñe de rojo y muestra una línea roja punteada. La puntería se fija 0,22 s antes de tirar, así se puede esquivar.
- **La flecha** (`Arrow`):
  - 200 px/s, 9 de daño;
  - el esquive la atraviesa;
  - la espada la parte;
  - pasa entre los barrotes de las rejas;
  - frena en paredes, rocas y columnas, y rompe vasijas.
- Un golpe le corta el aviso.

### Los Capitanes gemelos (élite)

- Letra `t` (`TwinCaptain`): dos Capitanes con escudo (300 de vida cada uno, sin refuerzos), en una sala grande con cinco columnas.
- **Se turnan para embestir.** El del turno lleva un rombo rojo sobre la cabeza.
  - Cuando le toca, retrocede para tomar carrera y embiste.
  - Al terminar (o al quedar aturdido contra una columna) le pasa el turno al otro, que espera 2,2 s.
  - El que no tiene el turno solo tira tajos de cerca.
  - Así el jugador siempre sabe de quién cuidarse.
- Si lleva más de 2 s sin lograr distancia (arrinconado), embiste de más cerca.
- **Cae uno:** se desarma con una pausa corta y el otro se enoja ("¡El otro gemelo se enfurece!"). Embiste más seguido y es más rápido.
- **Caen los dos:** el remate del Capitán con el cartel "¡Capitanes Gemelos derrotados!".
- **Una barra para los dos** (`BossBar.bind_group`).
- Botín: la **Hoja Gemela** (arma, daño 22, +5 por nivel; mejor que la Hoja de la Reina).

### La Encapuchada

- Letra `h` (`HoodedFigure`), en la capilla anterior a la llave grande (historia.md §11.8).
- De espaldas al fondo. Al acercarte a 96 px se da vuelta y levanta la mano, con la luz pálida del sello. Entonces:
  - bajan todas las rejas de la sala, también la de puzzle por la que entraste (`DungeonFloor._hooded_ambush`);
  - salen esqueletos de los nichos, en dos oleadas de tres;
  - ella se desvanece en jirones oscuros.
- Vuelve mientras la sala no se limpie.
- **Sin voz ni texto en la mazmorra:** el diseño la quiere muda. Que levante la mano y desaparezca ya dice "pista falsa"; un texto adelantaría demasiado.
- **Simón lo comenta al volver**, una sola vez y con sus dos frases de §11.8: `Progress.story["encapuchada"]` pasa de 1 (vista) a 2 (contada).
- Arte propio: capa verde muy oscura, capucha sin cara y un cordón pálido. Nada de violeta: es la zona 1.

### El pozo de los deseos

- Letra `d` (`WishingWell`), en una capilla secreta. Cada toque tira 1 moneda de lo que llevás.
- A las 5 monedas, el agua brilla. A las 10 sube una **moneda vieja de oro con el emblema de los Diez**: suma 60 de oro guardado, una sola vez.
- Valores en `data/secretos.json` → `pozo_deseos`.
- El emblema es un guiño a la historia, sin adelantar nada.

### Arte (todo propio, por código)

- `tools/arte/osario.js` dibuja:
  - los nichos con huesos, el vitral roto (rombos emplomados), las velas, la huesera, la urna y la lápida;
  - el candelabro de pared de tres velas, que reemplaza a la antorcha;
  - el pozo de los deseos, la Encapuchada y el ícono de la Hoja Gemela.
- La receta `recetas/osario.json` usa la piedra de las galerías, más pálida (`"tinte"`), y un ambiente cálido.
- Las columnas van teñidas de gris (`"color"` nuevo en la columna de la receta): el mármol blanco encandilaba.

### Lo que no se tocó

- **"Ahora:"** de los pisos 2 a 5: no se implementó; las propuestas están en `docs/estado.md`.
- **La curva amplia de la vía y la pared de mina propia** (piso 3): quedan pendientes. No salían baratas: la curva amplia pide piezas de 2 × 2 y otra forma de leer `"rieles"`, y la pared propia pide redibujar las tres filas de la cara y los topes.
- `.claude/settings.json` y la regla del oro de la aldea siguen pendientes de tu decisión (`docs/estado.md`).

## M5.4a, piso 5: La Cámara del Juramento, sin el Rey (v0.16.0)

Diseño de base: `docs/diseno/mazmorra-zona1.md` §12 (piso 5) y §1. Capturas y pulido en `docs/capturas-pulido/mazmorra-piso5/`. El Rey Esqueleto queda para el M5.4b: la puerta grande se abre con la llave grande y la Sala del Rey está vacía.

### "Ahora:" de los pisos 2 a 5

- Se aplicó la recomendación de `docs/estado.md`: la **B** en los pisos 2 a 4 ("Seguir la brújula entre los hongos", "Seguir las vías hasta el fondo", "Seguir la luz de los vitrales") y la **A** en el 5 ("Llegar al fondo de las Cuevas").
- `data/historia.json` → `"ahora_piso"` (piso más hondo → clave). `Story.now_text` lo usa mientras el jefe de la zona no está vencido. `story_test` lo controla.

### La reja de la Encapuchada

- `tests/hooded_gate_test.gd` prueba que la reja de entrada nunca deje trabado al jugador: al cerrar el juego en medio de la pelea, al usar el pergamino y al morir y revivir.
- **Encontró un error real:** una emboscada sin oleadas pendientes dejaba la reja baja para siempre. Ahora `_hooded_ambush` limpia la sala si no queda nadie vivo.

### El piso

- **Trece salas** (`data/rooms/zona1/piso5.json`, plantillas `g5_*` de `tools/mapas/plantillas_piso5.js`):
  1. entrada → guardia mezclada (esqueletos y arquero) → **rayo cortado por un bloque**, lo único nuevo, enseñado solo → placas de baba → palancas con arqueros detrás de la reja (llave A);
  2. bombas (rocas, antorchas que se apagan) → gusanos (oleadas; llave B) → **cuatro cristales con bloque y puente de luz** sobre un foso (llave grande);
  3. el pozo con un cofre de oro alcanzable solo con el gancho (mientras no exista, se ve y no se alcanza);
  4. el Caballero del Juramento → la antesala (fuente, altar, la nota de Simón) → la puerta grande → la Sala del Rey, vacía.
  5. Secreto: la firma, detrás de la pared agrietada de la antesala.
- **Examen final:** cada sala combina dos mecánicas ya enseñadas (bombas, arquero, gusano, palancas, cristales, llaves). Lo único nuevo es que un bloque corte el rayo, y se enseña solo. `LightPuzzle` ya cortaba el rayo con los bloques: no hizo falta código.
- **No hay escalera de bajada:** la antesala es el descanso del piso (fuente y altar) y el piso termina en la Sala del Rey. La escalera de subida está en la entrada.
- **El script de plantillas controla** que cada rayo llegue con los cristales bien puestos, que el bloque lo corte y que, movido, lo deje pasar (`luz`), y que la reja de las palancas encierre a los arqueros.

### El Caballero del Juramento (élite)

- `OathKnight` (letra `j`) hereda del Capitán: escudo de frente, embestida que lo aturde contra las columnas, aura dorada y escala 1,5.
- **Su escudo no se raja con la espada:** solo una bomba lo parte (`bomba_raja`) y lo deja aturdido 3,5 s (`bomba_aturde`). Al tercer bloqueo, un aviso lo sugiere (`KNIGHT_SHIELD_HINT`). Es el examen de las bombas.
- Refuerzos: dos arqueros a media vida y dos gusanos al 25 %.
- Valores en `data/enemies.json` → `caballero`. Botín: la **Coraza del Juramento** (defensa 14; cofre de equipo).
- Remate: el del Capitán con su cartel (`KNIGHT_DEFEATED`).
- `tests/knight_test.gd`.

### La nota de Simón y la firma

- **La mochila de Simón** (letra `m`, `ReadingSpot`) frente a la puerta grande: la nota (`SIMON_NOTE`, con su retrato) y `Progress.story["nota_simon"]`.
- **La firma** (letra `f`): una estela con "Carretto Inc." y una baba dibujada (`SIGNATURE_STONE`, `Progress.secrets["firma"]`).

### Atmósfera: la antesala de algo importante

- **Más oscuro:** el piso tallado va oscurecido con `"tinte"` y los braseros de pared tienen menos alcance, así que se ven charcos de luz. El ambiente sigue arriba del 60 % de brillo (`dungeon_test`).
- **Más silencioso:** música propia (`"musica": "camara"` en `salas.json`; re menor, 50 bpm, graves largos y campanas) y menos polvo.
- **Menos decoración:** ni barriles ni cajas, sin baldosas rotas, musgo ni calaveras.
- **Más intención:**
  - estandartes y el medallón en la pared norte;
  - la clave con el emblema que respira sobre las puertas del eje norte (`"emblema_puertas"`);
  - la alfombra hacia la puerta grande (`"alfombra"`) y el mosaico del sol de los Diez (`"mosaico"`);
  - rombos de oro en algunas losas (`"centrado"` en las manchas).

### Arreglos de tests

- `twins_test` y `knight_test` buscaban el grupo `"enemigos"` (es `"enemies"`): el de los gemelos pasaba sin controlar nada. Corregido.
- `floor3_test` dependía del sorteo para encontrar gusanos entre los esqueletos: ahora lee las letras de la plantilla.

### Arte

- `tools/arte/camara.js` dibuja todo lo propio del piso: estandarte, medallón, clave, brasero de pie, alfombra, poste, mosaico, rombos, mochila, estela, el brasero de pared, el escudo del Caballero y el ícono de la coraza.
- El piso es el **Tile C de LPC Revised** (OGA-BY), recorte `piso_camara`.
- La música, `camara()` en `tools/arte/musica.js`.

### Lo que no se tocó

- **El Rey Esqueleto, el trono y las tumbas:** M5.4b.
- **La pared y las columnas propias de la Cámara:** siguen siendo las de las galerías, teñidas (`assets-faltantes.md`).
- `.claude/settings.json` y la regla del oro de la aldea siguen pendientes de tu decisión (`docs/estado.md`).

## M5.4b: el Rey Esqueleto y el cierre de la zona 1 (v0.17.0)

### La pelea

- **Tres fases, cada una con una idea nueva** (`SkeletonKing`, letra `k`, valores en `data/enemies.json` → `rey`):
  1. **Escudo.** Como el Capitán: bloquea de frente, la guardia se abre después del tajo y lo aturde la embestida contra una columna. La espada no lo raja: solo una bomba lo aturde de verdad (lo que enseñó el Caballero).
  2. **Tumbas y huesos.** Se abren cuatro tumbas y salen esqueletos (dos vivos como máximo, de las tumbas más lejos del jugador, sin oro); tira abanicos de cinco huesos con aviso en líneas rojas (esquivar proyectiles, como con los arqueros).
  3. **Sin escudo.** Se le parte solo en la transición; combo de tres cortes con aviso cada uno (con ventana para pegarle al final) y salto sobre el jugador que hace caer piedras del techo (sombra con aviso; la que cae sobre el jugador, última).
- **Transiciones:** a los 2/3 y al 1/3 de la vida. El daño se corta en el umbral (nunca se saltea una fase) y el Rey es invulnerable durante 2,6 s: pausa, sacudida, cambio de luz de la sala (dorada, verde, roja), algo que se rompe (las tumbas, el escudo) y en la 3 la música cambia a `rey_furia`.
- **No se traba:** las transiciones son por tiempo; el salto valida dónde cae (dentro de la sala, fuera de columnas); los especiales devuelven el choque al terminar; los esqueletos se mueren con el Rey; la puerta grande se cierra al entrar y se abre al limpiar.
- **Reglas de M4:** revivir sí, pergamino no (sala de jefe), cerrar la app vuelve a armar la sala con el Rey entero (`Incursion.set_fight`).
- **Dificultad:** 1500 de vida; pensado para ganar en 2 a 4 intentos con el equipo del piso 5. Sin probar con un tester todavía.

### El remate

- Cámara lenta, última frase del Rey, se desarma en huesos y la corona cae; la cámara va al sello del mosaico, que se parte como evento propio (brillo, columna de luz, grietas, esquirlas, la luz titila y se apaga). Cartel "¡Cae el Rey Esqueleto!" y después "Zona 1 completada".
- Se abre el portal de vuelta en el mosaico; queda abierto para siempre (sello roto en `DungeonState`, `KingHall.set_broken`).
- **Botín (PROPUESTA):** la Espada del Rey (arma, mejor que la Hoja Gemela) en el cofre de la sala y la Corona del Rey (material, se vende a 150). La historia nombra la corona; la espada es lo mínimo para que el jefe final de la zona dé equipo como los élites.
- `Clock.seals()` cuenta un sello por jefe de zona vencido (antes, pisos / 5): la noche se alarga al romperlo, como dice la leyenda.

### La historia

- `Progress.story["rey"]`: 0 sin vencer, 1 vencido, 2 después de la fiesta, 3 después de Elías. No se agregaron etapas: la etapa sigue siendo `libre`.
- **La fiesta (PROPUESTA en la forma):** al volver a la aldea, una escena narrada con fundido a negro: esa noche, en la posada El Farol, Bruno canta, Leo hace de Rey con una olla, una aldeana celebra la noche tranquila (la ironía es del canon: los sellos alargan la noche, pero nadie lo sabe todavía) y Simón brinda por Alma. Después, afuera, Simón confiesa que tuvo miedo. Simón no miente: solo dice lo que sintió.
- **Elías (PROPUESTA):** habla del Libro ("los que velan abajo van a caer ante tu mano; uno ya cayó"), sin decir qué son los sellos, y le pide la flor de luna para la tumba de Marta (la misión `flor`, que ya existía).
- **Amparo:** es la Encapuchada y no habla con Alma en la zona 1; no aparece en la aldea (canon).
- **"Ahora:" final:** Volver a la aldea → Hablar con Elías → la flor de luna → "Explorar la Hondonada" (cuando todo lo de la zona 1 está hecho). Todo apunta a cosas que existen.

### Arte y sonido

- Propio: `tools/arte/rey.js` (trono, tumbas, corona, escudo e iconos); la capa se dibuja por código. Música: `king()` en `tools/arte/musica.js` (`musica_rey`, `musica_rey_furia`).
- Pulido: dos rondas en `docs/capturas-pulido/rey/` (FPS en su `resumen.md`).

### Lo que no se tocó

- `.claude/settings.json` y la regla del oro de la aldea (pendientes de tu decisión).
- Hoja propia del Rey (hoy, el esqueleto LPC al doble con corona, capa y escudo propios).
