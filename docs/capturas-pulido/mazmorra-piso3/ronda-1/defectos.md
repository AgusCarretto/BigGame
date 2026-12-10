# Piso 3, Las Minas: pulido, ronda 1

Las capturas `antes_*` y `despues_*` salen de `tools/capturas_piso3.gd`.

| # | Defecto (antes) | Arreglo |
|---|---|---|
| 1 | Las vigas de la pared norte (dos postes y un cabezal naranja) se leían como puertas abiertas: el jugador iba a probarlas. | `minas.js`: viga de un solo poste al medio, con cabezal y dos riostras en diagonal. |
| 2 | La madera (vigas, puntales, vagonetas, durmientes) era naranja saturado y plana, y competía con el personaje. | Paleta `WOOD` más vieja y gris. |
| 3 | Los rieles eran dos líneas casi blancas con durmientes naranjas: parecían una escalera y se veían más que los enemigos. | Hierro gastado (`IRON[2]`) con un brillo cada 9 px, una línea oscura debajo y durmientes oscuros. |
| 4 | Las vías empezaban y terminaban en seco en medio del piso (el socavón, las vagonetas, las rocas). | Topes de madera (`tope_h`, `tope_v`) donde la vía termina sobre el piso, sin pared ni otra vía. `Room._build_rails` los voltea según el lado. |
| 5 | La luz era demasiado naranja y clara (brillo 1,22): no se sentía una mina. | Ambiente `#e6cfb6` con brillo 1,08. |
| 6 | La pared era la piedra gris clara de las galerías, que parece de castillo y no de mina. | `"tinte"` nuevo en la pared de la receta (`Room._build_walls`): `#bfa894`, más oscura y terrosa. |
| 7 | Los faroles de pared eran chicos y apagados: no se leía de dónde salía la luz. | Farol más grande (vidrio de 11 × 12 y llama de 5 × 8), con un halo ámbar transparente; la luz y el brillo lateral, más fuertes (1,2 y 0,36). |
| 8 | Las rocas que se rompen con bombas tenían el color del piso y del mineral, y no se leía que fueran un obstáculo distinto. | Rocas más grandes y en gris frío (`ROCK_G`), con escombros grises. |
| 9 | El mineral de decoración se repetía (dos por sala) y parecía pan. | De 0 a 1 por sala (los montones que brillan de la guarida de la coronada quedan: es su tesoro). |
| 10 | La corona de la baba coronada eran tres puntitos amarillos: no se veía que fuera especial. | Corona de 11 × 7 con contorno oscuro, tres puntas, gemas y un brillo. |
| 11 | La explosión dejaba solo un humo oscuro de borde negro; el piso no cambiaba. | Anillo de polvo del tamaño del alcance, marca de quemado con brasas que dura 9 s (`DungeonFx.blast_marks`), y el humo del final se desvanece. |
| 12 | El montículo del gusano bajo tierra era una mancha plana, igual que las del piso. | Montículo con volumen (sombra, contorno y cima clara), temblor y un surco de tierra removida detrás (`RockWorm._trail`). |
| 13 | El pico y el mineral aparecían debajo de los botones táctiles (el pico se veía adentro del esquive). | Opción `"lejos_de_botones"` en las reglas de decoración (usa las zonas de `sin_solidos`). |
| 14 | El gusano de la sala de lección lo reemplazaba el sorteo (a veces había un esqueleto en lugar del gusano). | `"sin_sorteo": true` en la sala (`DungeonFloor.enemy_table`). |
