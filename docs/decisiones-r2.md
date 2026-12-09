# Hito R2: rearmado antes del M5 (desde v0.12.0, 2026-12-03)

Lo pedido: todo lo de "antes del M5" del [informe R1](revision/informe-r1.md), más herramientas, primer día guiado, claridad de pantalla y mapa, identidad de la mazmorra y sensación de movimiento y recompensa. Sin mover la casa ni la boca de la mazmorra. Decisiones tomadas sin consultar, con el motivo.

Cada sub-hito cierra con la suite completa, commit, push, itch, capturas de antes y después en `docs/capturas-r2/N/` y versión nueva.

---

## R2.0: herramientas (v0.12.0)

### Las herramientas no tocan la partida

1. **Dónde está la regla:** en `core/save.gd` (`_init`), no en cada herramienta. Todo lo que corre con `--script` (capturas, recorrido, medir FPS y también los tests) arranca **sin guardado**: no lee ni escribe `user://save.json`. Así una herramienta nueva no se puede olvidar de apagarlo.
2. **Ranura aparte:** una herramienta que necesite guardar de verdad pasa `--ranura=<nombre>` después de `--` y guarda en `user://save_<nombre>.json`. Ninguna de las actuales lo necesita.
3. **Ni a mano:** aunque una herramienta prenda `persistence_enabled` y apunte a la ruta del jugador, `save_now()` y `load_from_disk()` se niegan (`may_write`).
4. **Test:** `tests/tool_save_test.gd` prueba las tres cosas (y que la partida queda igual byte a byte, con la misma fecha) y revisa el texto de cada `tools/*.gd` para que ninguna cambie la ruta ni prenda el guardado.
5. **Por qué también sin leer:** con la partida del jugador cargada, cada captura dependía de en qué estado estaba su juego. Ahora todas arrancan de una partida nueva y salen iguales en cualquier PC.

### El recorrido

6. **`tools/recorrido.gd`:** el script de R1 era temporal y no quedó; lo reescribí documentado. Hace carga, título, prólogo (cuadros 1, 3 y 5 con el subtítulo **entero**, que en R1 salió cortado), creación (la captura ya con "chica" elegida, que en R1 confundió a ojos nuevos), despertar, diario, la aldea a pie, el piso 1, el Capitán, el descanso, el altar, el mapa, la vuelta y el Menú. Deja las capturas numeradas y un `datos.txt` con lo medido (tiempos de caminata, qué dijo cada NPC, a qué segundo se llega a la mazmorra).
7. **Camina de verdad:** con el joystick (`move_input`) por el camino de la grilla (`Village.path`). Si se traba contra algo que la grilla no marca (pasa con el banco de la plaza), se corre de costado y, si sigue trabado, salta al punto siguiente y lo anota en `datos.txt`.
8. **Sigue la guía del juego si existe:** cuando haya objetivo ("Ahora:", R2.1), en vez del camino de R1 sigue el objetivo, habla con quien toque, lee las escenas y pelea lo que aparezca. Así el recorrido también prueba la guía.
9. **Uso:** `godot --path . --windowed --script res://tools/recorrido.gd -- [carpeta]` (por defecto `docs/revision/recorrido-v<versión>`).

### Menú

10. **Menú del jugador** (`GameMenu`, botón "Menú" arriba a la derecha, también con Esc): Continuar, Opciones y Volver al título. Al pie, la versión del juego en gris.
11. **Opciones:** el mismo panel del título (`OptionsPanel`), con dos filas nuevas: **Vibración** y **Mostrar FPS**. Los dos se guardan en `Settings`. La vibración pasa por `Haptics` y también la apaga "Reducir efectos". Hoy vibra al recibir un golpe (60 ms, `feel.hurt_vibration_ms`) y en la picada de la pesca.
12. **Volver al título:** guarda, despausa y vuelve a la escena de inicio (`boot.tscn`, con su carga corta). Continuar retoma la partida recién guardada: `Save.snapshot()` deja lo último como "lo leído", así la escena nueva no recibe la partida de cuando se abrió el juego.
13. **Menú de desarrollo** (`DebugMenu`): ya no tiene botón. Solo se abre con `DevMode` habilitado: con el binario del editor (`OS.has_feature("editor")`, que un juego exportado nunca tiene) o con `-- --dev`. Con DevMode, se abre con **F10** o tocando **5 veces la versión** al pie del Menú (para el celular conectado al editor). En el build de itch no existe de ninguna forma.
14. **Contador de FPS:** pasó del menú de desarrollo a Opciones (lo pedido en R2.4 queda hecho acá). El de desarrollo lo sigue pudiendo prender.
15. **Test:** `tests/game_menu_test.gd` (botones, opciones, FPS, vibración, DevMode y volver al título con guardado).

