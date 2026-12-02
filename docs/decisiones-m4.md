# Hito M4: reglas de bajada (v0.11.0, 2026-12-02)

Diseño: [diseno/mazmorra-zona1.md](diseno/mazmorra-zona1.md), sección 9 ("Qué se guarda"). El ciclo aldea ↔ mazmorra completo: bajar, arriesgar, volver con lo ganado o perderlo.

## Qué hay

- **Incursión** (`game/dungeon/incursion.gd`, clave `incursion` de la partida): cada bajada desde la boca de la mazmorra es una incursión con su propia semilla.
- **Bolsa y equipo:** la Bolsa marca en naranja lo que está en riesgo.
- **Pantalla de muerte** (`game/ui/death_panel.gd`): revivir pagando o volver a la aldea. Al volver, Doña Inés te reta en tu casa.
- **Cofres de guardado:** uno en tu casa y otro en la plaza, con un mismo almacén (`game/storage.gd`, `game/ui/storage_panel.gd`, `game/world/storage_chest.gd`).
- **Pergamino de regreso:** se compra en la tienda de Rosa y a veces aparece como botín.
  - Se lee 1,2 s (un golpe lo corta). Abre un portal que te lleva a la plaza.
  - El portal queda abierto en la plaza y, al cruzarlo, volvés al mismo lugar de la misma incursión (`game/fx/return_portal.gd`).
- **Escaleras de subida** en todos los pisos, con un dibujo propio (`assets/propio/escalera_subida.png`).
- **Selector de zonas** en la boca de la mazmorra (`game/dungeon/zones.gd`, `data/zonas.json`).
- **Se retoma al abrir el juego** en medio de una incursión.
- **Tests:**
  - `tests/incursion_test.gd` (64 comprobaciones, sin escena);
  - `tests/descent_test.gd` (69, en el juego).
  - Se actualizaron `economy_test`, `cycle_test` y `floor1_test`.
- **Capturas:** `docs/capturas-mazmorra/m4/` (`tools/capturas_m4.gd`).

## Decisiones (con el motivo)

### Lo permanente y lo de la incursión

1. **Permanente** (`DungeonState`, como en M1 a M3): puzzles resueltos, puertas y rejas abiertas, atajos, paredes rotas, muros falsos, llaves usadas, cofres únicos y salas limpias alguna vez. Se suman los **élites vencidos**: el Capitán no vuelve una vez que ganaste (lo dice mazmorra-zona1.md §9).
2. **De la incursión** (`Progress.incursion`): los enemigos vencidos y los cofres comunes abiertos, por piso, más la semilla.
   - Cada enemigo del plano se reconoce por el lugar donde aparece.
   - Dentro de la misma incursión, un enemigo vencido no vuelve aunque salgas de la sala, del piso o vayas a la aldea por el portal.
3. **Excepción: las salas que nunca se limpiaron.** Si las dejás a medias (por ejemplo, por un pergamino en medio de una oleada), al volver salen todos sus enemigos de nuevo.
   - Motivo: si quedaran a medias, las oleadas no arrancarían y el cofre de la llave (sala de los murciélagos) no aparecería nunca.
4. **El sorteo:** `"sorteo"` en el JSON del piso dice qué enemigo puede salir en cada letra y con qué peso. En el piso 1:
   - E: esqueleto 5, baba 1;
   - B: baba 4, murciélago 1;
   - M: murciélago 4, baba 1.
   - La sala del élite no sortea.
   - La misma incursión da siempre lo mismo (generador con la semilla, el piso y el lugar).
5. **Cofres comunes** (`"comun": true`): se sortean en cada incursión. El oro base es el que ya tenían, más 0 a 20 de oro al azar y el extra por piso. Además, cada uno trae con esta chance:
   - poción, 20%;
   - pergamino, 8%;
   - un material, 35%.
   - En el piso 1 son comunes los cofres de oro de las palancas, el nicho de los barriles (el de oro; el de la llave de sobra no), la encrucijada, el nicho de la grieta y el eco. El del élite es único (botín seguro).
6. **Las monedas sueltas** que no juntaste se pierden al salir del piso. Con el imán casi nunca pasa; no lo guardé para no llenar la partida de posiciones.

### Bolsa y oro

7. **La bolsa** es lo que juntaste en esta incursión y no tenés puesto:
   - los materiales (`run_mats`);
   - los objetos levantados (marca `"bolsa"` en `Progress.items`; si te lo ponés, deja de estar en riesgo);
   - las pociones y pergaminos levantados (se cuentan aparte, en `incursion.bolsa`).
