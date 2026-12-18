# Mundo: la Hondonada

Diseño de la región de superficie: aldea, lago, bosque y entrada a la mazmorra. Complementa el GDD (`docs/gdd-roguelite.md` §9) y lo reemplaza donde choquen. La historia está en [historia.md](historia.md); los assets, en [assets-faltantes.md](assets-faltantes.md).

❓ = algo que quiero que confirmes.

---

## 1. Idea

Una sola región, **chica pero densa**: cada pantalla tiene algo que mirar, alguien haciendo algo o un secreto. Nada de pasto vacío para rellenar.

- **Tamaño:** 128 × 96 tiles de 32 px (4096 × 3072 px). Con la vista de 20 × 11 tiles son unas 6 × 8 pantallas. Cruzarla de punta a punta caminando lleva unos 45 s.
  - Stardew Valley (Pueblo Pelícano + alrededores) anda por el triple. Esto alcanza para explorar sin que ir a la mazmorra sea un trámite.
- **Un solo mapa continuo,** sin pantallas de carga entre aldea, lago y bosque. Los interiores siguen siendo lugares aparte con fundido, como ahora.
- **Nombre:** la Hondonada (en inglés, *Lumen Hollow*, como en el GDD).

## 2. Mapa general

Esquema sin escala exacta (norte arriba).

```
^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
^TTTTTTTTTTTT^^[M]^^TTTTTTTTTTTTTT^^^C~~^^^^^^    ^ acantilado    T bosque
^TTTTTTTTTTTTTT.:.TTTTTTTTToTTTTTTTTTT~TTTTT^    M boca de la mazmorra
^TTTTThTTTTTTTT.:.TTTTTTTTTTTTTTTTTTTT~TTTTT^    C cascada       ~ agua
^TTTTTTTTTTkTTT.:.TTTTTTTTTTTTT*TTTTTT~TTTTT^    o círculo de hongos
^TTTTTTTTTTTTTT.:......TTTTTTTTTTTTTTT~TTTTT^    h árbol hueco   k claro
^TTTTaaTTTTTTTTT:TTTT...TTTTTTTTTTTTTT~TTT..^    a aserradero   * piedras rúnicas
^TT.....::::::::::::::::::::::::.......~....^    : camino
^~~~~...:......................:.......~.E..^    E colina de Don Elías
^~~~~~..:...H..H..T..R..P..H...:.......~.E.†^    † cementerio
^~~~~~~.:........:::::::::.....:.......~..E.^    H casas  T tienda  R herrería
^~~~~~~~:........::(F)::::.....:.......~....^    P posada   F plaza y fuente
^~~LLL~~:...H....:::::::::..H..::::::::=....^    L lago     I isla
^~~LIL~~::::::::::::::::::::::::.......~....^    = puente
^~~LLL~~bp..ff.ff...H..w.......:.......~....^    b muelle  p cabaña del pescador
^~~~~~~~....fffff..............:~~~~~~~~....^    f huerta  w pozo
^~~~~~~~......~~~~~~~~~~~~~~~~=~~......FFF..^    FFF prado de flores
^~~~~~~~~~~~~~~...:..........:........FFFF..^
^......~~~~~......:..........:..............^
^.....X...........:.....................Y...^    X Y Z salidas a regiones futuras
^^^^^^^^^^^^^^^^^^Z^^^^^^^^^^^^^^^^^^^^^^^^^^
```

| Zona | Dónde | Tamaño aprox. (tiles) |
|---|---|---|
| Bosque Viejo | toda la franja norte | 128 × 34 |
| Aldea | centro | 60 × 40 |
| Lago Espejo | oeste | 36 × 44 |
| Colina de Don Elías y prado | este | 24 × 40 |
| Campos del sur | sur | 128 × 22 |

