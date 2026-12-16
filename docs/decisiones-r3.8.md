# Decisiones R3.8

Pedido del 2026-12-16, en tres sub-hitos:
- **R3.8a:** errores e interfaz.
- **R3.8b:** mundo.
- **R3.8c:** historia en la mazmorra.

Cada uno se cierra con estas decisiones, `docs/estado.md`, la suite completa, commit, push, itch y capturas a tamaño de celular (2340×1080) en `docs/capturas-r3/r3-8/<a|b|c>/` (`tools/capturas_r3_8.gd -- <a|b|c>`). No se tocó `.claude/settings.json` ni la regla del oro de la aldea.

## R3.8a, errores e interfaz (v0.19.4)

### 1. Nada se usa a través de una reja, pared o desnivel

- **Causa:** `Interaction` elegía lo más cercano dentro de su alcance, sin mirar qué había en el medio. El cofre enrejado de la encrucijada (piso 1) estaba pegado a la pared lateral del nicho, y desde la sala de al lado entraba en el alcance.
- **Arreglo, en dos partes:**
  - **Línea de vista:** capa nueva `Interaction.SIGHT_LAYER` (8), que tienen las paredes de la sala, las rejas de adentro, las puertas, los pozos y los barrancos de la aldea. `Interaction.in_sight` tira un rayo del jugador al objeto (frena 6 px antes y no cuenta los cuerpos del propio objeto).
  - **Nichos cerrados:** los nichos de la encrucijada y de la llave grande tenían un hueco al costado (`P` en la plantilla). Ahora es pared (`tools/mapas/plantillas_piso1.js`), así que solo se llega por la reja.
- **Revisión de todos los cofres y objetos:** `tests/sight_test.gd` recorre los pisos 1 a 5.
  - Cada objeto se puede usar desde algún lugar al que llega el jugador.
  - Ningún cofre se abre a través de una reja cerrada ni de un pozo.
  - El cofre de la encrucijada no se abre desde el costado (ni hay foco), y con la reja abierta sí.
- **En la aldea**, el "desnivel" es el barranco (`CliffWall`). Las paredes de las casas y los muebles de los interiores no cortan la vista, a propósito: los mostradores se usan por encima.

### 2. Daño, Defensa, Velocidad y Suerte reales

- **Causa del "+0":** el punto sí se aplicaba, pero se perdía al redondear. Con 1 de Fuerza, el primer tajo hace 10 × 1,03 = 10,3, que se redondeaba a 10. Hasta varios puntos, la Fuerza casi nunca cambiaba un golpe.
- **Arreglo:** el jugador guarda el resto de cada golpe y lo suma al siguiente (`Player.deal_damage`). En promedio, el daño es exacto: diez tajos de 10,3 hacen 103. El simulador de dificultad usa el daño sin redondear (`strike_damage_raw`).
- **Equipo:** muestra el total real, por tajo. Por ejemplo, Daño 10,3, con coma decimal en español (`Attributes.num`). Al tocar un dato aparece su desglose abajo, en dos renglones:
  - Daño: arma + Fuerza (en %).
  - Defensa: lo que resta la coraza.
  - Velocidad: base + Agilidad.
  - Suerte: crítico y botín.
- **Arma:** la tarjeta del arma dice "Daño N", el daño de un tajo con esa arma. Ya no dice "+N" suelto.

### 3. Lo que no se consiguió

- En Herramientas, Accesorio y Colección (peces, trofeos y jefes), lo que falta es un "?". No tiene silueta, nombre ni descripción.
- Al tocarlo: "Todavía no lo descubriste".
- Si la ranura está vacía pero el jugador tiene algo para ponerse, se muestra apagado y con la pista de cómo equiparlo.
- Los pedazos de corazón pasaron a la fila de Corazones de Equipo, con su dibujo.
- Las filas de jefes siguen diciendo "Piso N": es el lugar, no una descripción.

### 4. Diario

- Sin el mapa, que ya tiene su pestaña.
- Arriba, el objetivo ("Ahora:"). Abajo, a la izquierda las misiones y a la derecha **Notas**, vacía hasta R3.8c.
- Las marcas de misión del mapa se ven en la pestaña Mapa (`JournalPage.quest_marks`).

### 5. HUD

