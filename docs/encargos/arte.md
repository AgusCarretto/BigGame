# Arte

Cada encargo dice: archivo · tamaño exacto · fondo · prompt completo · qué no tiene que aparecer. El prompt va **después** del bloque de [guia-de-estilo.md](guia-de-estilo.md) que se indica (A = ilustración pintada, B = pixel art). Formatos y croma: [README.md](README.md) §3.

**Cómo se ve una imagen grande en el juego:** la pantalla base es de 640×360 y se agranda entera. Una imagen de 1920×1080 ocupa toda la pantalla y se ve nítida en un monitor Full HD. Por eso las ilustraciones van a **3 veces** el lugar que ocupan.

---

## 1. Pantallas de carga (rotan)

Hoy hay una sola (`assets/prologo/carga.jpg`, Gemini, provisoria). La pantalla muestra la imagen entera, "Cargando…" y, desde ahora, **un consejo o una frase de Don Elías** abajo. Cada vez que carga, elige una imagen y una frase al azar.

- **Tamaño:** 1920×1080 · **fondo:** la imagen entera (sin croma) · **bloque A**.
- **Composición:** el tercio de abajo, tranquilo y más oscuro (va el texto encima); el punto de interés en el centro o arriba.
- **No tiene que aparecer:** gente de frente con la cara definida (salvo que se diga), el protagonista, texto, carteles con letras.

Al final de cada prompt agregá: `16:9, 1920x1080, leave the lower third calm, darker and simple for overlaid text.`

| # | Archivo | Prompt (después del bloque A) |
|---|---|---|
| A-C01 | `carga_plaza.png` | `Village square at golden dusk. A round stone fountain in the center and behind it an old weathered stone statue of ten robed travelers standing together in a circle, holding up a single lantern. Cobblestones, warm lanterns being lit, timber houses with glowing windows, a few pigeons on the fountain rim. Peaceful, homely, a little legendary.` |
| A-C02 | `carga_lago.png` | `A calm mirror-like lake in the early morning with soft mist. A long wooden pier with a small rowboat, a fisherman's wooden cabin on the shore, and a small island in the middle with one big weeping willow. Reeds, water lilies, ducks far away. Peach and pale green sky reflected in the water. Quiet and relaxed.` |
| A-C03 | `carga_bosque.png` | `Inside an ancient forest: a waterfall falling into a clear pool, huge mossy trees, sunbeams through the leaves, a ring of small glowing mushrooms near the pool, a hollow old tree trunk with a dark opening. Lush greens, warm light, magical but safe, no creatures.` |
| A-C04 | `carga_colina.png` | `A grassy hilltop at night under a sky full of stars, deep lavender blue, never black. An old brass telescope on a tripod, a small old stone cottage with one warm window, a few doves sleeping on the roof, a tiny old cemetery with simple stone markers further back. An old man with white hair is seen small and from behind, looking at the sky. Contemplative, tender.` |
| A-C05 | `carga_herreria.png` | `Interior of a village blacksmith forge. A glowing furnace with orange fire, a heavy anvil, hammers and tongs hanging on the wall, a water barrel, sparks floating up, a sword cooling on the anvil. No people. Warm, sturdy, cozy workshop.` |
| A-C06 | `carga_posada.png` | `A cozy village inn at night seen from the street: two-storey timber building, warm light pouring from the windows and the open door, a hanging iron lantern sign with no letters, flower boxes, a bench outside, lavender blue night around. Inviting and safe.` |
| A-C07 | `carga_boca.png` | `The entrance of an old dungeon dug into a grassy hillside at sunset: a stone archway, a big ancient stone slab beside it split by a crack, two burning torches on iron stands, stone steps going down into warm amber light. Wildflowers around, the village rooftops far below. Mysterious and inviting, not scary.` |
| A-C08 | `carga_galerias.png` | `Underground stone galleries lit by wall torches and iron braziers: warm beige and warm grey stone blocks, arches, a few old wooden barrels and crates, scattered small bones, dust floating in the amber light. Warm, golden and adventurous, never purple, never blue-grey, not horror.` |
| A-C09 | `carga_campos.png` | `Farm fields south of a village at sunset: rows of wheat and vegetables, a wooden fence, a broken old windmill with one torn sail, haystacks, a dirt road, orange golden sky, long soft shadows. Nostalgic and calm.` |

