# Decisiones R3.9

Pedido del 2026-12-17, en dos sub-hitos:
- **R3.9a:** pantalla de personaje y HUD.
- **R3.9b:** momentos de premio (subir de nivel, pedazo de corazón y corazón entero).

Cada uno se cierra con estas decisiones, `docs/estado.md`, la suite completa, commit, push, itch y capturas antes y después a tamaño de celular (`tools/capturas_r3_9.gd -- <a|b> <antes|despues> [ronda] [en]`; pulido en `docs/capturas-pulido/personaje/` y `docs/capturas-pulido/premios/`). No se tocó `.claude/settings.json` ni la regla del oro de la aldea.

## R3.9a, pantalla de personaje y HUD (v0.21.0)

### 1. El retrato en el HUD

- **`HudPortrait`** (`game/ui/hud_portrait.gd`): botón de 36 × 36 arriba a la izquierda, con la cara del personaje (un `CharacterVisual` recortado en un hueco de 30 × 30: pelo, piel y ropa de la creación) en un marquito de cuero y oro (las piezas de `MenuArt`).
- **Abre la pantalla de personaje.** También la tecla **C** y **Select/View** del mando (el único botón libre: Start abre el menú, B esquiva, A es la acción).
- **Área de toque:** 6 px más que el dibujo para cada lado (`TOUCH_PAD`, `touch_rect()`): 48 × 48, cómodo para el pulgar. El joystick no arranca encima (`TouchControls._portrait_hit`).
- **Con puntos:** "+N" dorado adentro, abajo a la derecha, sobre una placa oscura, y el borde respira (1,6 s, nunca parpadea). Salta un poco cuando sube (`pop()`, que R3.9b usa cuando el punto llega volando).
- **El botón Menú ya no dice "+N"**: el aviso está donde se usan los puntos. El cartel de puntos (`POINTS_HINT`) y el de subir de nivel nombran el retrato.

### 2. Corazones al doble y lo demás en segundo plano

- **Corazones a escala 2** (24 × 20), siempre entera: se dibujan en el espacio del corazón con `draw_set_transform` ×2, así los píxeles quedan parejos. 10 por fila, de a 26 × 22: 20 corazones son dos filas de 260 px (de 640).
- **Fila de abajo:** nivel y barra fina, bendiciones, oro (y "+N" de la bajada), llaves y hora, con colores apagados (`INFO_LEVEL`, `INFO_GOLD`). Va en el lienzo de la vida, que nunca baja del 80 % aunque el HUD se transparente: en la ronda 1 no se leía sobre pisos claros. Lo que se arriesga (la bolsita verde) sigue brillante.
- **La barra del jefe pasa arriba a la derecha**, debajo de Menú y Mapa: al centro se encimaba con el HUD desde 6 corazones. Lo tuyo a la izquierda, lo del jefe a la derecha. El nombre, alineado a la derecha.
- **El aviso (`Toast`) baja de y = 70 a 78** (con 20 corazones el HUD termina en 71).
- `tests/hud_layout_test.gd` prueba 20 corazones (antes, 999 de vida, que con corazones serían 50) y suma el botón Mapa y el área de toque del retrato.

### 3. Personaje, su propia pantalla

- **`CharacterScreen`** (`game/ui/character/`), capa 9, fuera del menú, con el mismo marco de cuero y oro, las mismas animaciones (`data/menu.json`) y los mismos sonidos. Dos vistas arriba (pestañas grandes con ícono): **Equipo** y **Atributos**. Abre en Atributos si hay puntos; si no, en Equipo.
- **El menú pierde Equipo:** Bolsa, Diario, Mapa, Colección y Opciones; abre en la Bolsa. Los pedidos viejos (`open_tab("equipo" | "personaje" | "puntos")`) van a la pantalla nueva (`InventoryPanel.character_requested` → `Main.open_character`). `EquipPage` se borró.
- **Equipo (`GearView`):**
  - el personaje grande (×3) sobre su pedestal, con lo que tiene puesto; tocarlo prueba la espada y gira (`HeroStage`);
  - los corazones y los pedazos ("Pedazos" y 0/4);
  - Arma, Coraza y Accesorio en filas grandes: nombre, ranura y un dato (el daño, la defensa o lo que da);
  - Herramientas (caña, bombas, brújula) con "?" para lo no descubierto;
  - todo se toca y abre su detalle (`DetailCard`): título, ícono y texto; lo puesto tiene "Ver en la Bolsa".
