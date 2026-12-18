# Mazmorra, zona 1: las Cuevas (pisos 1 a 5)

Diseño de los pisos 1 a 5: salas, puertas, llaves, puzzles, secretos y el jefe. Reemplaza a los pisos de una sola sala de la v0.2 (`data/rooms/piso1..5.txt`). La historia del jefe está en [historia.md](historia.md); los assets, en [assets-faltantes.md](assets-faltantes.md).

❓ = algo que quiero que confirmes.

---

## 1. Estructura

- **Cada piso es un mapa de 10 a 12 salas** conectadas por puertas, al estilo de una mazmorra de Zelda. Los pisos 2 y 4 son más de pelea que de puzzle, para que la zona respire entre los pisos de puzzles.
- **Las salas salen de plantillas hechas a mano.** El orden de las salas de cada piso **es fijo** (también hecho a mano), así los puzzles, las llaves y los secretos están pensados. Lo que varía en cada bajada, con una semilla: qué enemigos salen de cada grupo, el botín de los cofres chicos y la decoración suelta.
- **Lo resuelto queda resuelto,** y los enemigos vuelven cada vez que entrás a un piso, así que cualquier piso se puede repetir para farmear (ver §9).
- **Cada piso termina en la sala del élite** (pisos 1 a 4) o en la del jefe (piso 5), detrás de la **puerta grande**. Después está la sala de descanso con la escalera.
- **Temas de los pisos:**

| Piso | Nombre | Salas | Nuevo en este piso | Élite o jefe |
|---|---|---|---|---|
| 1 | Las Galerías | 12 | combate, palancas, placas, bloques, antorchas, llaves | Capitán Esqueleto |
| 2 | La Gruta de los Hongos | 10 | **más pelea:** emboscadas en penumbra; placas que sostiene un enemigo, muros falsos | Baba Reina |
| 3 | Las Minas | 12 | **cofre grande: las Bombas**; rocas y paredes agrietadas; volver al piso 1 y 2 | Gusano de Roca |
| 4 | El Osario | 11 | **más pelea:** arqueros y oleadas; caminos con luz (espejos), la Encapuchada | Dos Capitanes Esqueleto |
| 5 | La Cámara del Juramento | 11 + jefe | todo combinado; llave grande del jefe | **El Rey Esqueleto** |

### Luz (pilar "Luminoso")

La mazmorra es una cueva, pero nunca es oscura ni triste (pilar 5 del GDD). Hoy (v0.4) se ve violeta y apagada; con la zona 1 pasa a tener **luz cálida**.

- **Ambiente:** el color de base (`CanvasModulate`) es cálido, tirando a ámbar, y nunca baja del 60% de brillo. Nada de violeta ni gris azulado.
- **Luces:** braseros y antorchas con `PointLight2D` naranja que titilan; cada sala tiene al menos dos fuentes de luz y ningún rincón queda negro.
- **Cada piso tiene su luz:** piso 1, antorchas y braseros; piso 2, hongos que brillan (verde amarillento) y charcos que la reflejan; piso 3, faroles de minero; piso 4, velas en los nichos y rayos de sol por los vitrales rotos; piso 5, braseros grandes y el emblema de los Diez que brilla en las puertas.
- **Viñeta suave:** enmarca, no oscurece.
- La única oscuridad de verdad son los pasillos que piden el farol (§7), y se ven como un hueco negro claramente distinto del resto.
- Los valores (color de ambiente y energía de las luces) van en la receta de cada piso, no en el código.

## 2. Salas y plantillas

- **Grilla:** la celda base mide **20 × 12 tiles** (una pantalla). Las salas ocupan 1 × 1, 2 × 1, 1 × 2 o 2 × 2 celdas; el jefe, 2 × 2 o 3 × 2.
- **Puertas:** siempre en el centro del borde de cada celda. Así cualquier plantilla encaja con cualquier otra.
- **Tamaños:**