### Frases para la pantalla de carga

Las agrega la integración como claves nuevas en `i18n/textos.csv`. Las de Elías son cálidas e irónicas y **no adelantan nada** de la historia. Si querés cambiar alguna, que siga esa regla.

| Clave | Español | English |
|---|---|---|
| `CARGA_TIP_1` | Mantené apretado el ataque y vas a seguir golpeando. | Hold the attack button to keep swinging. |
| `CARGA_TIP_2` | El esquive atraviesa enemigos, pero no paredes. | Dodging passes through enemies, never through walls. |
| `CARGA_TIP_3` | Si caés, la bolsa se queda abajo. Lo que guardás en el cofre de casa, no. | If you fall, your bag stays below. What's in your home chest doesn't. |
| `CARGA_TIP_4` | El pergamino de regreso abre un portal a la aldea, y te espera para volver. | A return scroll opens a portal home, and it waits for you to come back. |
| `CARGA_TIP_5` | Una llama que se inclina señala algo escondido. | A leaning flame points at something hidden. |
| `CARGA_TIP_6` | Rosa atiende de 8 a 19. Bruno, de 8 a 18. | Rosa's shop opens 8 to 19. Bruno's, 8 to 18. |
| `CARGA_TIP_7` | Un escudo de frente no se pasa. Probá por la espalda. | You won't get past a shield head-on. Try from behind. |
| `CARGA_TIP_8` | Quedate cerca de una fuente de descanso y te vas a curar. | Stay near a resting fountain to heal. |
| `CARGA_ELIAS_1` | "Los viejos sabemos poco, pero lo sabemos hace mucho." | "We old folks know little, but we've known it a long time." |
| `CARGA_ELIAS_2` | "Una antorcha no gana una pelea. Pero ayuda a encontrar la salida." | "A torch won't win a fight. It does help you find the way out." |
| `CARGA_ELIAS_3` | "Mirá las estrellas un rato. No arreglan nada, pero ordenan." | "Look at the stars for a while. They fix nothing, but they tidy you up." |
| `CARGA_ELIAS_4` | "La sopa de Inés cura más que cualquier poción. No se lo digas a Rosa." | "Inés's soup heals better than any potion. Don't tell Rosa." |
| `CARGA_ELIAS_5` | "Bajar es fácil. Lo difícil es volver con algo en los bolsillos." | "Going down is easy. Coming back with full pockets is the hard part." |
| `CARGA_ELIAS_6` | "Nadie es valiente con la panza vacía." | "Nobody's brave on an empty stomach." |
| `CARGA_ELIAS_7` | "Marta decía que el miedo es como un perro: si corrés, te corre." | "Marta used to say fear is like a dog: run, and it chases you." |
| `CARGA_ELIAS_8` | "Las palomas no saben de leyendas, y viven tranquilas. Algo es algo." | "Doves know nothing of legends, and they live in peace. That's something." |

---

## 2. Título

Hoy: `titulo_dia.jpg` y `titulo_noche.jpg` (Gemini, provisorias). Se muestra una u otra según la hora del juego.

- **Tamaño:** 1920×1080 · **fondo:** imagen entera · **bloque A**.
- **Composición:** la franja de arriba al centro libre para el logo (que se pone aparte); abajo al centro, tranquilo para los botones. Mismo encuadre en las dos.
- **No tiene que aparecer:** texto ni logo (el logo espera el nombre final), el protagonista, personajes de frente.

