# Mazmorra, zona 1: las Cuevas (pisos 1 a 5)

Diseño de los pisos 1 a 5: salas, puertas, llaves, puzzles, secretos y el jefe. Reemplaza a los pisos de una sola sala de la v0.2 (`data/rooms/piso1..5.txt`). La historia del jefe está en [historia.md](historia.md); los assets, en [assets-faltantes.md](assets-faltantes.md).

❓ = algo que quiero que confirmes.

---

## 1. Estructura

- **Cada piso es un mapa de 10 a 15 salas** conectadas por puertas, al estilo de una mazmorra de Zelda.
- **Las salas salen de plantillas hechas a mano.** El orden de las salas de cada piso **es fijo** (también hecho a mano), así los puzzles, las llaves y los secretos están pensados. Lo que varía en cada bajada, con una semilla: qué enemigos salen de cada grupo, el botín de los cofres chicos y la decoración suelta. ❓ (Alternativa: armar el orden al azar con reglas. Es mucho más difícil que las llaves tengan sentido.)
- **Cada piso termina en la sala del élite** (pisos 1 a 4) o en la del jefe (piso 5), detrás de la **puerta grande**. Después está la sala de descanso con la escalera.
- **Temas de los pisos:**

| Piso | Nombre | Salas | Nuevo en este piso | Élite o jefe |
|---|---|---|---|---|
| 1 | Las Galerías | 14 | combate, palancas, placas, bloques, antorchas, llaves | Capitán Esqueleto |
| 2 | La Gruta de los Hongos | 12 | placas que sostiene un enemigo, muros falsos, oscuridad parcial | Baba Reina |
| 3 | Las Minas | 13 | **cofre grande: las Bombas**; rocas y paredes agrietadas; volver al piso 1 y 2 | Gusano de Roca |
| 4 | El Osario | 14 | caminos con luz (espejos), antorchas en orden, la Encapuchada | Dos Capitanes Esqueleto |
| 5 | La Cámara del Juramento | 11 + jefe | todo combinado; llave grande del jefe | **El Rey Esqueleto** |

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
- **Brújula de Alma** (regalo de Simón antes de la primera bajada, ver historia.md §10.4): se lleva siempre, en todas las zonas.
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
| **Bloques** | caminar contra un bloque 0,4 s lo empuja un tile. Hay bloques livianos (se empujan) y pesados (no se mueven) | máximo 6 movimientos en la zona 1. Salir y volver a entrar reinicia la sala |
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
- **Para volver:** los pisos 1 y 2 tienen tres paredes agrietadas sin barril. Con bombas, al volver, hay salas secretas con cofres y la llave de sobra.
- **Fuera de la mazmorra:** rompe la roca de la cueva de la cascada y la pared de la bodega de Don Elías (mundo.md §7).

### Zonas que piden ítems futuros

La zona 1 muestra caminos que todavía no se pueden usar, para que el jugador sepa que va a volver:

| Ítem | Zona | Qué bloquea en la zona 1 |
|---|---|---|
| **Gancho** | 2 | pozos con un poste del otro lado (pisos 1, 3 y 5): cofres con materiales raros |
| **Farol** | 3 | pasillos de oscuridad total, donde la brújula no funciona (pisos 2 y 4): lleva a un atajo y a un easter egg |
| **Aletas** | 4 | agua honda en el piso 4: sala secreta con el pez de la cueva |

## 8. Secretos y easter eggs

- **Cada secreto tiene una pista:** grieta, baldosa distinta, polvo que se mueve con una corriente de aire, una antorcha cuya llama se inclina hacia la pared o el tintineo de la brújula.
- **Tipos:** paredes agrietadas, muros falsos, cofres escondidos detrás de columnas, salas a las que solo se llega desde un atajo.
- **Easter eggs de la zona 1** (uno por piso):
  1. **La sala del eco** (piso 1): si te quedás quieto 20 s, la música pasa a una versión de caja de música. ❓
  2. **El esqueleto de la nota** (piso 2): un esqueleto sentado con una nota: "Fui a buscar leche. Vuelvo en cinco minutos." Al lado, una botella de leche vacía.
  3. **La baba coronada** (piso 3): una baba chiquita con corona que huye. Si la alcanzás, deja caer la corona (cosmético).
  4. **El pozo de los deseos** (piso 4): tirar una moneda; a la décima, devuelve una moneda vieja de oro.
  5. **La firma** (piso 5): "Carretto Inc." grabado en una piedra, con una baba dibujada. ❓