| Tipo | Celdas | Tiles | Para qué |
|---|---|---|---|
| Chica (S) | 1 × 1 | 20 × 12 | entrada, palanca, cofre, descanso |
| Mediana (M) | 2 × 1 o 1 × 2 | 40 × 12 o 20 × 24 | combate, puzzles de bloques |
| Grande (L) | 2 × 2 | 40 × 24 | emboscadas, élite |
| Jefe (XL) | 3 × 2 | 60 × 24 | jefe |

- **Formato:** cada plantilla es un plano de texto (como los actuales) en `data/rooms/zona1/plantillas/` más un JSON con sus puertas posibles, su puzzle y sus etiquetas (`combate`, `puzzle`, `secreto`, `descanso`). Cada piso es un JSON en `data/rooms/zona1/piso1.json` con la posición de cada sala en la grilla y el tipo de cada puerta.
- **Variantes:** cada plantilla tiene 2 o 3 decoraciones posibles para que la misma sala no se vea igual en pisos distintos.
- **La cámara** queda dentro de la sala (como ahora). Al cruzar una puerta, la cámara se desliza a la sala nueva en 0,3 s (el jugador no se teletransporta).

## 3. Puertas

| Tipo | Cómo se ve | Cómo se abre |
|---|---|---|
| Abierta | arco de piedra | siempre |
| Reja de combate | se baja al entrar | al matar a todos |
| Reja de puzzle | reja con una gema del color de su palanca o placa | palanca, placa, antorchas o luz |
| Cerrojo | puerta de madera con candado chico | una **llave chica** (se gasta) |
| Puerta grande | doble, con un candado grande y el emblema de la zona | la **llave grande** del piso |
| De un lado | reja con la manija de un solo lado | desde atrás; queda abierta (atajo) |
| Pared agrietada | grieta visible | bomba (o barril explosivo) |
| Muro falso | pared normal; al pegarle suena hueco y cae polvo | tres golpes |
| Bloqueada por ítem futuro | pozo, oscuridad total, agua honda | gancho (zona 2), farol (zona 3), aletas (zona 4) |

## 4. Llaves

- **Llaves chicas:** se ganan resolviendo salas. El caso típico: completás una sala (puzzle o combate), aparece un cofre con la llave y con ella abrís el cerrojo de otra.
  - Sirven solo en su piso. El HUD muestra cuántas tenés (icono de llave + número, al lado del oro).
  - Cada piso tiene exactamente las llaves que necesita, más **una de sobra** escondida en un secreto que abre un cofre extra.
- **Llave grande:** una por piso, en un cofre con brillo, siempre detrás del puzzle más largo del piso. Abre la puerta grande. En el piso 5, abre la sala del jefe.

## 5. Mapa y brújula

- **Mapa automático:** el menú muestra las salas que ya visitaste, sus puertas y los cofres abiertos.
- **Mapa de la zona:** en un cofre del piso 1. Muestra todas las salas de los cinco pisos (una página por piso), también las que no visitaste. No muestra las salas secretas.
- **Brújula de Alma** (regalo de Simón antes de la primera bajada, ver historia.md §11.4): se lleva siempre, en todas las zonas.
  - En el mapa marca los cofres sin abrir, la llave grande y la sala del élite o el jefe.
  - **Tintinea** al entrar a una sala que tiene un secreto (pared agrietada, muro falso o cofre escondido). No dice dónde, solo que hay algo.
- El mapa se abre con un botón chico en el HUD (al lado de Menú) y tiene una pestaña por zona.

## 6. Puzzles

Cada puzzle se resuelve en menos de un minuto en la zona 1. Se enseña de a una cosa por sala y después se combina.

