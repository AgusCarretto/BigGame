# Aldea y altar, ronda 2: defectos

`antes_*`: al cerrar la ronda 1. `despues_*`: la versión publicada. Los que no tienen captura los encontraron los tests nuevos. Son ocho: no se vieron más.

| # | Captura y lugar | Defecto | Regla | Estado |
|---|---|---|---|---|
| 1 | 01 cabaña, secadero | Sombra gorda y corrida, como de una roca: el secadero parecía flotar. | Sombra bajo todo, a su medida | arreglado: una franja finita al pie |
| 2 | 03 letrero, tronco caído | El tronco flotaba unos píxeles sobre su sombra (era así en toda la región). | Objetos bien apoyados | arreglado: apoya |
| 3 | 02 sendero de noche | Los faroles de piedra casi no alumbraban: el camino se perdía. | La luz guía | arreglado: más fuertes; marcan el recorrido |
| 4 | 04 altar, costados | Las flores quedaban metidas entre las llamas de las velas. | Siluetas claras | arreglado: crecen al costado de los escalones |
| 5 | 05 sendero, faroles | Las matas tapaban el pie de tres faroles. | Objetos bien apoyados | arreglado: ninguna mata delante de un farol |
| 6 | Toda la aldea (`village_edges_test`) | Rocas, tocones, macetas y el estante de Rosa chocaban hasta 13 px menos que lo dibujado: se los pisaba. | Lo que tiene altura no se pisa | arreglado: chocan lo que miden |
| 7 | Puertas de los vecinos | Con su choque real, las macetas pegadas a la puerta estorbaban el paso. | Se juega cómodo | arreglado: a los costados |
| 8 | Huertas (`village_test`) | Las plantas chocaban 3 px más abajo de donde se ordenan. | Orden de dibujo | arreglado |
