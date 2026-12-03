# Cinemática de la leyenda

**Hoy** el prólogo son cinco ilustraciones fijas (`assets/prologo/prologo_01..05.jpg`, Gemini) con un zoom lento (×1,07), fundidos, el texto `PROLOGUE_1..5` y la voz de Piper (`data/prologo.json`). Se entiende, pero no se mueve.

**Lo nuevo:** una mini cinemática de unos 80 segundos. Cada plano se arma con **capas separadas** (fondo, medio, personajes, primer plano y efectos), y Godot les da movimiento: parallax, cámara, luces, partículas, humo y niebla. Las capas se piden a Gemini con fondo de croma; lo suave (niebla, humo, brillos, chispas) lo hace Godot.

**Reglas de historia** (vienen de [historia.md](../diseno/historia.md), que es interno):
- Se mantienen los **easter eggs**: en el plano de los viajeros caminan **11 figuras** aunque la voz diga diez (la undécima es Amparo, la que nadie contó), y en el sellado hay **diez en ronda y una figura chica afuera, de espaldas**, como en el mural de la cascada.
- **No se revela el giro.** En la cinemática no aparecen personajes de la aldea de hoy, objetos de la historia (brújula, libros, llaves) ni ninguna figura cerca de la piedra cuando se parte. El Devorador no se muestra: es oscuridad que se come la luz.
- El protagonista no aparece.

---

## 1. Dos formas de usarla

| | A. Prólogo nuevo (recomendado) | B. Escena de Elías frente a la estatua |
|---|---|---|
| Qué es | Reemplaza al prólogo actual: se ve al empezar una partida nueva. | Una escena en el juego: Elías cuenta la leyenda en la plaza, de noche, y la cámara "entra" a las ilustraciones. |
| Narrador | Elías en off (no se lo ve) | Elías en el juego, con su muñeco, y después en off |
| Ventaja | Una sola pieza, se puede saltear, la ve todo el mundo. | Más integrada a la historia; hace querer a Elías. |
| Costo | El de este documento. | El de este documento más armar la escena en la plaza (cámara, NPCs, transición de entrada y salida). |

Las capas sirven para las dos. Se puede hacer A ahora y B más adelante (por ejemplo, para el festival), reusando los planos 1 a 5.

---

## 2. Guion plano por plano

Total ≈ 80 s. Los tiempos son de pantalla; la música M02 (`mus_leyenda.ogg`, [musica.md](musica.md)) se corta y ajusta a estos tiempos en la integración.

| Plano | Dura | Qué se ve | Voz (es) | Subtítulo (clave) | Música | Efectos |
|---|---|---|---|---|---|---|
| 1. La ciudad | 9 s | Una ciudad antigua de torres y cúpulas al atardecer. Las luces de las ventanas se apagan de a una, de lejos hacia cerca, hasta que solo queda el cielo. | "Hace trescientos años, una ciudad se quedó sin luz." | `LEYENDA_1` | intro: arpa sola | viento suave; un "fuuf" grave por cada grupo de luces que se apaga |
| 2. Los viajeros | 10 s | Un camino entre colinas de noche, bajo las estrellas. Una fila de **11** viajeros con faroles cruza de izquierda a derecha. La última figura, más chica, va un poco atrás. | "Diez viajeros escaparon de la oscuridad, con lo poco que pudieron llevar." | `LEYENDA_2` | entra el cello | pasos en tierra lejanos, grillos, faroles que se mecen |
| 3. Lo que se come la luz | 9 s | Una colina sola. Desde la tierra sube una mancha oscura que absorbe la luz de los faroles: las llamas se inclinan hacia ella y se achican. Nunca tiene forma. | "Lo encontraron bajo una colina: algo que se come la luz." | `LEYENDA_3` | cuerdas graves, tensión | zumbido grave que crece; las llamas chisporrotean |
| 4. El sellado | 12 s | Diez viajeros en ronda alrededor de la colina levantan sus faroles; las diez luces se unen en una sola, blanca y dorada, que empuja a la oscuridad bajo tierra. Una gran piedra cae y tapa la entrada. **Fuera de la ronda, una figura chica, de espaldas.** | "Diez luces juntas lo empujaron hacia abajo, y lo encerraron." | `LEYENDA_4` | clímax: tema de los Diez, timbal | golpe grave al caer la piedra, sacudida, polvo |
| 5. La aldea | 11 s | Sobre la colina sellada, en el valle, la aldea crece: primero tres casas, después más, un pozo, la plaza, la estatua. Pasan estaciones (verde, dorado, nieve, verde). | "Encima fundaron una aldea, y prometieron que nadie lo dejaría salir." | `LEYENDA_5` | tema de los Diez en mayor, cálido | martillos, gallinas, campana lejana |
| 6. El tiempo | 9 s | La estatua de los Diez en la plaza, con musgo. Pasan chicos corriendo, una paloma se posa. Atardecer. | "Pasaron los años. La gente empezó a decir que el mal iba a volver…" | `LEYENDA_6` | baja, arpa y flauta | risas de chicos lejos, aleteo |
| 7. La promesa | 8 s | Cielo de noche lleno de estrellas sobre la colina. Una estrella brilla un poco más. | "…y que cuando se rompiera el primer sello, iba a nacer alguien que salvaría al mundo." | `LEYENDA_7` | coro sin palabras muy suave | brillo agudo, muy bajo |
| 8. La noche sin luz | 12 s | La aldea de noche, faroles y ventanas prendidos. De golpe, se apagan todos a la vez. Silencio. Sobre la colina, la piedra se parte con una grieta (no hay nadie cerca). Pausa en la oscuridad (lavanda muy oscura, nunca negro). Al final, **una sola ventana** se vuelve a prender, cálida. | "Hace diecisiete años, hubo una noche sin luz." | `LEYENDA_8` | silencio total al apagarse; al prenderse la ventana, el acorde final en mayor | todas las luces "fuuf" a la vez; crujido de piedra; silencio; al final, una vela que se enciende |
| Cierre | 3 s | Fundido de la ventana a la pantalla de título. | — | — | cola del acorde | — |

