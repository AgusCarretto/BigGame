# Pulido: pantalla de personaje y HUD (R3.9a, v0.21.0)

Dos rondas con `tools/capturas_r3_9.gd -- a <antes|despues> <ronda> [en]`:

- **Ronda 1** (1280 × 720): del HUD de la 0.20.0 y la pestaña Equipo al retrato, los corazones al doble y la pantalla de personaje aparte. 16 defectos (`ronda-1/defectos.md`).
- **Ronda 2** (2340 × 1080, tamaño de celular, en castellano y en inglés; con el foco del mando, Atributos sin puntos y el aviso): 10 defectos más (`ronda-2/defectos.md`).

## FPS (ventana 1280 × 720, Intel UHD 730)

| Medición | Antes (0.20.0) | Después (0.21.0) |
|---|---|---|
| Región (`medir_fps.gd`), promedio | 243 | 264 |
| Piso 5 (`medir_fps_piso5.gd`), promedio | 313 | 307 |

La diferencia está dentro del ruido de la máquina (la primera medición de la región antes dio 217). El retrato agrega un `CharacterVisual` chico al HUD; los corazones al doble se dibujan con una transformación, sin texturas nuevas.

## Lo que quedó anotado

- Con 20 corazones, la hora queda lejos del resto: va alineada al borde derecho del marco (decisión de R3.8a).
- Los totales de Atributos muestran ícono y valor sin nombre; el nombre y el desglose aparecen al tocarlos.
