# Decisiones de R3.12 (errores de mazmorra, casa y botones, aldea)

Pedido del 2026-12-18 con capturas del usuario (`docs/revision/0.22/`), en tres sub-hitos: R3.12a (errores de mazmorra), R3.12b (casa y botones) y R3.12c (aldea). En `main`. No se tocaron `.claude/settings.json` ni la regla del oro de la aldea.

## R3.12a: errores de mazmorra (v0.24.0)

### El personaje encima de las paredes

Eran dos causas sumadas:

| Causa | Arreglo |
|---|---|
| El cuerpo que chocaba era un círculo de 14 px y el dibujo mide unos 30: arrimado a una pared, medio cuerpo quedaba del otro lado. | Contra las paredes choca una cápsula de 24 px (`Player/Sides`, `Player._keep_off_walls`). |
| Los topes de pared se dibujaban debajo de los personajes: lo que se pasaba, se veía encima. | Los topes van arriba de los personajes (`Room.TOPS_Z`) y lo que cuelga de ellos (antorchas de costado, marcos de las puertas, grietas), un paso más arriba (`ON_TOPS_Z`). |

- **El combate no cambia.** Contra los enemigos sigue chocando el pie de siempre (círculo de 14 px). Con la cápsula para todo, la baba dejaba de pegar al caer: la suite lo encontró (`bat_slime_test`).
- **Lo que choca mide lo que se dibuja:** columnas, estalagmitas, puntales, cajas, barriles, carretilla, urna y lápida chocaban más angosto que su dibujo.
- **La "baranda" era la reja abierta:** dejaba un travesaño en pie y se podía caminar por encima. Ahora se hunde entera en una ranura a ras del piso, con sus agujeros y la gema de color.
- Una reja no se cierra con alguien encima: espera.
- Los enemigos tampoco se meten en las paredes (su zona se achicó al menos 13 px a cada costado).
- El trono del Rey se ordenaba siempre detrás del jugador; ahora, por su base.

### El cofre de las dos palancas (piso 1)

La reja roja apoyaba contra una columna que chocaba 22 × 12 px en un tile de 32: sobraba lugar y el círculo de 14 px se colaba por el costado. La columna pasó a ser pared maciza: el cofre queda encerrado por paredes y por la reja.

### Cofres

Todo cofre choca, cerrado y abierto (24 × 14 px). Si uno aparece encima del jugador (el de un jefe), se vuelve sólido cuando sale.

### Nunca encerrado

- **La azul del piso 1:** la reja se cierra a los 12 s; si pasabas y no salías por el norte, no había palanca de ese lado. Ahora hay otra palanca azul adentro.
- **La misma trampa estaba en el piso de prueba** (`antorchas2`); también tiene su palanca adentro.
- Con dos palancas de tiempo del mismo color, la reja se cierra al acabarse la última, no la primera.
- Las palancas ahora chocan por la base.
- **La azul se veía blanca** al lado de una antorcha (la luz cálida le comía el color). La gema de palancas y rejas tiene luz propia (`DungeonBits.gem_layer`): el azul es azul y el rojo, rojo, en cualquier rincón.

### Tests

- **`tests/edges_test.gd`** (nuevo): recorre los bordes de todas las salas (pisos de prueba y 1 a 5) de a 4 px. Comprueba el orden de dibujo, que lo que choca mida lo que se dibuja, que no se llegue a ningún rincón cerrado, que nada haya quedado angosto, que los cofres sean sólidos, que la reja espere y, caminando de verdad, a cuánto frena de la pared. Con el código viejo falla en los tres errores reportados.
- **`tests/push_stuck_test.gd`** (extendido): además de los bloques, recorre todas las combinaciones de palancas, rejas, placas y bloques de las 30 salas que los tienen. En cada una tiene que quedar una salida, aunque una reja de tiempo se cierre en el peor momento. Revisa también las puertas que se vuelven a cerrar a nivel de piso, y que los segundos de cada palanca alcancen caminando. La sala vieja queda como contraprueba: la detecta.

### Decisiones chicas

- El cuerpo ancho también vale en la aldea y en las casas (es el mismo jugador).
- El ancho del choque es 24 px y no 30: con 30 no se pasaba cómodo por un hueco de un tile. Lo que sobra (un codo) lo tapa el tope.
- Los números de choque de cada mueble están en las recetas (`data/rooms/zona1/recetas/`).

Capturas (antes y después, 1560 × 720): `docs/capturas-r3/r3-12/a/`.

## R3.12b: casa y botones (v0.24.1)

### La casa del protagonista

Rehecha entera con un atlas propio (`tools/arte/casa.js`, 33 piezas), para que todo comparta luz, contorno y madera.

- **Cama:** de madera tallada, con colcha de retazos, sábana con puntilla, almohada y un gato que respira.
- **Cofre:** completo, a los pies de la cama, sólido. Se abre al usarlo y se cierra al salir del panel. El de la plaza es ahora el mismo: es el mismo almacén.
- **Que sea un hogar:** hogar de piedra con fuego y brasas, el retrato de tu mamá entre dos velas, mesa servida, sillón con manta, aparador con loza, ropa colgada, tus marcas de altura en la pared, botas en la puerta.
- **Nada cortado:** los bordes son un marco de vigas; la puerta tiene umbral de piedra y entra luz de afuera.
- **La hora se nota:** la ventana, el ambiente y la fuerza de las luces cambian de día, al atardecer y de noche.
- Al empezar, te despertás al lado de la cama.

### Los botones

- **Dibujo nuevo** (`tools/arte/botones.js`, `ButtonArt`): disco con aro de bronce biselado (luz arriba, sombra abajo), que se hunde al apretarlo, e íconos con volumen y contorno para la espada, la poción, el dash, la bomba y los 17 verbos del botón de acción.
- Se dibujan a 1:1 sobre la base de 640 × 360: con la escala entera quedan nítidos en el celular.
- La cantidad va en una chapita propia; sin pociones o sin bombas se apaga todo el botón; la recarga es una sombra que gira adentro del aro. El joystick usa el mismo estilo.

### Nada importante debajo de los botones, también en la aldea

- La cámara de la aldea y de los interiores suma el mismo margen que la de la mazmorra. Donde el mapa termina, el pasto sigue (`Ground.BEYOND`).
- En los interiores que entran enteros en la pantalla no hace falta: la habitación queda centrada.
- `tests/buttons_clear_test.gd` ahora recorre también la aldea, los bordes del mapa y los diez interiores, a la mañana y a la noche.

### Decisiones chicas

- Los objetos grandes pueden declarar lo que ocupan (`Interactable.area`): el HUD y los botones se vuelven transparentes por lo que se ve, no por un punto.
- Se sacaron el dibujo viejo del cofre de la plaza (`cofre_aldea.png`) y `ActionIcon`.
- La precarga de la casa bajó de unas 70 texturas a 35.

Capturas (antes y después, 1560 × 720): `docs/capturas-r3/r3-12/b/`. Pulido: `docs/capturas-pulido/casa/`.