Capturas: [docs/capturas-r2/0/](capturas-r2/0/).

---

## R2.1: primer día guiado (v0.12.1)

### La historia como etapas

1. **`Story`** (`game/story.gd`, estático) guarda en qué parte del primer día va la partida (`Progress.story`, clave `historia` del guardado). Las etapas, sus textos de "Ahora:" y su objetivo están en `data/historia.json`: despertar → plaza → murciélago → leyenda → a la boca → brújula → bajar → piso 1 → volviste → contale → libre. Solo avanza.
2. **`StoryDirector`** (`game/story_director.gd`, hijo de `Main`) pone a Simón y a Elías donde la historia los necesita, dispara el murciélago y las escenas. Mientras la historia los dirige, `Townsfolk` no los mueve (`Story.directed`).
3. **Partidas de antes de R2:** con alguna bajada, el juego queda abierto (`libre`); sin bajadas, arrancan en la leyenda, para que Elías cuente la historia igual. Los tests de siempre arrancan en `libre` (una partida sin despertar es el juego abierto).

### El día

4. **Simón va con vos:** al salir de casa te espera en la puerta ("¡Por fin! Vamos, que Don Elías nos espera en la plaza") y te sigue a 36 px. Si te alejás mucho, corre (velocidad ×3,2).
5. **El murciélago de la plaza:** baja cuando llegás a unos 300 px de la estatua, unos 45 s después de Nueva partida (el recorrido lo mide). Pega poco (6) y **la primera pelea no te puede matar**: la vida no baja de 30 (`Player.hp_floor`, valores en `historia.json` → `murcielago`). Atacar y esquivar laten en dorado mientras dura, Simón grita desde atrás y el aviso dice qué hacer.
6. **La leyenda (§11.3):** vencido el murciélago, Elías llega caminando a la estatua de los Diez y la cuenta ahí, con Simón al lado. Las dos respuestas del texto (ir o dudar) llevan al mismo lugar, como dice historia.md.
7. **La brújula (§11.4):** Simón te lleva por el camino del norte. En la boca, la escena empieza sola al acercarte. Con la brújula aparece la aguja en el HUD.
8. **Elías saluda según el avance:** antes de bajar, "Andá tranquilo/a, Simón conoce el camino"; ya no dice "contame qué encontraste" a quien nunca bajó. Tiene una opción "¿Y ahora qué?" que repite el objetivo.
9. **El regreso:** la primera vez, Simón te espera al salir con dos manzanas (§11.5) y después Elías abre las puertas (§11.6). Las vueltas siguientes, el primer vecino que cruzás comenta algo ("¡Mirá quién subió! Contá, contá.") y el aviso dice qué sigue.
10. **Tono de Simón:** se usaron sus textos de historia.md tal cual. No se agregó nada que adelante el giro.

### "Ahora:" y la aguja

11. **HUD:** una línea chica debajo de la vida ("Seguir a Simón al norte"), con versión corta de cada objetivo. Destella al cambiar. El texto largo sale en el aviso de arriba, que **espera un momento**: si en seguida empieza una escena, no lo muestra (el diálogo ya dice qué pasa).
12. **El aviso no tapa la línea:** `Toast.avoid` recibe el rectángulo de "Ahora:"; si se cruzan, el aviso baja.
13. **Diario:** la pestaña empieza con "Ahora: …". Antes de la primera vuelta no muestra misiones.
14. **La aguja:** una brújula chiquita a la izquierda de la línea, con inercia. En la superficie apunta al objetivo: la plaza, la boca o la persona. Si la persona está adentro de una casa, apunta a la puerta. En el juego abierto apunta a la boca.

