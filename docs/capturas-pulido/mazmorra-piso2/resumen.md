# Pulido visual del piso 2, La Gruta de los Hongos (M5.1)

Dos rondas (`ronda-1/`, `ronda-2/`), con capturas de antes y después a 1280 × 720 (`tools/capturas_piso2.gd -- <carpeta> <prefijo>`).

## FPS (PC, sin vsync, `tools/medir_fps_piso2.gd`)

| Sala | Antes | Después |
|---|---|---|
| Entrada | 469 | 468 |
| Apagón (pelea, luz cambiando) | 207 | 220 |
| La Reina (sala L, muchos hongos que brillan) | 512 | 545 |
| Gruta secreta | 444 | 462 |
| **Promedio** | **408** | **424** |

No bajó: los resplandores de los hongos son sprites aditivos (sin `PointLight2D`) con una sola textura compartida.

## Rondas

- **Ronda 1, 12 defectos:** ambiente gris y frío; columnas blancas que parecían una cerca; sala de la Reina vacía; charcos oscuros que parecían hojas; resplandores grandes y uno debajo de un botón; esporas como confeti; hongos de pared planos; polvo del muro falso que casi no se veía; baldosas rotas como pozos; apagón gris; charcos del remate planos; hongo detrás del botón "Mapa".
- **Ronda 2, 7 defectos:** la sala de la Reina todavía con zonas vacías, baldosas rotas, manchas amontonadas, charcos del remate, corona que se perdía, el hongo del botón "Mapa" y el polvo de los murciélagos (quedó bien).
- Ronda 1: 6 arreglados, 4 mejorados y 2 pasados a la ronda 2. Ronda 2: 3 arreglados, 2 mejorados, 1 que quedó bien y 1 pendiente.

## Decisiones

- **Estalagmitas en vez de columnas** en la gruta (arte propio, tres variantes sorteadas y espejadas): `"piezas"` en la receta (`columna`) hace que `Room` sortee entre varias.
- **Arte propio fuera del importador:** `atlas_extra` en la receta suma recortes con la forma de `tiles.json` (hongos de pared y estalagmitas).
- **La decoración que brilla tampoco va debajo de los botones táctiles** (como la que choca).
- **Baldosas rotas:** en la gruta, 0 a 1 por sala; con la luz verdosa se leían como pozos.
- Pendiente para todos los pisos: lo que cuelga de la pared detrás de los botones de arriba (Mapa, Bolsa, Menú).
