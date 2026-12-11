# Luz 2D en la mazmorra (R3.4a, v0.18.0)

**Qué cambió:** los pisos 1 a 5 y las salas de jefe usan luz 2D con mapas de normales: `Lighting` (`game/view/lighting.gd`), `data/luz.json` y el bloque `"luz2d"` de cada receta (`data/rooms/zona1/recetas/*.json`). Los mapas de normales los genera `node tools/arte/importar.js` (`tools/arte/normales.js`, carpeta `assets/normales/`). La aldea no cambia.

**FPS en la sala más cargada de cada piso** (PC, 1280×720, sin vsync, 4 s; `tools/medir_luz.gd`). La "caída" negativa quiere decir que con luz 2D va más rápido, porque solo se prenden las luces de la sala que se ve.

| Piso | Sala | Sin luz 2D | Con luz 2D | Caída |
|---|---|---|---|---|
| 1 | encrucijada | 226 | 256 | −13 % |
| 2 | murciélagos | 187 | 215 | −15 % |
| 3 | emboscada | 250 | 269 | −7 % |
| 4 | arqueros | 221 | 272 | −23 % |
| 5 | palancas | 227 | 273 | −20 % |

La meta era no caer más del 15 %, y se cumple con margen, así que no hizo falta la opción "Calidad de luz". `Lighting.quality()` ya lee `Settings.light_quality` si algún día existe, y `data/luz.json` → `por_defecto` decide la calidad por plataforma.

**Ronda 1:** 12 defectos, de los cuales 9 están arreglados o mejorados y 3 quedan pendientes ([ronda-1/defectos.md](ronda-1/defectos.md)). El arreglo principal fue el ambiente: la primera versión usaba grises fríos que volvían violetas las baldosas, y ahora mantiene el tono de cada piso. Medidas de antes del arreglo en `ronda-1/fps_antes.txt`.

Capturas de antes y después de una sala por piso: `docs/capturas-r3/r3-4a/` (`lado_piso1..5.png`).