8. **El oro no es parte de la bolsa:** el que llevás encima es el oro guardado más el juntado en la bajada.
   - Al morir y volver se pierde el **30%** de todo ese oro (`perdida_oro`), no el 100% de lo juntado.
   - Motivo: el prompt separa "la bolsa" de "un % del oro que llevabas encima".
   - Reemplaza la regla vieja: perdías todo el oro de la bajada y el 25% de lo guardado.
9. **En la interfaz:** en la Bolsa, lo que está en riesgo tiene un borde naranja y una esquina con un "!". Su detalle dice "De la bolsa: se pierde si caés". Los materiales de la bajada van en casillas aparte.
10. **Volver a salvo** (escalera de subida desde el piso 1, portal de salida o pergamino) convierte la bolsa en tuya. Con la escalera o el portal de salida la incursión termina; con el pergamino sigue.

### Muerte

11. **Pantalla:**
    - cámara lenta;
    - un velo vino oscuro que se cierra desde los bordes y deja al personaje caído en el centro;
    - el título baja con dos líneas y rombos a los costados;
    - dos tarjetas suben de a una, separadas para que el personaje quede a la vista.
    - El juego queda congelado detrás mientras elegís. Todo con reloj real.
12. **Revivir:** costo = (150 + 50 × piso) × 2^(veces que ya reviviste en esta bajada). Piso 1: 200; piso 5: 400.
    - Se paga con el oro que llevás encima, primero lo juntado en la bajada.
    - Revivís en la misma sala con el **50%** de la vida y **2 s** de invulnerabilidad (titilando), con la columna de luz del nivel.
    - Antes de pagar, una confirmación muestra el costo y lo que te queda. Sin oro, el botón dice cuánto falta y está apagado.
    - Valores en `data/economia.json` → `revivir`.
13. **Volver a la aldea:** fundido y despertás en tu casa, al lado de la cama.
    - Doña Inés te reta (historia.md: "te reta cuando volvés herido"). Cuenta que Julián te encontró sin sentido en la boca de la mazmorra y te trajo en la carretilla, y cierra con una de tres frases.
    - Un aviso dice cuánto oro y cuántas cosas perdiste.
    - Simón no aparece: su momento de llevarte herido es de la zona 6 (historia.md §8) y no quise gastarlo. Sin spoilers.
14. En la sala de pruebas, morir sigue siendo el cartel con Reintentar.

### Cofres de guardado

15. **Uno en tu casa y otro en la plaza, con el mismo contenido.**
    - Motivo: lo dice el diseño (mazmorra §9 y mundo §3.1), y dos almacenes separados obligarían a ir y venir sin ganar nada.
    - El de la casa es el baúl que ya estaba (se movió contra la pared derecha, lejos de la cama, así no compiten por el botón). El de la plaza es el mismo baúl, a la izquierda de la fuente, con un destello en la cerradura.
16. **Pantalla:**
    - a la izquierda lo que llevás y a la derecha el cofre, con casillas de 48 px;
    - tocar pasa al otro lado (los materiales, la pila entera; pociones y pergaminos, de a uno, porque hay un máximo para llevar);
    - el oro, de a 50 o todo.
    - **No hay arrastrar:** en el celular, tocar es más rápido y no choca con el desplazamiento. Lo puesto no se puede guardar.
17. **Se guarda** en la partida (`guardado`): oro, materiales, objetos, pociones y pergaminos.

### Pergamino de regreso

18. **Dónde se compra:** en la tienda de Rosa, a **60** de oro, y se llevan como mucho **5**. En la posada, Rosa vende solo pociones (como antes).
    - Motivo: Rosa es la tendera y herbolaria; lo dice mazmorra §9.
    - Como botín raro: 8% en los cofres comunes y 1% por enemigo.
19. **Se usa desde la Bolsa:** se toca el pergamino y "Usar".
    - No se puede fuera de la mazmorra, con un élite o jefe vivo en tu sala (pelea de jefe) ni a mitad de un ataque o esquive.
    - En una pelea común sí se puede, y ahí está el riesgo.
20. **La lectura dura 1,2 s:** quieto, con un anillo de runas que se dibuja en el piso y gira cada vez más rápido.
    - **Un golpe la corta** y el pergamino no se gasta.
    - Motivo: así usarlo en medio de una pelea es una apuesta, y no se castiga dos veces.
