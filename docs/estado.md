# Estado del proyecto

Actualizado: 2026-12-10, al cerrar el sub-hito M5.2. Versión **0.14.0** (`project.godot`). Publicada en itch (canal `html5`).

Para arrancar una sesión nueva alcanza con leer `CLAUDE.md` y este archivo. Lo demás se abre cuando hace falta.

## Qué está terminado

- **Combate (v0.1):** jugador, combo de tres tajos, esquive, poción, puntería, sensación de golpe, cámara y fluidez. Enemigos: esqueleto, murciélago, baba, muñeco de práctica.
- **Ciclo y progresión (v0.2–v0.3):** aldea, bajadas, oro, tienda, herrería (+1..+5), inventario, nivel de cuenta, creación de personaje.
- **Región viva (v0.4–v0.7):** región de 128×96, casas por partes, nueve interiores, reloj y día y noche, rutinas de 12 NPCs, horarios, flora y fauna, secretos, pesca y misiones.
- **Mazmorra (M1–M4.5, v0.8–v0.11.1):** motor de salas, nueve tipos de puerta, puzzles (placas, bloques, barriles, rejas, fuego, luz, pozos, palancas, oleadas), **piso 1 Las Galerías completo** con el Capitán Esqueleto, reglas de bajada (bolsa, muerte, revivir, pergamino, cofre de guardado), altar de bendiciones, eco.
- **Rearmado R2 (v0.12.0–v0.12.6):** herramientas sin guardado y recorrido de jugador nuevo, menú del jugador, primer día guiado (Simón, murciélago, leyenda, brújula, regreso), claridad de HUD y mapa, identidad del piso 1, sonido y recompensa, los últimos detalles (R2.5) y la voz del prólogo en español e inglés, sincronizada por pausas (R2.6).
- **Piso 2, La Gruta de los Hongos (M5.1, v0.13.0):** diez salas, gruta secreta y dos nichos; placa de baba con nido, muro falso con polvo, penumbra y apagón, puzzle largo de bloques (8 empujones), la Baba Reina con su remate y la Hoja de la Reina; dos rondas de pulido visual. → `docs/decisiones-m5.md`.
- **Piso 3, Las Minas (M5.2, v0.14.0):** trece salas, la guarida de la baba coronada y un nicho; las **bombas** (bolsa, botón propio, rocas y paredes agrietadas, también en los pisos 1 y 2), los gusanos de roca y el Gusano de Roca con su remate y la Coraza de Cristal; vías con curvas, cruces y topes; dos rondas de pulido visual. → `docs/decisiones-m5.md`.
- **Encargos de assets (E1):** pedidos de música, efectos, arte y cinemática de la leyenda en `docs/encargos/`.

## Decisiones vigentes más importantes

Resumidas; el detalle está en el doc de cada una.

- **Licencias:** todo el arte y sonido es CC0, OGA-BY o COMERCIAL-VERIFICADA; nada CC-BY, CC-BY-SA ni GPL. El protagonista, solo CC0/OGA-BY. El export falla si algo no tiene crédito. → `CLAUDE.md` (Arte), `docs/licencias/README.md`.
- **Lo generado con IA es PROVISORIO** (prólogo, título, carga y voces) y bloquea el export final hasta decidir. → `docs/encargos/README.md` §5.
- **Ya no es roguelite:** acción y aventura con bajadas. Lo resuelto en la mazmorra queda resuelto (`DungeonState`); cada bajada tiene su semilla y su bolsa (`Incursion`). → `docs/decisiones-mazmorra.md`, `docs/decisiones-m4.md`.
- **Morir:** se pierde la bolsa y el 30 % del oro encima; se puede revivir pagando. → `docs/decisiones-m4.md`.
- **Pisos:** grilla de 20×12 tiles por sala, plantillas hechas a mano, orden fijo, lo que varía es por semilla. Cada piso termina en élite (o jefe en el 5), puerta grande y descanso con escalera. → `docs/diseno/mazmorra-zona1.md` §1.
- **Enseñar antes de exigir:** cada mecánica aparece sola en una sala antes de combinarse. → `docs/decisiones-r2.md` (R2.3).
- **Presentación gradual:** misiones, tablero, pesca y "!" secundarios recién después de la primera vuelta (etapa `libre`). → `docs/decisiones-r2.md` (R2.1).
- **Jerarquía del "!":** historia dorada, alta, con piquito; secundaria celeste y redonda; igual en el mundo, el HUD y el diario (`QuestIcon`). → `docs/decisiones-r2.md` (R2.1 y R2.5).
- **HUD:** se vuelve transparente sobre lo importante, pero la vida y "Ahora:" nunca bajan del 80 %. → `docs/decisiones-r2.md` (R2.2 y R2.5).
- **Oro:** el "+N" verde es solo el de la bajada (en la superficie el oro va al guardado) y se explica la primera vez. → `docs/decisiones-r2.md` (R2.5).
- **Historia:** etapas en `data/historia.json` (`Story`, `StoryDirector`); nada que adelante el giro. La biblia es `docs/diseno/historia.md` (tiene el giro: no mostrar a testers).
- **Letra:** Pixel Operator HB, solo 16 y 32 px; todo texto por `tr()`. → `CLAUDE.md` (Letra).
- **Pantalla:** 640×360, escala entera, Nearest; interpolación de física activa. → `CLAUDE.md` (Combate).

## Pendientes fuera del código

