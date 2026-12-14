# Pulido de la plaza nueva (R3.5, v0.18.1)

**Qué cambió antes de la ronda (la separación):** la plaza perdió las cajas, los barriles, el tablero, el bebedero y el farol doble; cruzando el puente, en el eje de la fuente, hay una plazoleta con el tablero de pedidos y un puesto; la casa del granjero y la de Mirta se mudaron al sur. Lado a lado del antes y el después en `docs/capturas-r3/r3-5/plaza/` (`lado_aldea.png`, `lado_plaza.png`, `lado_sur.png`).

**Una ronda** (pedido del usuario; la skill pide dos como mínimo): 12 defectos, 9 arreglados, 1 mejorado y 2 pendientes ([ronda-1/defectos.md](ronda-1/defectos.md)).

**FPS de la región** (`tools/medir_fps.gd`, PC, 1280 × 720, sin vsync, con el clima del día):

| Punto | Antes de la ronda | Después |
|---|---|---|
| plaza | 264 | 269 |
| bosque | 259 | 267 |
| lago | 261 | 269 |
| prado | 273 | 281 |
| promedio | 264 | 271 |

**Primer día** (`tools/recorrido.gd`, `docs/revision/recorrido-r3-5/`): primera sala de la mazmorra a los 160 s de Nueva partida, contra 163 s con la plaza vieja en la misma versión (`datos_antes.txt`). Los 96 s de R2 hoy son unos 160 s porque el prólogo tiene voz desde R2.6; la plaza no los empeora. Las caminatas del primer día (casa → plaza 3,3 s; a Don Elías 3,0 + 6,4 s; a la boca 14,8 s) quedan iguales o más cortas.

**Decisiones:**
- Lo que da vida chica a la plaza y la plazoleta son piezas sueltas del arte que ya había (`recipe.sueltos`), no letras nuevas del plano.
- La entrada al camino del norte se marca con un camino de tierra entre la herrería y la tienda (antes, pasto y un árbol).
- El bebedero y el fardo van con la casa del granjero, que es de quien son.
