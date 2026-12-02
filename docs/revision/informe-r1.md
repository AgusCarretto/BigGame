# Informe R1: revisión general antes del M5

v0.11.1, 2026-12-02. Solo informe: no cambia código. Material:
- [recorrido/](recorrido/): 39 capturas numeradas, el paso a paso ([README](recorrido/README.md)) y los números medidos ([datos_medidos.txt](recorrido/datos_medidos.txt));
- [ojos-nuevos.md](ojos-nuevos.md): un subagente que solo vio las capturas, su respuesta sin editar y la comparación.

---

## 0. El comentario del tester

> La aldea le resultó **abrumadora** y **no sabía dónde estaba la mazmorra ni adónde tenía que ir**.

### Diagnóstico

**El problema no es la distancia, es la falta de un hilo.** La boca está a 15,7 s a pie desde tu casa y a 15,2 s desde la plaza, como pedía el diseño. Pero nada en el juego dice que hay que ir, ni hacia dónde. Las causas, de la más fuerte a la más débil:

1. **Faltan las tres primeras escenas de la historia** (historia.md §11.3 a §11.5).
   - Simón dice "Dale, te acompaño" y desaparece: su rutina lo tiene pescando en el muelle, a 928 px ([09](recorrido/09_casa_sola_despues_del_despertar.png)).
   - Si encontrás a Elías (22 s al este, para el lado contrario a la boca), te dice "**Contame qué encontraste**", como si ya hubieras bajado ([18](recorrido/18_elias_saludo.png)). No está la leyenda ni el "pensá si querés bajar".
   - Fuera del prólogo, **nadie nombra la mazmorra** antes del cartel que está en la boca.
2. **La única guía que existe apunta para otro lado.**
   - El diario dice "Nada por ahora. Buscá un "!" o mirá el tablero" ([10](recorrido/10_diario_dia1.png)).
   - El único "!" del día 1 es Doña Inés, con cinco gallinas repartidas por todo el mapa.
   - El tablero ofrece dos pedidos más.
3. **La geografía esconde el objetivo.**
   - Tu casa da a un camino este-oeste. La plaza, lo más brillante y abierto, queda al **sur**. La boca está 54 tiles al **norte**, detrás de un bosque.
   - El camino que lleva a la boca es de tierra, como el de cualquier casa ([19](recorrido/19_camino_a_la_mazmorra_1.png)).
   - La boca es un arco oscuro chico, sin braseros ni luz, que aparece recién en la última pantalla ([20](recorrido/20_boca_de_la_mazmorra.png)).
   - El título promete una cueva enorme **junto al lago** ([02](recorrido/02_titulo.png)), y está en otro lado.
4. **Densidad sin jerarquía.**
   - A menos de 900 px de tu puerta hay 22 cosas usables, todas con el mismo globito blanco: golpear la puerta de un vecino se ve igual que entrar a la mazmorra.
   - Los 10 carteles tienen la misma letra blanca.
   - La estatua de los Diez, el objeto central de la historia, queda debajo del HUD o de los botones y se lee "como un botón" ([13](recorrido/13_plaza.png), [11](recorrido/11_aldea_al_salir_de_casa.png)).
   - Lo abrumador no es tanto la cantidad como que **nada se destaca**.
5. **Ruido extra:** el Menú es de desarrollo (pisos 1 a 5, salas de prueba, áreas de golpe), lo ve cualquier tester y permite saltar a cualquier piso ([39](recorrido/39_extra_menu_abierto.png)). También pesan los carteles de horario y de "Cerrado" de la tienda y la herrería.

