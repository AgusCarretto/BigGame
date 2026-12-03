# R2 · Ojos nuevos (cierre del hito R2, v0.12.4)

Se repitió el procedimiento de R1:

- `tools/recorrido.gd` hizo una partida nueva, desde la carga hasta vencer al Capitán y volver a la aldea. Dejó 41 capturas en [recorrido-r2/](recorrido-r2/) y lo medido en `datos.txt`.
- Un subagente nuevo, que **no leyó docs, código ni `datos.txt`**, miró solo esas capturas en orden y respondió como alguien que nunca vio el juego.

Abajo va su respuesta sin editar y, al final, la comparación con [R1](ojos-nuevos.md).

Algunas cosas que vio son de la captura, no del juego:

- **"El capitán todavía se ve parado detrás del cartel" (34):** es uno de los esqueletos de refuerzo que el Capitán llama a media vida. El script le pega al Capitán sin pelear con los refuerzos.
- **"Vida a 100 sin saber por qué" (22, 33):** el script hace invulnerable al jugador y cura entre salas. En la 33 cura subir de nivel.
- **"No sé cómo salí de la mazmorra" (37 → 38):** el script vuelve con un salto. En el juego se sube por la escalera del descanso o con el portal.
- **"Llaves × 0" con llaves en el mapa (37):** el script salta de sala en sala sin resolver los puzzles, así que nunca levanta una llave.
- **"Si no volví" (38):** el texto se capturó a medio aparecer.

---

## Respuesta del subagente (sin editar)

## 1. La historia
Hace 300 años, diez viajeros encerraron en una cueva "algo que se come la luz" (03). La gente dice que el mal va a volver (04), y hace 17 años hubo "una noche sin luz" (05). Yo soy Agus (la elegí chica y le puse ese nombre) y vivo en una aldea al lado de esa cueva. Supongo que tengo 17 años y que nací esa noche, o que algo me pasó entonces, pero el juego no lo dice. Lo que quiero lograr: bajar a la mazmorra, llegar "al fondo del piso 1" y volver a contarlo. El porqué grande (frenar el mal) lo deduzco del prólogo. Nadie me lo pidió en pantalla.

Quién es quién:
- **Simón:** amigo o vecino de mi edad, chistoso. Me despierta tirando piedritas, me acompaña a la plaza y a la boca de la mazmorra, y me espera a la vuelta con manzanas. Es el compañero.
- **Don Elías:** el viejo de barba blanca. Supongo que es el mismo abuelo que cuenta la historia junto al fuego en 04. Me espera "frente a la estatua de los Diez" para contarme la leyenda y es el que me manda. La leyenda misma nunca la vi; solo vi el arranque de la charla (17).
- **La señora de pelo gris y vestido violeta:** está siempre al borde de la plaza (12 a 16). No sé quién es; ¿una abuela, mi mamá?
- **El chico pelirrojo de ropa marrón en la huerta:** un granjero. Se parece muchísimo a mi personaje, y en la 11 queda justo debajo del cartel "Agus · Aldea", así que por un momento creí que la de la huerta era yo.
- **El rubio de camisa blanca junto al tablero (15, 16):** ni idea. ¿Un aldeano o el del tablero de anuncios?
- **El Capitán Esqueleto:** el jefe (élite) del piso 1, con escudo rojo.
- **"Los Diez":** los diez viajeros del prólogo. Hay una estatua de ellos en la plaza y un "Altar de los Diez" en la mazmorra.

