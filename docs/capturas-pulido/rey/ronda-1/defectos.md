# Rey Esqueleto, ronda 1 de pulido

Capturas: `antes_*` (pelea recién armada) y `despues_*` (con los arreglos), las dos con `tools/capturas_rey.gd`.

| # | Defecto | Estado |
|---|---|---|
| 1 | La cámara seguía solo al jugador: el Rey quedaba cortado arriba y el globo de la intro, fuera de la pantalla | arreglado: `GameCamera.focus` (encuadra al Rey en la presentación y a medias durante la pelea) |
| 2 | En la transición el Rey se acostaba: un bulto rosado en el piso que no se entendía | arreglado: queda de pie, alza el arma y destella |
| 3 | La corona flotaba sobre la cabeza | mejorado: más baja (se terminó en la ronda 2) |
| 4 | El trono era chico al lado de un Rey al doble de tamaño | arreglado: trono al doble, con sombra y choque propios |
| 5 | La sala se veía vacía: piso liso entre el trono y la puerta | arreglado: candelabros contra la pared, piedritas, cadenas y manchas |
| 6 | Las piedras que caen parecían aros de fuego (borde rojo grueso) | arreglado: sombra oscura con borde fino y polvo que cae del techo |
| 7 | Las tumbas abiertas no tenían vida | arreglado: brillo verde y niebla que sale |
| 8 | Los textos nuevos salían en inglés o con la clave (traducciones sin reimportar) | arreglado: `--import` |
| 9 | El sello se rompía fuera de la pantalla | arreglado: la cámara va al sello mientras se parte |
| 10 | La última frase duraba demasiado en cámara lenta | arreglado: su duración se ajusta a la escala de tiempo |
| 11 | La fiesta del regreso pasaba de día ("esa noche") | pendiente → ronda 2 |
| 12 | El globo de la intro quedaba debajo del HUD | pendiente → ronda 2 |