- **El arroyo** nace en la cascada (noreste), baja por el este, cruza la aldea al sur de la plaza (el arroyo actual) y desemboca en el lago. Es la columna vertebral del mapa: siempre que lo seguís, llegás a algún lado.
- **La aldea actual** (`data/rooms/aldea.txt`, 48 × 34) es el núcleo de la nueva aldea: se conserva la plaza, la huerta y el puente, y se agregan alrededor la posada, el pozo, el lago y el bosque.
- **La boca de la mazmorra se muda al norte, dentro del bosque.** Ir a la mazmorra es cruzar el bosque: se siente como salir de aventura. Desde el piso 5 hay un atajo (ver §6). Hoy la entrada está al sur de la aldea (decidido el 2026-11-30).

## 3. Zonas

### 3.1 La aldea

- **Plaza de la fuente:** corazón de la aldea. Fuente con agua animada, bancos, faroles, tablero de pedidos, el **cofre de la aldea** (cofre de guardado, mazmorra-zona1.md §9). Los portales de vuelta (del jefe o del pergamino) dejan al jugador acá.
- **Calle principal** este-oeste, empedrada; calles de tierra hacia las casas. Los caminos guían: empedrado = lugares importantes, tierra = casas, sendero de pasto pisado = secretos y atajos.
- **Edificios** (detalle en §5): tu casa, la casa de Simón y Fermín (carpintería), la tienda de Rosa, la herrería de Bruno, la posada El Farol, la casa de Doña Inés, la de Clara (con tendedero) y dos casas de aldeanos.
- **Huerta de Tomás:** zapallos, coles, maíz y un espantapájaros. Gallinas sueltas.
- **El pozo:** al sur de la plaza. Parece decoración. Es un secreto (§7).
- **Flora:** árboles frutales en las veredas, macetas en las ventanas, enredaderas en las paredes (Trellis), canteros de flores en la plaza, pasto alto en los bordes y tréboles entre las piedras del camino. Regla: ninguna pantalla de la aldea sin al menos tres tipos de planta.

### 3.2 El Lago Espejo

- Lago grande con orilla de juncos, nenúfares, piedras planas y una playita de arena.
- **Muelle** de madera de 3 × 10 tiles que entra al agua, con un bote atado (no se usa hasta una región futura) y un farol en la punta.
- **Cabaña de Ramiro** sobre pilotes: redes colgadas, barril de pescado, caña apoyada.
- **La isla** en el medio, con un sauce y una piedra. Se llega con el gancho (zona 2).
- **Pesca:** muelle (peces de lago), orilla (peces chicos), arroyo (truchas), estanque secreto del bosque (raros). Minijuego en §9.
- **Vida:** patos que nadan en grupo, peces que saltan cada tanto (salpicadura), libélulas de día y luciérnagas de noche sobre el agua.

### 3.3 El Bosque Viejo

- Árboles grandes y tupidos, con claros. Sombra de copa en el piso (manchas que se mueven despacio).
- **Senderos:** uno ancho y claro de la aldea a la boca de la mazmorra; varios angostos que serpentean hacia los secretos.
- **El claro de entrenamiento:** troncos con marcas de espada y un muñeco de paja. Simón practica acá a la tarde. Funciona como la sala de pruebas actual, pero dentro del mundo; la sala de pruebas de desarrollo sigue en el Menú.
- **El aserradero de Julián:** troncos apilados, caballete, aserrín.
- **El árbol hueco:** se entra por una raíz grande.
- **Círculo de hongos** en un claro chico. De noche, los hongos brillan.
- **La cascada** del noreste, con una cueva detrás.
- **Piedras rúnicas:** cinco piedras con un símbolo cada una, repartidas por el bosque.
- **Flora:** helechos, hongos de colores, flores silvestres en los claros, troncos caídos con musgo, arbustos con bayas.
- **Fauna sin combate:** ardillas, pájaros que se vuelan cuando pasás corriendo, un ciervo que aparece de mañana temprano en el claro grande.
- **Sin enemigos.** El bosque es para mirar y explorar; el contraste con la mazmorra es parte de la gracia.