### La boca como hito

15. **`MouthLandmark`** (`game/world/mouth_landmark.gd`): dos columnas talladas a medio enterrar y dos braseros con fuego, brasas, humo y luz que titila. También escalones, raíces sobre la roca, un resplandor tibio desde adentro y una piedra partida con la ronda de los Diez ("Mirar").
16. **El humo:** la boca está contra el borde norte del mapa, así que el humo que sube se va de la pantalla en seguida. Lo que se ve desde lejos es **el aliento de la cueva**: una bruma tibia que baja despacio por el camino. Los braseros sí echan humo hacia arriba.
17. **Camino del norte empedrado:** `region.js` agrega `empedrado` (el camino de tierra desde la plaza hasta la boca) y `Village` lo pinta como la plaza. El plano (`region.txt`) no cambió: no se movió nada.

### Presentación gradual

18. **Hasta la primera vuelta** (etapa `libre`) no hay misiones de vecinos, ni pedidos en el tablero (no se puede leer), ni pesca, ni la escena de la caña. Solo la historia tiene "!".
19. Al abrirse, aviso: "Novedades: pedidos en el tablero de la plaza y vecinos con «!»".

### Jerarquía en la aldea

20. **Marcas:** "!" de la historia dorado, más grande y con brillo; el de las misiones, chico y pálido.
21. **Globitos** (`Interactable.tier`): la historia (la boca) en dorado, los servicios (casa, tienda, herrería, posada) en blanco, y lo que solo adorna (mirar, tocar, golpear puertas de vecinos) gris y medio transparente. Los NPC con "!" de la historia también tienen el globito dorado.
22. **Carteles:** historia en dorado (Mazmorra, tu casa, Casa de Don Elías, Simón), servicios en blanco cálido, el resto apagado (`Village.sign_color`).

### Textos según el cuerpo

23. `Story.tr_key(clave)` usa `clave_GIRL` si la heroína es chica y esa clave existe. Lo usan la historia y **todas las escenas** de `Main._scene` (misiones incluidas).
24. Revisados todos los textos: "Dormilón/Dormilona" ya estaba. Se agregaron variantes a "nacer lo hiciste solo/sola", "vos sos el/la que…", "llevalo/llevala", "Andá tranquilo/tranquila" y "cuando eras chico/chica". Otros pasaron a neutros: "querida" → "corazón", "querido" → "tesoro" y "Quedate quieto" → "No te muevas".

### Pruebas

25. `tests/story_test.gd` (lento): reglas, presentación gradual, todo el día y las vueltas siguientes.
26. `tools/recorrido.gd` sigue el "Ahora:" solo. Sin ayuda, de Nueva partida a la primera sala de la mazmorra: **99 s**, con las esperas de las capturas y leyendo todas las escenas. En R1 el jugador iba primero a lo de Elías (75 tiles para el otro lado) sin que nadie lo llevara. `tools/capturas_r2.gd -- 1` saca el día entero.

Capturas: [docs/capturas-r2/1/](capturas-r2/1/) (`antes_r1_*` son del recorrido de R1; `despues_*` de la herramienta y `despues_recorrido_*` del recorrido nuevo).

---

## R2.2: claridad de pantalla y mapa (v0.12.2)

### El HUD no tapa

1. **Transparente sobre lo importante:** si el jugador, un enemigo o algo que se usa queda debajo del HUD o de "Ahora:", el bloque se vuelve casi transparente (30 %) mientras siga ahí. Lo que se usa se mide con su altura hasta el globito, así que entra la estatua entera. Bolsa, Mapa y Menú hacen lo mismo, cada uno por su cuenta (`Hud.important_rects`, `see_through`).
2. **Por qué no un margen fijo:** con la pantalla de 640 × 360, correr el HUD hacia adentro le quita lugar al juego en todas las vistas. Volverlo transparente solo cuando hace falta deja el mundo entero a la vista.
3. **La estatua se lee como estatua:** con el HUD transparente encima y sin el cartel de llegada pegado a su placa.

