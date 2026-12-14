# Menú del jugador, ronda 1 (R3.6b)

Capturas de `tools/capturas_menu.gd -- ronda-1 antes|despues` (1280 × 720). "Antes" es la pantalla de personaje de cuatro pestañas más el menú de pausa aparte; "después", el menú nuevo de seis pestañas. Ordenados por cuánto se notan.

| # | Defecto (antes) | Dónde | Regla | Estado |
|---|---|---|---|---|
| 1 | Dos menús distintos: la pausa (Continuar, Opciones, Título) flota sobre el juego sin oscurecer, y "Bolsa" abre otra pantalla. | 02, 04 | 9 (lectura) | Arreglado: un solo menú con fondo oscurecido. |
| 2 | "Bolsa +2" encima de "Menú" y "Bolsa" como nombre de los puntos. | 01, 02 | 9 | Arreglado: un solo botón "Menú +2" y los puntos en Equipo. |
| 3 | El panel es un rectángulo de un color con un borde fino: sin textura, sin luz ni sombra. | 04-08 | 1, 2 | Arreglado: marco de cuero con ribete dorado, costura y remaches (`tools/arte/menu.js`). |
| 4 | Pestañas de texto planas, sin íconos, y "Cerrar" pegado al borde (cortado). | 04 | 1, 9 | Arreglado: riel de pestañas grandes con ícono y ✗ adentro del marco. |
| 5 | Lo puesto solo se marca con un borde dorado en la grilla: no dice qué es, ni su tier, ni la ranura. | 04 | 9 | Arreglado: tarjetas de Arma, Armadura y Accesorio con nombre, tier y lo que dan. |
| 6 | La grilla tiene 22 casillas vacías que ocupan media pantalla. | 04 | 6 (sin zonas vacías de ruido) | Arreglado: 5 columnas, dos filas como mínimo y, después, vacías solo hasta completar la fila. |
| 7 | Las herramientas (caña, bombas, brújula) y los corazones no se ven en ningún lado. | 04 | 7 | Arreglado: fila de Herramientas en Equipo. |
| 8 | No hay trofeos: la Corona del Rey no aparece. | — | 7 | Arreglado: Colección → Trofeos, con la corona en su pedestal y los jefes. |
| 9 | El personaje está sobre una tarjeta plana. | 04 | 1, 5 | Arreglado: pedestal de piedra con musgo y una luz cálida detrás. |
| 10 | El mapa del diario no dice dónde estás. | 07 | 9 | Arreglado: "estás acá" que late, en el Diario y en Mapa. |
| 11 | El mapa de la mazmorra es otra pantalla, y la leyenda no explica las puertas; el cofre de la brújula parece dos flechas. | 09 | 9 | Arreglado: pestaña Mapa, leyenda con cerrojo, reja de puzzle y puerta grande, y el cofre dibujado como cofre. |
| 12 | Abrir y cerrar es instantáneo y mudo. | — | 8 (todo se mueve un poco) | Arreglado: desliz con un rebote chico, las pestañas entran de a una y suena al abrir, cerrar y cambiar. |
| 13 | Sin mando ni teclado. | — | — | Arreglado: LB/RB y Q/E cambian de pestaña, la cruz mueve el foco, B cierra, Start abre. |
| 14 | La barra de experiencia es un celeste plano sobre negro. | 04 | 1 | Arreglado: hueco con borde y brillo arriba. |

En la primera pasada del menú nuevo aparecieron cuatro más, ya arreglados antes de estas capturas: la velocidad tapada por el botón de Repartir, el "+2" del arma repetido, la bomba mostrando dos cuadros y la leyenda del mapa que separaba el ícono de su texto.