**Por qué la ventana del final:** se conecta con la frase de la promesa sin decir nada más. No se agrega llanto de bebé ni nada que explique.

---

## 3. Capas por plano

**Para todas:**
- **Tamaño:** 1920×1080 (el máximo para imágenes grandes del proyecto). Para el parallax, Godot agranda cada capa un poco (hasta 1,12×), así que **lo importante va dentro del 85% central** de cada capa.
- **Bloque A** de la guía al principio de cada prompt.
- **Fondo** (la capa de atrás): imagen entera, sin croma.
- **Las demás:** sobre `flat solid magenta #FF00FF background, the subject has clean defined edges, no glow, no soft shadow on the background`. Si la capa tiene rosas o violetas (el cielo del atardecer, las luces del sellado), **verde `#00FF00`**.
- **Mismo encuadre en todas las capas de un plano:** generá primero el fondo y pedí las otras **editándolo** o subiéndolo como referencia (`Use the attached image as layout reference, same perspective and scale`).
- Nombres: `leyenda_<plano>_<capa>.png`, con capa = `fondo`, `medio`, `personajes`, `frente`, `fx`.
- **No pintar:** niebla, humo, rayos de luz, halos, chispas ni partículas (eso lo hace Godot, ver §4).

### Plano 1, La ciudad
| Capa | Prompt (después del bloque A) |
|---|---|
| `leyenda_1_fondo` | `A wide orange and lavender dusk sky over distant hills, soft clouds, the sun already set. Nothing else, no buildings.` |
| `leyenda_1_medio` | `Silhouette skyline of an ancient fantasy city of towers, domes and bridges, warm stone colors, hundreds of small glowing amber windows, seen from a distance, filling the lower two thirds.` (magenta) |
| `leyenda_1_medio_apagada` | Editando la anterior: `Same image, exactly the same, but every window is dark and unlit.` (magenta) — Godot funde de una a otra por zonas. |
| `leyenda_1_frente` | `Dark grassy hilltop edge and a few tall grass blades in the bottom corners, close to the viewer.` (magenta) |

### Plano 2, Los viajeros
| Capa | Prompt |
|---|---|
| `leyenda_2_fondo` | `Starry night sky, deep lavender blue, never black, a soft milky way, a crescent moon on the upper right.` |
| `leyenda_2_medio` | `Rolling hills at night with a winding dirt road from left to right, a few lonely trees, moonlit edges, lavender blue tones.` (magenta, cielo vacío) |
| `leyenda_2_personajes` | `A line of exactly eleven small travelers in long hooded robes walking from left to right in single file, side view, each carrying a glowing oil lantern on a stick or a bundle on the back, simple silhouettes with warm lantern light on their robes. The last traveler is a little smaller and walks a few steps behind the others.` (magenta) **Contá las figuras: tienen que ser 11.** Si Gemini no acierta, pedí las figuras sueltas (`one hooded traveler with a lantern, side view, walking right`, cinco variantes) y la fila se arma en Godot. |
| `leyenda_2_frente` | `Dark silhouettes of tall grass and a broken wooden fence post in the foreground, bottom edge.` (magenta) |