### Carteles que no se enciman

4. **El cartel de llegada ("Agus · Aldea") va abajo al centro**, lejos del HUD, del aviso y de los carteles del mundo, que casi siempre quedan arriba (el de la boca quedaba justo encima de "Mazmorra"). Va en su propio lienzo y no se vuelve transparente con el HUD.
5. **Si llega otro, lo reemplaza** (hay uno solo). El aviso de arriba ("Bendición: Brisa") se saca al abrir el mapa, y si se cruza con "Ahora:" baja (R2.1).

### Mapa del piso

6. **Dónde estás:** un cuadrado verde fijo y un anillo que se abre y se apaga cada 1,1 s. La sala actual tiene un borde que late.
7. **Nada flota fuera de una sala:** cada marca de la brújula dice su sala. Si esa sala no se visitó, se dibuja **solo el contorno punteado** (también los nichos). No se esconden: la brújula "siempre señala lo importante".
8. **Élite vencido:** calavera gris tachada.
9. **Llaves como en el HUD:** arriba, al lado del título, la llave chica con su número y la grande si la tenés. Los cofres con llave chica tienen su marca (antes eran "cofre").
10. **Leyenda:** "■ Vos · ⊙ Brújula: ◆ Cofre · llave · llave grande · élite". La parte de la brújula se ve solo si ya te la dio Simón. `DungeonState.has_compass()` ahora es `Story.has_compass()`.

### Llaves

11. **HUD:** la llave chica con "×N" y, aparte, separada por una raya, la grande: apagada hasta tenerla. Solo aparece si el piso tiene una.
12. **Puertas:** las de cerrojo y la grande muestran, flotando sobre el candado, la llave que piden (chica o grande). Desaparece al abrir.
13. **Una sala con llave avisa:** el cofre con llave brilla (también el de la llave chica), la llave flota y titila encima mientras está cerrado y suena un tintineo al entrar (`DungeonFloor.key_waiting`). En el mapa, la brújula la marca.

### La silueta blanca de la encrucijada

14. **Qué era:** el jugador recibiendo un golpe (100 → 90): el destello blanco lo volvía una silueta irreconocible, y el "10" naranja era el daño recibido, muy parecido al que pega.
15. **Arreglo:** el jugador ya no destella en blanco, **se tiñe de rojo** un instante (`feel.hurt_tint_time`, 0,28 s). El blanco queda para lo que el jugador golpea. Lo que recibe sale en **rojo fuerte y con "-"** ("-10"). "Reducir efectos" también saca el tinte.

### Murciélagos

16. **Contraste:** contorno oscuro de 1 px (nuevo en el shader `palette_flash`, `SheetVisual.set_outline`) y el dibujo un poco más claro. No se agrandaron: a escala no entera el pixel art se deforma, y a ×2 quedaban del tamaño del jugador.
17. **Sombra:** más grande y firme (18 × 6, 50 %).
18. **Aleteo:** de 12 a 9 cuadros por segundo, para que se lea cada batida.

### Pruebas

19. `tests/clarity_test.gd`: HUD transparente, cartel de llegada, llaves (HUD, puertas, cofres), mapa (marcas con sala, élite tachado, aviso, leyenda) y el "-" del daño recibido.

Capturas: [docs/capturas-r2/2/](capturas-r2/2/) (`antes_r1_*` del recorrido de R1, `despues_*` con `tools/capturas_r2.gd -- 2`).

## R2.3: mazmorra, identidad y "enseñar antes de exigir" (v0.12.3)

### Piso

1. **Variación por semilla de sala:** `FloorWear` (`game/room/floor_wear.gd`) dibuja una vez por sala, con su semilla:
   - manchas de borde desparejo;
   - musgo estirado contra las paredes;
   - baldosas rotas (polígono de piedra quebrada, sombra arriba y tierra abajo, filo claro, cascotes);
   - grietas finas que siguen las juntas.
   
   Los valores están en la receta (`desgaste`), y cada sala los ajusta en su variante. Las variantes con peso de losas que ya había siguen igual.
