# Pulido: la casa del protagonista y los botones (R3.12b, v0.24.1)

Dos rondas con `tools/capturas_r3_12.gd -- b <antes|despues>` (1560 × 720, tamaño de celular):

- **Ronda 1:** de la casa vieja a la primera versión de la nueva, y de los botones viejos a los primeros nuevos. 19 defectos (`ronda-1/defectos.md`).
- **Ronda 2:** 12 defectos más (`ronda-2/defectos.md`). No quedó ninguno pendiente.

## FPS (ventana 1280 × 720, luz 2D alta)

| Lugar | Antes (0.24.0) | Después (0.24.1) |
|---|---|---|
| Casa | 486 | 447 (−8 %) |
| Tienda | 624 | 621 |
| Herrería | 471 | 492 |
| Posada | 215 | 223 |
| Casa de Elías | 362 | 372 |
| Cabaña | 635 | 635 |

La casa baja 8 % por las llamas, las brasas y el rayo de sol: dentro del límite del 10 %. El resto, ruido de la máquina. Mediciones completas en `fps_antes.txt` y `fps_despues.txt`.

## Decisiones

- Toda la habitación sale de un solo atlas propio (`tools/arte/casa.js`): así comparten luz, contorno y madera.
- La luz y la ventana siguen la hora: día, atardecer y noche (a la noche mandan el hogar y las velas).
- El cofre de la plaza pasó a ser el mismo de la casa.