### Plano 3, Lo que se come la luz
| Capa | Prompt |
|---|---|
| `leyenda_3_fondo` | `Night sky, deep lavender blue with stars, a single lonely round hill in the center, dark grass, no trees.` |
| `leyenda_3_personajes` | `Ten small hooded travelers seen from behind standing in a loose group at the bottom of the image, holding up glowing oil lanterns towards a hill, and one smaller traveler standing a few steps further back, apart from the group.` (magenta) **10 + 1 atrás**, como en el plano 2. |
| `leyenda_3_fx` | No se pinta: la oscuridad es un shader (§4). |
| `leyenda_3_frente` | `Dark rocks and grass silhouettes at the bottom corners.` (magenta) |

### Plano 4, El sellado
| Capa | Prompt |
|---|---|
| `leyenda_4_fondo` | `Night sky with stars, deep lavender blue, a round grassy hill in the center with an opening in its side, seen from a slightly high angle.` |
| `leyenda_4_personajes` | `Exactly ten hooded travelers standing in a wide ring around the base of a hill, seen from a slightly high angle, all raising their lanterns high towards the center. Outside the ring, at the far lower right, one smaller hooded figure standing alone with its back turned to the ring.` (**verde**: las luces van a ser blancas y doradas) **Contá: 10 en ronda + 1 afuera.** |
| `leyenda_4_piedra` | `A huge flat ancient stone slab with carved simple circular patterns, front view, no letters.` (magenta) — Godot la baja y la "cierra". |
| `leyenda_4_frente` | `Dark grass silhouettes at the bottom edge.` (magenta) |

### Plano 5, La aldea
| Capa | Prompt |
|---|---|
| `leyenda_5_fondo` | `A green valley under a soft blue sky with white clouds, a calm lake on one side, a forest behind, and a big grassy hill with a sealed stone slab in its side.` |
| `leyenda_5_aldea_1` | `Three small timber houses and a well in the middle of the valley, seen from a distance, same perspective as the reference.` (magenta) |
| `leyenda_5_aldea_2` | `A small village of fifteen timber and stone houses, a square with a fountain, fields around, same perspective.` (magenta) |
| `leyenda_5_aldea_3` | `A cozy village of thirty houses, a square with a fountain and a statue, a windmill, an inn, a pier on the lake, same perspective.` (magenta) |
| `leyenda_5_fondo_otono` / `_invierno` | Editando el fondo: `Same image in autumn` / `Same image in winter with snow`. |

### Plano 6, El tiempo
| Capa | Prompt |
|---|---|
| `leyenda_6_fondo` | `A village square at sunset, timber houses, cobblestones, warm light.` |
| `leyenda_6_medio` | `An old mossy stone statue of ten robed travelers standing together in a circle holding up a single lantern, on a round fountain plinth, close-up from a low angle.` (magenta) |
| `leyenda_6_personajes` | `Two small village children running and laughing, side view, simple clothes.` (magenta) + `A grey dove with wings open, landing.` (magenta, aparte: `leyenda_6_paloma`) |

### Plano 7, La promesa
| Capa | Prompt |
|---|---|
| `leyenda_7_fondo` | `A vast starry night sky, deep lavender blue, the milky way, very peaceful, a dark hill silhouette at the very bottom.` |
| `leyenda_7_frente` | `A dark hill silhouette with a few tree silhouettes at the bottom edge.` (magenta) |
| (la estrella) | No se pinta: es un brillo de Godot. |

### Plano 8, La noche sin luz
| Capa | Prompt |
|---|---|
| `leyenda_8_fondo` | `Night sky over a village valley, deep lavender blue, stars, a big hill on the right side with a stone archway and a big stone slab.` |
| `leyenda_8_aldea_luz` | `A cozy village at night seen from a distance, every window and street lantern glowing warm amber.` (magenta) |
| `leyenda_8_aldea_oscura` | Editando la anterior: `Same image, exactly the same, but every light is out, all windows dark.` (magenta) |
| `leyenda_8_piedra_rota` | Editando la piedra del fondo: `The same stone slab split by a long jagged crack.` (magenta) — **sin ninguna figura cerca.** |
| `leyenda_8_ventana` | No se pinta: es la ventana de `aldea_luz` recortada (Godot muestra solo esa zona). |

---

## 4. Cómo se anima en Godot

Esto es para la integración (se pide después). Va acá para que las capas se generen pensando en eso.