| Puzzle | Cómo funciona | Regla de diseño |
|---|---|---|
| **Matar a todos** | se cierran las rejas; 1 a 3 oleadas; al terminar, se abre la puerta o aparece un cofre | la oleada siguiente avisa con un humo antes de aparecer |
| **Palancas** | un golpe de espada cambia su estado. Algunas abren una reja por 8 s (hay que correr); otras alternan dos rejas | el color de la gema une palanca y reja |
| **Placas** | se mantienen apretadas con el jugador, un bloque, un barril o un enemigo (una baba encima, por ejemplo). Algunas piden todas a la vez | se ve un hundimiento y un "clic" |
| **Bloques** | caminar contra un bloque 0,4 s lo empuja un tile. Hay bloques livianos (se empujan) y pesados (no se mueven) | máximo 6 movimientos en la zona 1. Mientras no está resuelto, salir y volver a entrar reinicia la sala |
| **Antorchas** | encender todas abre la puerta. Se prenden pegándoles con la espada en llamas: tocar un brasero encendido prende la espada por 4 s. Con bombas, explotar cerca también las prende. Variantes: se apagan solas a los 10 s; hay que prenderlas en el orden que marca la pared | la llama de la espada es corta: obliga a planear el recorrido |
| **Caminos con luz** | un rayo de luz entra por un agujero del techo. Hay cristales que se giran 90° con un golpe. Hay que llevar el rayo hasta el **ojo de piedra**, que abre la puerta. Donde pasa el rayo aparecen puentes de luz sobre los pozos | se ve el rayo entero siempre: el puzzle es mirar, no adivinar |

## 7. El ítem de la zona: las Bombas

- **Dónde:** cofre grande del piso 3 (Las Minas), detrás de una sala de combate grande.
- **Qué hace:**
  - rompe paredes agrietadas y rocas;
  - daña en área (también al jugador, poquito);
  - prende antorchas;
  - aturde a los esqueletos (les tira el escudo).
- **Cómo se usa:** botón de objeto. Bolsa de 10 bombas (ampliable). Se recargan en vasijas rotas, en cofres chicos y en la tienda de Rosa.
- **Antes de tenerla:** en los pisos 1 y 2 hay paredes agrietadas con un **barril explosivo** cerca, que se rompe a golpes y explota a los 2 s. Así se aprende la mecánica antes de tener el ítem.
- **Para volver:** los pisos 1 y 2 tienen tres paredes agrietadas sin barril (una en el piso 1, en la sala 9; dos en el piso 2). Con bombas, al volver, hay nichos y salas secretas con cofres.
- **Fuera de la mazmorra:** rompe la roca de la cueva de la cascada y la pared de la bodega de Don Elías (mundo.md §7).

### Zonas que piden ítems futuros

La zona 1 muestra caminos que todavía no se pueden usar, para que el jugador sepa que va a volver:

| Ítem | Zona | Qué bloquea en la zona 1 |
|---|---|---|
| **Gancho** | 2 | pozos con un poste del otro lado (pisos 1, 3 y 5): en el piso 1, la Bolsa de bombas grande; en el 3 y el 5, materiales raros |
| **Farol** | 3 | pasillos de oscuridad total, donde la brújula no funciona (pisos 2 y 4): lleva a un atajo y a un easter egg |
| **Aletas** | 4 | agua honda en el piso 4: sala secreta con el pez de la cueva |

## 8. Secretos y easter eggs

- **Cada secreto tiene una pista:** grieta, baldosa distinta, polvo que se mueve con una corriente de aire, una antorcha cuya llama se inclina hacia la pared o el tintineo de la brújula.
- **Tipos:** paredes agrietadas, muros falsos, cofres escondidos detrás de columnas, salas a las que solo se llega desde un atajo.
- **Easter eggs de la zona 1** (uno por piso):
  1. **La sala del eco** (piso 1): si te quedás quieto 20 s, la música pasa a una versión de caja de música.
  2. **El esqueleto de la nota** (piso 2): un esqueleto sentado con una nota: "Fui a buscar leche. Vuelvo en cinco minutos." Al lado, una botella de leche vacía.
  3. **La baba coronada** (piso 3): una baba chiquita con corona que huye. Si la alcanzás, deja caer la corona (cosmético).
  4. **El pozo de los deseos** (piso 4): tirar una moneda; a la décima, devuelve una moneda vieja de oro.
  5. **La firma** (piso 5): "Carretto Inc." grabado en una piedra, con una baba dibujada.
