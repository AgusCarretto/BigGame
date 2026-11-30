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
