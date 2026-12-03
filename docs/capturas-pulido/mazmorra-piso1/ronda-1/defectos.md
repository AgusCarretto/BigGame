# Pulido del piso 1 (Las Galerías), ronda 1

Capturas: `antes_XX_*.png` y `despues_XX_*.png` (`tools/capturas_r2.gd -- 3`). Ordenados por cuánto se notan.

1. **Las baldosas rotas parecen bichos peludos** (antorchas, encrucijada, élite). Es un pozo de borde difuso, y las grietas que salen en estrella hacen de patas. Rompe §3.9 (lectura antes que adorno: no puede parecer un enemigo) y §4, siluetas claras. — arreglado: polígono de bordes rectos, sombra arriba y tierra abajo (era al revés y parecía un bulto), sin las luces de la sala (la luz aditiva lo volvía marrón claro) y a veces una grieta corta
2. **Los charcos verdes con contorno (`charco`) parecen restos de baba** (antorchas, élite). Se confunden con un enemigo muerto. Rompe §3.9. — mejorado: fuera de la receta base; en las babas y el eco quedan más tenues (45%) y verdosos, como rastro
3. **Las losas oscuras salen en bloques cuadrados** (`tonos`: élite, encrucijada, explosión). Parecen un error de carga, no desgaste. Rompe §3.1 (nada de rectángulos de un color). — arreglado: sin `tonos`; la variación queda en el desgaste
4. **El musgo de la receta (`musgo_a/b`) es verde azulado y saturado**: parecen arbustos azules contra la piedra ámbar (todas las salas). Rompe §2, Mazmorra: nada de gris azulado; el acento es beige y gris tibio. — arreglado: teñido a oliva (#c4b47a) y al 75%
5. **Las grietas de la receta (`grieta`) son rojizas** y parecen raíces o ramitas rojas. Rompe §2, Mazmorra (acento piedra beige y gris tibio). — mejorado: más grises y la mitad; en la ronda 2 se reemplazan
6. **La explosión todavía arranca con un núcleo blanco amarillento enorme.** Rompe §4, efectos con peso: el destello es corto y el fuego tiene color. — arreglado: arranca naranja (fuego) y va a brasa clara; su propia luz no la aclara (`light_mask = 0`) y el pico baja de 1,7 a 1,3
7. **La antorcha lateral baja del lado este queda debajo de los botones táctiles** (todas las salas). Rompe §4, la luz marca puntos de interés: una luz que no se ve no aporta. — arreglado: del lado este solo la fila 4 (`filas_este`)
8. **Las manchas de la receta (`mancha`, #6a5848 al 55%) salen anaranjadas** y se leen como barro u óxido; hay demasiadas. Rompe §2, Mazmorra (gris tibio). — mejorado: más grises, menos y al 35%; en la ronda 2 se sacan
9. **El musgo del desgaste (`FloorWear`) sale amarillento** bajo la luz ámbar (descanso). Rompe §2. — arreglado: más oscuro y al 65%
10. **Las pilas de huesos (`huesos`) parecen paja o un nido** (élite, encrucijada). Rompe §3.7 (cada lugar cuenta algo: tiene que leerse como huesos). — arreglado: sin el tinte marrón (#a89c90): ahora se leen como huesos
11. **Las grietas que salen de las baldosas rotas cruzan las juntas** sin seguirlas, como dibujadas encima. Rompe §3.1. — arreglado: las grietas siguen ejes y son cortas
