# Pulido del Rey Esqueleto (M5.4b)

Dos rondas con foco en la pelea y el remate. Detalle en `ronda-1/defectos.md` y `ronda-2/defectos.md`.

## FPS de la pelea (`tools/medir_fps_rey.gd`, ventana, esta PC)

| Fase | Antes | Después |
|---|---|---|
| 1 (escudo) | 358 fps, p95 3,46 ms | 367 fps, p95 3,33 ms |
| 2 (tumbas, esqueletos y huesos sin parar) | 286 fps, p95 4,82 ms | 298 fps, p95 4,62 ms |
| 3 (saltos y piedras sin parar) | 286 fps, p95 4,31 ms | 282 fps, p95 4,41 ms |

La fase más cargada es la 2 o la 3 según la medición; las dos quedan muy por encima de 60.

## Qué cambió

- Cámara: encuadra al Rey en la presentación y lo tiene en cuenta durante la pelea; va al sello en el remate.
- El Rey: de pie en las transiciones, corona en su lugar, capa más ancha, trono al doble.
- La sala: decoración, tumbas con niebla y más cerca del centro, piedras que caen con sombra y polvo.
- La fiesta: fundido a negro y noche.
