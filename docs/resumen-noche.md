# Resumen: v0.4, la tanda de arreglos después de probar la 0.3.5

Publicado en https://aguscarretto.itch.io/biggame (canal `html5`, versión 0.4.4). Las decisiones que tomé sin consultarte están en [decisiones-v04.md](decisiones-v04.md) (las de la otra PC y el hito 6, en [decisiones-v03.md](decisiones-v03.md)). Las capturas, en [capturas-v04/](capturas-v04/). El resumen de la v0.3 está en el historial de git.

## Qué quedó hecho

1. **Letra y HUD (0.4.0):**
   - Pixel Operator HB (CC0), nítida a 16 y 32 px, sin suavizado, con más aire entre letras y renglones. El 0 lleva barra, el 1 tiene base y el 3 y el 5 no se confunden.
   - Flechas, ✓ y ✗ dibujados en la misma grilla de píxeles, así que la flecha de la herrería ya se ve.
   - Un test falla si un texto usa un carácter que la letra no tiene o un tamaño suelto, y otro, si algo de la interfaz fija se encima.
   - **HUD:** vida, nivel y oro en un bloque chico. El nombre y el lugar aparecen al llegar y se van. Los números de daño no se amontonan.
2. **Interacción (0.4.1):**
   - Nada se abre al pasar. Cerca de un NPC, una puerta, una salida o un cofre aparece un globito blanco que se puede tocar, y el botón de ataque dice "Hablar", "Entrar", "Bajar", "Volver" o "Abrir".
   - Los diálogos van en un cuadro con el retrato del NPC, su nombre y el texto que aparece de a poco.
3. **Aldea grande (0.4.2):**
   - 48×34 tiles, con casas en 3/4 (techo con alero, muros, zócalo y chimenea), caminos, huerta cercada, arroyo con puente, árboles, flores, juncos y nenúfares.
   - Todo tiene sombra debajo y choca desde su base, con orden por profundidad.
   - La fuente ya no tiene el anillo celeste.
   - Cinco aldeanos caminan, se sientan, charlan y dicen frases.
4. **Interiores (0.4.3):**
   - La casa (con cama para dormir), la tienda (Rosa detrás del mostrador) y la herrería (Bruno, yunque y fragua encendida).
   - Fundido al entrar y al salir.
   - Don Elías se quedó en la plaza.
5. **Pantallas (0.4.4):**
   - **Tienda:** Comprar y Vender, con confirmación. Rosa compra los materiales.
   - **Herrería:** el antes y el después lado a lado, los materiales con ✓ o ✗ y el botón "Mejorar".
   - **Encargos de Don Elías:** "Traeme 5 huesos", "Llegá al piso 4", con barra de avance y recompensa.
   - **Bolsa:** pantalla de personaje, con el personaje animado, atributos, la grilla con detalle y "Equipar", y los puntos en su propia pestaña.

**Tests:** 29, todos verdes.

## Qué no quedó o quedó a medias

- **No lo probé en un celular.** Solo con tests y capturas en la PC.
- **Esquinas de los caminos:** las de adentro quedan en ángulo, porque las piezas de esquina del atlas también cortan por afuera.
- **Casas con tinte:** las espejadas tienen la luz del otro lado. Las variantes salen de espejar y teñir las tres casas; no hay más modelos.
- **Interiores sin ventanas,** y la herrería sin fuelle (el recorte venía cortado).
- **Aldeanos:** no esquivan al jugador, lo esperan si les corta el paso. Don Elías no se sienta, porque su capa no tiene esa animación.

## Qué probar primero en el celu

1. **La letra:** ¿se leen bien los números del HUD y del daño, los diálogos y las pantallas? ¿El tamaño es cómodo?
2. **Interacción:** acercate a Rosa, Bruno, Don Elías, una puerta o una salida.
   - ¿Se entiende el globito?
   - ¿Es cómodo tocarlo o usar el botón que dice "Hablar" o "Entrar"?
   - ¿Pasa algo que no querías al acercarte?
3. **La aldea:**
   - ¿Se siente viva y fácil de recorrer?
   - ¿Hay algún lugar donde te trabás, o donde quedás detrás de algo cuando deberías verte delante?
4. **Entrar y salir de las casas:** ¿el fundido se siente bien? ¿Dormir en la cama es claro?
5. **Pantallas:**
   - ¿Comprar y vender en la tienda es rápido?
   - ¿La herrería se entiende sin leer?
   - ¿Los encargos dicen claro qué hacer?
   - ¿La grilla de la Bolsa es cómoda para el dedo?
6. **Una bajada completa:** que el ciclo siga bien con los cambios: la escalera y el portal ahora se usan con el botón.

## Para seguir en otra PC

1. `git clone https://github.com/AgusCarretto/BigGame` y `godot --headless --path . --import` antes de los tests.
2. `assets_src/` no está en GitHub; la recrea `powershell -File tools/arte/bajar_fuentes.ps1` (unos 2 minutos). Solo hace falta para importar arte nuevo.
3. **Comandos:**
   - **Tests:** `powershell -File tools/run_tests.ps1 -All`
   - **Publicar:** `powershell -File tools/publish_itch.ps1` (butler con sesión abierta)
4. **Dónde está cada cosa:**
   - **Aldea:** `data/rooms/aldea.txt` y `recetas/aldea.json`.
   - **Interiores:** `data/rooms/interiores.json`.
   - **NPCs y frases:** `data/npcs.json`.
   - **Encargos y economía:** `data/progresion.json` y `data/economia.json`.

## Lo que sigue

Diseñar con vos la mazmorra estilo Zelda/FATE de los pisos 1 a 5 (caminos, salas conectadas, puzzles, llaves, ítems, habitaciones secretas) y escribir el spec, sin programarla hasta que lo apruebes.