- **Escena:** `game/ui/legend_cinematic.gd` reemplaza a `PrologueScreen`. Cada plano es un `Node2D` con un `Sprite2D` por capa; un `Camera2D` propio. Los tiempos, textos y voces van en `data/leyenda.json` (como hoy `data/prologo.json`), no en el código.
- **Parallax:** cada capa se mueve con la cámara a otra velocidad. Fondo 0,2; medio 0,5; personajes 0,8; frente 1,2 (más rápido que la cámara, da profundidad). Paneos lentos de 20–60 px por plano.
- **Cámara:** zoom suave de 1,0 a 1,06 (como hoy), y en el sellado un empujón hacia adelante y una sacudida con `GameCamera`.
- **Luces:** brillos aditivos (`CanvasItemMaterial` en modo *add*) con texturas de degradé; nada de `PointLight2D` (la regla de la mazmorra). Las ventanas se prenden y apagan con una máscara que se funde entre la capa "con luz" y "sin luz".
- **Partículas** (`GPUParticles2D`):
  - polvo en el sellado;
  - luciérnagas en el plano 2;
  - chispas de faroles;
  - hojas o nieve en el paso de las estaciones (plano 5);
  - estrellas que titilan (plano 7).
- **Niebla y oscuridad:** un shader de ruido que se desplaza (la niebla de los planos 2 y 3). La "oscuridad que se come la luz" es el mismo shader, oscuro y con borde que absorbe: las llamas de los faroles se inclinan hacia ella (el mismo truco de la llama inclinada del piso 1).
- **Sellado:** las diez luces se mueven hacia el centro con tween, se unen en un destello blanco y dorado (`_screen_flash`), la piedra baja con tween y rebote chico.
- **Aldea que crece:** fundido entre `aldea_1`, `aldea_2` y `aldea_3`, y entre los fondos de las estaciones.
- **Noche sin luz:** todo se apaga en un cuadro (sin fundido); 1 s de silencio total; la grieta aparece con un fundido de 0,3 s y una sacudida chica; la ventana se prende con un brillo que crece en 1,5 s.
- **Subtítulos:** abajo, `UiText.SIZE`, con contorno, sobre la franja oscura. Se puede saltear (tocar o tecla), como hoy.
- **Opciones:** "Reducir efectos" saca la sacudida y el destello.

---

## 5. Guion de la voz

**Narrador:** Don Elías, en off. Voz de hombre mayor, cálida, sin apuro, como contándole a un chico junto al fuego. Un poquito de ironía en algunas líneas, nunca solemne de más. Hoy es Piper (provisoria); se puede grabar con una persona o regenerar.

Pausas: `/` corta, `//` larga.

| Clave | Español | English | Tono | Dura aprox. |
|---|---|---|---|---|
| `LEYENDA_1` | Hace trescientos años, / una ciudad se quedó sin luz. | Three hundred years ago, / a city was left without light. | Arranque de cuento. Bajo, despacio, como quien empieza algo que contó mil veces. | 4,5 s |
| `LEYENDA_2` | Diez viajeros escaparon de la oscuridad, / con lo poco que pudieron llevar. | Ten travelers fled the darkness, / with what little they could carry. | Un poco de ternura en "lo poco". | 5 s |
| `LEYENDA_3` | Lo encontraron bajo una colina: // algo que se come la luz. | They found it beneath a hill: // something that eats the light. | Baja la voz en la segunda parte, casi un secreto. Sin dramatismo de película. | 5 s |
| `LEYENDA_4` | Diez luces juntas lo empujaron hacia abajo, / y lo encerraron. | Ten lights together pushed it down, / and sealed it away. | Firme, orgulloso. "Juntas" un poco remarcado. | 4,5 s |
| `LEYENDA_5` | Encima fundaron una aldea, / y prometieron que nadie lo dejaría salir. | Above it they founded a village, / and promised no one would ever let it out. | Cálido, el orgullo de un vecino por su pueblo. | 5,5 s |
| `LEYENDA_6` | Pasaron los años. // La gente empezó a decir que el mal iba a volver… | Years went by. // People began to say the evil would return… | Con ironía amable en "la gente empezó a decir": él lo cuenta, pero no es de asustarse. | 5,5 s |
| `LEYENDA_7` | …y que cuando se rompiera el primer sello, / iba a nacer alguien que salvaría al mundo. | …and that when the first seal broke, / someone would be born to save the world. | Más suave, casi una canción de cuna. | 6 s |
| `LEYENDA_8` | Hace diecisiete años, // hubo una noche sin luz. | Seventeen years ago, // there was a night without light. | Lento, la última palabra casi susurrada. Después, silencio. | 4,5 s |

Archivos: `entrantes/voz/es/leyenda_es_01.wav` … `_08`, y `entrantes/voz/en/leyenda_en_01.wav` … `_08`. Las claves `PROLOGUE_1..5` actuales quedan hasta que se integre la versión nueva.

**Si se graba con una persona:** tres tomas por línea, a 20–30 cm de un micrófono, en un cuarto con ropa o cortinas (sin eco). Si es TTS o IA, anotá la voz, el modelo y los parámetros en `registro.csv`; entra como PROVISORIA (README §5).