## 2. Captura por captura
1. Pantalla de carga: un farol en una cueva oscura, "BigGame" y "Cargando...". Linda y con clima.
2. Título: ilustración de una aldea, un lago y la cueva a la derecha, con un viajero de espaldas. "Nueva partida" y "Opciones". Los botones grises semitransparentes quedan encimados sobre el dibujo y se ven medio pegados.
3. Prólogo: encapuchados con antorchas entrando a la cueva y "diez viajeros encerraron a algo que se come la luz". Se entiende y engancha.
4. Un viejo cuenta la historia junto al fuego a unos chicos, con sombras largas en la pared: "La gente dice que el mal va a volver." Muy linda.
5. Una ola negra cae sobre la aldea: "Hace diecisiete años, hubo una noche sin luz." Me quedo con la duda de qué pasó esa noche, y eso está bien.
6. "Creá tu personaje": chica, nombre Agus, piel, pelo naranja y ropa azul. Clarísimo. El salto de estilo del dibujo pintado al pixel art es fuerte, pero se banca.
7. Mi cuarto (cama, chimenea, un dibujito de dos monigotes en la pared). Diálogo de Simón: "¡Agus! Dormilona…". Arriba a la izquierda dice "Simón te llama". El botón de seguir solo muestra "...", que no sé si es un botón.
8. Simón: "Dale, te acompaño. Si es para retarte, digo que fue mi culpa." Botón "Dale". No sé quién me va a retar: falta contexto.
9. En la casa, sin diálogo. Texto amarillo grande: "Ahora: Andá con Simón a la plaza: Don Elías te espera frente a la estatua." Está escrito encima de la chimenea y cuesta leerlo. Aparecen los controles táctiles (poción con un 3, esquive, espada). Simón no está en el cuarto, así que no sé con quién "voy".
10. Pestaña Diario con el objetivo y un mapa chico de la aldea. Bug visual: el texto "Ahora: Andá con Simón…" de la pantalla de juego se ve fantasmeado a través del panel, encima del diario. El mapa no marca dónde estoy, ni la plaza, ni la estatua.
11. Afuera, al lado de Simón: "¡Por fin! Vamos, la plaza es para abajo." Hay un cartel "Casa: descansar" sobre la casa de atrás. El HUD de arriba a la izquierda está casi transparente y se mezcla con la casa. El cartel "Agus · Aldea" tapa al granjero de la huerta.
12. Plaza: objetivo "¡Pegale al murciélago!", pero no veo ningún murciélago. Hay una estatua de figuritas con una placa de símbolos, una fuente, un cofre y un pozo.
13. Ahora sí, un murciélago violeta arriba, cerca de la estatua, y Simón grita "¡Pegale, pegale!". Se entiende.
14. Me bajó la vida (88/100) y en el oro dice "0 +1"; no sé qué significa el "+1". Simón: "¡Eso! ¡Le diste!", y el globo tapa a los personajes. Nuevo objetivo, "Hablá con Don Elías, frente a la estatua de los Diez", pero el "!" amarillo aparece sobre el cofre y no sobre Don Elías. Arriba se ve un cartel "8 a 18" suelto.
15. "Hablar con Don Elías"; ahora el "!" está sobre la placa de la estatua. Don Elías caminó hasta la estatua y está con Simón. Ya llevo "0 +3".
16. Me acerco: globito "..." y el botón dice "Hablar". Mi personaje queda tapado detrás de Don Elías y casi no se ve.
17. Don Elías: "Vení, sentate en el borde de la fuente. No, ahí no, que está mojado." Simpático, pero estamos en la estatua y la fuente está a la derecha. La leyenda no la vi en las capturas.
18. Llego a la boca: un arco que dice "Mazmorra", con braseros, y el botón "Entrar". Objetivo "Seguir a Simón al norte", pero estoy yo adelante y Simón atrás. Mi pelo brilla tanto con la luz que parece en llamas.
19. Simón: "Bueno. Acá es." Corto. Me gustaría que dijera algo más sobre el miedo o el lugar.
20. "Ahora: Bajá a la mazmorra." El texto queda encima de mi personaje y de los braseros. Aparece un iconito de brújula junto al objetivo.
21. Piso 1, "Agus · Las Galerías". Sala con dos braseros, barriles, una reja al norte, una escalera arriba a la izquierda y una puerta con candado a la derecha. Objetivo "Llegar al fondo del piso 1". El HUD vuelve a estar casi invisible. Aparecen "Mapa", "Bolsa" y "Menú".
22. Babas: una verde arriba, columnas y un murciélago chiquito a mis pies. Hay otro bicho casi escondido detrás del botón de poción. La vida volvió a 100 sin que yo viera por qué.
23. Dos baldosas con rombo y un bloque de piedra. Entiendo que hay que empujar el bloque sobre las placas, aunque nadie lo dice. Hay una reja abajo.
24. Dos palancas, una azul y una roja. La reja grande del medio tiene una gema azul y la del cofre de arriba a la derecha, una roja. Se entiende la idea de colores. Una columna tapa el botón "Mapa".
25. Barriles y una pared agrietada a la derecha. Supongo que son barriles que explotan para romper la pared, pero no se nota cuáles explotan. Una calavera queda pegada al botón de poción y se confunde con el HUD.
26. Antorchas: tres pedestales apagados y un brasero prendido al lado mío. El cuadro es raro: no se distingue si mi personaje está prendido fuego o solo pasa al lado. Una calavera se superpone al botón de la espada. Hay una gema roja en la reja de arriba.
27. Encrucijada: un esqueleto y un portón naranja con un candado y un icono redondo arriba (¿reloj?, ¿llave?), que no entendí. Hay un cofre en una celda. El HUD casi invisible otra vez.
28. Murciélagos: uno violeta y una cosa roja que no sé si es otro murciélago o un objeto. Hay esqueletos colgados de la pared, que me dieron buena ambientación.
29. "Eco secreto": un charco, hongos que brillan, un cofrecito y el botón "Abrir". Hay una flecha hacia arriba en un globito que no sé si significa "abrir" o "subir".
30. "Llave grande": una palanca, un bloque, dos placas, un brasero y una celda con gema verde. No veo ninguna llave grande. En el HUD dice "×0" todo el tiempo.
31. Jefe: "El Capitán Esqueleto", con barra roja arriba. Esqueleto grande con escudo rojo. Muy claro.
32. Embestida: un cono rojo en el piso me avisa del golpe. Bien.
33. "¡Capitán Esqueleto derrotado!" en una franja grande, más "¡Nivel 2! Tenés 2 puntos para repartir en la Bolsa", y el botón "Bolsa +2" se pone amarillo. La franja tapa la acción y el texto del nivel cae encima de una columna. Llena de golpe la vida a 100; ¿por subir de nivel?
34. Mismo cartel, pero con 85/100 y "0 +6". Monedas y huesos volando. El capitán todavía se ve parado detrás del cartel: momento raro de la captura.
35. Descanso: una fuente, un altar con lucecita y una trampilla con escalera. Oro "0 +20". El objetivo sigue siendo "Llegar al fondo del piso 1", aunque esto parece el fondo.
36. "Altar de los Diez": elegí una bendición entre Piedra (−3 de daño), Brisa (+12% velocidad) y Sangre (cada golpe me cura 2). "Dura toda esta bajada; se pierde si caés." Clarísimo y lindo.
37. Mapa "Las Galerías": salas, puertas de colores, cofres, llaves, una llave grande, un élite con calavera roja y dos salas con borde punteado. La leyenda dice "Brújula:" y no tiene nada al lado: quedó cortada o vacía. Hay varias llaves dibujadas en el mapa y yo tengo "× 0"; no sé si me las salteé.
38. Vuelta a la boca, a las 12:00, con 20 de oro y vida 100. No sé cómo salí: no hay captura de la salida. "Ahora: Simón te estaba esperando: hablá con él." El texto de Simón está a medio aparecer ("Si no volví"): captura en medio del tipeo.
39. Simón: "¡Volviste! Traje dos manzanas… Si no volvías me las iba a comer las dos, igual." Tierno.
40. Plaza otra vez. El objetivo se ve borroso detrás del HUD transparente ("Contarle a Don Elías"). Otra vez el "!" está sobre el cofre, al lado de Don Elías, y no sobre él.
41. Menú: Continuar, Opciones, Volver al título y "Versión 0.12.4". Claro.