| # | Archivo | Prompt |
|---|---|---|
| A-T01 | `titulo_dia.png` | `Wide view of a small cozy fantasy village nestled in a green valley on a sunny morning: timber and stone houses with red and brown roofs, a village square with a fountain, a calm lake on one side with a pier, an ancient forest behind, and a big grassy hill with a dark stone archway entrance dug into its side. Soft white clouds, peach-blue sky, birds. Keep the top center sky simple for a logo and the bottom center calm. 16:9, 1920x1080.` |
| A-T02 | `titulo_noche.png` | Hacerla **editando la de día** (subí `titulo_dia.png` a Gemini): `Same image, same composition and framing, but at night: deep lavender blue sky full of stars, never black, warm amber light in every window and lantern, two torches burning at the stone archway on the hill, fireflies over the lake, the lake reflecting the lights. Keep the top center sky simple and the bottom center calm.` |
| A-T03 | `titulo_festival.png` (opcional) | Editando la de noche: `Same image at night during a festival of lights: paper lanterns strung across the village square, a bonfire in the square, many small warm lights floating up into the starry sky.` |

---

## 3. Retratos del diálogo

Hoy el cuadro del diálogo (84×84 px, arriba a la izquierda de la caja) dibuja **el muñeco del NPC agrandado ×3**, así que solo se ven la cabeza y los hombros. Problema conocido: **Don Elías** tiene capa bordó en el sprite, pero el recorte solo muestra la camisa azul. Los retratos nuevos son pixel art hecho a mano a partir de una base de Gemini y **tienen que coincidir con el sprite** (mismos colores de pelo, piel y ropa).

- **Tamaño lógico:** 80×80 (entra en el cuadro de 84 con 2 px de marco). **Entrega:** 1280×1280 (cada píxel lógico = 16×16), **bloque B con N = 16**.
- **Fondo:** magenta `#FF00FF`; verde `#00FF00` para Doña Inés (ropa lavanda y púrpura) y para quien tenga rosa o bordó cerca del borde (Elías, Marga, Viajera).
- **Encuadre:** busto (cabeza y hombros), vista 3/4 **mirando a la derecha** (hacia el texto), centrado, ocupa el 85% del alto. Expresión neutral y amable.
- **Después:** bajar a 80×80 con vecino más cercano, limpiar la grilla y la paleta a mano, comparar con el sprite en el juego.
- **No tiene que aparecer:** texto, marcos, fondo con dibujo, objetos de la historia (brújula, libro, llaves), el protagonista.

Agregá al final de cada uno: `Head and shoulders bust portrait, three-quarter view facing right, centered, square 1:1 canvas, the figure fills 85% of the height, 80x80 logical pixels scaled up 16 times.`

