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
