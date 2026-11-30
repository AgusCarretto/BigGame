# Decisiones de v0.4, tomadas sin consultar

La tanda de arreglos después de probar la 0.3.5 en el celular, antes de sumar contenido. Cada hito se publica como 0.4.x. Cada decisión dice qué elegí y por qué; cualquiera se puede cambiar.

## Hito 1: letra, tamaños y HUD (0.4.0)

1. **Letra: Pixel Operator HB** (Jayvee Enaguas, CC0). Comparé con todas sin suavizado y a su tamaño de píxel:
   - **Pixelify (la de antes):** el 5 parece una S.
   - **Pixel Operator 8 al doble:** muy ancha.
   - **Departure Mono:** chica.
   - **DotGothic16:** de trazo fino.
   - **Jersey 10 y 15:** I, l y 1 se parecen, y el 3 se parece al 8.
   - **Silkscreen:** solo mayúsculas.

   En Pixel Operator HB el 0 lleva barra y no se confunde con el 8, el 1 tiene base y bandera, el 7 es recto, el 3 es abierto y el 5 tiene esquinas.
2. **Por qué se veía borrosa:** Pixelify se dibujaba con suavizado y a 10, 11, 12, 14, 18 y 20 px. Una letra de píxel solo es nítida a su tamaño o a un múltiplo entero. Ahora hay dos tamaños: 16 para todo y 32 para los títulos grandes (creación, "Caíste"). El mínimo pasó de 10 a 16.
3. **Espaciado:** 1 px más entre letras y 4 px más entre renglones (`assets/fonts/ui.tres`).
4. **Sin suavizado sin tocar los `.import`:** `UiText.setup()` lo configura al arrancar, desde el autoload `ControlsSetup`.
5. **Símbolos:** la letra no trae flechas ni tilde de "listo". En mi primera prueba la flecha parecía estar porque Windows la completaba con otra fuente; en la web no hay de dónde sacarla y sale ▯. Dibujé → ← ↑ ↓ ✓ ✗ en su misma grilla de píxeles (`tools/arte/simbolos.js`), como una fuente de respaldo de mapa de bits. Se van a usar en la herrería y en las misiones.
6. **Una sola letra:** VT323 (números del daño y del HUD) y Pixelify salen del juego y de los créditos.
7. **Test de caracteres (`glyphs_test`):** revisa `textos.csv`, todas las cadenas de los scripts de `game/` y los datos (menos `data/art`, que son rutas). También exige que los tamaños salgan de `UiText`. Al estrenarlo encontró tres cosas:
   - la flecha de la herrería;
   - un "≥" en un mensaje de error de `combat_data.gd`, que cambié por ">=";
   - un guion invisible de un comentario mal codificado de la receta de la aldea, que arreglé.
8. **HUD:** un bloque chico arriba a la izquierda, con fondo oscuro suave para que se lea sobre cualquier cosa: vida, nivel con su barra y oro.
   - El nombre y el lugar ya no quedan fijos: aparecen 2,6 s al llegar a cada lugar, arriba al centro.
   - Los materiales no están en el HUD (en el código ya no estaban) y quedan solo en la Bolsa.
9. **Que nada se encime:** arriba al centro hay carriles:
   - barra del jefe: 4–34 px;
   - cartel de llegada: 40–65 px;
   - avisos: desde 70 px, 292 px de ancho, y bajan de renglón en vez de ensancharse.

   El HUD queda a la izquierda y Bolsa y Menú a la derecha. `hud_layout_test` lo prueba con los peores casos: vida 999/999, oro 9999 + 9999, un nombre largo y un aviso de dos renglones. Achiqué un poco la barra de vida y la del jefe para que entren.
10. **Textos del mundo:** los carteles (y después las frases de los NPCs) se desvanecen cuando quedan debajo del HUD, del cartel de llegada o de los botones.
11. **Números de daño:** como mucho 6 a la vez, y los golpes al mismo enemigo en menos de 0,25 s se suman en un solo número. Con muchos enemigos ya no tapan la pelea.
12. **Arreglo de paso:** el modo `combate` de `tools/screenshot.gd` buscaba enemigos en la aldea (estaba roto desde la v0.2). Ahora va al piso 1.

## Hito 2: interacción (0.4.1)

13. **Nada se usa al pasar:** ni la tienda, ni el anciano, ni el herrero, ni la puerta de la casa, ni la entrada a la mazmorra. Apliqué la misma regla a la escalera y al portal de los pisos (que ya no te sacan del piso si los pisás sin querer) y al cofre del jefe ("Abrir").
14. **A tiro:** lo que esté más cerca de los pies del jugador, dentro de su alcance (unos 30 a 40 px según la cosa), mientras el jugador está libre. Solo se ve el globito de eso, para no llenar la pantalla.
15. **Globito:** blanco, con contorno y cola, sobre la cabeza del NPC o encima de la puerta, con tres dibujos: puntos para hablar, flecha arriba para entrar, volver y abrir, y flecha abajo para bajar. Aparece con un saltito y se mece. Tocarlo es lo mismo que el botón, y tocarlo no mueve el joystick.
16. **Botón de ataque:** con algo a tiro dice el verbo ("Hablar", "Entrar", "Bajar", "Volver", "Abrir") en vez de la espada. Mantenerlo apretado no ataca ni repite.
17. **Diálogos:** cuadro abajo de la pantalla.
    - A la izquierda, el retrato: el NPC respirando (su paper doll a ×3, recortado de los hombros para arriba) en un marco dorado.
    - Al lado, su nombre en dorado y el texto, que aparece de a poco; tocar el cuadro lo completa.
    - Abajo a la derecha, las opciones como botones grandes; la última siempre es "Chau".
    - Pausa el juego.
18. **Nombres de los NPCs:** la tendera es Rosa, el herrero es Bruno y el anciano es Don Elías. Cada uno saluda (Rosa y Don Elías usan el nombre del personaje) y ofrece lo suyo: "Pociones", "Mejorar" o "Hazañas", que por ahora abren los carteles de antes hasta el hito de pantallas. Los datos están en `data/npcs.json`.
19. **Íconos fijos sobre las cabezas:** saqué la poción, el hueso y la espada que flotaban sobre los NPCs, porque chocaban con el globito. Los carteles de cada lugar quedan.
20. **Puerta de la casa:** por ahora "Entrar" descansa directamente, como antes; el interior llega en el hito de interiores.
21. **Tests:** `cycle_test` ya no teletransporta al jugador sobre zonas: se acerca y aprieta el botón de acción con un evento de entrada de verdad. `interaction_test` cubre el globito, el botón, que mantenerlo no pegue y el diálogo. `exits_test` cubre pisar la salida, que no hace nada, y usarla.
