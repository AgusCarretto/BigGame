# Biblia de arte

La guía visual del juego. Sirve para diseñar y revisar cualquier pantalla, y es la vara de la skill `/pulido-visual` (`.claude/skills/pulido-visual/SKILL.md`).

**Mientras no esté completa la base jugable, a los hitos les alcanza con un visual aceptable.** El pulido fino se hace en sesiones de diseño con esta guía.

---

## 1. La vara de calidad

Lo mejor que ya tenemos marca el mínimo. Todo lo nuevo tiene que estar a ese nivel o mejor:

| Pieza | Dónde verla | Qué la hace buena |
|---|---|---|
| Empedrado de la plaza | `docs/capturas-v05/pulido/despues_14_15_plaza.png` (`tools/arte/empedrado.js`) | Piedras irregulares de tamaños distintos, musgo y pasto en las juntas, borde orgánico que se mete en el pasto. Ninguna piedra es igual a la de al lado. |
| Bosque | `docs/capturas-v05/hito4_bosque.png` | Copas que se superponen con tres o cuatro verdes, sombra bajo cada árbol, hongos, flores y mariposas entre los troncos. No queda pasto vacío. |
| Flora y viento | región (`Wind`, `data/vida.json`) | Las plantas se mecen, el pasto ondula y caen hojas. Nada está quieto del todo. |
| Piso 1 de la mazmorra (M4.5) | `docs/capturas-mazmorra/m4-5/pulido/despues_*.png` | Topes de pared con bloques trabados, pozo con pared de adentro y degradé, pedestales y bases de palanca de piedra tallada, el charco del eco. Es la vara para los pisos 2 a 5. |
| Partículas de la región | polvo, luciérnagas, onditas y cascada (`WaterLife`, `Critters`) | Partículas chicas (2 a 4 px), con su color y su vida. Suman vida sin llamar la atención. |

---

## 2. Paleta y luz por lugar

La luz se define con el `CanvasModulate` del lugar (ambiente) más las `PointLight2D` (fuentes). Los valores van en `data/` (`dia.json`, las recetas), nunca en el código.

### Aldea y región (`data/dia.json`)

| Momento | Ambiente | Cómo se siente | Reglas |
|---|---|---|---|
| Día (7 a 17,6 h) | `#ffffff` | Claro y saturado; verdes vivos, tierra cálida. | Las sombras van debajo de todo y no se agregan luces. |
| Amanecer (5,6 h) | `#e2a6b4` | Rosado y suave. | Las ventanas todavía encendidas, apagándose. |
| Atardecer (19 h) | `#ffb27a` | Naranja dorado. | Se prenden los faroles y las ventanas. Las sombras se alargan (más alfa). |
| Noche (20,4 a 4,5 h) | `#7078b0` a `#7a7eb8` | Azul lavanda, nunca negro. | Brillo mínimo 55% (`brillo_minimo`). Cada calle tiene al menos un farol o ventana encendida a la vista. Luciérnagas en el pasto. |

### Interiores (`data/rooms/interiores.json`)

- Cálidos y acogedores: madera, fuego, velas. La fuente principal es la chimenea o un farol; el resto de la luz es suave.
- El color del lugar cuenta quién vive ahí: la herrería es naranja y rojiza (fragua); la tienda, amarilla y ordenada; la posada, ámbar con mucha gente; la casa del jugador, ámbar del fuego.
- De noche, las ventanas son azuladas y la luz de adentro, más fuerte.

### Mazmorra (mazmorra-zona1.md, "Luz")

**Siempre cálida y luminosa: el brillo nunca baja del 60%** (lo controla `dungeon_test`). Nada de violeta ni de gris azulado.

| Piso | Ambiente | Fuentes de luz | Acento |
|---|---|---|---|
| 1, Las Galerías | ámbar `#f4d2a2` × 1,3 | antorchas de pared y braseros | piedra beige y gris tibio |
| 2, La Gruta de los Hongos | ámbar verdoso | hongos que brillan (verde amarillento) y sus reflejos en los charcos | verde y oro |
| 3, Las Minas | ámbar anaranjado | faroles de minero colgados de las vigas | madera y óxido |
| 4, El Osario | ámbar pálido | velas en los nichos y rayos de sol por los vitrales | hueso y polvo dorado en los rayos |
| 5, La Cámara del Juramento | dorado | braseros grandes y el emblema de los Diez brillando | piedra tallada y oro |

- Cada sala tiene al menos dos fuentes de luz, y ningún rincón queda negro.
- La única oscuridad de verdad son los pasillos del farol. Se ven como un hueco negro, claramente distinto del resto.
- Los efectos de los puzzles (rayo, puentes, gemas) usan luz aditiva, así se leen sobre el ámbar.

---

## 3. Reglas generales

