# Pulido: la aldea y el altar de los Diez (R3.12c, v0.24.2)

Dos rondas con `tools/capturas_r3_12.gd -- c <antes|despues>` (1560 × 720, tamaño de celular):

- **Ronda 1:** 15 defectos (`ronda-1/defectos.md`).
- **Ronda 2:** 8 defectos (`ronda-2/defectos.md`). No quedó ninguno pendiente.

Las capturas de cómo era todo antes del hito están en `docs/capturas-r3/r3-12/c/*_antes.png`.

## FPS (ventana 1280 × 720, `tools/medir_fps.gd`)

| Lugar | Antes (0.24.1) | Después (0.24.2) |
|---|---|---|
| Plaza | 257 | 257 |
| Bosque | 254 | 237 (−7 %) |
| Lago | 263 | 258 |
| Prado | 273 | 262 |
| Huerta | 247 | 252 |
| Altar (antes, bosque cerrado) | 238 | 221 (−7 %) |
| Promedio | 255 | 248 (−3 %) |

Dentro del límite del 10 %. Mediciones completas en `fps_antes.txt` y `fps_despues.txt`.

## Decisiones

- El altar, las cercas, los cultivos y el secadero son arte propio por código, con las mismas piezas base que la casa (`tools/arte/pincel.js`).
- La cámara encuadra el altar cuando estás cerca: es el único lugar de la aldea donde lo hace.
