# Pulido del piso 1 (Las Galerías), R2.3

Dos rondas: [ronda-1/defectos.md](ronda-1/defectos.md) (11 defectos) y [ronda-2/defectos.md](ronda-2/defectos.md) (11 defectos). Las capturas `antes_` y `despues_` están en cada ronda (`tools/capturas_r2.gd -- 3`).

## FPS (`tools/capturas_m4_5.gd -- fps`, Intel UHD 730)

| Sala | Antes de R2.3 | Con el desgaste y las antorchas laterales, sin optimizar | Después del pulido |
|---|---|---|---|
| Entrada | 364 | 123 | 345 (−5%) |
| Babas | 415 | — | 471 (+13%) |
| Élite | 251 | — | 260 (+4%) |

La caída a 123 la causaban dos cosas:

- El desgaste era un sprite del tamaño de la sala, y cada luz lo volvía a pintar entero. Ahora son pedacitos con región.
- Las luces de las antorchas laterales eran `PointLight2D` nuevas. Ahora son un brillo aditivo sin sombreado.

En la ronda 1, el desgaste dejó de recibir luces (`light_mask = 0`), y eso también aliviana.

## Decisiones

- **Lo oscuro del piso no recibe la luz de la sala.** La luz 2D es aditiva y volvía marrón claro cualquier pozo o mancha. El desgaste (`FloorWear`) se dibuja sin luces; la luz ambiente igual lo entona.
- **La explosión tampoco recibe su propia luz.** Arranca naranja y se aclara hacia la brasa, sin blanco.
- **Las grietas y las manchas pasan del dibujo de la receta al desgaste por código.** El arte del pack se leía como ramitas y barro.
- **Sin objetos sólidos debajo de los botones táctiles** (`sin_solidos` en la receta).
- **Antorchas laterales:** del lado este solo arriba (`filas_este`), porque abajo están los botones.
- **El bloque de empuje lleva contorno de 1 px**, como pide la biblia (§3.2).
- La biblia: las reglas ya cubrían los defectos. Lo nuevo (luz aditiva sobre lo oscuro, nada sólido bajo los botones, texturas grandes con luces) quedó anotado en la §6.