1. **Prueba de un tester desde partida nueva** (sin explicarle nada), con la versión publicada en itch. Anotar dónde se traba y qué no entiende.
2. **Pruebas en el celular:** controles táctiles, legibilidad del HUD al sol, rendimiento (FPS) en la región y en el piso 1, el campo de nombre del navegador.
3. **Decisión sobre los assets de IA:** elegir A, B, C o D en `docs/encargos/README.md` §5. Hasta entonces el export final queda bloqueado.
4. **Voz del prólogo en OGG Vorbis:** hoy va en WAV (Godot la comprime en QOA) porque no hay codificador Vorbis en la PC e instalar ffmpeg quedó bloqueado por permisos. Con ffmpeg en el PATH, `powershell -File tools/audio/prologo_voz.ps1` la convierte sola. → `docs/decisiones-r2.md` (R2.6).
5. **Subtítulos del prólogo:** faltan la transcripción de las dos narraciones.
6. **`.claude/settings.json`** (sin seguimiento; solo activa el plugin de Playwright, nada secreto): decidir si se sube. No se toca hasta entonces.
7. **El oro de la aldea** (decisión del usuario pendiente; no se toca hasta entonces). Desde R2.5 el oro levantado en la superficie va directo al guardado y no aparece como "+N". Pero al morir, `Progress.die()` saca el 30 % de **todo** el oro que llevás (guardado + bajada; solo el cofre de guardado está a salvo), como dice M4: si juntás 50 en la aldea, bajás y caés, perdés 15. El cambio de R2.5 solo movió dónde se cuenta, no cuánto se arriesga. El texto del "+N" ("Oro de esta bajada: si caés, perdés una parte.") puede dar a entender que solo se arriesga lo verde: una opción es "Verde: oro de esta bajada. Si caés, perdés el 30 % de tu oro."
8. Los "Pendiente de decidir" de `CLAUDE.md` (iconos de objetos, lanza, bomba y piezas chicas).

## Próximo paso: M5, pisos 2 a 5

Un sub-hito por piso, en orden. El M5.0 (rearmado) ya se hizo en R2. **M5.1 y M5.2 hechos; el M5.3 (piso 4, El Osario) está en curso.**

**Dónde retomar el M5.3 (si la sesión se cortó):** ya están commiteados las vasijas, el arquero, los Capitanes gemelos, el piso 4 entero (`piso4.json`, plantillas `g4_*`, arte `tools/arte/osario.js`, la Encapuchada, el pozo de los deseos, la Hoja Gemela, `floor4_test`) y la ronda 1 de pulido (`docs/capturas-pulido/mazmorra-piso4/ronda-1/`). Falta: la ronda 2 de pulido, el FPS de después (`tools/medir_fps_piso4.gd`; antes: 273 de promedio), las propuestas de "Ahora:", la sección M5.3 de `docs/decisiones-m5.md`, `assets-faltantes.md`, `CLAUDE.md`, la versión 0.15.0, la suite completa, el push y la publicación en itch.



| Sub-hito | Piso | Nombre | Nuevo | Élite o jefe |
|---|---|---|---|---|
| ~~M5.1~~ | 2 | La Gruta de los Hongos (hecho) | más pelea: emboscadas en penumbra, placas que sostiene un enemigo, muros falsos | Baba Reina |
| ~~M5.2~~ | 3 | Las Minas (hecho) | cofre grande con las Bombas, rocas y paredes agrietadas, volver a los pisos 1 y 2 | Gusano de Roca |
| M5.3 | 4 | El Osario | más pelea: arqueros y oleadas, caminos con luz (espejos), la Encapuchada | Dos Capitanes Esqueleto |
| M5.4 | 5 | La Cámara del Juramento | todo combinado, llave grande del jefe | El Rey Esqueleto |

Cada sub-hito: piso en `data/rooms/zona1/pisoN.json` con sus plantillas (`tools/mapas/`), enemigos nuevos, test del piso, capturas, decisiones en su doc, versión y publicación. Diseño sala por sala: `docs/diseno/mazmorra-zona1.md`; assets que faltan: `docs/diseno/assets-faltantes.md`; historia de cada piso: `docs/diseno/historia.md`.

Pendientes que dejó el M5.1 (`docs/decisiones-m5.md`): el "Ahora:" del piso 2 sigue diciendo "Llegar al piso 3" (decidir con la historia si el piso tiene su etapa); el esqueleto de la nota (easter egg); el farol y su pasillo oscuro; babitas con hoja propia (hoy, la baba escalada a 0,65); lo que cuelga de la pared detrás de los botones de arriba, en todos los pisos. Los pisos 4 y 5 todavía son los viejos de una sala.

Pendientes que dejó el M5.2: la Bolsa grande de bombas (+5) todavía no está en ningún cofre (va en el piso 4 o 5); vasijas que se rompen; pared de mina propia (hoy, la de las galerías teñida); curva amplia de la vía; el "Ahora:" del piso 3 ("Llegar al piso 4").

## Dónde está cada cosa

- Decisiones por hito: `docs/decisiones-*.md` (la última, `docs/decisiones-m5.md`).
- Revisiones de jugador nuevo: `docs/revision/` (R1 y R2).
- Capturas: `docs/capturas-r2/<sub-hito>/`, `docs/capturas-mazmorra/`, `docs/capturas-pulido/`.
- Diseño: `docs/gdd-roguelite.md`, `docs/diseno/` (mundo, mazmorra, historia, biblia de arte, assets que faltan).