21. **El portal:**
    - una grieta de luz ovalada, con borde dorado, celeste adentro, remolinos blancos, chispas, luz y sonido propio;
    - el jugador entra con un destello;
    - en la plaza queda abierto, a la derecha de la fuente;
    - cruzarlo te devuelve al lugar exacto, con la vida que tenías, en la misma incursión, y se cierra detrás tuyo con un destello.
    - Lo que trajiste por el portal ya es tuyo (estás en la aldea y lo podés vender o guardar).
22. **Bajar por la boca con el portal abierto** abre el selector con un aviso: "Tenés el portal del pergamino abierto. Si bajás por acá, se cierra y empieza una bajada nueva." Elegir una zona lo cierra.

### Volver a pie

23. **Escalera de subida (`^`) en todos los pisos:**
    - desde el piso 1, a la boca de la mazmorra: la incursión termina sin perder nada;
    - desde los pisos 2 a 5 (todavía los viejos de una sala), al piso de arriba, junto a su escalera de bajada, en la misma incursión.
    - Está abierta desde que llegás.
24. **El dibujo:** un hueco con arco en la pared norte, con la misma piedra que la escalera de bajada en tonos tibios. Tiene ocho escalones que se aclaran hacia la luz de afuera y polvo que cae en esa luz.
    - Por eso la escalera pasó a la primera fila del piso, contra la pared, en la entrada del piso 1 y en los pisos 2 a 5.

### Zonas

25. **Una zona son 5 pisos con un jefe al final** (mazmorra §9). Están en `data/zonas.json`; hoy solo existe la 1 ("Las Cuevas").
    - Vencer al jefe del último piso de una zona alcanza la siguiente, si existe (`Progress.zones`).
26. **El selector:**
    - aparece solo si hay más de una zona alcanzada o un portal abierto; si no, la boca baja directo, como antes;
    - muestra solo las alcanzadas, con su piso de inicio.
    - Reemplaza al "piso siguiente al último portal" de la v0.3 (`portal_floor` queda en la partida, pero ya no se usa).

### Guardado y retomar

27. **Se guarda todo:** la incursión (semilla, vencidos, cofres, bolsa, revividas, lugar y vida), el portal abierto (lugar, posición y vida), el cofre, los pergaminos y las zonas.
28. **Si cerrás el juego en medio de una incursión**, al abrirlo aparecés en la **entrada de ese piso**, con la misma incursión, la bolsa y la vida que tenías.
    - Motivo: es lo más simple de entender y no deja hacer trampa (no se puede reaparecer en una sala segura que ya pasaste, ni curarse cerrando).
    - Si cerraste en la aldea con el portal abierto, el portal sigue en la plaza.
    - Una incursión que quedó sin lugar y sin portal (no debería pasar) se da por terminada sin perder nada.

### Otros

29. **Arreglo:** con la Bolsa abierta, los botones Mapa y Menú quedaban encima de sus pestañas. Ahora se esconden mientras está abierta.
30. **Verbo nuevo "Subir"** para la escalera de subida.
31. **Versión 0.11.0.**

## Choques con los docs (avisados en el informe)

- **Vida al revivir:** el diseño decía 25% y una vez por bajada; el prompt pide 50%.
  - Quedó **50%**, y en vez de prohibir la segunda vez, **cada revivida en la misma bajada duplica el costo**. No hay un botón apagado sin explicación y sigue siendo caro.
- **Enemigos al volver a entrar a un piso:** el diseño decía que reaparecen cada vez que entrás a un piso; el prompt, que dentro de una incursión lo limpio sigue limpio.
  - Quedó lo del prompt: reaparecen en cada **incursión**, no en cada entrada al piso. Se sigue pudiendo farmear bajando de nuevo.
- **Pergamino "salvo en pelea":** el diseño no lo deja usar en ninguna pelea; el prompt, solo en la del jefe.
  - Quedó lo del prompt. A cambio, un golpe corta la lectura.

## Pendiente

- Pisos 2 a 5 de salas: hoy son los viejos de una sala. Su escalera de subida lleva al de arriba y la del 2 llega al descanso del piso 1.
- La fuente del descanso cura "una vez por entrada al piso": como antes, se rearma al volver a entrar.
- La animación de leer el pergamino: el generador tiene `spellcast`, pero hay que verificar sus capas y agregarla.
- Sonidos propios para la lectura y para la pantalla de muerte (assets-faltantes.md §8).
- El cofre de la plaza usa el baúl de la casa. Un dibujo propio más grande quedaría mejor.
- Arrastrar en el cofre de guardado, si en el celular se extraña.
