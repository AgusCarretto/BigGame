# Premios (R3.9b): resumen del pulido

- `ronda-1/`: `antes_*` (cartel y luz de antes) y `despues_*` (primera versión, 1280 × 720). 12 defectos.
- `ronda-2/`: después de los arreglos. 11 puntos (2 defectos nuevos: el corazón se apoyaba en el pelo con la cámara cerca).
- `ronda-3/`: final en tamaño de celular (2340 × 1080), en castellano (`despues_*`) y en inglés (`despues_en_*`):
  nivel, varios niveles, pedazo (5 corazones), corazón nuevo de 5 a 6 y de 19 a 20 (el llenado en dos filas).
  El número del final del nombre es el momento del festejo en centésimas de segundo.

Cómo repetirlas: `godot --path . --windowed --resolution 2340x1080 --script res://tools/capturas_r3_9.gd -- b despues 3 [en]`.

## FPS (PC, 1280 × 720, sin vsync; `tools/medir_fps_premios.gd`, dos corridas)

| Momento | FPS | Cuadro lento (p95) |
|---|---|---|
| Plaza sin festejo | 219 / 225 | 6,6 / 5,9 ms |
| Subir de nivel | 180 / 209 | 8,1 / 6,2 ms |
| Pedazo | 224 / 326 | 8,7 / 4,2 ms |
| Corazón (cerca y oscuro) | 292 / 304 | 5,1 / 4,7 ms |
| Plaza después | 209 / 223 | 7,0 / 6,1 ms |

En pausa el juego no se mueve y la cámara cerca dibuja menos: el corazón no cuesta más que jugar. El nivel cuesta lo
mismo que antes (la luz dorada ya estaba).

## Memoria (`tools/medir_memoria.gd`, contra `docs/decisiones-iphone.md`)

| Godot, PC | iPhone (v0.20.0, documento) | v0.20.0 medida hoy | R3.9b |
|---|---|---|---|
| Texturas: título / aldea / mazmorra / piso 5 | 33 / 38 / 44 / 59 MB | 32,7 / 38,1 / 44,0 / 58,9 MB | 32,7 / 38,6 / 45,5 / 60,1 MB |
| Sonido al arrancar (decodificado a float) | 4 MB | 4,3 MB | 4,9 MB |

- Texturas: +0,5 a +1,5 MB (el retrato del HUD y la hoja nueva del menú de R3.9a, los pedazos de `HeartArt`). La hoja
  `spellcast` del héroe se carga recién con el primer pedazo (ya la usaba el pergamino).
- Sonido: +0,6 MB por la nota y las tres fanfarrias (6,7 s de sonido, mono). En la web, Godot las registra recién la
  primera vez que suenan y no las suelta: a 24 kHz en el iPhone son unos 1,3 MB más cuando ya sonaron las cuatro (el
  audio registrado al llegar a la mazmorra no cambia, porque en ese camino no suenan). Se reutilizan: la misma nota
  sirve para el punto, el encaje y el llenado (con otra altura).
- El "video" de Godot varía mucho entre corridas (v0.20.0 dio 124 MB en la aldea hoy contra 81 en el documento): no
  sirve para comparar.