| # | Archivo | NPC | Prompt (después del bloque B) |
|---|---|---|---|
| A-R01 | `retrato_elias.png` | **Don Elías**, 74, guardián del Libro | `A kind old man of 74 with light skin, wrinkles, bushy white eyebrows, short white hair and a full white winter beard, warm ironic half smile, wise eyes. He wears a blue long-sleeve shirt and a deep maroon cape over both shoulders, clearly visible on both sides, fastened at the neck.` **Fondo verde.** |
| A-R02 | `retrato_simon.png` | **Simón**, 18, cartógrafo y pescador | `A cheerful young man of 18 with light skin, messy chestnut brown hair with a cowlick sticking up, big open friendly grin, bright eyes, a few freckles. White long-sleeve shirt with rolled sleeves, a brown leather satchel strap across the chest. Warm, trustworthy, energetic.` **Siempre sonriente y abierto; nada de miradas de reojo ni sombras en la cara.** |
| A-R03 | `retrato_ines.png` | **Doña Inés**, vecina que crió al protagonista | `A sweet elderly woman with taupe skin, a grey bob haircut, round kind face, gentle motherly smile. Lavender long-sleeve blouse with a purple shawl collar.` **Fondo verde.** |
| A-R04 | `retrato_rosa.png` | **Rosa**, tendera y herbolaria | `A friendly woman in her thirties with light skin and a long dark brown braid over one shoulder, bright attentive eyes, practical smile. Yellow long-sleeve blouse under a white full apron, a sprig of herbs tucked in the apron pocket.` |
| A-R05 | `retrato_bruno.png` | **Bruno**, herrero | `A strong blacksmith in his forties with bronze skin, black buzzcut hair and a short trimmed black beard, calm serious face with a hint of a smile, soot on one cheek. White sleeveless shirt under a brown leather apron, muscular shoulders.` |
| A-R06 | `retrato_marga.png` | **Marga**, dueña de la posada El Farol | `A cheerful plump woman in her fifties with light skin, a ginger bob haircut, rosy cheeks, big laughing smile. Maroon long-sleeve dress with a white apron.` **Fondo verde.** |
| A-R07 | `retrato_ramiro.png` | **Ramiro**, pescador viejo | `A weathered old fisherman with light tanned skin, white hair and a long white winter beard, squinting friendly eyes, sun wrinkles. Navy long-sleeve shirt.` |
| A-R08 | `retrato_fermin.png` | **Fermín**, carpintero | `A sturdy carpenter in his forties with amber skin, short dark brown hair and a trimmed beard, easygoing smile, a pencil behind his ear. White sleeveless shirt under brown overalls.` |
| A-R09 | `retrato_leo.png` | **Leo**, 14, mozo | `A lively boy of 14 with amber skin and blond swooping hair, eager curious face, small grin. Sky blue long-sleeve shirt.` |
| A-R10 | `retrato_clara.png` | **Clara**, lavandera y tejedora | `A calm young woman with olive skin and long straight black hair, soft thoughtful smile. Teal sleeveless top, a woven shawl over one arm.` |
| A-R11 | `retrato_julian.png` | **Julián**, leñador | `A young woodcutter with bronze skin and a black buzzcut, broad shoulders, friendly shy smile. White t-shirt.` |
| A-R12 | `retrato_tomas.png` | **Tomás**, granjero | `A farmer in his thirties with light skin and messy ginger hair, sunburnt nose, cheerful face. Tan long-sleeve shirt, a straw hat pushed back on the head.` |
| A-R13 | `retrato_parroquiano.png` | parroquiano de la posada | `A jolly man with olive skin and black hair, round face, big happy smile. Red t-shirt.` |
| A-R14 | `retrato_viajera.png` | viajera | `A traveling woman with amber skin and long black hair, adventurous confident look. Sky blue long-sleeve shirt under a maroon travel cape.` **Fondo verde.** |

**Sin retrato:** el protagonista (lo arma el jugador y su arte es solo CC0/OGA-BY; el diálogo sigue usando su muñeco).

**Expresiones (prioridad baja):** para Elías, Simón e Inés, dos más: `_feliz` (risa) y `_preocupado` (cejas juntas). Generalas **editando** el retrato base en Gemini (`Same character, same pixel grid and colors, now laughing`), así no cambia la cara.

---

## 4. Íconos

Para el inventario, la tienda, el cofre, la bolsa y las bendiciones. Hoy no hay o se dibujan por código. (Pendiente 1 de `CLAUDE.md`: si son de IA, entran según la decisión del README §5.)

- **Tamaño lógico:** 32×32 (el objeto ocupa unos 26×26 y deja aire). **Entrega:** 512×512, **bloque B con N = 16**.
- **Fondo:** magenta, o verde si el objeto es rosa, rojo o violeta.
- **Vista:** de frente o 3/4 desde arriba, un objeto solo, sin sombra en el fondo.
- Agregá: `Single game inventory icon, one object only, centered, 32x32 logical pixels scaled up 16 times, the object fills about 80% of the canvas.`

