# Decisiones: región (hito 0 en adelante)

Decisiones que tomé sin consultarte en la etapa de la región. Cada hito suma las suyas.

## Hito 0: bugs del celu (v0.4.5)

**Rectángulo claro con "Casa: descansar".** Era el globo de frases de los aldeanos (fondo claro casi opaco). Se medía mientras estaba oculto, con una palabra por renglón: una frase larga daba un panel de 419 px de alto, más que la pantalla. El cartel de la casa se veía a través. Ahora se mide visible y se vuelve a ajustar en el cuadro siguiente (`tests/speech_bubble_test.gd`).

**Agua al lado del puente.** Las celdas del puente tienen 128 px y el tablero 96: a cada costado quedaban 16 px de agua sin colisión. Ahora frenan, igual que el arroyo; también los postes (6 px).

**NPCs que atravesaban las casas.** Había dos causas:
- Las huellas de colisión de las casas terminaban más arriba que la línea que las ordena por profundidad (hasta 12 px en la casa con porche). En esa franja, cualquiera quedaba dibujado detrás de la casa con los pies a la vista.
- El recorrido del mozo iba en línea recta a través de la casa G. Ahora la rodea por la columna 15.

`tests/footprint_test.gd` revisa las dos cosas para cada casa y cada tramo de cada aldeano.

**Jugador dentro de barriles y esquinas.**
- Barriles: chocaban con 12 px de fondo y miden unos 37 de alto, así que desde atrás los pies quedaban dentro del dibujo. Ahora tienen 22 px en la aldea y 20 en la mazmorra.
- La regla, que también está en los tests: en las cosas bajas (hasta 40 px de alto), los pies frenan como mucho 8 px debajo del borde de arriba del dibujo. Detrás de algo alto, como una pila de barriles, quedar tapado es lo correcto.
- La casa con porche ahora cubre sus muros hasta el borde (antes quedaba 2 px corta de cada lado).
- En la mazmorra, los objetos flotaban: se apoyaban donde terminaba el recorte y no el dibujo. El barril quedaba 15 px arriba de su sombra.

**Sombras en X en la mazmorra.**
- Las sombras de Light2D se estiran hasta el borde de la luz. Las apagué: con sombras apagadas no se crean oclusores.
- Cada columna y objeto lleva su sombra ovalada en el piso, como en la aldea.
- `"sombras": true` en la receta las vuelve a prender.

**Luz cálida en la mazmorra.**
- El ambiente pasó de violeta a ámbar, con un `brillo` nuevo en la receta (1,3). El piso de piedra es oscuro y multiplicarlo solo lo apagaba.
- Antorchas un poco más suaves (1,15) y viñeta más leve (0,35).
- Es lo mínimo para el hito 0; la luz por piso del diseño de la zona 1 viene con la mazmorra.

**Carteles debajo de los botones.** Ahora desaparecen del todo (antes quedaban al 10%), y también debajo de los botones táctiles: antes solo contaban Bolsa, Menú y el HUD.

**La letra ("Maznorra").**
- En el motor no se deforma: la dibujé a escala ×1 y ×2 en posiciones de 0; 0,25; 0,5 y 0,75 px y sale idéntica.
- La "m" de Pixel Operator HB tiene el palo del medio de 1 px. A escala entera se ve fina pero entera.
- Para que se convierta en "n" según dónde esté, el navegador tiene que estar estirando el lienzo por un factor no entero. Lo más probable es que itch muestre el juego embebido en un tamaño fijo y el celular lo achique.
- Agregué al Menú una línea "Pantalla AxB · escala N · 1:1 sí/no".
- **Probá esto:** abrí el Menú en el celu. Si dice "1:1 No", en la página de itch (Edit game → Embed options) conviene marcar "Mobile friendly" y "Click to launch in fullscreen".
- No cambié la letra.

**La música se cortaba.** El export web no usa hilos y la música iba en modo stream, que mezcla en el hilo principal: cuando un cuadro tardaba, el audio se quedaba sin datos. En la web ahora va en modo sample, que el navegador reproduce solo. Lo único que se pierde es `loop_offset`, que ningún tema usa (`tests/music_test.gd` lo vigila).

**De paso:**
- La pantalla de creación pintaba su fondo a 640 px fijos y en un celular ancho quedaba una franja del mundo a la derecha. Lo vi probando la web en Chrome.
- `GroundShadow` se redibuja solo cuando cambia: en la región van a ser cientos.

**Tu lista.** El mensaje traía "[acá agrego mi lista]" sin la lista. Arreglé lo que estaba escrito; si querés sumar algo, mandámelo.
