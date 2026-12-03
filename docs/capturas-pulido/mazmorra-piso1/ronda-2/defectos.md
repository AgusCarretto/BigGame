# Pulido del piso 1 (Las Galerías), ronda 2

Las capturas `antes_*` de esta ronda son las `despues_*` de la ronda 1. Los defectos van ordenados por cuánto se notan.

1. **Las grietas de la receta (`grieta`) siguen pareciendo ramitas** en todas las salas, aunque ya estén en gris. Rompe §3.1 (que no parezca hecho en Paint) y §3.9 (lectura antes que adorno). — arreglado: las saqué de la receta y `FloorWear` dibuja grietas finas que siguen las juntas de las losas (`desgaste.grietas`), con algún escalón, una ramita corta y el borde de abajo claro.
2. **Barriles y cajas debajo de los botones táctiles** (babas, murciélagos y entrada): un barril parecía estar adentro del botón de ataque. Rompe §3.9 (la decoración no tapa una pieza de juego). — arreglado: `Room._under_buttons` y `sin_solidos` en la receta. Ahí ya no van objetos sólidos; lo plano (musgo, huesos) sigue.
3. **Las manchas de la receta (`mancha`) salen anaranjadas** porque la luz aditiva las aclara. Rompe §2, Mazmorra. — arreglado: salen de la receta. Las manchas las pone `FloorWear`, sin luces.
4. **El bloque de empuje claro parece un almohadón**: se pierde en el piso iluminado y no tiene contorno (placas, llave grande). Rompe §3.2 (contorno LPC) y §3.9. — arreglado: contorno oscuro de 1 px y un tono apenas más bajo.
5. **El lado este se ve lechoso** (palancas, eco): ahí la luz de la antorcha lateral se suma a la de la pared norte. Rompe §4 (la luz marca puntos, no lava la sala). — mejorado: la luz lateral baja de 0,3 a 0,24.
6. **El musgo de la receta sale en fila de matas iguales** contra la pared norte (placas). Rompe §3.4 (nunca dos iguales pegados). — mejorado: `musgo_a` baja de 0,14 a 0,09.
7. **Las grietas nuevas son muy tenues** a escala 1: se ven de cerca, no de lejos. Rompe §3.6 (algo para mirar), poco. — pendiente: queda así a propósito, porque más fuertes competían con las juntas.
8. **Todas las baldosas rotas tienen la misma forma redondeada.** Rompe §3.4 (variedad). — pendiente para el pulido de la zona.
9. **El bloque pesado (con zunchos) y el liviano se distinguen solo por el hierro.** Rompe §4, lectura clara de puzzles. — pendiente: ya estaba en M2 y no aparece en el piso 1.
10. **La entrada no tiene nada en el piso que enseñe** (una marca o un dibujo de tiza). Rompe §3.7 (cada lugar cuenta algo). — pendiente para el M5: es contenido, no pulido.
11. **El charco del eco y de las babas sigue siendo verde lima** cuando lo toca la luz. Rompe §2. — mejorado en la ronda 1 (al 45%); queda como rastro de las babas.