- **Mensajes en las paredes:** dibujos de los Diez y frases cortas que se leen como decoración (historia.md §6).

## 9. Qué se guarda: bajadas, puntos de partida y muerte

Decidido el 2026-11-30 (segunda versión, reemplaza a la primera del mismo día). **Hecho en el hito M4 (v0.11.0, 2026-12-02), con tres cambios** (detalle en [decisiones-m4.md](../decisiones-m4.md)):
- Los enemigos y los cofres chicos se sortean en cada **incursión** (cada bajada desde la boca), no en cada entrada a un piso: dentro de la misma bajada, lo limpio sigue limpio.
- Revivir deja con el **50%** de la vida y cada revivida en la misma bajada duplica el costo (en vez de una sola vez).
- El pergamino se puede usar en peleas comunes (un golpe corta la lectura), pero no en la del jefe o el élite. El juego es de acción y aventura con bajadas, no un roguelite: un piso se resuelve una vez, y después se puede repetir para pelear y farmear.

### Lo resuelto queda resuelto

- **Para siempre** (entre bajadas y al morir): puzzles resueltos, rejas de puzzle abiertas, cerrojos abiertos, puertas de un lado y atajos abiertos, paredes rotas, muros falsos caídos, cofres grandes y de puzzle abiertos, la llave grande, el mapa y los élites y jefes vencidos.
- **Cada vez que entrás a un piso** reaparecen los enemigos y se sortean de nuevo los cofres chicos, las vasijas y la decoración suelta. Cualquier piso se puede repetir para farmear.
- **Rejas de combate:** se cierran solo la primera vez. Después, la sala tiene enemigos pero se puede pasar sin limpiarla.
- **Llaves chicas:** como los cerrojos quedan abiertos y los cofres de llave no vuelven, nunca hace falta juntar una llave dos veces.

### Por dónde se baja

- **Desde la boca de la mazmorra** se baja directo al comienzo de cada zona ya alcanzada: piso 1 (zona 1), piso 6 (zona 2), piso 11 (zona 3), etc. Los pisos intermedios se recorren caminando desde ahí; como sus puzzles ya están resueltos, cruzarlos es rápido.
- **Una zona se alcanza** al vencer al jefe de la anterior: su portal lleva a la aldea y deja abierto el comienzo de la zona siguiente.
- **La sala de descanso** de cada piso tiene la fuente que cura (una vez por entrada al piso), el altar de bendiciones y la escalera, que solo baja.

### Volver a la aldea

- **Portal del jefe:** al vencer al jefe de una zona.
- **Pergamino de regreso** (se vende en lo de Rosa): se usa en cualquier lugar salvo en pelea o en la sala del jefe. Abre un portal a la aldea que **queda abierto**: desde la plaza se puede volver al mismo lugar de la mazmorra, hasta que lo cruces de vuelta o uses otro pergamino.
- **A pie:** la entrada de cada piso tiene una **escalera de subida** que lleva al descanso del piso de arriba; desde el piso 1, a la boca de la mazmorra. Volver caminando se puede, pero es lento: hay que cruzar cada piso al revés, y los enemigos reaparecen al entrar. Los atajos de un lado (como el de 11 → 9 en el piso 1) lo acortan.
- Al volver por un portal, el jugador aparece en la plaza; a pie, en la boca de la mazmorra.
- **El "¿sigo o vuelvo?":** seguir da más botín y bendiciones. Volver guarda todo: a pie es gratis pero lento; el pergamino cuesta oro, es inmediato y deja la puerta abierta para seguir desde ahí.
- Decidido el 2026-11-30, con la escalera de subida para volver a pie.

