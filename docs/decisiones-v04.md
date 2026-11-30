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

## Hito 3: la aldea grande (0.4.2)

22. **Tamaño:** de 32×22 a 48×34 tiles, unas 2,4 pantallas de ancho por 3 de alto. El plano lo genera un script (está en el historial de esta sesión, no en el repo) y se puede editar a mano: la leyenda está en la receta.
23. **Lugares:**
    - **Arriba:** casas en fila sobre un camino de tierra (casa del protagonista, herrería, tienda y una casa de vecinos).
    - **Centro:** la plaza con la fuente, faroles, bancos, Don Elías, Bruno con su yunque y Rosa con su puesto.
    - **Oeste:** una huerta cercada con surcos, fardo de paja y bebedero.
    - **Este:** otra casa con un claro donde charla la gente.
    - **Abajo:** un arroyo de lado a lado con un puente de madera y un prado con otra casa y el camino a la mazmorra.
    - Árboles en los bordes y sueltos, arbustos, flores, juncos en las orillas y nenúfares en el agua.
24. **Casas en 3/4:** uso las tres casas armadas de LPC Revised (OGA-BY), que ya traen techo con caída y alero, muros, zócalo y la casa grande también chimenea, en vez de armarlas pieza por pieza:
    - **la del protagonista:** de madera con porche;
    - **la herrería:** la grande en L, de ladrillo con esquinas de piedra, chimenea con humo y resplandor de fragua en la puerta;
    - **la tienda:** de ladrillo, a dos aguas.

    Las otras tres son variantes espejadas o con otro tinte. Cada parte del dibujo se ordena por profundidad desde su propia línea de apoyo: el ala derecha de la herrería está más atrás que el frente.
25. **Colisiones:** las casas chocan con la huella de sus muros, así que se puede pasar por detrás, tapado por el techo, donde hay lugar. Cajas, barriles, bancos, bebedero, fuente, faroles, árboles y arbustos chocan con toda su base: no se puede quedar a medias detrás. `village_test` exige que la colisión de cada cosa termine justo en su línea de orden por profundidad.
26. **Sombras debajo de todo:** cada cosa apoyada tiene su sombra pegada a la base; los NPCs, la del paper doll. Arreglé la causa de las sombras despegadas: varios recortes (faroles, fuente, árboles) tenían filas transparentes al pie. El importador ahora mide ese aire (`pie` en `tiles.json`) y cada objeto se apoya donde termina su dibujo.
27. **Brillo de la fuente:** era un anillo de agua salpicada dibujado alrededor de la pileta, no un efecto. El importador lo borra (`limpiar: "salpicaduras"`: el celeste por fuera del borde de la pileta) y la fuente queda con agua solo adentro.
28. **Caminos:** tierra con el borde del pasto irregular. Las esquinas de adentro quedan en ángulo, porque las piezas de esquina del atlas también cortan por afuera.
29. **Arroyo:** el bloque "laguna en pasto" del atlas: orilla, agua y orilla. Choca desde la mitad de cada orilla y se cruza solo por el puente, que tiene faroles a los costados.
30. **Aldeanos nuevos**, todos con piezas OGA-BY o CC0 y sus animaciones de caminar, quieto y sentado:
    - **Tomás:** recorre la huerta.
    - **Leo:** camina el sendero del sur.
    - **Doña Inés:** sentada en un banco de la plaza.
    - **Clara y Julián:** charlan frente a la casa del este.

    Cada uno tiene tres frases de ambientación: las dicen en un globo cuando el jugador anda cerca (y los que charlan se turnan), y al hablarles responden con una de ellas, con "Chau" como única opción. Se frenan si el jugador les corta el paso.
31. **Don Elías sigue parado** en la plaza: su capa no tiene la animación de sentarse.
32. **Delantal de Rosa:** su capa de delantal no tenía la animación de estar quieta y desaparecía (también en el retrato). `CharacterVisual` ahora usa el primer cuadro de caminar, que es la pose de pie, para las capas a las que les falta.
33. **Carteles:** uno por lugar, sobre la casa ("Casa: descansar", "Herrería", "Pociones"), y sacados de encima de Rosa y Bruno.
34. **Piezas nuevas de ElizaWy:** bajé 59 archivos más (casas, cercas, puentes, muebles y herrería para los interiores) con su `Credits.txt`; todos son OGA-BY 3.0. Cuatro tenían otro nombre en el `Credits.txt` y los revisé a mano (`revised.js`). Están en el manifiesto de `bajar_fuentes.ps1`.

## Hito 4: interiores (0.4.3)

35. **Tres interiores** de 14×10 tiles, sobre fondo oscuro. Los tres tienen pared de atrás de revoque con moldura y zócalo de madera, paredes de los costados y la puerta abajo al centro con un felpudo iluminado:
    - **Casa:** piso de madera, cama, chimenea de ladrillo con fuego que titila, alfombra, mesa con dos banquetas, estante y barril.
    - **Tienda ("La tienda de Rosa"):** piso de baldosas, dos estantes, el mostrador con tres pociones arriba, barriles y cajas; Rosa detrás del mostrador.
    - **Herrería:** piso de tierra, la fragua encendida con su campana y luz naranja que titila, el banco de herramientas, el yunque, barriles y una caja; Bruno junto al yunque.

    Todo es de LPC Revised (OGA-BY). Se arman desde `data/rooms/interiores.json`.