2. **Probé tonos de losa por ruido y los saqué:** salían bloques cuadrados que parecían un error de carga. La variación de tono la dan el desgaste y las variantes de losa.
3. **El desgaste no recibe las luces de la sala** (`light_mask = 0`): la luz 2D es aditiva y volvía marrón claro lo oscuro (un pozo parecía un bulto).
4. **FPS:** el desgaste se muestra en pedacitos con región. Un sprite del tamaño de la sala, con cada luz pintándolo entero, bajaba la entrada de 364 a 123 FPS.

### Antorchas

5. **Antorchas en las paredes de los costados** (`antorcha.laterales`): una por lado, en una fila sin puerta.
   - Su luz es un brillo aditivo sin sombreado, no una `PointLight2D`, por los FPS.
   - Del lado este va solo arriba (`filas_este`), porque abajo están los botones táctiles.

### Identidad de cada sala

6. **Cada sala tiene una frase** (`identidad` en `piso1.json`), y la decoración la acompaña (`variantes` por sala en `tools/mapas/plantillas_piso1.js`).
   - El esqueleto colgado queda solo en los murciélagos y el élite.
   - Las babas tienen el rastro y el eco su musgo y su charco.
   - En los barriles hay cajas y barriles; en el élite, huesos y calaveras.

### Enseñar antes de exigir

7. **Recorrido nuevo:** entrada → babas → placas (llave A) → cerrojo al este → palancas → barriles → antorchas → encrucijada → murciélagos (llave B) → cerrojo → llave grande → élite → descanso.
   - La puerta norte de la entrada pasa a ser de un lado: se abre desde las antorchas y queda como atajo.
   - Así, la palanca de tiempo, el barril y el fuego se ven primero solos y sin presión.
8. **Palancas:** la reja queda abierta 12 s (antes 8).
9. **Barriles:** sin murciélagos; el barril se aprende tranquilo.
10. **Antorchas:** sin emboscada; prenderlas abre la reja roja.
11. **Encrucijada:** queda un solo guardia (antes había más carga).
12. **Llave grande:** dos placas, una con bloque y la otra la pisa el jugador (antes eran tres placas y dos bloques), más el fuego. Junta lo aprendido sin apilar todo.
13. `docs/diseno/mazmorra-zona1.md` §11 y el recorrido (`tools/recorrido.gd`) siguen la ruta nueva.

### Otros pedidos

14. **La fuente del descanso cura** al acercarse (40 px) si falta vida; antes había que tocarla.
15. **Explosión:**
    - arranca en el tercer cuadro de la hoja, teñida de fuego, y se aclara hacia la brasa sin llegar al blanco;
    - su luz sube de a poco (pico 1,3);
    - la explosión no recibe su propia luz.
16. **Escudo del Capitán:**
    - cuenta como mucho un bloqueo por segundo (`escudo_cuenta_cada`);
    - la racha se corta si pasan 2,5 s sin bloquear (`escudo_racha_corta`);
    - después de 3 bloqueos seguidos empuja con el escudo (`escudo_empujon_*` en `enemies.json`): retroceso de 260 y 4 de daño, con sacudida, pausa y chispas.
    - Lo controla `captain_test`.

### Pulido visual

17. **Dos rondas sobre todo el piso 1:** [docs/capturas-pulido/mazmorra-piso1/](capturas-pulido/mazmorra-piso1/resumen.md), con 22 defectos y FPS antes y después.
    - Las grietas y las manchas del pack salen de la receta (parecían ramitas y barro), igual que el charco base (parecía una baba muerta).
    - El musgo pasa a oliva y las pilas de huesos van sin tinte.
    - Nada sólido debajo de los botones táctiles (`sin_solidos`).
    - El bloque de empuje lleva contorno.
    - La biblia suma tres notas en la §6.

### Pruebas

18. `floor1_test`:
    - antorchas sin emboscada y llave grande con dos placas;
    - "enseñar antes de exigir": tipos de puerta, barriles sin enemigos, encrucijada con uno, palancas a 12 s e identidad de cada sala;
    - la fuente que cura al acercarse.
