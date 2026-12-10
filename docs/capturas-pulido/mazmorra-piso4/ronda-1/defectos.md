# Piso 4, El Osario: pulido, ronda 1

Las capturas `antes_*` y `despues_*` salen de `tools/capturas_piso4.gd`.

| # | Defecto (antes) | Arreglo |
|---|---|---|
| 1 | Las columnas eran el mármol blanco de las galerías: lo más claro de la pantalla, más que el personaje. | `"color"` nuevo en la columna de la receta (`Room`): piedra gastada `#bfb09c`. |
| 2 | El piso se veía violáceo (la piedra gris con un ambiente pálido); la zona 1 no lleva violeta. | Ambiente más cálido (`#f6d6ac`, brillo 1,16). |
| 3 | El montón de huesos de la decoración (pieza LPC) se leía como paja. | Fuera del osario; la huesera propia, redibujada con huesos de 2 px y calaveras grandes de 10 × 9. |
| 4 | La Encapuchada de espaldas era un cono gris: parecía una piedra o una estatua. | Redibujada: capucha separada de los hombros, borde con luz, cordón pálido, ruedo deshilachado y capa verde muy oscura. |
| 5 | El vitral, con vidrios en filas, parecía una biblioteca. | Vidrios en rombos emplomados, con rombos rotos. |
| 6 | El vitral del rayo quedaba debajo del panel de vida (arriba a la izquierda). | La fuente del rayo pasó a la columna 8 (primer vitral) y 7 (segundo). |
| 7 | El segundo cristal del segundo vitral quedaba debajo del botón de esquive. | Cristal y ojo en la columna 14; el foso, en la 10 y 11. |
| 8 | En la sala de los nichos y en la de la Encapuchada, la decoración sumaba nichos sueltos pegados a los de las oleadas (dos juntos). | Las dos salas y los vitrales sacan el nicho de la decoración (`"sin"`). |
| 9 | La sala de los Capitanes era grande y oscura en el medio. | Velas en el piso, también lejos de la pared. |
| 10 | En la galería de los arqueros, el sorteo cambiaba a veces un arquero de atrás de la reja por un esqueleto, que quedaba encerrado sin poder pelear. | `"sin_sorteo"` en la sala. |
