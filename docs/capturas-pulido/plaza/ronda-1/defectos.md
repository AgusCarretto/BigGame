# Plaza nueva, ronda 1 (R3.5)

Antes: `antes_01..08_*.png` (la plaza ya separada, antes de esta ronda). Después: `despues_01..08_*.png`, mismo encuadre (`tools/capturas_r3_5.gd -- plaza <etiqueta> <carpeta>`, 1280 × 720, tiempo despejado).

Ordenados por cuánto se notan.

| # | Defecto | Dónde | Regla de la biblia | Estado |
|---|---|---|---|---|
| 1 | La huerta cercada de la casa J quedó justo delante de la puerta de la casa I (que se corrió al este para dejar lugar a la plazoleta): la puerta se ve tapada por la cerca. | 07, centro | §3.9 lectura antes que adorno | arreglado: la huerta de J sale (lleva macetas en la puerta) |
| 2 | Entre la calle y el camino empedrado del norte no había camino: pasto y un árbol entre la herrería y la tienda. Desde la plaza no se leía por dónde se va a la boca (la ruta del primer día). | 04, arriba | §3.9; "si algo queda lejos, que el camino lo invite" | arreglado: camino de tierra de la calle al empedrado, sin el árbol |
| 3 | La plazoleta de noche quedaba a oscuras: el tablero y el puesto sin farol (solo los dos del puente). | 06 | §2 noche: cada calle con un farol a la vista | arreglado: farol en la esquina de la plazoleta |
| 4 | Banco y bebedero alineados uno al lado del otro en el borde de abajo, como en grilla; un bebedero de animales no tiene qué hacer en una plazoleta. | 05, abajo | §4 desorden creíble | arreglado: el bebedero va junto a la casa del granjero, con el fardo y un balde |
| 5 | La mitad este de la plaza era un campo de piedras de unos 6 × 4 tiles sin nada. | 01 y 08, derecha | §3.6 cada pantalla tiene algo para mirar | arreglado: dos arbolitos en maceta junto al banco del este y una maceta de flores en la esquina |
| 6 | Un fardo de heno suelto en el borde oeste de la plaza, sin nada que lo explique. | 01 y 08, izquierda | §4 desorden creíble | arreglado: el fardo está junto a la casa del granjero |
| 7 | Hueco de pasto liso en la calle donde estaba la casa del granjero (unos 8 × 5 tiles entre la tienda y la casa celeste). | 08, arriba a la derecha | §3.6 | arreglado: un árbol, arbustos y flores |
| 8 | Pasto vacío entre el camino del sur, la casa J y el maizal. | 07, abajo al centro | §3.6 | mejorado: un árbol y un arbusto (quedan el pasto alto y las flores que había) |
| 9 | La plazoleta no tenía la capa chica: solo piedras y piezas grandes. | 05 | §4 densidad en capas | arreglado: maceta de flores junto al tablero, helecho junto al banco y una canasta en el puesto |
| 10 | El cofre de guardado junto a la fuente se pierde un poco de noche (los faroles están en las esquinas). | 03, centro | §3.9 | pendiente: se lee, y un farol más en el centro taparía la fuente; si molesta en el celular, un brillo chico en el cofre |
| 11 | La casa C (granjero) y la de Mirta (4) se mudaron al sur sin camino propio. | 07 y 08 | §3.9 | arreglado: callejones hasta el camino del sur (ya en la redistribución) |
| 12 | El "se trabó 4 veces" del recorrido al ir hacia Don Elías (frente a la estatua). | recorrido | §3.9 | pendiente: viene de antes (R2) y no es de la plaza: el robot del recorrido camina derecho y choca con Simón y Elías. Con la plaza nueva tarda lo mismo o menos (6,4 s contra 7,3 s). |

Piezas usadas, todas del arte que ya estaba: `macetas_int` (arbolito), `macetas` (flores, helecho), `canastas`, `baldes`, `farol`, `bebedero_lpc`, `fardos`, árboles y arbustos de la región. Van en `recipe.sueltos` (`tools/mapas/region.js`; `Village._build_loose`).