### 3.4 La boca de la mazmorra

- Una abertura en el acantilado norte, con columnas de piedra talladas a medio enterrar, raíces que cuelgan y dos braseros.
- La piedra de la boca, partida al medio desde la noche sin luz, con el mismo dibujo del altar del bosque (diez marcas alrededor de una llama).
- **Altar de los Diez** (R3.12c; reemplaza a la estatua de la plaza): en un claro al oeste del camino del norte. Un sendero de lajas con faroles de piedra y flores lleva a un retablo con los diez sellos tallados en arco, la llama en el medio, diez velas encendidas, pan, frutas y recuerdos. Doña Inés prende las velas a la mañana. En la losa de adelante está el orden de las piedras rúnicas. Son diez de todo: nada sugiere otro.
- Escalones que bajan a la oscuridad, con una luz cálida al fondo: luminoso aunque sea una cueva.
- Interactuar: el `ChoicePanel` ofrece bajar al comienzo de cada zona ya alcanzada (piso 1, piso 6, piso 11…; mazmorra-zona1.md §9).

### 3.5 La colina de Don Elías y el prado

- Camino en zigzag hasta la casa de Don Elías: una casa de piedra con una torrecita y un telescopio en la terraza.
- **Cementerio chico** detrás, con una lápida para Marta (la esposa de Elías), otra para la madre del protagonista y una piedra sin nombre para Alma (la madre de Simón, que nunca apareció).
- **Prado de flores** al pie: flores silvestres altas que se mueven con el viento, mariposas y colmenas.

### 3.6 Campos del sur

- Trigo y lino que ondulan, un molino quieto (le falta una pieza: misión), cercas y fardos de heno.
- Las tres salidas a regiones futuras están cortadas (§12).

## 4. NPCs

Doce personajes, cada uno con nombre, oficio, casa, rutina y algo que está haciendo siempre. Los nombres actuales se mantienen. Las rutinas las lleva el `Villager` actual, ampliado a horarios (`data/rutinas.json`).

| NPC | Oficio | Mañana (6–12) | Tarde (12–19) | Noche (19–6) |
|---|---|---|---|---|
| **Don Elías** | sabio y guardián de la memoria | lee en su casa | da de comer a las palomas en la plaza; 16 h, visita a Marta en el cementerio | mira las estrellas en la terraza |
| **Simón** | aprendiz de cartógrafo, pesca | pesca en el muelle | dibuja mapas en la posada; 17 h, practica en el claro | en su casa, luz de vela en la ventana hasta tarde |
| **Rosa** | tendera y herbolaria | abre, barre la vereda y acomoda frascos | atiende; 17 h, junta hierbas en el borde del bosque | en la posada |
| **Bruno** | herrero | prende la fragua al amanecer, martilla | almuerza en el banco de la herrería; vuelve a la fragua | en la posada, canta |
| **Tomás** | granjero | riega la huerta | cosecha, espanta gallinas | en su casa |
| **Leo** | chico de 14, quiere ser aventurero | corre con el perro | pesca con Simón o te sigue un rato | en su casa (su mamá lo llama a las 20) |
| **Doña Inés** | vecina; te crio | da de comer a las gallinas | teje en el porche | en su casa |
| **Clara** | lavandera y tejedora | lava ropa en el arroyo | cuelga ropa; teje en el telar | en la posada con Julián |
| **Julián** | leñador | hacha en el bosque | lleva leña a la herrería y a la posada | en la posada |
| **Ramiro** (nuevo) | pescador viejo | en su bote, cerca del muelle | arregla redes frente a la cabaña | pesca desde el muelle (el único que pesca de noche) |
| **Fermín** (nuevo) | carpintero, papá de Simón | trabaja en el taller | arregla cosas por la aldea (el muelle, cercas) | en su casa |
| **Marga** (nueva) | posadera de El Farol | barre y hornea pan | atiende mesas afuera | atiende adentro, música |