19. `captain_test`: un bloqueo por segundo y empujón con el escudo.

Capturas: [docs/capturas-r2/3/](capturas-r2/3/) (`antes_*` antes de R2.3, `despues_*` al final, con `tools/capturas_r2.gd -- 3`).

## R2.4: sensación de movimiento y recompensa (v0.12.4)

### Sonido

1. **Pasos, silbido y victoria son sonidos propios**, sintetizados en `tools/arte/musica.js` (ruido filtrado más tonos cortos). En el repo no había sonidos de pasos con licencia CC0 u OGA-BY, y así no se suma ninguna fuente.
   - Pasos (tres variantes cada uno): piedra (clic seco), tierra (golpe sordo), pasto (roce, sin golpe) y madera (toc hueco).
   - Silbido: dos variantes.
   - Victoria: 2,4 s.
   - Van en `seleccion.json` (`propios`) con crédito.
2. **Los pasos van con la animación**, no con la distancia: suenan en los cuadros de apoyo del caminar (`player.step_frames` en `combat.json`, cuadros 2 y 6). Así quedan pegados al pie aunque cambie la velocidad.
3. **Qué piso se pisa** (`Main._ground_kind`):
   - en la región, según la celda: pasto, tierra, plaza o roca es piedra, y agua es madera (los puentes);
   - en las casas, madera;
   - en la mazmorra, piedra.
4. **Silbido:** suena cuando un corte no tocó nada, ni enemigo ni golpeable (`Player.whiff`), con el tono de cada paso del combo.

### Monedas

5. **El oro se suma enseguida** en `Progress`, y la lógica y los tests no cambian. Lo que se anima es la pantalla:
   - la moneda vuela del suelo al contador en 0,42 s de reloj real, con una curva hacia un costado (`Hud.fly_coin`);
   - suena al llegar, cada vez un poco más agudo si llegan seguidas (hasta +50%);
   - el +N de la bajada sube de a poco.

### Remate del Capitán

6. **Al vencer al Capitán** (`Main._captain_finale`, valores en `combat.json` → `feel.remate`):
   - pausa de 0,2 s, sacudida y destello blanco (no con "Reducir efectos");
   - cámara lenta al 35% durante 0,9 s;
   - se desarma en 16 pedazos (`BoneBurst`: calavera, costillas y huesos con contorno, que saltan, giran, rebotan dos veces y quedan un rato);
   - la música se corta para la victoria y vuelve después;
   - cartel grande "¡Capitán Esqueleto derrotado!" (`VictoryBanner`).
7. **El cartel va abajo del centro:** arriba sale el aviso de subir de nivel, que llega en el mismo momento.
8. **Los jefes sueltan más monedas y más lejos** (`monedas_max_jefe` en `economia.json` y `Coin.launch(dir, force)`): el botín salta. La Coraza sigue en su cofre de equipo.

### Otros

9. `fishing_test` usa semilla fija (`Fishing.set_seed`): antes la pesca sorteaba distinto en cada corrida.
10. El contador de FPS de Opciones ya estaba desde R2.0.

### Pruebas

11. `tests/feel_test.gd`: pasos de piedra caminando en la mazmorra, madera en la casa y pasto, tierra y piedra en la región; los sonidos; el silbido al aire; la moneda que vuela y el número que la espera; el remate (desarmado, huesos, cámara lenta, cartel, oro y vuelta al tiempo normal).

Capturas: [docs/capturas-r2/4/](capturas-r2/4/). Las `antes_*` salen de la misma captura (`tools/capturas_r2.gd -- 4`) corrida sobre el commit de R2.3.

## Cierre de R2

- **Recorrido de jugador nuevo otra vez** (`tools/recorrido.gd`): [docs/revision/recorrido-r2/](revision/recorrido-r2/). La primera sala de la mazmorra llega a los 96 s de "Nueva partida".
- **Ojos nuevos, con un subagente que vio solo las capturas:** [docs/revision/ojos-nuevos-r2.md](revision/ojos-nuevos-r2.md), comparado con R1.
  - **Se resolvieron:** el objetivo al empezar, Simón como compañero, el remate y el oro del Capitán, el menú, el mapa y los Diez.
  - **Queda para antes del M5:**
    - el "!" de lo secundario compite con el de la historia;
    - el HUD se transparenta de más;
    - el "+N" del oro no se explica;
    - el objetivo no cambia después del élite.