| # | Archivo | Objeto | Prompt | Fondo |
|---|---|---|---|---|
| A-I01 | `icono_pocion.png` | poción | `A small round glass potion bottle with a cork, filled with glowing red healing liquid, a white highlight on the glass.` | verde |
| A-I02 | `icono_pergamino.png` | pergamino de regreso | `A rolled parchment scroll tied with a blue ribbon, with a faint golden glow.` | magenta |
| A-I03 | `icono_llave.png` | llave de sala | `A small bronze key with a round bow and simple teeth.` | magenta |
| A-I04 | `icono_llave_jefe.png` | llave del jefe | `A big ornate golden key with a skull-shaped bow and a red gem.` | verde |
| A-I05 | `icono_oro.png` | oro | `A small pile of gold coins.` | magenta |
| A-I06 | `icono_hueso.png` | material: huesos | `Two crossed old white bones.` | magenta |
| A-I07 | `icono_ala.png` | material: alas | `A single dark brown bat wing, leathery.` | magenta |
| A-I08 | `icono_gelatina.png` | material: gelatina | `A wobbly blob of translucent green jelly with a highlight.` | magenta |
| A-I09 | `icono_espada.png` | espada inicial | `A simple short steel sword with a brown leather grip and a small crossguard, diagonal from bottom-left to top-right.` | magenta |
| A-I10 | `icono_coraza_capitan.png` | Coraza del Capitán | `A dented steel breastplate with bronze trims and a small skull emblem on the chest.` | magenta |
| A-I11 | `icono_armadura_cuero.png` | armadura de cuero | `A brown leather vest armor with stitched seams and buckles.` | magenta |
| A-I12 | `icono_cana.png` | caña de pescar | `A wooden fishing rod with a small reel and a line with a red and white bobber.` | verde |
| A-I13 | `icono_cana_buena.png` | caña mejorada | `A fine bamboo fishing rod with a brass reel and a feather lure.` | magenta |
| A-I14 | `icono_bend_filo.png` | bendición Filo | `A glowing golden sword blade emblem inside a small round stone medallion.` | magenta |
| A-I15 | `icono_bend_vigor.png` | bendición Vigor | `A glowing red heart emblem inside a small round stone medallion.` | verde |
| A-I16 | `icono_bend_piedra.png` | bendición Piedra | `A grey stone shield emblem inside a small round stone medallion.` | magenta |
| A-I17 | `icono_bend_brisa.png` | bendición Brisa | `A swirling light green wind emblem inside a small round stone medallion.` | magenta |
| A-I18 | `icono_bend_fortuna.png` | bendición Fortuna | `A shining gold coin with a four-leaf clover emblem inside a small round stone medallion.` | magenta |
| A-I19 | `icono_bend_sangre.png` | bendición Sangre | `A dark red drop emblem inside a small round stone medallion.` | verde |

Los seis medallones de bendición tienen que salir **iguales salvo el emblema**: generá el primero y los otros **editándolo** (`Same medallion, same size and colors, change only the emblem to …`).

---

## 5. Diario, cartas y cuadros

### 5.1 Ilustraciones del diario y del bestiario
Dibujos de tinta en la pestaña del diario (misiones y, si se agrega, un bestiario).

- **Lugar en el juego:** 160×120 · **entrega:** 480×360 (3×) · **fondo:** papel envejecido liso (sin croma, el juego lo pone sobre su propia hoja).
- Estilo propio, **en vez del bloque A**: `Sepia ink sketch on aged parchment, quick confident pen lines with light watercolor wash in warm browns and one accent color, like a traveler's field notebook. No text, no letters, no labels.`