1. **Nada de rectángulos de un solo color ni de objetos que parezcan hechos en Paint.**
   - Todo lleva textura, variación, desgaste, luz (borde claro arriba) y sombra (borde oscuro abajo).
   - Una superficie grande tiene al menos tres tonos y algún detalle: vetas, grietas, musgo, manchas.
2. **Contorno y sombreado estilo LPC:**
   - contorno oscuro de 1 px (no negro puro: el tono más oscuro del material);
   - luz desde arriba a la izquierda;
   - dos o tres tonos por material.
   - Bordes de píxel nítidos: nada escalado que no sea entero, nada suavizado, filtro Nearest.
3. **Escala coherente con los personajes.** El jugador mide unos 48 px: una puerta pasa de su altura, un barril le llega a la cintura y una silla, a la rodilla. Nada de objetos de otro pack a otra escala.
4. **Nunca dos objetos iguales pegados.** Si se repiten, va otra variante, otro giro, otro color u otro objeto en el medio (dos barriles iguales lado a lado: no).
5. **Sombra debajo de todo lo que se apoya en el piso** (`GroundShadow`): elipse suave, más ancha que alta. Lo que vuela tiene la sombra en el piso, más chica.
6. **Cada pantalla tiene algo para mirar.**
   - Densidad mínima: en cualquier recorte de 640 × 360 hay al menos 6 u 8 detalles chicos (plantas, piedras, manchas, objetos).
   - No hay zonas vacías de más de unos 5 × 3 tiles con un solo tono.
   - Los bordes entre materiales (pasto y tierra, piso y pared) son irregulares, nunca una línea recta larga.
7. **Cada lugar cuenta algo de quien lo usa.**
   - Objetos personales y desorden creíble: el dibujo del chico en la pared de la casa, herramientas tiradas en la herrería, una taza olvidada en la posada.
   - En la mazmorra: huesos, mochilas viejas, marcas de tiza, antorchas gastadas.
8. **Todo lo que pueda moverse, se mueve un poco:** viento en plantas y telas, agua con brillo y onditas, fuego que titila, polvo que flota en la luz, luces que respiran. El movimiento es suave y lento; nada parpadea fuerte salvo un aviso.
9. **Lectura antes que adorno.** Lo que se puede usar o golpear (puertas, palancas, cofres, placas, enemigos) se distingue del fondo por forma, contraste o brillo. La decoración nunca tapa una pieza de juego.

---

## 4. Referencias convertidas en reglas

No se copia nada de estos juegos: solo qué los hace verse bien, como regla para el nuestro.

### Aldea: Eastward y Stardew Valley

- **Densidad en capas:** piso con variación, objetos medianos (cercas, cajones, macetas) y detalles chicos (flores, piedritas, hojas). Las tres capas están en cada pantalla.
- **Desorden creíble:** las cosas están donde las dejaría alguien (la escoba contra la pared, la leña junto a la puerta, el balde al lado del pozo), no alineadas en grilla.
- **La luz cuenta la hora:** la misma calle se ve distinta a la mañana, al atardecer y de noche. Las ventanas y los faroles son personajes de la noche.
- **Vida ambiente constante:** animales, gente con rutina, humo de chimeneas, ropa colgada que se mueve.
- **Paleta cálida y amable:** saturada pero no chillona; los grises tiran a cálidos o a fríos según la hora, nunca neutros.

### Mazmorras: Zelda (The Minish Cap, A Link to the Past) y CrossCode

- **Lectura clara de puzzles:**
  - cada pieza tiene una forma única (placa, bloque, palanca, cristal) que no se confunde con decoración;
  - los estados se ven (hundida o no, prendida o apagada, abierta o cerrada);
  - el color une causa y efecto (gema de la palanca igual a gema de la reja).
- **Profundidad:**
  - paredes altas con cara y tope;
  - sombra al pie de las paredes y de los objetos;
  - las puertas tienen marco y hondura;
  - los pozos se ven hondos (pared interna visible y fondo oscuro con gradiente).
- **Sala como escenario:** cada sala tiene su idea visual (columnas, agua, pozos) y su decoración la acompaña.
- **Efectos con peso (CrossCode):** chispas, destellos y sacudidas cortas en cada acción importante (abrir, romper, resolver). Un puzzle resuelto suena y se ve.

### Ciclo aldea y mazmorra: Moonlighter

- **Contraste de mundos:** la aldea es abierta, verde y con cielo; la mazmorra, cerrada, de piedra y cálida. Al cruzar se nota el cambio de paleta, de música y de densidad.
- **Volver es un premio:** la aldea a la vuelta muestra lo ganado (tienda con cosas nuevas, herrería trabajando) y la luz de la hora del regreso.

### Combate, impacto y luz: Hyper Light Drifter y Children of Morta