- **Mensajes en las paredes:** dibujos de los Diez y frases cortas que se leen como decoración (historia.md §6).

## 9. Morir

**Al morir, se reinicia el piso.**

- Aparecés en la entrada del piso donde moriste, con la vida llena.
- **Vuelven:** los enemigos, los puzzles, las llaves chicas y los cofres chicos.
- **Se conservan:** el cofre grande (las Bombas), el mapa, la llave grande si ya la tenías, los atajos abiertos de un lado y las paredes rotas.
- **Se pierde:** el oro y los materiales que juntaste **en ese piso**. Lo de los pisos anteriores de la bajada se conserva.
- Si morís tres veces en el mismo piso, aparece la opción "Volver a la aldea" (sin castigo extra).
- ❓ **Esto cambia la regla actual** (hoy, al morir, volvés a la aldea, perdés el oro de la bajada y el 25% del guardado). Recomiendo la nueva: con salas y puzzles fijos, empezar de cero la zona entera sería muy castigador. El "¿sigo o vuelvo?" se mantiene porque volver desde la escalera guarda todo.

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

Tutorial. Se aprende todo de a una cosa: combate, palanca, placa, bloque, antorcha, llave chica, pared agrietada, llave grande y élite. Recorrido principal: unos 8 minutos.

### Mapa

Grilla de 5 × 4 celdas. Norte arriba; se entra por el sur.

```
               c0            c1            c2            c3            c4
                       +---------------------------+-------------+
 r0                    |       11 ÉLITE (L)        = 12 DESCANSO |
         +-------------+-------------+------#------+------v------+
 r1      |   13 ECO    % 8 MURCIÉL.  = 9 ENCRUCIJ. ¤10 LLAVE GR. |
         +-------------+-------------+------!------+-------------+-------------+
 r2      |   6 POZO    |  4 PLACAS   < 5 ANTORCHAS = 7 BARRILES  * 7S SECRETA  |
         +------=------+------!------+------¤------+------!------+-------------+
 r3      |        2 BABAS (M)        =  1 ENTRADA  = 3 PALANCAS  |
         +---------------------------+-------------+-------------+
```

Puertas: `=` abierta · `!` reja (de combate o de puzzle) · `¤` cerrojo · `#` puerta grande · `%` muro falso · `*` pared agrietada · `<` y `v` de un lado (la punta señala hacia dónde lleva el atajo; se abre desde el otro lado). Las salas 4, 7 y 10 no tienen puerta al norte.

### Recorrido principal

1 Entrada → 2 Babas (combate) → 4 Placas (llave chica A) → 1 → cerrojo → 5 Antorchas → 9 Encrucijada → 8 Murciélagos (llave chica B) → 9 → cerrojo → 10 Llave grande → 9 → puerta grande → 11 Élite → 12 Descanso.

Opcional: 3 Palancas → 7 Barriles → 7S Secreta; 6 Pozo (gancho, más adelante); 13 Eco (muro falso).

### Las salas

**1. Entrada** — S (c2, r3)
- Escalera que baja desde la superficie, dos braseros y la piedra con el dibujo de los Diez.
- Un cartel con los controles (joystick, atacar, esquivar), con dibujos además de texto.
- Un dibujo en tiza en la pared: dos chicos con espadas de palo y una "S" (Simón estuvo acá de chico).
- **Puertas:** oeste → 2 (abierta), este → 3 (abierta), norte → 5 (**cerrojo**). El cerrojo se ve primero: el jugador entiende que va a necesitar una llave.

**2. Las Babas** — M horizontal (c0–c1, r3)
- **Puzzle:** matar a todos. Al entrar se baja la reja: 3 babas, y una segunda oleada de 2 babas más un murciélago.
- Columnas para esquivar alrededor y charcos decorativos.
- **Puertas:** este → 1; norte (c1) → 4 (**reja de combate**: se abre al limpiar); norte (c0) → 6 (abierta).