| # | Archivo | Prompt |
|---|---|---|
| A-D01 | `diario_boca.png` | `The dungeon entrance in a hillside: a stone archway, a cracked stone slab, two torches.` |
| A-D02 | `diario_estatua.png` | `The statue of ten robed travelers in a circle holding up a lantern, on a fountain plinth.` |
| A-D03 | `diario_lago.png` | `The lake with a pier and an island with a willow tree.` |
| A-D04 | `diario_esqueleto.png` | `A cartoonish friendly-looking skeleton warrior with a rusty sword, full body.` |
| A-D05 | `diario_murcielago.png` | `A small round bat flying, wings open.` |
| A-D06 | `diario_baba.png` | `A round blob slime with two dot eyes, bouncing.` |
| A-D07 | `diario_capitan.png` | `A big skeleton captain with a round shield and a feathered helmet, full body.` |
| A-D08 | `diario_peces.png` | `A page of small sketches of five different freshwater fish.` |

### 5.2 Cartas y papeles
Fondos en blanco: el texto lo pone el juego, traducido.

| # | Archivo | Tamaño | Prompt (estilo de 5.1, sin tinta de dibujo) |
|---|---|---|---|
| A-L01 | `carta_papel.png` | 1440×1080 | `A blank sheet of aged cream letter paper, slightly wrinkled, soft worn edges, seen straight from above, filling the frame. No writing.` |
| A-L02 | `carta_sobre.png` | 960×720 | `A closed old paper envelope with a red wax seal, seen from above, centered on flat magenta #FF00FF background.` (verde si el lacre sale rosado) |
| A-L03 | `tablero_nota.png` | 720×540 | `A small blank paper notice pinned with one iron nail, a torn corner, seen from above, on flat magenta #FF00FF background. No writing.` |

### 5.3 Cuadros dentro de las casas
Dos piezas por cuadro: el **cuadro chico en la pared** (pixel art, bloque B) y, si se toca, el **cuadro grande** (bloque A).

- Chico: lógico 32×24 con su marco · entrega 512×384 (N = 16) · fondo magenta.
- Grande: 1440×1080 · imagen entera (el marco lo dibuja el juego).
- Prompt del chico: el mismo tema más `small framed painting hanging on a wall, wooden frame, 32x24 logical pixels`.

| # | Archivos | Dónde | Prompt del grande (después del bloque A) |
|---|---|---|---|
| A-P01 | `cuadro_fundacion` (`_chico`, `_grande`) | posada El Farol | `An old naive folk painting of travelers founding a village: ten small robed figures standing in a ring around a bright light on a hill, the first houses being built below. Faded colors, cracked old varnish.` **Easter egg:** pedí también `one more tiny figure outside the ring, with its back turned, almost hidden`. Que no se note a primera vista. |
| A-P02 | `cuadro_marta` | casa de Elías | `An old painted portrait of a kind elderly woman with grey hair in a bun, gentle smile, holding a bunch of wildflowers, soft warm background.` |
| A-P03 | `cuadro_lago` | posada o casa de Ramiro | `A small landscape painting of a calm lake at sunset with a pier and a willow on an island.` |
| A-P04 | `cuadro_hierbas` | tienda de Rosa | `A still life painting of dried herbs, glass jars and a mortar and pestle on a wooden table.` |
| A-P05 | `cuadro_espada` | herrería | `A pinned workshop sketch of a sword design, drawn with charcoal on brown paper, measurement lines without numbers.` |
| A-P06 | `cuadro_mapa` | casa de Simón | `A hand-drawn old map of a valley: a village, a lake with an island, a forest with a waterfall, a hill with a cave, farm fields. Only drawings and dotted paths, no text, no letters, no compass rose.` |
| A-P07 | `cuadro_estrellas` | casa de Elías | `An old star chart on parchment with constellations drawn as connected dots and thin lines, a crescent moon, no text, no letters.` |

---

## 6. Tiendas (Play Store, Steam, itch.io)

Las medidas cambian: **verificalas en la documentación de cada tienda** el día que subas. Estas son las vigentes a fines de 2026 según lo conocido.

**Capturas de pantalla:** en las tres tiendas tienen que ser **del juego real** (Steam lo exige; Google Play prohíbe capturas engañosas). Nada de IA. Se sacan con `tools/screenshot.gd` y el recorrido.