- **Haciendo cosas:** cada rutina tiene una animación de trabajo (martillar, regar, barrer, tejer, pescar, leer) y un objeto en la mano o al lado. Nadie se queda parado mirando la nada.
- **Charlas espontáneas:** dos NPCs cerca se paran a charlar (globitos de "…", como ahora) y a veces se ve la frase.
- **Frases según el momento:** cada NPC tiene frases de mañana, tarde, noche y por avance de la historia (por zona vencida).
- **Lluvia:** no hay lluvia por ahora.

## 5. Edificios con identidad

Regla general: **las casas tienen profundidad real.** Una casa ocupa varios tiles de fondo y su huella de colisión es toda la base, no solo la fachada. El jugador puede caminar por detrás (queda tapado por el techo, que se vuelve semitransparente si lo tapa del todo). Se apoya en `huellas` y `partes` de `recetas/aldea.json`.

| Modelo | Huella (ancho × fondo) | Altura visual | Uso |
|---|---|---|---|
| Casa chica | 5 × 4 | 3 de pared + 3 de techo | aldeanos, tu casa |
| Casa mediana | 7 × 5 | 3 + 4, chimenea | Inés, Simón y Fermín |
| Casa grande | 9 × 6 | 4 + 4, dos chimeneas | posada |
| Casa de piedra con torre | 6 × 5 + torre 3 × 3 | torre de 8 | Don Elías |

Las paredes laterales se ven en 3/4 (un tile de costado), así la casa se lee como volumen y no como un decorado plano.

### La herrería de Bruno

- Casa de piedra mediana, con un **alero abierto** al costado: techo sobre postes y debajo la fragua, el fuelle, el yunque, la piedra de afilar y una pileta de agua.
- **Humo:** chimenea con humo gris que sube y se deshace; más denso cuando Bruno trabaja y casi nada de noche.
- **Fuego:** brasas que titilan con una luz naranja (`PointLight2D`), que de noche ilumina la calle.
- **Chispas** sincronizadas con cada martillazo de Bruno, más un "tang" con volumen por distancia (se escucha desde la plaza).
- **Vapor** cuando templa la pieza en la pileta (cada 20–30 s).
- Afuera: armas colgadas en un soporte, carbón apilado y un cartel con un yunque.

### La tienda de Rosa

- Casa mediana con un **toldo a rayas** sobre la vidriera y un **cartel colgante** con un frasco, que se mece apenas con el viento.
- **Estante afuera** con frascos de colores (rojo, azul, verde) que tienen un brillo interno y destellan cada tanto.
- Macetas con hierbas, ramos secándose colgados del alero y un banco en la vereda.
- De noche, la vidriera queda encendida (ventana con emisión).

### La posada El Farol (nueva)

- Casa grande con un farol enorme colgado sobre la puerta (es su nombre y su cartel).
- Mesas afuera de día; de noche, música y risas que se escuchan bajito desde la calle, y ventanas cálidas.
- Es donde se juntan los NPCs a la noche: el lugar para escuchar chismes (pistas de secretos).

### Otras

- **Carpintería de Fermín:** taller abierto con caballete, tablones y viruta.
- **Casa de Clara:** tendedero con ropa que flamea y telar en el porche.
- **Tu casa:** chica, con el cofre de guardado, la cama y un dibujo de dos chicos en la pared (Simón y vos). Al morir, despertás acá.
- **Cabaña de Ramiro:** sobre pilotes, en el muelle.

## 6. Recorridos y atajos

- Aldea → boca de la mazmorra por el sendero ancho: unos 15 s.
- **Atajo:** al vencer al jefe de la zona 1, Fermín arregla un **puente de troncos** que cruza el arroyo en el bosque y acorta el camino a 8 s.
- **Volver de la mazmorra** por un portal (del jefe o del pergamino) deja al jugador en la plaza: ir caminando es salir de aventura; volver tiene que ser rápido. Volver a pie, por las escaleras de subida, deja en la boca de la mazmorra. No hace falta usar la cama como atajo.
- El portal del pergamino queda abierto en la plaza para volver al mismo lugar de la mazmorra (mazmorra-zona1.md §9).