## R2.5: últimos detalles antes del M5 (v0.12.5)

Los cuatro pendientes del cierre de R2. Hito corto, sin rondas de pulido.

### El "!"

1. **Qué pasaba de verdad:** el "!" de las capturas 14 y 40 del recorrido no era de una misión del cofre: era el dorado de la historia, sobre Elías, pero a −74 px de sus pies (la cabeza llega a −46). Flotaba tan alto que caía sobre el cofre de la plaza, que está detrás.
2. **Ahora va pegado a la cabeza** (−62 la historia, −58 la secundaria; `QuestWorld.STORY_MARK_Y`, `SIDE_MARK_Y`), y el de la historia tiene un piquito hacia abajo que señala a quien lo lleva.
3. **Forma y color** (`QuestIcon`, una sola pieza para el mundo, el HUD y el diario): historia dorada, alta, con piquito y halo; secundaria celeste y redonda (más chica que el de historia, pero no tanto: más chica se leía como un "0").
4. **Coherencia:** en el HUD, "Ahora:" lleva el "!" dorado mientras no hay brújula, y después la brújula con el aro dorado. En el diario, "Ahora:" va con el dorado y cada misión con el celeste; los números del mapa del diario pasan a celeste.
5. **Antes de la primera vuelta no hay "!" secundario:** ya lo decía R2.1 (`Quests.unlocked`). Ahora `Quests.has_something` también lo exige, así una partida vieja con algo activo no lo muestra.

### HUD

6. **La vida y "Ahora:" nunca bajan del 80 %** (`Hud.VITAL_MIN`): van en su propio lienzo (`_vital`). El resto del bloque (nivel, oro, hora) y el fondo siguen bajando al 30 % sobre lo importante. "Ahora:" conserva su franja oscura, que es lo que lo hace legible sobre la plaza al mediodía (captura 04).

### El "+N" del oro

7. **En la superficie el oro va directo al guardado** (`Main._on_coin`): el "+1" del murciélago de la plaza era el primer "+N" que veía un jugador nuevo, y ahí "oro de esta bajada" no tiene sentido. El "+N" es solo de la mazmorra.
8. **Bolsita verde** al lado del "+N" y, **la primera vez** que llega una moneda abajo, una línea debajo de "Ahora:" con piquito: "Oro de esta bajada: si caés, perdés una parte." Dura 6 s en reloj real y queda vista en la partida (`Progress.story["visto_oro_bajada"]`). El aviso de arriba la esquiva (`Hud.avoid_rect`).

### Después del Capitán

9. **Etapa nueva `fondo`** entre `piso1` y `volviste` (`data/historia.json`): vencido el Capitán en la primera bajada, cuando se fue el cartel de victoria (`capitan.espera`, 3,2 s), "Ahora:" pasa a "Volvé a la aldea a contarlo: subí por la escalera del descanso." Apunta a lo que ya existe (la escalera del descanso, Simón esperando en la boca, Elías) y sigue historia.md §11.5 y §11.6 sin adelantar nada.
10. En el juego abierto no cambia: después del primer regreso "Ahora:" ya sale del piso más hondo.

### Pruebas

11. `tests/details_test.gd`: sin "!" secundario antes de la primera vuelta y con él después, el de la historia pegado a la cabeza, vida y "Ahora:" al 80 % sobre un enemigo, oro de la aldea al guardado, la línea del "+N" una sola vez y el "Ahora:" que cambia al vencer al Capitán (y Simón esperando al subir).

Capturas: [docs/capturas-r2/5/](capturas-r2/5/) (`tools/capturas_r2.gd -- 5`).

## R2.6: voz del prólogo es/en, sincronizada por pausas (v0.12.6)