### 6.1 Arte clave
Todo sale de **dos imágenes maestras**, para que las tiendas se vean iguales. Se recortan para cada medida.

| # | Archivo | Tamaño | Prompt (después del bloque A) |
|---|---|---|---|
| A-K01 | `arte_clave_horizontal.png` | lo más grande que dé Gemini en 16:9 (y escalar a 3840×2160) | `Key art for a cozy fantasy adventure game. At the center a young adventurer seen from behind, small in the frame, hooded travel cloak, holding a torch, standing at the top of stone steps that go down into a warm glowing dungeon archway in a hillside. Behind and below, a cozy village at dusk with warm windows, a lake reflecting the sky, an ancient forest. Big starry lavender and peach sky. Leave the upper third simple for a logo. Inviting, adventurous, hopeful.` |
| A-K02 | `arte_clave_vertical.png` | 2:3 (escalar a 1200×1800) | El mismo prompt con `vertical 2:3 composition, the adventurer in the lower third, the logo space at the top`. Generala **editando** A-K01 si podés, para que sea la misma escena. |

**El aventurero:** siempre de espaldas, con capucha, sin cara ni cuerpo definido (lo elige el jugador). Que sea IA lo cubre la decisión del README §5; la regla de "protagonista solo CC0/OGA-BY" habla de los sprites del juego. Si preferís no arriesgar, sacalo del prompt y dejá la escena sola.

### 6.2 Recortes

| # | Archivo | Tamaño | De | Nota |
|---|---|---|---|---|
| A-S01 | `play_icono.png` | 512×512 | aparte | Ícono de la app. Prompt: bloque B, N = 16, `app icon, a burning torch in front of a dark stone archway, bold simple shapes, readable at small size, flat warm amber background` (sin croma: fondo pleno de color). Google redondea las esquinas solo. |
| A-S02 | `play_icono_frente.png` / `play_icono_fondo.png` | 432×432 c/u | A-S01 | Ícono adaptable de Android: frente (antorcha y arco, sobre magenta, todo lo importante dentro del círculo central de 264 px) y fondo (color pleno). |
| A-S03 | `play_destacada.png` | 1024×500 | K01 | Sin texto importante en los bordes. |
| A-S10 | `steam_cabecera.png` | 920×430 | K01 | Header capsule. **Steam pide el nombre del juego en las cápsulas**: se deja lugar y se suma el logo cuando haya nombre. |
| A-S11 | `steam_chica.png` | 462×174 | K01 | Small capsule: casi solo el logo; el fondo, simple. |
| A-S12 | `steam_principal.png` | 1232×706 | K01 | Main capsule. |
| A-S13 | `steam_vertical.png` | 748×896 | K02 | Vertical capsule. |
| A-S14 | `steam_biblioteca.png` | 600×900 | K02 | Library capsule. |
| A-S15 | `steam_heroe.png` | 3840×1240 | K01 | Library hero: **sin texto ni logo**, lo importante en el centro. |
| A-S16 | `steam_logo.png` | 1280×720 | aparte | Library logo con transparencia: se hace con el logo final, no con IA. |
| A-S17 | `steam_fondo.png` | 1438×810 | K01 | Fondo de la página (opcional), muy suave. |
| A-S18 | `steam_comunidad.png` | 184×184 | A-S01 | Ícono de la comunidad. |
| A-S20 | `itch_portada.png` | 630×500 | K01 | Cover image de itch.io. |
| A-S21 | `itch_banner.png` | 960×300 | K01 | Banner de la página (opcional). |

### 6.3 Logo
Espera el **nombre final** del juego. Recomendación: hacerlo a mano con letra pixel (como la Pixel Operator del juego, a 2× o 3×) y no con IA: Gemini escribe mal y el logo tiene que tener derecho de autor claro.