## 7. Secretos de la región

Cada secreto tiene una **pista visible** (una grieta, un sendero de pasto pisado, un brillo, un chisme en la posada). Cinco necesitan ítems de la mazmorra, así que volver a la superficie con un ítem nuevo siempre tiene premio.

| # | Secreto | Dónde | Qué hace falta | Premio |
|---|---|---|---|---|
| 1 | **Cueva tras la cascada** | noreste | **bombas** (zona 1): roca agrietada detrás del agua | cofre con un amuleto y un mural de diez figuras en ronda alrededor de una luz, más una figura chica afuera de la ronda, de espaldas (historia.md §6) |
| 2 | **El árbol hueco** | bosque oeste | nada; hay que ver la raíz por donde se entra | escondite de Simón y vos de chicos: una caja con chucherías, 100 de oro y dibujos de tiza (dos chicos, un lago, un pez enorme) con letra de nene: "S y {nombre} estuvieron acá. Algún día vamos a pescar al Viejo Bigotes." Momento lindo, sin diálogo |
| 3 | **Las piedras rúnicas** | cinco por el bosque | tocarlas en el orden que dibuja la losa del altar del bosque | se abre un **estanque escondido** con peces raros |
| 4 | **La isla del lago** | lago | **gancho** (zona 2): poste en la isla | cofre con una nota de Alma, la mamá de Simón ("Para Simón, cuando aprenda a nadar") y una caña mejor. Al abrirlo salta la escena con Simón (historia.md §8, zona 2) |
| 5 | **El pozo de la plaza** | aldea | **farol** (zona 3): el fondo está oscuro | túnel que baja a **la Cisterna**, un piso secreto (6 a 8 salas, su propio puzzle y un cofre grande). Su escalera lleva al piso 18, a mitad de la zona 4, y se abre desde abajo la primera vez que llegás al piso 18 por el camino normal: desde ahí es un atajo de verdad. Un tiro del túnel sigue bajando, más hondo de lo que se puede explorar (historia.md §10) |
| 6 | **La bodega de Don Elías** | colina | **bombas**: pared agrietada al costado de la casa | vino viejo y una página del diario de Elías (historia) |
| 7 | **El círculo de hongos** | bosque | ir de noche y quedarse quieto en el medio | una bendición que dura la próxima bajada |
| 8 | **El estanque del ciervo** | bosque norte | **botas de salto** (zona futura): un escalón de roca | el pez legendario del bosque |
| 9 | **Las monedas del muelle** | muelle | pescar justo debajo del muelle | monedas viejas, una cada día |
| 10 | **La baldosa suelta** | plaza | golpear la baldosa que suena hueco | un gato que, si lo alimentás tres días, se muda a tu casa |

## 8. Ciclo de día y noche

- **Duración:** 1 hora del juego = 40 s reales, así que un día completo son 16 min. El reloj corre solo en la región (no en interiores ni en la mazmorra).
- **Al volver de la mazmorra,** la hora avanza 2 h por piso bajado (como mínimo, hasta la tarde; como máximo, hasta la mañana siguiente). Así cada bajada "cuesta" tiempo sin poner un reloj en la mazmorra.
- **Dormir** en tu cama pasa a las 6:00 y llena la vida (como ahora).
- **Fases:** amanecer (5–7), día (7–18), atardecer (18–20), noche (20–5).
- **Cómo se ve:** un `CanvasModulate` con un degradé de color por hora:
  - amanecer rosado, día neutro, atardecer naranja y noche azul violácea;
  - la noche **nunca baja del 55% de brillo**: tiene que ser linda, no oscura (pilar 5 del GDD);
  - de noche se prenden los faroles, las ventanas (texturas con emisión), la fragua y las luciérnagas;
  - las sombras de los árboles se alargan al atardecer, solo si no baja los fps en el celu; si baja, se saca.