36. **Entrar y salir:** con el botón ("Entrar" en la puerta de cada casa, "Salir" en la puerta de adentro), con un fundido a negro de 0,22 s y el aclarado de siempre al llegar. Al salir, el jugador queda frente a la misma puerta, mirando hacia abajo. El cartel de llegada dice "Casa", "La tienda de Rosa" o "Herrería".
37. **Rosa y Bruno** se mudaron adentro: la plaza quedó con sus cajones y barriles, y Don Elías sigue ahí. A Rosa se le habla desde adelante del mostrador: el punto para usarla está 46 px más adelante que ella y su globito sigue sobre su cabeza.
38. **Dormir:** en la cama ("Dormir"), con un fundido a negro más largo; cura toda la vida y guarda la partida.
39. **La vida se conserva** al entrar y salir de las casas. Antes, cambiar de lugar en la aldea rearmaba al jugador con la vida llena y la cama no servía de nada.
40. **Recortes que corregí:** el yunque traía dos yunques juntos (uso el grande de perfil) y el fuelle quedaba cortado (lo saqué).
41. **Tests:** `interior_test` (fundido, cartel, NPC o cama y salida frente a la puerta). `cycle_test` entra a la tienda, la herrería y la casa, y duerme en la cama. `interaction_test` usa a Don Elías y a Doña Inés, que siguen en la plaza.

## Hito 5: pantallas y economía (0.4.4)

42. **Base común:** las cuatro pantallas comparten `UiKit`:
    - panel oscuro con borde dorado y tarjetas (la elegida, con borde dorado);
    - botones de 36 a 46 px de alto;
    - pestañas que se marcan en dorado;
    - íconos al doble o más, la moneda junto a cada precio, y verde para lo que alcanza, rojo para lo que falta.
43. **Rosa compra los materiales:** Don Elías ya no compra nada. En la pestaña Vender, Rosa paga el mismo precio que pagaba él, de a uno o todos.
    - **Comprar:** la poción en grande, cuánto cura, cuántas llevás y el precio.
    - **Confirmación:** antes de comprar o vender pregunta ("¿Comprar una poción por 20 de oro?", "¿Vender 7 huesos por 35 de oro?").
    - Si no alcanza el oro o ya llevás el máximo, lo dice abajo, en rojo.
44. **Encargos de Don Elías:**
    - Sus hazañas pasaron a ser encargos dichos claro: "Vencé a tu primer esqueleto", "Vencé a 10 murciélagos", "Llegá al piso 4", "Vencé al Rey Esqueleto".
    - **Encargos nuevos de traer:** "Traeme 5 huesos" (+40), "Traeme 4 alas" (+35) y "Traeme 6 gelatina" (+45). Al entregarlos se llevan los materiales.
    - Cada tarjeta tiene una barra con "3/5", la recompensa y el botón "Cobrar" o "Entregar", que solo se prende cuando está cumplido.
    - Los cumplidos van primero y los cobrados desaparecen.
45. **Herrería:**
    - **Arriba:** el arma y la armadura que llevás puestas, para elegir.
    - **En el medio:** cómo está y cómo queda, lado a lado, con una flecha grande ("Espada corta +2 / Daño +8 → Espada corta +3 / Daño +12"; lo mejorado en verde).
    - **Abajo:** el oro (en rojo si no alcanza) y cada material con ✓ en verde o ✗ en rojo y "tenés/pide", junto al botón grande "Mejorar", apagado si falta algo. Al máximo dice "Al máximo".
46. **Pantalla de personaje** (el botón sigue diciendo "Bolsa"):
    - **Pestaña Personaje:**
      - a la izquierda, el personaje con sus colores y el brillo del arma, respirando;
      - al lado, el nivel, la barra de experiencia y los atributos (vida máxima, daño, defensa, velocidad);
      - abajo, una grilla de 11×2 casillas con los objetos (lo puesto con borde dorado y "+2" si está mejorado), los materiales y las pociones con su cantidad;
      - tocar una casilla abre su detalle, con "Equipar", "Puesto" o para qué sirve el material.
    - **Pestaña Puntos:** cada atributo en su tarjeta, con lo repartido, cuánto da cada punto (sale de los datos) y un "+" grande. Si hay puntos para repartir, la pestaña y el botón Bolsa lo avisan, y la pestaña Personaje tiene un atajo.
47. **NPCs:** las opciones del diálogo ahora son "Comprar y vender", "Mejorar" y "Encargos", y el cartel de la plaza dice "Don Elías".
48. **Test nuevo:** `screens_test` cubre las cuatro pantallas. `cycle_test` vende a Rosa, cobra los encargos y mejora con la herrería nueva.
