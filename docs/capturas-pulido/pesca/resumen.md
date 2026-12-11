# Pulido de la pesca (R3.2)

Una ronda (el pedido de R3.2 pide una): `ronda-1/defectos.md`, con 13 defectos: 9 arreglados, 2 mejorados y 2 pendientes (el farol del muelle y el largo del texto del tutorial).

## FPS (`tools/medir_fps.gd -- 4 <clima>`, PC, sin vsync)

| Punto | Despejado (sin lluvia, como antes) | Lluvia (gotas y onditas) |
|---|---|---|
| plaza | 235 | 239 |
| bosque | 245 | 239 |
| lago | 249 | 252 |
| prado | 253 | 262 |
| promedio | 246 | 248 |

La lluvia no cuesta: la diferencia es ruido de la medición. El dibujo de la pesca solo corre mientras se pesca.

## Decisiones

- La espada se esconde mientras se pesca (con la caña en la mano).
- Las barras de carga y tensión, al costado del cuerpo del lado de tierra.
- `medir_fps.gd` acepta el clima como segundo argumento; `capturas_pesca.gd`, un prefijo para las rondas.