## 3. Vivo y vacío
**Aldea, lo vivo:**
- Las ilustraciones del prólogo y del título.
- El cuarto con la chimenea y el dibujito de los dos monigotes, que da a entender que Simón y Agus son amigos de chicos.
- La plaza con fuente, pozo, huerta, muelle y faroles, y mariposas en el pasto.
- La gente parada en distintos lugares.
- Los diálogos de Simón y Don Elías, que tienen humor ("No, ahí no, que está mojado", lo de las manzanas).

**Aldea, lo vacío:**
- Los aldeanos están quietos, siempre en el mismo lugar (la señora de violeta, el granjero, el rubio).
- Nadie más dice nada fuera de Simón y Don Elías.
- La leyenda, el momento central, no aparece.

**Mazmorra, lo vivo:**
- Los esqueletos colgados, las telarañas, los hongos que brillan y el charco.
- El capitán con su escudo y el aviso rojo.
- La explosión de monedas y huesos.
- El altar de bendiciones.

**Mazmorra, lo vacío:**
- Todas las salas tienen el mismo piso rosado-gris de baldosas y el mismo ladrillo, con la misma luz pareja. Se siente como una grilla repetida.
- Las salas son grandes y con poco adentro (21, 23, 25, 29). Hay mucho piso vacío.
- No hay música ni sonido que se pueda ver, y nada cambia de color entre la zona de las babas, la de los murciélagos y la del jefe.

