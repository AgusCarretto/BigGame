# Piso 3, Las Minas: pulido, ronda 2

Las capturas `antes_*` muestran el estado después de la ronda 1; las `despues_*` salen de `tools/capturas_piso3.gd`.

| # | Defecto (antes) | Arreglo |
|---|---|---|
| 1 | Donde una vía dobla (la entrada: baja del norte y sigue al este) quedaba un hueco en la esquina y un tope de más. | `Room._build_rails` arma un mapa de uniones por celda. Una punta pegada a una vía perpendicular dobla hacia ella con la pieza `curva` (de norte a este, volteada para las otras tres). |
| 2 | En el cruce las dos rectas se pisaban: durmientes de las dos vías amontonados en el centro. | Pieza `riel_x` (las dos vías, durmientes solo en las esquinas) en las celdas con tres o cuatro uniones. |
| 3 | Las vías que llegan a una puerta (cruce norte y sur, antorchas sur, la entrada) terminaban en un tope frente a la puerta: parecía que la vía no seguía. | Si la punta da al borde de la sala (`_at_edge`), la vía sigue por el hueco de la puerta, sin tope. |
| 4 | El cofre entre rocas del derrumbe estaba en la esquina sureste, debajo de los botones táctiles: en el celular no se veía. | Pasó a la esquina suroeste (`plantillas_piso3.js`, con la comprobación `tapa` de que las rocas lo encierran). |
| 5 | Una roca suelta del derrumbe (15, 9) quedaba debajo del botón de la bomba. | Movida a (14, 4). |
| 6 | El brillo del mineral (la guarida de la coronada, el pozo, el élite) no se veía: 0,14 de energía. | 0,3 de energía y 0,34 de escala: se lee como tesoro en la penumbra. |
| 7 | Las cuerdas de los puntales eran amarillo claro y se veían más que la madera. | Cuerda parda apagada (`#6e5e44`). |
| 8 | El vidrio de los faroles se veía verdoso y pálido bajo la luz de la sala. | Vidrio ámbar más cálido (`#d87a28`, `#f8a848`, `#ffd078`). |
| 9 | En el remate del Gusano de Roca, las piedras eran bolitas marrones redondas, como canicas. | Lajas de borde irregular (5 o 6 vértices) que giran al volar y quedan en el piso en un ángulo. |
| 10 | Los cristales del remate eran rombos de 6 × 10 que se perdían entre las monedas. | Cristales de 8 × 14 con la cara en sombra, el filo iluminado y un destello más arriba. |
| 11 | El halo de los faroles de pared no alcanzaba para leer la luz contra la pared teñida (ronda 1). | Con el vidrio nuevo y el brillo lateral de 0,36, el farol se ve prendido desde lejos. |

## Queda para más adelante

- La curva de la vía es cerrada (radio de media celda): se lee como unión, pero no es una curva amplia. Una curva de 2 × 2 celdas pediría reglas de vecindad más largas.
- Las rocas que tapan la salida este de "Las Rocas" quedan en parte debajo de los botones. La puerta está ahí y la barrera tiene que estar cerca: se ven por arriba y por la izquierda de los botones.