- Corazones, nivel, oro y hora van dentro de un mismo marco, con borde de 1 px.
- La hora va a la derecha de la fila del oro (`Hud.clock_rect`). El ancho del marco sale de la fila más larga (`row_widths`), así que entran los 20 corazones.
- Probado en la aldea y en la mazmorra, con 5 y con 20 corazones.

### 6. FPS

- Ya estaba apagado por defecto y con su opción en Opciones (`show_fps`).
- Lo que faltaba: el contador se dibujaba encima del menú. Ahora tiene su propia capa (6), debajo de los menús (8 o más).

### 7. Globos de diálogo

- El globo se acomoda dentro de la pantalla, con 4 px de margen (`SpeechBubble.fit_on_screen`).
- Si tapa el HUD, el "Ahora:" o los botones de arriba, prueba debajo, a la derecha o a la izquierda de lo que tapa, y elige el lugar libre más cercano.

### 8. Herrería

- **Fila de costos:**
  - Una celda por material, más la del oro. Cada celda lleva ícono, nombre y "tenés/necesitás". El número va en rojo solo si falta.
  - Las celdas van en una grilla centrada, de hasta 3 columnas y con la misma altura.
  - Cada columna crece hasta el nombre más largo, así que "Placa del Juramento" no se corta.
- **Qué cambia, antes de pagar:**
  - Espada: "Cada tajo pega 4 más: 10 → 14."
  - Coraza: "Resta 1/4 de corazón a cada golpe (la tuya: 0)."
- **La coraza no tiene niveles:** antes, +1 y +2 no daban nada (el cuarto llegaba recién cada 3 niveles), así que se cobraban mejoras vacías.
  - Ahora del Jubón se pasa directo a la Cota de Hueso, y de ahí a la Coraza Honda.
  - Se sacaron `herreria.armadura`, `sexto.armadura` y `cuarto_cada` de `data/progresion.json`.
  - `Progress.upgrade_cost` no cobra nada que no sume (`upgrade_gain`).
  - Los niveles de coraza de partidas viejas se ignoran. No hizo falta subir `PARTIDA_V`.
- **Costos alcanzables:** `tests/smith_costs_test.gd` suma el botín esperado de cada piso (enemigos, oleadas, oro medio, cofres comunes) y lo compara con el equipo que espera `data/dificultad.json` en cada piso.
  - Con los costos viejos no alcanzaba: la espada +1 y la Cota pedían 11 huesos al llegar al piso 2, y el piso 1 da uno por pasada.
  - Por eso se rebalancearon. Detalle en `docs/diseno/progresion.md`, "La herrería (R3.8a)".

| Mejora | Oro | Materiales |
|---|---|---|
| Espada +1 | 30 | 2 alas, 2 gelatinas |
| Espada +2 | 60 | 3 alas, 4 gelatinas |
| Espada +3 | 100 | 8 huesos, 2 alas |
| Espada +4 | 160 | 12 huesos, 4 alas, 4 gelatinas |
| Espada +5 | 240 | 16 huesos, 6 alas, 6 gelatinas |
| Cota de Hueso | 80 | Placa del Capitán, 1 hueso, 1 ala |
| Coraza Honda | 200 | Cristal de la Mina, Placa del Juramento, 4 gelatinas, 4 alas |

Lo que junta una pasada, en promedio:

| Piso | Oro | Huesos | Alas | Gelatina |
|---|---|---|---|---|
| 1 | 216 | 1 | 3 | 3 |
| 2 | 265 | 1 | 5 | 7 |
| 3 | 435 | 4 | 3 | 1 |
| 4 | 642 | 15 | 2 | 0 |
| 5 | 952 | 5 | 1 | 1 |

### Tests de R3.8a

- `r38a_ui_test` usa toques reales (`tests/touch_base.gd`, con `InputEventScreenTouch`). Prueba:
  - el FPS;
  - los datos y su desglose (que entra en la columna);
  - el "?";
  - el marco del HUD;
  - los globos;
  - la herrería: costos centrados, sin nombres cortados y dentro del panel.
- `sight_test` y `smith_costs_test`.
- `floor1_extras_test` esperaba que la bendición "vigor" sumara 25 de vida. Desde R3.7a suma un corazón (20). Fallaba solo cuando el altar la ofrecía, que es al azar.
- Se ajustaron los tests que miraban lo viejo:
  - `player_menu`
  - `fishing`
  - `quests`
  - `screens`
  - `inventory`
  - `gear`
  - `progression`
  - `speech_bubble`
