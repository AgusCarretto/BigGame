# Pulido visual del piso 4, El Osario (M5.3)

Dos rondas, cada una con sus capturas `antes_*` y `despues_*` (`tools/capturas_piso4.gd -- <carpeta> <prefijo>`):

- [Ronda 1](ronda-1/defectos.md), 10 defectos:
  - columnas teñidas;
  - ambiente cálido (el piso se veía violáceo);
  - huesera y Encapuchada redibujadas;
  - vitral en rombos;
  - los rayos, fuera del HUD y de los botones;
  - sin nichos repetidos;
  - velas en la sala de los gemelos;
  - los arqueros de la reja, fuera del sorteo.
- [Ronda 2](ronda-2/defectos.md), 5 defectos:
  - columnas de piedra gris;
  - el mural del orden, centrado y sin nicho encima;
  - llamas de los candelabros;
  - la barra de los gemelos, que ya no salta.

## FPS (`tools/medir_fps_piso4.gd`, misma PC, ventana 1280 × 720)

| Lugar | Antes | Después |
|---|---|---|
| Entrada | 316 | 335 |
| Nave | 225 | 234 |
| Nichos | 258 | 266 |
| Segundo vitral | 252 | 257 |
| Élite | 315 | 335 |
| **Promedio** | **273** | **285** |

El pulido no costó rendimiento. Los nichos, el vitral y el haz son sprites y polígonos sueltos, sin luces 2D. Las velas brillan con un resplandor aditivo. La diferencia entre las dos mediciones es ruido de la PC: ningún cambio sacó dibujo.
