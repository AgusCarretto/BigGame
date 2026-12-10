# Piso 4, El Osario: pulido, ronda 2

Las capturas `antes_*` y `despues_*` salen de `tools/capturas_piso4.gd`.

| # | Defecto (antes) | Arreglo |
|---|---|---|
| 1 | Con el ambiente cálido, el tinte de la ronda 1 volvía las columnas color arena: competían con el personaje. | Tinte gris frío (`#96a0a6`): con la luz cálida quedan piedra vieja. |
| 2 | El mural del relicario (el orden de las antorchas) quedaba debajo del botón "Mapa". | `"mural_x"` nuevo en el puzzle (`RoomPuzzle._build_mural`): el mural va centrado en la sala. |
| 3 | En el relicario, un nicho de la decoración se pisaba con el mural. | El relicario saca el nicho de la decoración (`"sin"`). |
| 4 | Los candelabros de pared tenían llamas de 1 px: de lejos parecían tridentes grises y no se sabía de dónde salía la luz. | Llamas de 3 px de ancho que se mueven por cuadro y un halo más fuerte (`osario.js`). |
| 5 | Al caer un gemelo, la barra compartida sumaba solo la vida de los que seguían en la escena: la barra saltaba hacia arriba. Y si el primero ya se había liberado, la barra daba un error al revisar el grupo. | La barra guarda la vida total al aparecer y cuenta como cero al que ya no está (`BossBar._group_max`); las revisiones del grupo aceptan enemigos liberados. |
