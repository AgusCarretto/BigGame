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