- **Impacto:** pausa de golpe, destello blanco, chispas en la dirección del golpe, sacudida corta y números claros (ya está en `combat.json`, `feel`).
- **Avisos legibles:** todo ataque enemigo avisa con color (rojo) y tiempo suficiente; las áreas de peligro se ven en el piso.
- **Luz como diseño:** las fuentes de luz marcan el camino y los puntos de interés; los efectos (fuego, rayo, explosión) iluminan lo que tienen cerca.
- **Siluetas claras:** jugador y enemigos se leen sobre cualquier piso (contorno, sombra y algo de contraste).

---

## 5. Capturas de referencia del propio juego

Cada una dice qué está bien o qué está mal, y por qué.

### Bien

- `docs/capturas-v05/pulido/despues_14_15_plaza.png`: empedrado irregular con musgo y un borde orgánico contra el pasto. Ninguna zona se repite.
- `docs/capturas-v05/hito4_bosque.png`: copas en capas con varios verdes, sombras, hongos y mariposas. Densidad sin ruido.
- `docs/capturas-v05/interior_casa.png`: la luz del fuego manda y el dibujo infantil y el cuadro cuentan quién vive ahí.
- `docs/capturas-v05/hora_noche_calle.png`: faroles y ventanas encendidas hacen legible la noche sin oscurecerla.
- `docs/capturas-mazmorra/m2/08_luz_resuelta.png`: el rayo se ve entero y el camino del puzzle se entiende de un vistazo.
- `docs/capturas-mazmorra/puertas/cruce_arriba.png`: cada puerta se ve entera en su pared y el tipo (reja, cerrojo, grande) se reconoce por la forma.

### Mal

- `docs/capturas-v05/hora_dia_plaza.png` (antes del empedrado): la misma baldosa cuadrada repetida en toda la plaza. Plano y de grilla; por eso se rehízo.
- `docs/capturas-v05/hora_noche_calle.png`: el pasto de la derecha es una zona grande de un solo tono, y el barril y el cajón se repiten iguales dos veces. Rompe las reglas 4 y 6.
- `docs/capturas-mazmorra/m2/03_palancas_tiempo.png`: la reja vertical se ve como un poste plano. Las bases de las palancas son rectángulos lisos y el piso repite la misma losa con manchas.
- `docs/capturas-mazmorra/m2/08_luz_resuelta.png`: el pozo es negro plano, sin pared interna con textura ni gradiente. No se siente hondo.
- `docs/capturas-mazmorra/m2/06_antorchas_espada.png`: los pedestales de las antorchas son bloques de dos tonos, sin piedra tallada ni desgaste, y la estela de la espada en llamas casi no se distingue de la normal.
- `docs/capturas-mazmorra/m2/09_barril_explota.png`: el primer cuadro de la explosión es una mancha blanca. Falta una forma que se lea (anillo, chispas, humo que queda).
- Las paredes de los bordes de las salas de la mazmorra eran una banda marrón lisa (tope), sin textura ni borde con relieve. **Arreglado en M4.5**, junto con el pozo plano, las bases de las palancas y los pedestales de las antorchas.
- Piso de la mazmorra: la misma losa en grilla y parches de baldosa rota cuadrados (pendiente, M4.5).

---

## 6. Cómo se aplica

- Antes de dibujar por código, se buscan assets con licencia válida (CC0, OGA-BY o comerciales verificados; ver CLAUDE.md).
- Lo dibujado por código sigue las reglas 1 a 3: contorno, tres tonos por material, luz arriba a la izquierda, desgaste.
- Cada pieza nueva se mira en una captura del tamaño del celular, al lado de la vara de la sección 1, antes de darla por terminada.
- Para el pulido de un lugar entero se usa la skill `/pulido-visual`.
- **Rendimiento:** lo que se redibuja en cada cuadro (`queue_redraw` en `_process`) lo hace solo si está a la vista. Lo que tiene muchos rectángulos y no cambia (topes, pozos) se arma una vez como textura. El piso entero de la mazmorra está armado y las demás salas no se ven. Medir antes y después (`tools/capturas_m4_5.gd -- fps`).
- **Luz 2D y lo oscuro:** la luz de las antorchas es aditiva y vuelve marrón claro lo oscuro (un pozo parece un bulto; una mancha, barro). Pozos, manchas y grietas dibujados por código van con `light_mask = 0`. Un pozo lleva la sombra arriba y lo claro abajo; al revés se lee como un bulto.
- **Debajo de los botones táctiles** (abajo a la derecha) no va nada sólido ni ninguna luz que importe: queda tapado (`sin_solidos` en la receta de la mazmorra).
- **Una textura del tamaño de la sala, con varias luces, cuesta caro:** cada luz la vuelve a pintar entera. Se parte en pedazos con región, y una luz que solo adorna va como brillo aditivo sin sombreado, no como `PointLight2D` (pulido del piso 1).