1. **Origen:** `assets/audio/entrantes/PROLOGO_ESPAÑOL.mp3` (101,16 s) y `PROLOGO_ENGLISH.mp3` (90,69 s), PROVISORIAS. La carpeta lleva `.gdignore`: los MP3 originales no entran al export.
2. **Herramienta:** `powershell -File tools/audio/prologo_voz.ps1` decodifica con Media Foundation de Windows (sin instalar nada) y corre `tools/audio/prologo_voz.js` (Node, sin dependencias):
   - silencio = 30 dB debajo de la voz (percentil 90) y 12 dB arriba del piso de ruido, medido en ventanas de 10 ms;
   - los silencios de más de 1 s se achican a 0,5 s sacando el medio (quedan 0,25 s de cada lado, con fundido de 20 ms entre silencio y silencio): la voz no se toca;
   - mono, 24 kHz; el volumen se iguala entre idiomas (el inglés venía 17 dB más bajo; ganancia de +11 dB, con tope de −1 dBFS);
   - frases: tramos de voz separados por pausas de al menos 0,3 s (25 en cada idioma);
   - planos: las frases se reparten en tramos contiguos lo más parejos posible (programación dinámica); el corte va en la mitad de una pausa y el último plano termina con el audio.
3. **Resultado:** español 96,63 s (6 silencios achicados, −4,53 s), planos de 20,6 / 19,8 / 21,0 / 18,9 / 16,3 s. Inglés 89,90 s (1 silencio, −0,79 s), planos de 16,8 / 19,9 / 17,5 / 16,8 / 18,8 s.
4. **Formato: WAV mono, que Godot importa en QOA** (compresión por defecto del proyecto; unos 0,9 MB por idioma en el export). **Pendiente:** OGG Vorbis. No hay codificador en la PC: el ffmpeg de Playwright no trae Vorbis, e instalar ffmpeg quedó bloqueado por permisos. Con ffmpeg en el PATH (o en `FFMPEG`), `prologo_voz.ps1` ya pasa las dos voces a OGG Vorbis mono y la tabla apunta al `.ogg`. Los tiempos no cambian.
5. **Estructura:** `data/prologo.json` tiene los planos, cada uno con sus capas (de atrás hacia adelante, con `profundidad` para el parallax) y su movimiento (`zoom` y `paneo`, de punta a punta del plano); `data/prologo_tiempos.json` (generado) tiene, por idioma, el audio, las frases y el tramo de cada plano. Para los 8 planos con capas: cambiar `planos` y volver a correr la herramienta.
6. **Movimiento:** zoom de 1,06 a 1,18 y paneo de 8 a 14 px, alternando el sentido de plano a plano, siempre en marcha. Fundido cruzado de 0,6 s centrado en el corte; fundido a negro de 1 s que termina justo con la voz.
7. **Reloj:** el prólogo sigue a la posición de la voz (se corrige si se desfasa más de 80 ms), así la imagen no se adelanta ni se atrasa.
8. **Arranque:** el título pide la voz y las cinco imágenes en segundo plano (`Prologue.prefetch`). Medido en escritorio con `tools/medir_prologo.gd` (primer cuadro y voz, en frío): **antes 133 ms; después, con el prefetch, 25 ms**. Sin el prefetch: 132 ms (español) y 72 ms (inglés).
9. **Idioma:** el de Opciones (`Settings.language`); si no se eligió, el del sistema; español salvo que sea inglés (`Prologue.voice_language`).
10. **Volumen:** la voz va en el bus de efectos (volumen y silencio de Opciones), como antes.
11. **Subtítulos:** se sacaron. La narración nueva no es el texto de `PROLOGUE_1..5` (dura cuatro veces más) y no hay transcripción. Las claves quedan; cuando llegue el texto, se agrega un subtítulo por frase en la tabla.
12. **Piper:** se borraron las diez voces de `assets/voz/{es,en}/` y sus créditos. `tools/voz/generar.js` queda por si hace falta regenerar.

Pruebas: `tests/prologue_test.gd` (cada idioma, su audio y su tabla; planos sin huecos, cortes en pausas, la última imagen termina con la voz y el prólogo termina con ella; "Saltar" y el bus). `start_flow_test` pasa a planos.
