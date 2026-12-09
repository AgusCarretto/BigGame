# Pulido del piso 2 (La Gruta de los Hongos), ronda 1

Capturas a 1280 × 720 con `tools/capturas_piso2.gd` (`antes_*.png` y `despues_*.png`). Ordenados de lo que más se nota a lo que menos.

| # | Defecto | Dónde | Regla de la biblia | Estado |
|---|---|---|---|---|
| 1 | El ambiente se ve gris y frío, no "ámbar verdoso": el piso de piedra queda apagado. | todas (`antes_01`, `antes_09`) | §2 Mazmorra: cálida, nada de gris azulado | **Arreglado:** ambiente `#ece2ac` × 1,2 en `recetas/gruta.json` (sigue arriba del 60 %). |
| 2 | Las columnas de piedra tallada salen casi blancas y apiladas parecen una cerca; no son de una gruta. | `antes_06_bloques`, `antes_09_reina` | §3.1 (nada plano), §3.3 (coherencia), identidad del piso | **Arreglado:** estalagmitas propias (`tools/arte/gruta.js`, tres variantes al azar y espejadas; `Room` sortea entre `piezas`). |
| 3 | La sala de la Reina es un piso gris enorme y vacío. | `antes_09*` | §3.6 (cada pantalla tiene algo para mirar) | **Mejorado:** hongos que brillan, huesos y esporas en el medio. Sigue en la ronda 2. |
| 4 | Los charcos teñidos de verde oscuro parecen hojas y se repiten por todos lados. | `antes_02b`, `antes_03`, `antes_09` | §3.4 (nada igual pegado), §3.9 (lectura) | **Arreglado:** charcos claros y pocos (`#c0e4c8`, 0,35, prob. 0,006 a 0,02). |
| 5 | Los resplandores de los hongos del piso son manchas blancas grandes; uno cae debajo del botón de esquivar. | `antes_02b`, `antes_01` | §3.8 (luces que respiran, suaves), §3.9 | **Arreglado:** resplandor más chico y tenue; la decoración que brilla no va debajo de los botones (`_under_buttons`). |
| 6 | Las esporas naranjas sueltas parecen confeti repetido. | `antes_01`, `antes_09` | §3.4 | **Arreglado:** 0 a 1 por sala y casi nada en las manchas. |
| 7 | Los hongos de la pared son manchas amarillas planas. | `antes_01` (arriba) | §3.1 y §3.2 (tres tonos, contorno, luz arriba a la izquierda) | **Mejorado:** cuatro tonos, borde de abajo que brilla, laminillas alternadas, pie y un cuarto sombrero. |
| 8 | El polvo del muro falso casi no se ve. | `antes_05_polvo` | §3.9 (lo que se golpea se distingue) | **Mejorado:** más partículas, más grandes y que duran más. |
| 9 | Las baldosas rotas de la sala del polvo parecen pozos negros. | `antes_05_polvo` | §3.9 | **Mejorado:** una sola en el polvo y 0 a 1 en el resto. Sigue en la ronda 2 (quedan en el apagón). |
| 10 | El apagón queda gris, no oscuro. | `antes_07b_apagon_oscuro` | §2 (la única oscuridad de verdad es la del farol; el apagón es un aviso breve) | **Arreglado:** sombra del apagón 0,7 (antes 0,6); los personajes siguen claros arriba de la sombra. |
| 11 | Los charcos de baba del remate son de un verde menta parejo. | `antes_09e_remate` | §3.1 | **Pendiente** para la ronda 2. |
| 12 | Un hongo de la pared se ve a través del botón "Mapa". | `antes_02b` (arriba a la derecha) | §3.9 | **Pendiente:** pasa igual con las antorchas del piso 1 (mismo lugar de la pared); se decide para todos los pisos juntos. |

FPS (`tools/medir_fps_piso2.gd`, PC): antes de la ronda, entrada 469, apagón 207, Reina 512, gruta secreta 444 (promedio 408).