### Morir

- **Volvés a la aldea:** despertás en tu casa (Doña Inés te reta).
- **Se pierde:** todo el botín de la bolsa (objetos y materiales que llevabas encima) y un porcentaje del oro que llevás encima. También las bendiciones de la bajada.
- **No se pierde:** el equipo puesto, lo guardado en los cofres de guardado (ver abajo), el nivel, las mejoras y todo lo resuelto en la mazmorra.
- **Revivir ahí mismo:** al morir aparece la opción de pagar mucho oro para levantarte en el lugar, con 25% de vida y sin perder nada. Una vez por bajada. El costo crece con la profundidad.
- **Cofres de guardado:** uno en tu casa y otro en la plaza de la aldea, con el mismo contenido. Lo que está ahí (objetos, materiales y oro) nunca se pierde.
- Los valores (porcentaje de oro, costo de revivir por piso, precio del pergamino) van en `data/economia.json`.
- Reemplaza las reglas anteriores: al morir volvías a la aldea y perdías el oro de la bajada y el 25% del guardado; y, en la primera versión del 2026-11-30, reaparecías en la entrada del piso.

## 10. Enemigos de la zona 1

| Enemigo | Arquetipo | Pisos | Estado |
|---|---|---|---|
| Baba | saltador | 1–5 | hecho |
| Murciélago | cargador volador | 1–5 | hecho |
| Esqueleto | cuerpo a cuerpo, se cubre de frente | 1–5 | hecho (le falta el escudo) |
| Esqueleto arquero | tirador | 3–5 | nuevo |
| Gusano de roca | emboscada (sale del piso) | 2–5 | nuevo |
| Barril explosivo | objeto | 1–3 | nuevo |
| **Élites:** Capitán Esqueleto, Baba Reina, Gusano de Roca grande | más grandes, con aura, un ataque especial y botín seguro | 1–4 | nuevos (salen de los anteriores) |
| **Jefe:** El Rey Esqueleto | ver §12 | 5 | base hecha (`SkeletonBoss`) |

---

## 11. Piso 1, sala por sala: Las Galerías

Tutorial. Se aprende todo de a una cosa: combate, palanca, placa, bloque, antorcha, llave chica, pared agrietada, llave grande y élite. 12 salas. Recorrido principal: unos 8 minutos.

### Mapa

Grilla de 4 × 4 celdas. Norte arriba; se entra por el sur.

```
               c0            c1            c2            c3
                       +---------------------------+-------------+
 r0                    |       10 ÉLITE (M)        = 11 DESCANSO |
         +-------------+-------------+------#------+------v------+
 r1      |   12 ECO    % 7 MURCIÉL.  = 8 ENCRUCIJ. ¤ 9 LLAVE GR. |
         +-------------+-------------+------!------+-------------+
 r2                    |  4 PLACAS   < 5 ANTORCHAS = 6 BARRILES  |
         +-------------+------!------+------v------+------!------+
 r3      |        2 BABAS (M)        =  1 ENTRADA  ¤ 3 PALANCAS  |
         +---------------------------+-------------+-------------+
```

Puertas: `=` abierta · `!` reja (de combate o de puzzle) · `¤` cerrojo · `#` puerta grande · `%` muro falso · `<` y `v` de un lado (la punta señala hacia dónde lleva el atajo; se abre desde el otro lado). Las salas 4 y 6 no tienen puerta al norte. La celda c0, r2 es roca.

### Recorrido principal

1 Entrada → 2 Babas (combate) → 4 Placas (llave chica A) → 2 → 1 → cerrojo → 3 Palancas (palanca de tiempo) → 6 Barriles (barril explosivo) → 5 Antorchas (fuego; abre el atajo de un lado a la entrada) → 8 Encrucijada → 7 Murciélagos (llave chica B) → 8 → cerrojo → 9 Llave grande (placas y fuego juntos) → 8 → puerta grande → 10 Élite → 11 Descanso.

