# Pulido visual del piso 1 (hito M4.5): defectos

Ronda única sobre las 12 salas de Las Galerías y la pelea con el Capitán, contra la [biblia de arte](../../../diseno/biblia-de-arte.md).

- Capturas: `antes_XX_*.png` y `despues_XX_*.png` en esta carpeta (`tools/capturas_m4_5.gd -- salas antes|despues`), a 1280 × 720 como en el celular.
- Las salas 13 a 16 son la pelea con el Capitán (bloqueo, guardia abierta, aturdido, escudo roto).
- Ordenados de más a menos notorio.

| # | Qué se veía mal | Dónde | Regla | Estado |
|---|---|---|---|---|
| 1 | La barra del Capitán quedaba arriba en todo el piso después de entrar a su sala | `antes_11`, `antes_12` | §3.9 lectura | **Arreglado:** la barra se ve solo en la sala del élite |
| 2 | Espada en llamas: 34 brasas aditivas de 6 px formaban una mancha blanca a la altura de las piernas | `antes_01`, `antes_05` | §3.1, §5 (estela en llamas) | **Arreglado:** 18 brasas de 2 a 4 px, anaranjadas, a la altura de la mano |
| 3 | La fuente del descanso se quemaba en blanco con su propia luz | `antes_11` | §2 (mazmorra cálida), §3.9 | **Arreglado:** piedra teñida tibia y luz más chica y suave |
| 4 | El altar nuevo se veía como un bloque claro y liso, lavado por la luz | `antes_11` | §3.1 | **Arreglado:** sprite más oscuro y luz del cuenco a la mitad |
| 5 | El charco del eco era un disco gris chico; el hongo apenas se veía | `antes_12` | §3.1, §3.6 | **Arreglado:** charco de borde orgánico (cuatro elipses), barro y piedritas alrededor, agua azul que resiste el ámbar, reflejo del hongo; tres hongos de distinto tamaño con más luz. La decoración ya no se le encima |
| 6 | Las estrellitas del aturdido quedaban dentro de la calavera del Capitán y la flecha dorada la pisaba | `antes_15` | §3.9 | **Arreglado:** estrellitas y flecha arriba de la cabeza (el Capitán es 1,4 veces más grande) |
| 7 | El Capitán se quemaba en blanco (modulación más su luz roja) y perdía las sombras del hueso | `antes_13` a `antes_16` | §4 (siluetas claras) | **Mejorado:** hueso tibio más oscuro y luz roja más baja |
| 8 | Las paredes de abajo y de los costados eran una banda marrón lisa con una línea naranja | todas | §5 (mal), §3.1 | **Arreglado:** bloques de piedra trabados con junta, tono por bloque, canto claro y muescas en el borde |
| 9 | El pozo de las babas era negro plano, sin pared de adentro | `antes_02` | §5 (mal), §4 (pozos hondos) | **Arreglado:** pared interna de bloques que se oscurece, degradé al negro, raíces y piedritas en el fondo |
| 10 | Las bases de las palancas eran rectángulos lisos | `antes_03`, `antes_09` | §5 (mal) | **Arreglado:** piedra tallada de cuatro tonos con bisel, rajadura, esquina saltada y ranura de hierro con bulones |
| 11 | Los pedestales de las antorchas eran bloques de dos tonos | `antes_05` | §5 (mal) | **Arreglado:** zócalo de dos escalones, fuste de cuatro tonos con acanaladura, rajadura, musgo y capitel con moldura |
| 12 | La escalera de bajada era gris violácea, fuera de la paleta ámbar | `antes_11` | §2 (nada de violeta) | **Arreglado:** la misma piedra tibia que la escalera de subida |
| 13 | Dos montones de paja iguales pegados | `antes_03` | §3.4 | **Arreglado:** la decoración no repite la misma pieza a dos celdas o menos |

Pendientes que se vieron y quedan para otra ronda:

- El piso repite la misma losa en grilla (§5). Pide losas nuevas o un piso por máscara como el de la aldea.
- Los parches de baldosa rota son cuadrados de borde recto (§3.6). Pide máscaras de borde.
- El primer cuadro de la explosión sigue siendo una mancha blanca (§5).

## Rendimiento

FPS sin vsync en la PC (`tools/capturas_m4_5.gd -- fps`, promedio de dos corridas):

| Sala | Antes | Después |
|---|---|---|
| Entrada | 388 | 388 |
| Babas (con enemigos y pozo) | 463 | 463 |
| Élite | 265 | 266 |

- A mitad de la ronda la sala de las babas bajó a unos 405 (−12%). La causa era el charco del eco, que se volvía a dibujar en cada cuadro aunque estuviera en otra sala.
- Ahora el eco y el altar se dibujan solo cuando se ven. Los topes de pared y el pozo se arman una vez como texturas (una llamada por baldosa).