**3. Las Palancas** — S (c3, r3)
- La sala está partida por una reja con una gema azul. Hay dos palancas: una azul y una roja. La roja abre una reja que encierra un cofre chico (oro).
- La azul abre la reja al norte (→ 7) por 8 s. Hay que pegarle y correr.
- **Enseña:** palancas y colores. Es opcional.
- **Puertas:** oeste → 1; norte → 7 (reja de palanca).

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
- **Puertas:** sur → 1 (cerrojo, ya abierto); oeste → 4 (de un lado, se abre desde acá); este → 7 (abierta); norte → 9 (reja de antorchas).

**6. El Pozo** — S (c0, r2)
- Un pozo que cruza la sala de lado a lado. Del otro lado, sobre una plataforma, un cofre grande cerrado y un poste de madera.
- No se puede cruzar. Una baba duerme al borde.
- Es la promesa del **gancho** (zona 2): el cofre tiene la **Bolsa de bombas grande** (+5).
- **Puertas:** sur → 2.

**7. Los Barriles** — S (c3, r2)
- Murciélagos (2) y tres barriles comunes. Uno de los barriles es **explosivo** (rojo, con una marca), al lado de una pared con una grieta grande.
- Pegarle al barril explosivo: titila 2 s y explota. Rompe la pared.
- **Enseña:** paredes agrietadas y barriles explosivos.
- **Puertas:** sur → 3 (reja de palanca); oeste → 5 (abierta); este → 7S (**pared agrietada**).

**7S. La Sala Secreta** — S (c4, r2)
- Una cueva chica con raíces, un cofre (**llave chica de sobra** + 50 de oro) y dibujos de tiza: dos chicos, un lago, un pez enorme. Abajo, con letra de nene: "S y {nombre} estuvieron acá. Algún día vamos a pescar al Viejo Bigotes."
- Momento lindo, sin diálogo.
- La llave de sobra abre el cofre extra de la sala 9.
- **Puertas:** oeste → 7.

**8. Los Murciélagos** — S (c1, r1)
- **Puzzle:** emboscada. Al entrar se cierran las rejas. Cuatro murciélagos duermen colgados; se despiertan de a dos. Al final, un esqueleto.
- Al limpiar aparece un cofre: **llave chica B**.
- Una antorcha de la pared oeste tiene la llama inclinada hacia la pared (pista del muro falso).
- **Puertas:** este → 9 (abierta; la reja de combate solo se cierra durante la emboscada); oeste → 13 (**muro falso**).

**9. La Encrucijada** — S (c2, r1)
- Sala central. Una fuente seca, dos esqueletos de guardia y la **puerta grande** al norte, con el emblema de los Diez.
- **Cofre extra** detrás de una reja chica (con la llave de sobra de 7S): poción y materiales.
- **Puertas:** sur → 5; oeste → 8; este → 10 (**cerrojo**, con la llave B); norte → 11 (**puerta grande**).

**10. La Llave Grande** — S (c3, r1)
- **Puzzle combinado:** tres placas, dos bloques livianos y uno pesado, y un brasero.
  1. Bloques sobre dos placas; la tercera la apretás vos y se abre una reja chica con una antorcha adentro.
  2. Llevás fuego del brasero y la prendés antes de que se apague la espada.
  3. Se abre el cofre con brillo: **llave grande**.
- Se reinicia saliendo y entrando, y hay una palanca de "reinicio" con dibujo de flecha circular.
- **Puertas:** oeste → 9 (cerrojo); norte → 12 (**de un lado**: se abre desde 12 y es el atajo de vuelta).

**11. El Élite** — L (c1–c2, r0)
- Sala grande con columnas rotas y huesos.
- **El Capitán Esqueleto:** esqueleto más grande, con escudo y aura roja.
  - Se cubre de frente (hay que esquivar y pegar de costado o de atrás).
  - Ataque especial: **embestida con escudo** en línea recta, avisada con un brillo de 0,8 s. Si choca contra una columna, queda aturdido 2 s.
  - A media vida llama a dos esqueletos.