R2.3, "enseñar antes de exigir": cada mecánica aparece primero sola y sin presión (las palancas, el barril y las antorchas pasaron al camino principal, sin enemigos ni emboscada), y la llave grande junta lo aprendido con menos carga.

Opcional: el nicho de los barriles (llave de sobra, que abre el cofre extra de 8) y 12 Eco (muro falso). Para más adelante: el pozo de la sala 2 (gancho) y la grieta de la sala 9 (bombas).

### Las salas

**1. Entrada** — S (c2, r3)
- Escalera que baja desde la superficie (es también la escalera de subida para volver a pie, §9), dos braseros y la piedra con el dibujo de los Diez.
- Un cartel con los controles (joystick, atacar, esquivar), con dibujos además de texto.
- Un dibujo en tiza en la pared: un chico y uno más chiquito con espadas de palo, una "S" y una "L" (Simón y Leo bajaron hasta acá de chicos, historia.md §11.4).
- **Puertas:** oeste → 2 (abierta), este → 3 (**cerrojo**), norte → 5 (de un lado: se abre desde las antorchas y queda como atajo; R2.3). El cerrojo se ve primero: el jugador entiende que va a necesitar una llave.

**2. Las Babas** — M horizontal (c0–c1, r3)
- **Puzzle:** matar a todos. Al entrar se baja la reja: 3 babas, y una segunda oleada de 2 babas más un murciélago.
- Columnas para esquivar alrededor y charcos decorativos.
- **El pozo:** corta la esquina noroeste de la sala. Del otro lado, sobre una saliente, hay un cofre grande y un poste de madera. No se puede cruzar: es la promesa del **gancho** (zona 2). El cofre tiene la **Bolsa de bombas grande** (+5).
- **Puertas:** este → 1; norte (c1) → 4 (**reja de combate**: se abre al limpiar).

**3. Las Palancas** — S (c3, r3)
- La sala está partida por una reja con una gema azul. Hay tres palancas: una azul y una roja del lado de la entrada y otra azul adentro (R3.12a: si la reja se cierra con vos del otro lado, salís). La roja abre una reja que encierra un cofre chico (oro), cerrado por paredes macizas en los otros lados.
- La azul abre la reja al norte (→ 6) por 12 s (R2.3; antes 8). Hay que pegarle y correr.
- **Enseña:** palancas y colores. Desde R2.3 está en el camino principal.
- **Puertas:** oeste → 1 (cerrojo); norte → 6 (reja de palanca).

**4. Las Placas** — S (c1, r2)
- Dos placas y un bloque liviano. Una placa la apretás vos; la otra, con el bloque (2 empujones).
- Con las dos apretadas aparece un cofre: **llave chica A**.
- Para salir hay que soltar la placa; el cofre ya quedó.
- **Enseña:** placas, bloques y la primera llave.
- **Puertas:** sur → 2; este → 5 (**de un lado**: se abre desde la sala 5 y queda como atajo).

**5. Las Antorchas** — S (c2, r2)
- Se entra desde 1 con la llave A.
- Tres antorchas apagadas en las esquinas y un brasero encendido en el centro. Tocás el brasero, la espada se prende 4 s y prendés las antorchas de a una (alcanza para una o dos por viaje).
- Dos esqueletos aparecen al prender la segunda antorcha. **Enseña** a pelear con la espada en llamas.
- Con las tres encendidas se abre la reja norte.
- **Puertas:** sur → 1 (cerrojo, ya abierto); oeste → 4 (de un lado, se abre desde acá); este → 6 (abierta); norte → 8 (reja de antorchas).