## 4. Ganas de seguir
Sí, seguiría un rato.

**Lo que me tira para adelante:**
- El misterio del prólogo: qué se come la luz y qué pasó hace 17 años.
- Simón como compañero cálido.
- Los puzzles de palancas de colores y placas.
- El jefe con su barra de vida.
- Las bendiciones.
- Subir de nivel con puntos para repartir.

**Lo que me frena:**
- No sé qué me contó Don Elías, así que bajo sin saber para qué.
- El HUD a veces es casi invisible.
- Los textos grandes del "Ahora:" se encima con el escenario o con mi personaje.
- El "!" señala cosas equivocadas.
- La mazmorra se ve igual en todas las salas.
- El "0 +3" del oro no lo entiendo.
- No me queda claro cómo volví ni si "llegué al fondo".

## 5. Lo que más me confundió (top 5)
1. **El "!" amarillo apunta al cofre y no a Don Elías** (14 y 40). En la 15 está sobre la estatua. Nunca supe si tenía que abrir el cofre o hablarle al viejo.
2. **El HUD casi transparente.** En 11, 21, 27 y 40 no se lee la vida ni el objetivo. En la 40 el objetivo, "Contarle a Don Elías", es casi ilegible.
3. **El oro "0 +3", "0 +6", "0 +20" y las llaves "×0" con llaves dibujadas en el mapa** (14, 35 y 37). No entiendo si el "+" es oro que todavía no tengo, ni por qué nunca junto llaves.
4. **Objetivos que no coinciden con lo que veo:** "¡Pegale al murciélago!" sin murciélago a la vista (12); "Seguir a Simón al norte" con Simón detrás mío (18); "Llegar al fondo del piso 1" que sigue en la sala del descanso (35). También el salto de la 37 a la 38: no sé cómo salí de la mazmorra.
5. **Textos y carteles encimados:**
   - el diario con el texto del juego fantasma encima (10);
   - "Ahora:…" sobre la chimenea (09) y sobre mi personaje (20);
   - el cartel "¡Capitán Esqueleto derrotado!" que tapa la pelea, con el capitán aún de pie (33 y 34);
   - la leyenda del mapa que dice "Brújula:" y no tiene nada al lado (37).

---

## Comparación con R1

### Qué mejoró

| R1 (top 5 y "vacío") | R2 |
|---|---|
| **1. No hay objetivo al empezar.** "Nadie me manda a la mazmorra"; Simón "desaparece" y el diario dice "Nada por ahora". | **Resuelto.** Entiende la meta ("bajar, llegar al fondo del piso 1 y volver a contarlo") y quién lo manda (Don Elías). Simón es "el compañero" que lo acompaña a la plaza y a la boca y lo espera a la vuelta. El diario muestra el objetivo. |
| **El Capitán muere sin ceremonia y sin oro.** | **Resuelto.** Ve el cartel "¡Capitán Esqueleto derrotado!", "monedas y huesos volando" y el oro que sube (+6 y después +20). La "explosión de monedas y huesos" ahora es de lo vivo de la mazmorra. |
| **El oro queda en 0.** | **Resuelto en lo que ve**: cuenta +1, +3, +6 y +20. Lo que aparece en su lugar es no entender el "+" (ver abajo). |
| **El menú es de desarrollador.** | **Resuelto.** "Continuar, Opciones, Volver al título y Versión: claro." |
| **3. El mapa:** no se ve dónde estoy, cofres flotando, el aviso tapa el mapa, el élite sigue marcado. | **Mejoró mucho.** Describe salas, puertas de colores, cofres, llaves, la llave grande, el élite y las salas punteadas sin quejarse de nada de eso. Queda la leyenda "Brújula:" (ver abajo). |
| **5. Escenario mezclado con la interfaz:** la estatua parece un botón, el esqueleto detrás de "Mapa", el barril bajo la poción, carteles encimados. | **En parte.** La estatua ya se lee como "una estatua de figuritas" y los carteles de llegada ya no se pisan. Siguen una columna detrás de "Mapa" (24) y unas calaveras junto a los botones de abajo (25, 26). |
| **"Chico" en la creación y "Dormilona" después.** | **Resuelto** (era de la captura): "la elegí chica y le puse ese nombre". |
| **Los Diez:** el altar ataba, la estatua no se reconocía. | **Resuelto.** Une el prólogo, la estatua de la plaza y el Altar de los Diez. |

