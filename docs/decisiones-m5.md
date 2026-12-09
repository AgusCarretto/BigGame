# Decisiones del M5 (pisos 2 a 5)

## M5.1, piso 2: La Gruta de los Hongos (v0.13.0)

Diseño de base: `docs/diseno/mazmorra-zona1.md` §12 (piso 2) y §1 (reglas de los pisos). Capturas y pulido en `docs/capturas-pulido/mazmorra-piso2/`.

### El piso

- **Diez salas, una gruta secreta y dos nichos** (`data/rooms/zona1/piso2.json`, plantillas `g2_*` de `tools/mapas/plantillas_piso2.js`). Recorrido: entrada → placa de baba → murciélagos (llave A) → charcos (la sala del medio; atajo de un lado a la entrada) → cerrojo → polvo → muro falso → bloques (llave grande; atajo de un lado al apagón) → apagón (llave B; se puede hacer antes, desde los charcos) → cerrojo → combinación → puerta grande → la Reina → descanso.
- **Llaves justas:** dos chicas (las dan salas de pelea al limpiarlas) para dos cerrojos, y la grande detrás del único puzzle largo. `floor2_test` lo controla.
- **Cinco salas de pelea, no seis** (el diseño decía seis de diez): las dos salas que enseñan las mecánicas nuevas tienen que ser tranquilas (sin rejas de pelea). Para compensar, la combinación suma dos murciélagos y el nido.
- **Pasillo oscuro con farol: no va todavía.** El farol no existe; la penumbra fija (`"penumbra"` en la sala de los murciélagos) y el apagón cubren "zonas en penumbra". Queda anotado en `assets-faltantes.md`.
- **Sala L para el élite** (2 × 2 celdas, como pide §10 desde el piso 2). La cámara se mueve dentro de la sala.
- **Escalera al piso 3:** el descanso tiene la X; mientras no exista `zona1_piso3`, baja al piso 3 viejo de una sala (`Main.floor_place`).
- **Sin clones:** cada sala con su plantilla, su semilla de desgaste y su `identidad`.

### Mecánicas nuevas

- **Placa de baba (`q`):** losa verdosa con una gota grabada; solo la aprieta una baba. Una baba apoyada a menos de `placa.baba_atrae` px (20) se pega encima (`Slime.stick`) y tiembla; si muere, la placa se suelta. Pisarla el jugador avisa una vez por entrada ("Esta placa solo la aprieta una baba.").
- **Nido de babas (`o`):** mientras la sala no está resuelta y no queda ninguna baba viva, burbujea y larga otra cada `nido.cada` s (2,5). Así el puzzle nunca se traba. **La baba del nido no da oro ni experiencia** (letra interna `n`): si no, el nido sería una granja.
- **Muro falso con polvo:** `"pista": {"polvo": "oeste" | "este" | "norte"}` hace caer un hilo de polvo de la junta, con un montoncito al pie. En la gruta no hay llamas que se inclinen. La sala que lo enseña es un callejón sin salida: la única salida es el muro.
- **Penumbra y apagón:** `Room.set_light_level` oscurece piso y paredes con una capa negra (z −14) y baja las luces; los personajes, los avisos y las piezas quedan arriba de la sombra y se leen. El apagón (`"apagon": {cada, dura, nivel}`) solo corre con enemigos vivos y titila al volver.
- **Enseñar antes de exigir:** la placa de baba sola (placa de baba), el muro falso solo (polvo), y después juntos con lo del piso 1: placa de baba + bloque sobre placa con murciélagos (combinación).
- **Puzzle largo de bloques:** dos bloques y dos placas metidas entre estalagmitas; **8 empujones como mínimo**, comprobado por una búsqueda en `plantillas_piso2.js` (si cambia el plano y deja de pedir 8, el script falla) y por `floor2_test`, que empuja la solución con las reglas del juego (`RoomPuzzle._can_move`). Palanca de reinicio.

### La Baba Reina (élite)

- `QueenSlime` (letra `I`), 460 de vida, valores en `data/enemies.json` → `reina`.
- **Aviso de cada salto:** elipse roja en el piso donde va a caer, que se llena mientras se agacha y en el aire.
- **Salto grande (ataque especial):** cada 4 saltos (3 enojada). Tiembla y se pone roja 0,9 s, cae donde estaba el jugador; radio 58, onda en el piso (`DungeonFx.shockwave`), polvo y sacudida.
- **Se divide:** cada golpe fuerte (retroceso ≥ 120: el remate del combo) le arranca 2 babitas, hasta 4 vivas. Babitas: la baba al 0,65, 18 de vida, poco oro.
- **Enojo** a media vida: más rápida y salto grande más seguido; el aura pasa a rojiza.
- **Remate** como el del Capitán (`Main._queen_finale`): pausa, destello, sacudida, cámara lenta, revienta en gotas que quedan como charcos y la corona sale volando, rebota y destella (`GooBurst`), cartel "¡Baba Reina derrotada!", música de victoria. Las babitas que quedan se derriten con ella.
- **Botín:** cofre de equipo permanente con la **Hoja de la Reina** (arma, daño 16 +5 por nivel, tinte verde) y 90 de oro. No va a la bolsa. Vencida, no vuelve (`elite_beaten`).
- `BossBar` acepta cualquier `Enemy` (nombre según el tipo).

### Arte (todo propio, por código)

- Baba Reina: `tools/arte/baba.js --reina` dibuja la misma hoja al doble (no escalada), verde azulado y con corona.
- Hongos de pared, estalagmitas e ícono de la Hoja: `tools/arte/gruta.js`. Entran a la receta por `atlas_extra` (arte que no pasa por el importador).
- Hongos del piso: LR `mushrooms.png` (ya importado) con resplandor aditivo (`"brillo"` en la decoración).
- Provisorios anotados en `docs/diseno/assets-faltantes.md`: babitas escaladas a 0,65 (no entero), reflejo animado de los charcos, el esqueleto de la nota (easter egg del piso 2, no se hizo).

### Lo que no se tocó

- **"Ahora:" en el piso 2** sigue diciendo "Llegar al piso 3" (el objetivo general del juego abierto). Decidir con la historia si el piso 2 tiene una etapa propia ("Vencer a la Reina").
- `.claude/settings.json` y la regla del oro de la aldea: pendientes de tu decisión (`docs/estado.md`).