**6. Los Barriles** — S (c3, r2)
- Murciélagos (2) y tres barriles comunes. Uno de los barriles es **explosivo** (rojo, con una marca), al lado de una pared con una grieta grande.
- Pegarle al barril explosivo: titila 2 s y explota. Rompe la pared y deja ver un **nicho** con raíces y un cofre: la **llave chica de sobra** y 50 de oro.
- La llave de sobra abre el cofre extra de la sala 8.
- **Enseña:** paredes agrietadas, barriles explosivos y que romper paredes paga.
- **Puertas:** sur → 3 (reja de palanca); oeste → 5 (abierta).

**7. Los Murciélagos** — S (c1, r1)
- **Puzzle:** emboscada. Al entrar se cierran las rejas. Cuatro murciélagos duermen colgados; se despiertan de a dos. Al final, un esqueleto.
- Al limpiar aparece un cofre: **llave chica B**.
- Una antorcha de la pared oeste tiene la llama inclinada hacia la pared (pista del muro falso).
- **Puertas:** este → 8 (abierta; la reja de combate solo se cierra durante la emboscada); oeste → 12 (**muro falso**).

**8. La Encrucijada** — S (c2, r1)
- Sala central. Una fuente seca, dos esqueletos de guardia y la **puerta grande** al norte, con el emblema de los Diez.
- **Cofre extra** detrás de una reja chica (con la llave de sobra del nicho de la sala 6): poción y materiales.
- **Puertas:** sur → 5; oeste → 7; este → 9 (**cerrojo**, con la llave B); norte → 10 (**puerta grande**).

**9. La Llave Grande** — S (c3, r1)
- **Puzzle combinado:** tres placas, dos bloques livianos y uno pesado, y un brasero.
  1. Bloques sobre dos placas; la tercera la apretás vos y se abre una reja chica con una antorcha adentro.
  2. Llevás fuego del brasero y la prendés antes de que se apague la espada.
  3. Se abre el cofre con brillo: **llave grande**.
- Mientras no está resuelto, se reinicia saliendo y entrando, y hay una palanca de "reinicio" con dibujo de flecha circular.
- **Para volver:** en la pared este hay una grieta sin barril cerca. Con las bombas (piso 3), se abre un nicho con un cofre de materiales.
- **Puertas:** oeste → 8 (cerrojo); norte → 11 (**de un lado**: se abre desde 11 y es el atajo de vuelta).

**10. El Élite** — M (c1–c2, r0)
- Sala ancha con columnas rotas y huesos. En el piso 1 el élite usa una sala M (40 × 12): la embestida del Capitán va en línea recta y le alcanza el ancho. Desde el piso 2, los élites usan salas L.
- **El Capitán Esqueleto:** esqueleto más grande, con escudo y aura roja.
  - Se cubre de frente (hay que esquivar y pegar de costado o de atrás).
  - Ataque especial: **embestida con escudo** en línea recta, avisada con un brillo de 0,8 s. Si choca contra una columna, queda aturdido 2 s.
  - A media vida llama a dos esqueletos.
- Botín seguro: materiales, oro y una pieza de equipo.
- **Puertas:** sur → 8 (puerta grande); este → 11 (se abre al ganar).

**11. El Descanso** — S (c3, r0)
- Fuente que cura (una vez por entrada al piso), altar de bendición (elegir 1 de 3), escalera al piso 2 y un farol.
- **Hecho en M4.5:** el altar ofrece 3 de 6 bendiciones; duran la incursión y hay uno por piso por incursión ([decisiones-m4-5.md](../decisiones-m4-5.md)).
- **Volver o seguir:** la escalera solo baja. Para volver: el pergamino de regreso (acá es el lugar más tranquilo para usarlo) o a pie, por el atajo de un lado a 9 y después 8 → 5 → 1 hasta la escalera de subida (§9).
- **Puertas:** oeste → 10; sur → 9 (de un lado).