- **Atributos (`StatsView`):** nivel grande, barra y "40/179 XP"; arriba, cuántos puntos hay (dorado) o "Sin puntos" (apagado); Fuerza, Agilidad y Suerte en tres filas grandes (ícono nuevo, nombre, nivel y tope, qué hace y un "+" grande); abajo, los cinco totales (ícono y valor) con el desglose al tocarlos (`StatsView.totals`, lo que antes era `EquipPage.stat_rows`).
- **Una cosa destacada por vista:** en Equipo, el nombre del personaje (dorado); en Atributos, los puntos y los "+". Los nombres de lo puesto van en blanco, no en dorado.
- **Íconos nuevos** en `tools/arte/menu.js` (`assets/propio/menu.png` pasa a 256 × 80): brazo (Fuerza), bota con ala (Agilidad) y trébol (Suerte).

### 4. Gastar un punto

- **`HoldButton`** (el "+"): tocar muestra antes → después en la fila (se abre un renglón por efecto; las otras no cambian y todo entra sobre los totales). Mantenerlo **0,5 s** llena un anillo dorado alrededor del "+" y gasta; soltar antes no gasta y el anillo se vacía. Reemplaza Confirmar y Cancelar.
- Anda con el dedo, el mouse, Enter/Espacio y **A del mando** (se sumó A a `ui_accept`: Godot 4.7 no lo trae, y por eso A tampoco apretaba los botones del menú). Usa `button_down`/`button_up` y el reloj real (el juego está en pausa).
- **Se explica solo la primera vez**: "Tocá + para ver; mantenelo para subir." debajo de los puntos, hasta gastar el primero (`Progress.story["visto_mantener"]`).
- **El festejo del punto:** la estrella salta de la cabecera al ícono del atributo (0,3 s); al llegar, la fila destella, el nivel salta en dorado, el efecto cuenta hasta el valor nuevo (enteros si los dos lo son), el personaje levanta los brazos (`spellcast`) y suena una nota que sube por la escala con cada nivel del atributo (`nota.wav`, propia, con otro tono).
- Con el mando, al gastar el último punto el foco vuelve a la pestaña. Al cerrar, la pantalla deja de recibir toques enseguida (antes, el fondo del desliz de salida atajaba el toque en Menú).

### 5. Decisiones chicas

- El retrato no lleva la barra de experiencia (se leía como un error): la barra está en la fila de abajo.
- "Tier" pasa a "Rango" en castellano; "Por tajo: Espada corta +2 da 18, más…".
- La leyenda de la Bolsa: muestra naranja y "Se pierde si caés" (antes se cortaba contra el detalle).
- El detalle del arma y de la coraza no repite el dato: el rango y, abajo, de dónde sale el total.
- El "+N" del retrato va adentro del marco (afuera casi tocaba el "Nv").
- `Main.restart()` cierra la pantalla de personaje.
- Capturas: `tools/capturas_r3_9.gd` (con `en` para el inglés). Las herramientas viejas que abrían Equipo (`capturas_menu`, `capturas_r3_7`, `capturas_r3_8`) usan la pantalla nueva.

### 6. Verificación

- `tests/character_screen_test.gd`, con toques de verdad: el retrato abre Personaje (área de 48 px), las dos vistas, el detalle de lo puesto, de una herramienta sin descubrir y de los corazones, tocar afuera cierra, el "+" (tocar muestra, soltar a los 0,25 s no gasta y el anillo se vacía, mantener gasta), el festejo, los totales con su desglose, cerrar y volver a caminar, C, E, Esc, Select y B, mantener A, el aviso de puntos, el menú de cinco pestañas que abre en la Bolsa, Menú enseguida después de cerrar y `restart`.
- Portados: `menu_touch_test`, `player_menu_test`, `game_menu_test`, `screens_test`, `attributes_test`, `level_test`, `r38a_ui_test` y `hud_layout_test`.
- Pulido en dos rondas: `docs/capturas-pulido/personaje/ronda-1` (16 defectos) y `ronda-2` (10 más, en castellano y en inglés a 2340 × 1080).
