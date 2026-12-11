# Pulido visual del piso 5, La Cámara del Juramento (M5.4a)

Dos rondas, cada una con sus capturas `antes_*` y `despues_*` (`tools/capturas_piso5.gd -- <carpeta> <prefijo>`):

- [Ronda 1](ronda-1/defectos.md), 11 defectos:
  - piso de losas talladas con borde de oro (Tile C de LPC Revised, OGA-BY) y `tinte` en la receta;
  - alfombra roja hacia la puerta grande en la antesala y la Sala del Rey;
  - la clave de piedra con el emblema que respira sobre las puertas;
  - braseros y candelabros de pie en las salas grandes, y braseros de pared más grandes;
  - la mochila de Simón legible, la escalera fuera del HUD, el poste del gancho y sin calaveras sueltas.
- [Ronda 2](ronda-2/defectos.md), 11 defectos:
  - más oscuro, con charcos de luz junto a los braseros;
  - sin baldosas rotas ni musgo;
  - mosaico del sol de los Diez en las salas grandes y rombos de oro en algunas losas;
  - la estela de la firma con brillo;
  - el medallón de pared en algunas salas, no en todas.

## FPS (`tools/medir_fps_piso5.gd`, misma PC, ventana 1280 × 720)

| Lugar | Antes | Después |
|---|---|---|
| Entrada | 362 | 370 |
| Guardia | 257 | 257 |
| Cristales | 284 | 298 |
| Élite | 361 | 318 |
| Sala del Rey | 359 | 336 |
| **Promedio** | **325** | **316** |

La aldea (`tools/medir_fps.gd`) dio 256 antes y 249 después. El pulido no toca la aldea, así que esa diferencia es ruido de la PC: entre dos mediciones seguidas pasó de 232 a 249.

En el piso 5 la caída es del 3 %, debajo del 10 % que pide optimizar. La de la sala del Caballero (−12 %) sale del brillo de los braseros y candelabros de pie y del mosaico: son sprites aditivos, sin luces 2D. La sala sigue arriba de 300.