**12. El Eco** — S (c0, r1)
- Secreta, detrás del muro falso de 7. Una sala redonda con un charco quieto y un hongo que brilla.
- Easter egg: si te quedás quieto 20 s, la música pasa a caja de música y del charco salen burbujas. Hay 30 de oro en el fondo del charco.
- **Puertas:** este → 7.

---

## 12. Pisos 2 a 5 (resumen)

**Piso 2, La Gruta de los Hongos (10 salas, más pelea que puzzle).** Hongos que brillan y dan luz cálida, y zonas en penumbra.
- **Pelea:** seis salas de combate: emboscadas de murciélagos entre los hongos, oleadas de babas y una sala donde los hongos se apagan y prenden mientras peleás.
- Nuevo, en dos salas de puzzle: placas que hay que apretar **con una baba** (atraerla y que salte encima) y muros falsos sin pista de llama (la pista es el polvo).
- Llaves: 2 chicas (las dan salas de pelea) + la grande detrás del único puzzle largo del piso (bloques, 8 movimientos).
- Dos paredes agrietadas sin barril, para volver con bombas.
- Pasillo oscuro (farol).
- Élite: **Baba Reina**, que se divide en babas chicas al recibir golpes fuertes.

**Piso 3, Las Minas (12 salas).** Rieles, vagonetas quietas, vigas y faroles de minero.
- **Cofre grande con las Bombas**, en la sala 9, después de una emboscada de dos oleadas.
- La segunda mitad del piso usa las bombas: rocas en el camino y una pared que abre un atajo a la entrada.
- Pozo (gancho).
- Easter egg: la baba coronada.
- Élite: **Gusano de Roca** grande, que se esconde bajo tierra y sale debajo del jugador. Avisa con grietas en el piso.

**Piso 4, El Osario (11 salas, más pelea que puzzle).** Nichos con huesos, velas y vitrales rotos por donde entra luz.
- **Pelea:** seis salas de combate: esqueletos arqueros detrás de rejas, oleadas de tres con esqueletos que salen de los nichos y un pasillo largo con emboscadas.
- Nuevo, en tres salas de puzzle: **caminos con luz** (dos salas, de 1 y 2 cristales) y antorchas en el orden que marcan los dibujos de la pared.
- **La Encapuchada** aparece en la sala anterior a la llave grande: cierra las rejas, llama esqueletos y se desvanece (historia.md §11.8).
- Agua honda (aletas) y pasillo oscuro (farol).
- Élite: **dos Capitanes Esqueleto** que se turnan para embestir.

**Piso 5, La Cámara del Juramento (11 salas + jefe).** Piedra tallada, columnas enteras, braseros, el emblema de los Diez en todas las puertas.
- **Puzzles que combinan todo:** bombas para encender antorchas lejos, un rayo de luz que se corta con un bloque, placas con babas.
- Llave grande del jefe detrás del puzzle de luz más largo (4 cristales).
- Pozo (gancho): materiales raros.
- Antes de la puerta del jefe, la nota de Simón en la mochila (historia.md §11.9).
- **El Rey Esqueleto** (sala XL 3 × 2), en tres fases. Los valores van en `data/enemies.json`.
  1. **Espada y escudo:** se cubre de frente, corta en arco y embiste. Las bombas le tiran el escudo por 3 s.
  2. **Huesos (a 66% de vida):** clava la espada en el piso y salen esqueletos de las tumbas de los costados (de a dos). Tira huesos en abanico.
  3. **Sin escudo (a 33%):** el escudo se parte. Más rápido, combo de tres cortes y un salto que hace temblar la sala y tira piedras del techo (con sombra de aviso).
  - Al morir: su última frase (historia.md §11.10), se apaga una luz al fondo de la sala y se abre el **portal** a la aldea.
- Después: sala de descanso con el portal, el cofre del jefe (pieza de equipo rara y material de jefe) y la escalera a la zona 2 (cerrada hasta la próxima actualización).