- Botín seguro: materiales, oro y una pieza de equipo.
- **Puertas:** sur → 9 (puerta grande); este → 12 (se abre al ganar).

**12. El Descanso** — S (c3, r0)
- Fuente que cura (una vez), altar de bendición (elegir 1 de 3), escalera al piso 2 y un farol.
- **Volver o seguir:** la escalera ofrece "Bajar al piso 2" o "Volver a la aldea" (por la salida de un lado → 10 → 9 → … o con el pergamino de regreso). ❓ ¿Desde el descanso del piso se puede volver directo a la aldea? Hoy solo se vuelve por el portal.
- **Puertas:** oeste → 11; sur → 10 (de un lado).

**13. El Eco** — S (c0, r1)
- Secreta, detrás del muro falso de 8. Una sala redonda con un charco quieto y un hongo que brilla.
- Easter egg: si te quedás quieto 20 s, la música pasa a caja de música y del charco salen burbujas. Hay 30 de oro en el fondo del charco.
- **Puertas:** este → 8.

---

## 12. Pisos 2 a 5 (resumen)

**Piso 2, La Gruta de los Hongos (12 salas).** Hongos que brillan y dan luz, y zonas en penumbra.
- Nuevo: placas que hay que apretar **con una baba** (atraerla y que salte encima) y muros falsos sin pista de llama (la pista es el polvo).
- Llaves: 2 chicas + la grande detrás de un puzzle de bloques de 8 movimientos.
- Pasillo oscuro (farol).
- Élite: **Baba Reina**, que se divide en babas chicas al recibir golpes fuertes.

**Piso 3, Las Minas (13 salas).** Rieles, vagonetas quietas, vigas y faroles de minero.
- **Cofre grande con las Bombas**, en la sala 9, después de una emboscada de dos oleadas.
- La segunda mitad del piso usa las bombas: rocas en el camino y una pared que abre un atajo a la entrada.
- Pozo (gancho).
- Easter egg: la baba coronada.
- Élite: **Gusano de Roca** grande, que se esconde bajo tierra y sale debajo del jugador. Avisa con grietas en el piso.

**Piso 4, El Osario (14 salas).** Nichos con huesos, velas y vitrales rotos por donde entra luz.
- Nuevo: **caminos con luz** (tres salas, de 1 a 3 cristales) y antorchas en el orden que marcan los dibujos de la pared.
- **La Encapuchada** aparece en la sala anterior a la llave grande: cierra las rejas, llama esqueletos y se desvanece (historia.md §10.8).
- Agua honda (aletas) y pasillo oscuro (farol).
- Élite: **dos Capitanes Esqueleto** que se turnan para embestir.

**Piso 5, La Cámara del Juramento (11 salas + jefe).** Piedra tallada, columnas enteras, braseros, el emblema de los Diez en todas las puertas.
- **Puzzles que combinan todo:** bombas para encender antorchas lejos, un rayo de luz que se corta con un bloque, placas con babas.
- Llave grande del jefe detrás del puzzle de luz más largo (4 cristales).
- Pozo (gancho): materiales raros.
- Antes de la puerta del jefe, la nota de Simón en la mochila (historia.md §10.9).
- **El Rey Esqueleto** (sala XL 3 × 2), en tres fases. Los valores van en `data/enemies.json`.
  1. **Espada y escudo:** se cubre de frente, corta en arco y embiste. Las bombas le tiran el escudo por 3 s.
  2. **Huesos (a 66% de vida):** clava la espada en el piso y salen esqueletos de las tumbas de los costados (de a dos). Tira huesos en abanico.
  3. **Sin escudo (a 33%):** el escudo se parte. Más rápido, combo de tres cortes y un salto que hace temblar la sala y tira piedras del techo (con sombra de aviso).
  - Al morir: su última frase (historia.md §10.10), se apaga una luz al fondo de la sala y se abre el **portal** a la aldea.
- Después: sala de descanso con el portal, el cofre del jefe (pieza de equipo rara y material de jefe) y la escalera a la zona 2 (cerrada hasta la próxima actualización).