- **Qué cambia:** rutinas de los NPCs, peces que se pueden pescar, el círculo de hongos, los sonidos (pájaros de día, grillos y ranas de noche) y la música (aldea de día, versión tranquila de noche).
- **No hay castigo por la noche:** no te desmayás ni perdés nada por quedarte despierto.
- El largo de la noche se lee de `data/dia.json` y cambia con la historia (ver historia.md §6; no lo menciones a los testers).

## 9. Minijuego de pesca

Simple, de un solo botón (el de ataque, que en el agua dice "Pescar").

1. **Lanzar:** mantener apretado llena una barra de fuerza; al soltar, el anzuelo cae más cerca o más lejos. Lejos = peces más grandes.
2. **Esperar:** el corcho flota. Cada tanto hace "picaditas" falsas (se mueve, sin signo).
3. **Picada:** aparece un **"!"** sobre el personaje, el corcho se hunde y el celular vibra. Hay que tocar dentro de 0,5 s (0,3 s para los raros). Si no, el pez se va.
4. **Recoger:** aparece un arco chico al lado del personaje con una **zona verde** que se mueve. El indicador sube mientras se mantiene apretado y baja al soltar. Hay que mantenerlo dentro de la zona; cada pez mueve la zona distinto (tranquilo, nervioso, a tirones). Barra de captura: llena = pez; vacía = se escapa.
5. **El pez sale** saltando del agua, con su nombre, tamaño y un "¡Nuevo!" si es la primera vez.

- **Duración:** de 5 a 20 s por pez. Nunca más.
- **Peces:** 12 en la zona (4 de orilla, 4 de lago, 2 de arroyo, 1 del estanque escondido y **el Viejo Bigotes**, el bagre legendario que solo pica de noche debajo del muelle). El Viejo Bigotes corta la línea siempre hasta después del final (misión 2 e historia.md §10).
- **Uso:** se venden a Ramiro, entran en encargos y algunos se cocinan en la posada (Marga los hace comida que cura en la mazmorra).
- **Cañas:** la de bambú (Simón te la regala), la de Ramiro (se compra) y la de la isla (secreto 4). Mejor caña = zona verde más grande.
- **Registro de pesca** en el inventario, con los 12 peces y sus tamaños récord.
- Valores (ventanas, velocidades y precios) en `data/pesca.json`.

## 10. Misiones secundarias

### Sistema

- **De dónde salen:** de los NPCs (un "!" sobre la cabeza cuando tienen algo para vos) y del **tablero de pedidos** de la plaza (encargos cortos que rotan cada día).
- **Tipos de paso:** traer objetos, hablar con alguien, ir a un lugar, pescar algo, llegar a un piso, ganar en la mazmorra, hacerlo a cierta hora.
- **Diario:** pestaña nueva en la pantalla de personaje, con las misiones activas (máximo 5), el próximo paso y una marca en el mapa de la región.
- **Recompensas:** oro, materiales, cosméticos, recetas, mejoras de la aldea y **pedazos de historia**. Cada misión de NPC termina con una escena corta que cuenta algo de ese personaje.
- **Datos:** `data/misiones.json` (pasos, condiciones, recompensas y claves de diálogo). Los encargos de Don Elías actuales pasan a ser misiones de este sistema.

### Cinco de ejemplo

**1. Las gallinas de Doña Inés** (desde el día 1)
- Se escaparon 5 gallinas: una en la huerta, una en el muelle, una en el árbol hueco, una arriba de la posada (hay que subir por los barriles) y una en el cementerio.
- Se agarran acercándose despacio; si corrés, se escapan.
- **Premio:** bufanda tejida por Inés (cosmético) y una escena de cuando ella te cuidaba de chico.

