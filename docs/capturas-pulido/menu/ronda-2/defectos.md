# Menú del jugador, ronda 2 (R3.6b)

Arranca de `ronda-1/despues_*.png` y busca defectos nuevos en el menú nuevo. Después: `ronda-2/despues_*.png`.

| # | Defecto | Dónde (ronda-1) | Regla | Estado |
|---|---|---|---|---|
| 1 | La barra de desplazamiento es la gris de Godot: rompe el cuero y el oro. | despues_05 (Diario) | 1 | Arreglado: barra angosta oscura con manija dorada (`MenuArt.style_scroll`). |
| 2 | Lo que todavía no tenés (corazón, jefes) es una mancha negra que parece un agujero en el hueco. | 02, 08 | 9 | Arreglado: silueta ciruela apagada (`MenuArt.MISSING`), como las ranuras vacías. |
| 3 | Los peces que faltan son negro sobre hueco negro: no se ve la forma. | 07 | 9 | Arreglado: tarjeta clara de fondo y la silueta encima. |
| 4 | Los botones Menú y Mapa de arriba son los grises de Godot, de otro juego. | 01 | 1, 2 | Arreglado: la pieza de botón del menú, un poco transparente. |
| 5 | El diario apretaba el "Ahora:" en una columna de 150 px (cuatro renglones). | 05 | 9 | Arreglado (en ronda 1, segunda pasada): el "Ahora:" va a lo ancho arriba. |
| 6 | "Encargos de Don Elías para cobrar" se salía del marco. | 05 | 9 | Arreglado: va en la lista, con corte de línea. |
| 7 | En Mapa (superficie) la mitad derecha queda vacía y las marcas no dicen de qué misión son. | 06 | 6, 9 | Arreglado: debajo de la leyenda, las misiones numeradas. |
| 8 | La vitrina de trofeos: la corona flotaba sobre el pedestal y el texto de abajo se encimaba. | 08 | 5 | Arreglado: la corona apoyada y el texto con su ancho. |
| 9 | Los jefes de la vitrina no decían en qué piso están. | 08 | 9 | Arreglado: "Piso N" a la derecha, en verde si ya cayó. |
| 10 | La casilla elegida de la Bolsa no se distinguía de lo puesto (las dos doradas). | 04 | 9 | Arreglado: esquinas claras en la elegida; lo puesto lleva ✓. |
| 11 | La leyenda de la Bolsa (qué es el ✓ y el naranja) no estaba. | 03 | 9 | Arreglado: "✓ Puesto" arriba y "Naranja: se pierde si caés" cuando hay algo en riesgo. |
| 12 | El texto de las herramientas queda gris después de tocar una. | 02 | 9 | Arreglado: pasa a claro al elegirla. |
| 13 | El encabezado repite el nombre de la pestaña elegida. | todas | — | Pendiente, a propósito: confirma dónde estás, y en el celular la pestaña puede quedar bajo el dedo. |
| 14 | El nombre largo de algunos peces se corta ("Trucha ar…"). | 07 | 9 | Pendiente: la celda es de un tercio del ancho; el nombre entero se lee al pescarlo y en la tienda. |

También: las Opciones del título usan el marco y los botones nuevos (`despues_11_titulo_opciones.png`).