### Qué sigue confuso o es nuevo

| Lo que vio | Causa probable | Para qué hito |
|---|---|---|
| **El "!" sobre el cofre y no sobre Don Elías** (14, 40). Es su confusión número 1. | El "!" de la misión del cofre de la plaza (o del tablero) queda muy cerca de Elías, y el de la historia no se distingue. Es nuevo: en R1 no había "!". | **Antes del M5:** mientras haya un objetivo de historia, el "!" de lo secundario se esconde o se apaga. El de la historia, dorado, va sobre la persona. |
| **El HUD casi transparente** (11, 21, 27, 40). | Nuevo de R2.2: se vuelve transparente cuando hay algo importante debajo, y al jugador o a los NPCs los toma como "importantes" demasiado seguido. En la 40 se pierde el objetivo. | **Antes del M5:** que el bloque de vida, oro y objetivo nunca baje de ~0,6, y que solo baje el panel de fondo. El "Ahora:" no se transparenta. |
| **El "+N" del oro** ("0 +3"). | No dice que es el oro de la bajada, que se guarda al volver y se arriesga al morir. | Un cartel la primera vez que aparece el "+" ("Oro de esta bajada: se guarda al volver") o un ícono de bolsa al lado. |
| **"Ahora:" encima del escenario** (09, 20) y **la leyenda que no se ve** (17). | La primera es de diseño. La segunda es de la captura: el script avanza los diálogos sin sacar captura de cada uno. | Franja detrás del "Ahora:" cuando está grande. El recorrido debería capturar el diálogo de la leyenda. |
| **"Llegar al fondo del piso 1" sigue en el descanso** (35). | El objetivo cambia recién al bajar o volver. | Al vencer al élite: "Volvé a la aldea a contarlo" (o "Bajá al piso 2"). |
| **El cartel de victoria tapa la pelea** (33, 34). | Va abajo del centro, para no chocar con el aviso de subir de nivel. Al lado del jugador quedan los refuerzos. | Achicar la franja o subirla cuando el aviso de nivel termina. Que los refuerzos mueran con el Capitán. |
| **La mazmorra se ve igual en todas las salas** ("mismo piso rosado-gris"). | Mejoró: ya no habla del esqueleto colgado en todas ni de "no distingo una de otra", y nombra lo de cada sala (palancas, barriles, eco, jefe). Pero el piso y la luz siguen iguales en todo el piso 1. | Pulido de la zona (M5): tono de luz por zona del piso (las babas más verdes, los murciélagos más fríos dentro de lo cálido, el élite más rojizo) y salas más chicas o con más cosas en el medio. |
| **Aldeanos quietos.** | Captura: en 30 segundos de recorrido se mueven poco. | Sin cambio. |
| **"Brújula:" sin nada al lado** (37). | La leyenda muestra la brújula aparte, y en esta captura el ícono quedó fuera del recuadro o vacío. | Revisar la leyenda del mapa con la brújula ganada. |
| **El diario con el "Ahora:" fantasma encima** (10). | El objetivo del HUD se dibuja sobre el panel. | Esconder el HUD mientras haya un panel abierto. |

### En una línea

R1 decía "no sé qué hacer y no gano nada". R2 dice "sé qué hacer y para qué, gano oro, el jefe tiene final", y lo que confunde ahora es de detalle: qué "!" mirar, un HUD que se borra de más y un oro "+N" que nadie explica.