**2. El Viejo Bigotes** (Ramiro, después de pescar 5 peces)
- Ramiro cuenta que hace 30 años un bagre le cortó la línea y nunca más lo vio.
- Hay que engancharlo de noche debajo del muelle, con la caña de Ramiro y una carnada de gelatina de baba (de la mazmorra). Pica, pelea y corta la línea, como hace treinta años. Ramiro se ríe: "Treinta años y sigue invicto."
- **Premio:** la caña dorada, por ser el primero en verlo en treinta años.
- **Sacarlo** queda para después del final: en el final con perdón pica cuando pescás con Fermín (historia.md §10); en el otro, se puede intentar desde el modo "después del final". Recién ahí va a la pared de la cabaña. Así el deseo de Simón en la zona 9 ("podamos pescar al Viejo Bigotes") nunca queda viejo.

**3. El fuelle de Bruno** (después del piso 3)
- El fuelle de la fragua se rompió. Fermín lo puede arreglar, pero necesita cuero de murciélago (3, de la mazmorra) y una tabla de roble del aserradero de Julián.
- Llevar los materiales a Fermín, esperar un día y llevarle el fuelle a Bruno.
- **Premio:** la herrería habilita la mejora +6 y Bruno te da un martillo cosmético.

**4. Las marcas de tiza** (Simón, después del piso 2)
- De chico, Simón marcó con tiza los árboles del bosque buscando un estanque que le había contado Ramiro, y nunca lo encontró.
- Hay que seguir las marcas, ya medio borradas, hasta las piedras rúnicas, y resolverlas juntos (secreto 3).
- **Premio:** el estanque escondido y una charla con Simón al lado del agua (momento lindo, ver historia.md §8).

**5. La flor de luna** (Don Elías, después del jefe de la zona 1)
- Elías quiere llevarle a Marta una flor que solo abre de noche, en la orilla del lago donde se conocieron.
- Ir de noche, encontrarla entre los juncos (brilla apenas) y llevarla al cementerio antes del amanecer.
- **Premio:** un amuleto de Marta (+suerte), y Elías cuenta cómo la conoció. Ahí dice la frase críptica nº 3 (historia.md §7).

## 11. Datos y código (para cuando se implemente)

- `data/rooms/region.txt` + `recetas/region.json` reemplazan a `aldea.txt` y `aldea.json`, con el mismo formato ampliado: leyenda, zonas, flora por zona con pesos, casas, NPCs y puntos de rutina.
- `data/rutinas.json` (horarios), `data/dia.json` (colores por hora, duración y largo de la noche), `data/pesca.json`, `data/misiones.json` y `data/secretos.json` (condición y estado guardado).
- **Rendimiento en el celu:** la región se dibuja con TileMapLayer (unas 12.000 celdas por capa) y los adornos fuera de pantalla se apagan por zona (`VisibleOnScreenEnabler2D`).

## 12. Regiones futuras (idea, sin detalle)

El mundo tiene que seguir siendo chico. **Como máximo cuatro regiones más,** cada una del tamaño de esta o menor, y cada una se abre con un ítem de la mazmorra:

| Región | Salida | Se abre con | Idea en una línea |
|---|---|---|---|
| **La Costa** | X, suroeste: un puente colgante roto | **gancho** (zona 2) | pueblo de pescadores, faro y cuevas de marea |
| **El Pantano** | Y, sureste: un túnel negro | **farol** (zona 3) | casas sobre zancos, niebla y una bruja que sabe de los sellos |
| **La Montaña** | Z, sur: una pared de roca escalonada | **botas de salto** (zona 5) | monasterio y nieve; la historia de los Fundadores |
| **Las Ruinas de la Ciudad** | por el lago, en bote | **aletas** (zona 4) + bote de Fermín | la ciudad de donde vinieron los Fundadores; cierre de historia |

Si cada región trae su propia mazmorra corta (3 pisos) o una entrada a una zona de la mazmorra grande queda para más adelante.