Cuentas de los primeros 5 minutos: unos 25 elementos (45 cosas usables en la región, 8 NPCs afuera, 10 carteles, 3 fuentes de misiones y unos 12 sistemas). **Ahora hacen falta 3 o 4:** moverse, saber que hay que bajar, saber hacia dónde y pelear al llegar. Detalle en el [recorrido](recorrido/README.md#lo-que-hay-en-los-primeros-5-minutos-en-la-aldea).

El subagente que no conocía el juego llegó a lo mismo sin saber nada del tester: "No hay objetivo al empezar. Nadie me manda a la mazmorra… Encontré la mazmorra siguiendo el camino a ciegas."

### Opciones

| | Enfoque | Ventajas | Desventajas | Esfuerzo |
|---|---|---|---|---|
| **a** | **Presentación gradual.** Antes de la primera bajada no hay "!" de misiones secundarias, no hay tablero ni escena de pesca, y los locales no llaman la atención. Todo eso aparece al volver del piso 1, cada cosa con su momento (Rosa: "Volvé cuando traigas algo para vender"). | Saca ruido de verdad. Cada sistema tiene su presentación. Hace que volver sea un premio (Moonlighter). | No arregla por sí sola el "adónde": la aldea sigue igual de cargada a la vista. Pide marcar en la partida en qué etapa está el jugador. Mal hecha, se siente como una pared artificial. | chico a medio |
| **b** | **Primer recorrido guiado.** Simón te espera en la puerta y camina con vos. Elías está **en la plaza, frente a la estatua** (la leyenda se cuenta mirando a los Diez de piedra), y después Simón te lleva por el camino del norte hasta la boca, donde te da la brújula. En el camino nombra 2 o 3 lugares ("lo de Rosa, a la vuelta te muestro"). | Usa escenas ya escritas (§11.2 a §11.4) y los personajes que sostienen el giro final. Enseña la geografía una vez, con emoción. Mover la leyenda a la plaza ahorra el viaje a la colina (de 47 s de caminata a unos 25). | Son un minuto y medio de semiescena antes de la primera pelea: tiene que poder cortarse. Hace falta un NPC que acompañe y espere. | medio |
| **c** | **Lectura del escenario.** La boca se ve como un hito: braseros, columnas talladas, la piedra partida y una **columna de humo con luz cálida** que asome por encima de los árboles desde la plaza. El camino a la mazmorra es **empedrado** (la regla de mundo.md §3.1). En la salida norte de la plaza hay un poste con flechas o un arco. | Permanente y sin texto. Sirve en cada vuelta, también de noche. Suma espectáculo justo donde hoy falta. | Por sí sola no dice **por qué** bajar. Con una vista de 640 × 360 la boca nunca está en pantalla desde la aldea, así que hacen falta marcas intermedias. | chico a medio |
| **d** | **Objetivo actual.** Una línea "Ahora: …" arriba del diario y un aviso de 3 s cuando cambia. **La brújula de Alma señala el objetivo en la superficie:** una aguja chica en la esquina del HUD ("siempre señala lo importante"). | Barato, sirve para todo el juego (zonas 2 a 10). La brújula es parte de la historia: después del giro se relee, porque señalaba los sellos. | Si se abusa, se vuelve la flecha gigante. Hay que darla recién con la escena de la brújula (antes guía Simón). | chico a medio |
| **e** | **Rearmar la distribución:** que tu casa quede pegada al camino del norte o que la boca se acerque. | Arregla la geografía de raíz. | `region.js` vuelve a generar todo el mapa: se mueven los secretos, los puntos de las rutinas, los carteles de horario, las promesas y las capturas, y caen `region_test`, `footprint_test`, `routines_test`, `life_test` y `secrets_test`. Además, la distancia ya cumple el diseño. | grande |
| **f** | **Gancho en la plaza.** Al minuto de despertar, un murciélago escapado de la cueva ataca las gallinas en la plaza. Primera pelea en 60 s, Elías llega ("cada vez suben más") y, al lado de la estatua, cuenta la leyenda. | Pelea en el primer minuto (prioridad 1 del juego), un motivo claro para bajar y la "Vuelta de la Luz" de fondo. Es canon: "desde entonces suben bichos de la cueva". | Rompe por una vez "el bosque y la aldea sin enemigos" (es un evento único y guionado). Hay que cuidar que no parezca tutorial de manual. | chico a medio |

### Recomendación: **b + f + c + d, con un poco de a** (sin rearmar el mapa)

El primer día queda así:

1. **Despertar** (como hoy). Simón **espera afuera**, al lado de la puerta.
2. **Gancho (f):** camino a la plaza se oyen gallinas y un murciélago baja en picada. Primera pelea, con Simón gritando "¡pegale, pegale!".
3. **Leyenda en la plaza (b):** Elías llega, junto a la estatua. Va la escena §11.3 entera, con la frase n.º 1 de la promesa y la respuesta del jugador.
4. **Simón te lleva a la boca (b):** por el camino del norte, ya empedrado (c). Son dos frases en el camino y en la boca va §11.4: la brújula.
5. **Objetivo (d):** desde la brújula, el diario dice "Ahora: bajá a la mazmorra", la aguja apunta a la boca y la boca humea (c).
6. **Gradual (a):** el "!" de Inés, el tablero y la pesca se prenden recién **después de la primera vuelta** (§11.5, Simón en la boca: "¡Volviste!"). El Menú de desarrollo se esconde en los builds de testers.

Tiempo estimado de "Nueva partida" a la primera sala de la mazmorra: unos 4 minutos, con pelea al minuto de tener el control y sin ningún momento sin objetivo. Hoy, sin guía, no tiene tope.

**Qué hay que cambiar (resumen):**
- **Etapas de la historia:** un dato nuevo en `Progress`, con los pasos del día 1 en `data/` para que no estén escritos a mano en el código.
- **Escenas §11.3 a §11.6:** los textos ya están en historia.md; `Main` ya arma escenas con `_scene`.
- **Simón acompañante:** `Villager`, con el camino de `Village.path`.
- **Ajustes de lugar:** rutina especial de Elías el día 1 (en la plaza) y saludo de Elías según la etapa.
- **Guía y gradual:** línea "Ahora:" en el diario, aguja de la brújula y prender o apagar las ofertas de misión según la etapa.
- **Escenario:** la boca con braseros, humo y luz; el camino del norte empedrado en `region.js` (solo el material del camino, sin moverlo).
- **Menú de desarrollo:** solo en las versiones de desarrollo.

---

## Los 10 cambios que más mejorarían el juego

Ordenados por impacto. Cada uno dice el **problema** (con su captura), la **propuesta**, el **impacto**, el **esfuerzo** y si **afecta a los pisos 2 a 5**.

### Antes del M5

**1. Primer día guiado: escenas §11.2 a §11.4 con Simón al lado y la leyenda en la plaza**
- **Problema:** Simón se va, Elías no tiene nada que decir y nadie nombra la mazmorra ([09](recorrido/09_casa_sola_despues_del_despertar.png), [18](recorrido/18_elias_saludo.png)).
- **Propuesta:** la de arriba (b + f): murciélago en la plaza, leyenda frente a la estatua, Simón hasta la boca y la brújula.
- **Impacto:** alto. **Esfuerzo:** medio.
- **Pisos 2 a 5:** no, salvo que la brújula pasa a ser un objeto real (hoy se tiene siempre).

**2. Objetivo actual y brújula que señala**
- **Problema:** el diario dice "Nada por ahora" y el único "!" es una misión secundaria ([10](recorrido/10_diario_dia1.png)).
- **Propuesta:**
  - una línea "Ahora: …" fija arriba del diario, que sale de las etapas de la historia;
  - un aviso corto cuando cambia;
  - en la superficie, una aguja chica de la brújula en el HUD que apunta al objetivo (en la mazmorra ya existe en el mapa);
  - Elías como pista opcional: "¿Y ahora qué hago?" en su diálogo, con una respuesta por etapa.
- **Impacto:** alto. **Esfuerzo:** chico a medio.
- **Pisos 2 a 5:** sí. Es el sistema de guía de todo el juego.

**3. Presentación gradual y menú de desarrollo oculto**
- **Problema:** gallinas, tablero, pesca, tienda, herrería y secretos compiten desde el minuto 1. El Menú muestra herramientas de desarrollo ([39](recorrido/39_extra_menu_abierto.png)).
- **Propuesta:**
  - antes de la primera vuelta: sin "!" de misiones secundarias, sin tablero y sin escena de pesca;
  - los locales abiertos, pero sin llamar la atención;
  - al volver, cada cosa aparece de a una, con su NPC.
  - El Menú de desarrollo, solo con una marca de build de desarrollo; el jugador ve un menú con Opciones y Salir.
- **Impacto:** alto. **Esfuerzo:** chico.
- **Pisos 2 a 5:** no.

**4. La boca como hito y un camino que lleva**
- **Problema:** la boca no se ve ni se intuye y el camino es tierra común ([19](recorrido/19_camino_a_la_mazmorra_1.png), [20](recorrido/20_boca_de_la_mazmorra.png)).
- **Propuesta:**
  - en la boca, lo de mundo.md §3.4: columnas talladas, dos braseros con luz, la piedra partida con la ronda de los Diez y escalones que bajan;
  - una columna de humo y luz cálida que se vea por encima de las copas;
  - el camino del norte empedrado, con un poste de flechas en la salida norte de la plaza ("Mazmorra", "Lago", "Colina");
  - de noche, los braseros como faro.
- **Impacto:** alto. **Esfuerzo:** medio.
- **Pisos 2 a 5:** no.

**5. Volver es un premio: escenas §11.5 y §11.6 y una aldea que reacciona**
- **Problema:** al volver no espera nadie, Elías no tiene nada nuevo y los dos carteles se enciman ([37](recorrido/37_vuelta_boca_de_la_mazmorra.png), [38](recorrido/38_vuelta_plaza.png)).
- **Propuesta:**
  - Simón en la boca la primera vez ("¡Volviste! Traje dos manzanas…", con el consejo del escudo);
  - Elías con "las puertas" (frase n.º 2);
  - frases de los NPCs según el avance (mundo.md §4 ya lo prevé);
  - al volver, una cosa visible nueva por hito (Rosa con otra mercadería, Bruno con otra pieza);
  - y que no se encimen los carteles de lugar.
- **Impacto:** medio a alto. **Esfuerzo:** medio.
- **Pisos 2 a 5:** sí, es el molde de cada regreso.

**6. Jerarquía de lo que se puede usar**
- **Problema:** 22 globitos iguales cerca de tu casa, 10 carteles iguales y la estatua tapada por la interfaz ([11](recorrido/11_aldea_al_salir_de_casa.png), [13](recorrido/13_plaza.png)).
- **Propuesta:** tres niveles.
  - **Historia o objetivo:** cartel con ícono y color, y globito más grande.
  - **Servicio:** tienda, herrería, cofre, cama.
  - **Ambiente:** golpear puertas de vecinos, mirar el pozo; el globito sale recién pegado (unos 20 px) o después de la primera vuelta.

  Además, la cámara deja aire para que los objetos clave no caigan debajo del HUD ni de los botones.
- **Impacto:** medio. **Esfuerzo:** chico.
- **Pisos 2 a 5:** un poco (cofres, palancas y puertas usan lo mismo).

### Durante el M5

**7. Identidad por sala y piso con menos losa repetida**
- **Problema:** "tras cinco salas no distingo una de otra" (ojos nuevos). La misma losa en grilla, el mismo esqueleto colgado y los mismos barriles en casi todas ([21](recorrido/21_piso1_01_entrada.png), [22](recorrido/22_piso1_02_babas_pelea.png), [27](recorrido/27_piso1_08_encrucijada.png), [34](recorrido/34_piso1_11_descanso.png)).
- **Propuesta:**
  - una **pieza ancla** por sala que cuente su idea: la fuente seca de la encrucijada, los estandartes y armas rotas del élite, la tiza y la piedra en la entrada;
  - una variante de piso por sala (musgo, tierra, losa partida grande) y bordes irregulares en los parches (pendiente del M4.5);
  - que los "adornos de firma" (el esqueleto colgado) no se repitan en más de una sala por piso;
  - la fuente del descanso, de piedra tallada y no la de la plaza teñida.

  Para los pisos 2 a 5: una lista de "qué hace única a esta sala" antes de armarla.
- **Impacto:** alto. **Esfuerzo:** medio a grande.
- **Pisos 2 a 5:** sí, es la vara del M5.

**8. Enseñar antes de exigir, en el camino principal**
- **Problema:**
  - la primera pelea del juego es una arena de dos oleadas con la reja bajada ([22](recorrido/22_piso1_02_babas_pelea.png));
  - la sala de la entrada no enseña nada (no están el cartel de controles, la tiza ni la piedra);
  - las palancas de tiempo y el barril explosivo solo están en salas opcionales;
  - nada dice que la espada se prende en el brasero ([25](recorrido/25_piso1_05_antorchas.png));
  - la encrucijada muestra tres cerraduras sin explicar ninguna ([27](recorrido/27_piso1_08_encrucijada.png)).
- **Propuesta:**
  - una baba sola en la entrada (o en el pasillo) antes de la arena;
  - el cartel de controles con dibujos;
  - una palanca de tiempo en el camino principal (o la sala 3 pasa a ser obligatoria);
  - un brasero que destella y una chispa que "salta" a la espada la primera vez;
  - en la encrucijada, que el cofre de la llave B se vea desde la puerta de la sala 7, para unir causa y efecto.
- **Impacto:** medio a alto. **Esfuerzo:** chico.
- **Pisos 2 a 5:** sí, como regla de diseño.

**9. Sensación de movimiento y de victoria**
- **Problema:**
  - caminar no suena ni levanta polvo;
  - el tajo que no pega no suena (en `sounds.json` no hay pasos ni tajo al aire);
  - la muerte del élite no tiene remate ([33](recorrido/33_piso1_10_capitan_vencido.png));
  - los murciélagos dormidos casi no se leen ([28](recorrido/28_piso1_07_murcielagos.png)).
- **Propuesta:**
  - pasos según el suelo (`Village.ground_at` ya distingue pasto, tierra, plaza y agua; en la mazmorra, piedra);
  - polvito al arrancar, frenar y esquivar, y un "fiu" en cada tajo;
  - para el élite y los jefes: pausa larga, cámara lenta de 0,6 s, destello, huesos que vuelan, columna de luz donde cae el cofre y un cartel "¡Capitán Esqueleto vencido!";
  - los murciélagos dormidos, con contorno o una sombra que se lea.
- **Impacto:** alto (prioridad 1 del juego). **Esfuerzo:** chico a medio.
- **Pisos 2 a 5:** sí.

### Pulido posterior

**10. Interfaz: menos botones de texto y arreglos chicos**
- **Problema:**
  - "Mapa", "Bolsa" y "Menú" son tres rectángulos de texto que tapan la pared de arriba;
  - el mapa de la región del diario queda cortado a la derecha ([10](recorrido/10_diario_dia1.png));
  - en el mapa del piso hay cofres dibujados fuera de las salas (los nichos), no se marca bien dónde estás, la calavera del élite sigue después de vencerlo y el aviso de bendición tapa el título ([36](recorrido/36_piso1_mapa.png));
  - "Brújula de Alma" figura en la leyenda del mapa sin que el jugador la haya recibido nunca.
- **Propuesta:**
  - botones con ícono (bolsa, mapa, engranaje), más chicos;
  - arreglar el mapa del diario y el del piso (dibujar los nichos como salas chicas o no marcarlos, el jugador con un punto que titile, el élite tachado);
  - los avisos, por debajo de los paneles;
  - "Brújula de Alma" en la leyenda solo después de la escena.
- **Impacto:** medio. **Esfuerzo:** chico.
- **Pisos 2 a 5:** un poco (el mapa).

### Qué pediría rearmar algo grande

- **Mover la casa o la boca** (enfoque e): **no lo recomiendo.** `region.js` regenera la región entera y se rompen las posiciones de los secretos, las rutinas (`data/rutinas.json`), los carteles de horario y las promesas. Caen `region_test`, `footprint_test`, `routines_test`, `life_test`, `secrets_test` y `quests_test` (marcas de tiza, gallinas, flor de luna), y hay que rehacer las capturas de referencia. La distancia ya cumple el diseño (unos 15 s). Solo lo volvería a pensar si, con los cambios 1 a 4, los testers se siguen perdiendo.
- **Etapas de la historia (cambios 1 a 3 y 5):** es la pieza "grande" de verdad, porque no existe. Conviene hacerla **antes del M5**: los pisos 2 a 5 van a necesitar escenas (§11.8 la Encapuchada, §11.9 la nota y §11.10 el Rey) y los NPCs van a necesitar reaccionar al avance. Hecha después, habría que tocar cada piso dos veces. No rompe nada de lo que hay: los tests actuales arrancan con `awakening` apagado.

---

## 3. Revisión visual: vida y espectáculo

Comparado con los referentes (Minish Cap, A Link to the Past, CrossCode, Eastward, Hyper Light Drifter):

| Tema | Estado | Captura | Propuesta |
|---|---|---|---|
| **Vida en la aldea** | Buena: viento, agua con brillo, peces, gallinas, patos, mariposas, humo, chispas de Bruno, ropa que flamea, luces de noche. Está a la altura de Eastward en densidad. | [11](recorrido/11_aldea_al_salir_de_casa.png), [13](recorrido/13_plaza.png) | Lo que falta es foco, no vida (cambio 6). |
| **Interiores** | La mejor vara del juego: luz de chimenea, objetos personales (el dibujo de los chicos, el gato, el Libro). | [09](recorrido/09_casa_sola_despues_del_despertar.png), [17](recorrido/17_casa_de_elias_adentro.png) | Mantener. |
| **Mazmorra contra aldea** | Calidad pareja en luz y topes (M4.5), pero menos vida: hay polvo y antorchas, y faltan gotas, corrientes, raíces que se mecen y agua. Las salas no tienen identidad. | [21](recorrido/21_piso1_01_entrada.png)–[34](recorrido/34_piso1_11_descanso.png) | Cambio 7, más una capa de vida por piso: gotas y charcos que reflejan (piso 2), polvo en los rayos (4). |
| **Columnas** | Las columnas color crema brillan mucho más que el piso y parecen de otro material (mármol nuevo en una cueva gastada). | [22](recorrido/22_piso1_02_babas_pelea.png), [32](recorrido/32_piso1_10_capitan_embestida.png) | Bajarles el brillo y darles desgaste y musgo al pie, como pide la biblia (regla 1). |
| **Fuente del descanso** | Es la de la plaza, y con la luz ámbar queda naranja. | [34](recorrido/34_piso1_11_descanso.png) | Una pila de piedra tallada propia (cambio 7). |
| **Protagonista** | Aceleración, frenado, estela del esquive, pausa del golpe, sacudida, retroceso y chispas: en el código está todo, al nivel de Hyper Light Drifter en intención. | — | Faltan los pasos y el polvo, el tajo que no pega y el remate del élite (cambio 9). |
| **Coherencia LPC y código** | Bien en la aldea y en los interiores. En la mazmorra desentonan las columnas y la fuente; la baba y el escudo propios encajan. | — | Las de arriba. |
| **Claridad** | Lo interactivo se lee de cerca (globito y verbo). De lejos todo pesa igual. La decoración se confunde con la interfaz: la estatua debajo del HUD, el esqueleto colgado detrás de "Menú", el barril explosivo detrás de la poción. | [13](recorrido/13_plaza.png), [21](recorrido/21_piso1_01_entrada.png), [26](recorrido/26_piso1_06_barriles_opcional.png) | Cambio 6 y un margen de cámara: que lo importante no quede en las franjas del HUD ni de los botones (son unos 90 px arriba y 150 px abajo a la derecha). |
| **Interfaz** | Las pantallas grandes están cuidadas (altar, creación, diálogo con retrato). La barra fija es de prototipo: tres botones de texto arriba y tres círculos abajo, más el reloj y el HUD. | [35](recorrido/35_piso1_11_altar_bendiciones.png), [06](recorrido/06_creacion.png), [21](recorrido/21_piso1_01_entrada.png) | Cambio 10. |
| **Espectáculo** | Lo más espectacular son las ilustraciones (título y prólogo). En el juego, el primer momento "wow" llega recién con el primer golpe en la mazmorra. La boca y la victoria del élite, que deberían ser picos, son planas. | [02](recorrido/02_titulo.png), [20](recorrido/20_boca_de_la_mazmorra.png), [33](recorrido/33_piso1_10_capitan_vencido.png) | Cambios 4 y 9. |

---

## 4. Historia y guía

### El hilo principal, hoy

- **Se entiende la profecía:** sí, en el prólogo (4 frases y un sello). **Que el elegido sos vos:** no, porque nadie lo dice (falta §11.3).
- **El sello y por qué bajar:** no aparece en el juego. **Motivo para la primera bajada:** curiosidad y el cartel "Mazmorra". **Para la segunda:** oro, encargos y herrería, sin tirón de historia.

### Siembra del giro: qué pista existe y dónde

| Pista (historia.md) | Dónde va según el diseño | En el juego hoy |
|---|---|---|
| Once viajeros en el cuadro 1 del prólogo | prólogo | ✓ (ilustración provisoria) |
| Estatua con diez figuras | plaza | ✓, pero tapada por el HUD y los botones en las vistas comunes |
| La página arrancada del Libro | casa de Elías | ✓ se ve en el atril, sin comentario (bien así) |
| "Brújula de Alma" | escena §11.4 | ⚠ solo como texto en la leyenda del mapa, sin escena: el nombre "Alma" aparece antes de tiempo y sin contexto |
| Elías n.º 1, "una promesa se rompe de a una palabra" | §11.3, día 1 | ✗ falta |
| Elías n.º 2, "las puertas… para que no pase otro" | §11.6, vuelta del piso 1 | ✗ falta |
| Elías n.º 3, "Marta roncaba…" | misión "La flor de luna", después del jefe | ✓ escrita (`Q_MOON_END_2`). Su contexto (el silencio después del jefe) todavía no existe |
| Ruidos de la noche | Clara, desde el día 1; se apagan con cada jefe | ⚠ una frase de la aldeana ("¿Escuchaste los ruidos de la mazmorra anoche?"). No suenan golpes de noche ni cambian con los jefes |
| Noches más largas | `dia.json`, y lo comenta Tomás | ⚠ los datos sí (un sello cada 5 pisos); el comentario de Tomás no |
| Mural de la cascada (Amparo) | secreto 1, con bombas | ✗ solo la promesa (la grieta) |
| "Pescadito" y "lo que el lago se lleva…" | §11.7 en el muelle; vuelve en la nota de Alma (zona 2) | ✓ en §11.7. ⚠ **El dicho del lago se repite** en la misión de las marcas de tiza (`Q_CHALK_END_2`), antes de la nota |
| La Encapuchada | piso 4 | ✗ todavía no (M5) |

**Dosificación:**
- Las dos pistas del arranque (Elías 1 y 2) faltan, y una del medio (Elías 3) está antes que su contexto.
- Propuesta: entran con los cambios 1 y 5. Que la flor de luna espere al Rey Esqueleto de verdad.
- Sacar el dicho del lago de las marcas de tiza: su tercer uso (la nota, "Tenía razón") pierde fuerza si ya se escuchó dos veces.
- Las pistas que sí están cumplen las dos pruebas del §1: ninguna señala a Simón.

### Sistema de guía propuesto (sin flecha gigante)

1. **Etapas de la historia en datos**, con un texto "Ahora: …" por etapa: lo usan el diario, Elías y la brújula.
2. **Brújula de Alma:**
   - en la superficie, una aguja chica en el HUD hacia el objetivo de la etapa;
   - en la mazmorra, lo que ya hace en el mapa;
   - tintinea cerca de un secreto.

   Diegética, y se relee después del giro.
3. **NPCs que reaccionan al avance:** frases por etapa (antes de bajar, todos te desean suerte o te indican "por el camino del norte"; después del piso 1, preguntan por las babas).
4. **Pistas en el escenario:** empedrado hacia lo importante, humo y braseros en la boca, poste de flechas en la plaza.
5. **Elías como pista opcional:** "¿Y ahora qué?" en su diálogo, con una frase en su estilo de "consejo de viejo".

### Cómo hablan los NPCs

- **Hoy:**
  - cuadro de diálogo con retrato, texto letra a letra y opciones;
  - globos de frases al pasar;
  - "!" para misiones;
  - golpear puertas.

  Se lee bien, pero los retratos son siempre la misma cara y los globos aparecen en cualquiera que esté cerca.
- **Más vivos sin sumar ruido:**
  - **retratos con expresión** (el generador tiene `happy`, `sad` y `shock`), una por línea;
  - **iconos cortos** en vez de frases (♪, …, ?, ❤) para el ambiente, y frases solo a 2 o 3 tiles;
  - **como mucho un globo de ambiente a la vez** en pantalla;
  - **que miren al jugador** cuando pasa cerca;
  - **reacciones a hechos:** volver herido, de noche, con un pez.

---

## 5. Diseño y ritmo

### Los primeros 10 minutos

| Momento | Hoy |
|---|---|
| Control del personaje | de 1:30 a 2:30 después de "Nueva partida" (prólogo de unos 35 s, creación y despertar) |
| Primera pelea | sabiendo el camino, unos 3 min; sin saberlo, sin tope (el tester no la encontró a tiempo) |
| Primer momento espectacular | las ilustraciones del prólogo; en el juego, el primer golpe |
| Qué sobra | la aldea entera abierta antes de tener un motivo, las misiones secundarias del día 1 y el menú de desarrollo |
| Qué falta | **un gancho jugable en el primer minuto** (cambio 1, enfoque f) y una razón dicha para bajar |

### El ciclo aldea y mazmorra

- **Razones para volver:**
  - vender a Rosa;
  - mejorar con Bruno;
  - cobrar los encargos de Elías;
  - pociones y pergaminos;
  - guardar la bolsa;
  - dormir.

  Son razones de **números**: claras, pero sin pulso de historia.
- **El progreso se siente** en el brillo del arma, el nivel, la coraza y las bendiciones. **No se siente** en la aldea, que no cambia ni reacciona al volver (cambio 5).
- **La tensión de "¿sigo o vuelvo?"** está bien armada en reglas (la bolsa en riesgo, el pergamino, el revivir que se duplica). Falta que el jugador la sienta la primera vez: un aviso corto en la primera bolsa en riesgo ("si caés, esto se pierde") y otro en la primera escalera de subida.

### Mazmorra: piso 1

- **Ritmo del camino principal:** pelea (2), puzzle (4), volver por 2 y 1, puzzle y pelea (5), cruce (8), pelea (7), puzzle (9), élite (10) y descanso (11). Pelea y puzzle se alternan bien. El tramo de vuelta 4 → 2 → 1 es un bache corto (las salas ya están limpias).
- **Enseña antes de exigir:** casi siempre. Las excepciones están en el cambio 8:
  - la primera pelea es una arena;
  - palancas de tiempo y barril, solo en salas opcionales;
  - espada en llamas sin presentación;
  - encrucijada con tres cerraduras.
- **Pisos 2 a 5:** sumar "una sala, una idea, una pieza ancla" (cambio 7) y que cada mecánica nueva aparezca primero sola y en el camino principal.

---

## Lo que encontré de paso

- **Las herramientas de captura pisan la partida guardada.** Abren una ventana (`--windowed`), así que `Save` guarda de verdad, y `screenshot.gd` y `capturas_*.gd` no lo apagan ("no toca la partida guardada" no es cierto en ventana). Me pasó con el primer intento de este recorrido. Había hecho una copia antes: la partida quedó restaurada y verificada byte a byte. Arreglo sugerido (no lo hice, porque este hito no toca código): `Save.persistence_enabled = false` al empezar cada herramienta.
- Lo que el subagente leyó mal por culpa de las capturas (oro en 0, "Chico" y "Dormilona", la frase del prólogo cortada) está aclarado en [ojos-nuevos.md](ojos-nuevos.md).
