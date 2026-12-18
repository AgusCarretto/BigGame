# Assets para el mundo, la zona 1 y la historia

Todo lo que piden [mundo.md](mundo.md), [mazmorra-zona1.md](mazmorra-zona1.md) e [historia.md](historia.md), con su estado. Regla del proyecto: CC0, OGA-BY, **COMERCIAL-VERIFICADA** (packs comprados o encargados con la licencia revisada en `docs/licencias/`), arte propio y fuentes SIL OFL (CLAUDE.md).

❓ = algo que quiero que confirmes.

## Leyenda

| Marca | Quiere decir |
|---|---|
| **EN JUEGO** | ya está importado y se usa |
| **EXISTE** | hay una pieza CC0 u OGA-BY; se agrega a `data/art/seleccion.json` |
| **VERIFICAR** | existe, pero falta confirmar la licencia archivo por archivo o que encaje con el estilo |
| **CÓDIGO** | se dibuja con las herramientas de `tools/arte/` (arte propio) |
| **COMPRAR** | buscar un pack con licencia comercial; entra como COMERCIAL-VERIFICADA si la licencia permite juegos comerciales, Play Store y productos hechos con IA (`docs/licencias/README.md`) |
| **ENCARGAR** | pagarle a un artista con cesión de derechos; el contrato va en `docs/licencias/` como un pack COMERCIAL-VERIFICADA |

## Fuentes

- **LR** = LPC Revised de ElizaWy, https://github.com/ElizaWy/LPC (commit `f07f7f5`). Se usa como OGA-BY; la licencia de cada archivo está en el `Credits.txt` de su carpeta y la revisa `tools/arte/revised.js`. Las rutas de abajo son las del repo: revisé que existan, no su licencia.
- **GEN** = generador LPC, https://github.com/LiberatedPixelCup/Universal-LPC-Spritesheet-Character-Generator. Solo piezas CC0 u OGA-BY, que `importar.js` ya filtra.
- **EVERT** = murciélago de Evert, OGA-BY (https://opengameart.org/content/lpc-bat-combinedextended).
- **KENNEY** = https://kenney.nl/assets, todo CC0 (sonido e interfaz). El juego ya usa sonidos de Kenney.
- **Bloqueadas** (no CC0/OGA-BY): LPC Tile Atlas, LPC Monsters, Items and game effects y el zip de Dungeon Elements. Lo que el inventario viejo marcaba como "Sí" desde esos packs ya no cuenta.

---

## 1. La región (mundo.md)

### Terreno y naturaleza

| Pieza | Estado | Fuente o cómo |
|---|---|---|
| Pasto, tierra, caminos | EN JUEGO | LR `Terrain/terrain_summer.png` |
| Orillas y agua del lago y el arroyo | VERIFICAR | LR `terrain_summer.png` (revisar que traiga bordes de agua); si no, CÓDIGO sobre la tierra |
| Reflejos, ondas y salpicaduras | EXISTE | LR `FX/Water Reflections.png`, `FX/WaterRipple.png`, `FX/Splash.png` |
| Cascada | EXISTE | LR `Terrain/Waterfall.png` |
| Acantilados del borde y la boca de la mazmorra | EXISTE | LR `Terrain/cliff_summer.png`, `Terrain/Rocks, Cliffs.png` |
| Árboles, arbustos, plantas | EN JUEGO | LR `trees_summer.png`, `plants_summer.png` |
| Flores, flores silvestres, hongos | EN JUEGO | LR `flowers.png`, `wildflowers_summer.png`, `mushrooms.png` |
| Piedras | EN JUEGO | LR `Terrain/Rocks, Grasslands.png` |
| Tierra arada (huerta) | EXISTE | LR `Terrain/tilled_soil.png` |
| Cultivos (zapallo, col, maíz, trigo, lino) | VERIFICAR | LR `Small Items/Food/Vegetables A–C.png` y `Grains, Grasses.png` sirven de icono; las plantas en la tierra, CÓDIGO |
| Juncos, nenúfares, flor de luna | CÓDIGO | 2–3 cuadros de vaivén; la flor de luna con brillo |
| Troncos caídos, raíz del árbol hueco | CÓDIGO | sobre colores de `trees_summer` |
| Piedras rúnicas | CÓDIGO | piedra de LR + símbolo y brillo propios |
| Sombra de copas que se mueve | CÓDIGO | shader sobre una textura de ruido |

### Edificios

| Pieza | Estado | Fuente o cómo |
|---|---|---|
| Casas de ladrillo y madera, techos, chimeneas | EN JUEGO | LR `Structure/Structures/*`, `Roofing/*`, `Walls/*` |
| Paredes laterales en 3/4 (profundidad) | CÓDIGO | recortes de las paredes de LR, oscurecidos |
| Ventanas que se encienden de noche | EN JUEGO | LR `Windows/Stone Windows A - Emission.png`; también `Ornamental Windows A/B - Emission` |
| Toldo de la tienda | EN JUEGO | LR `Windows/Window Awnings A.png` |
| Cartel colgante (frasco, yunque, farol) | EN JUEGO | LR `Signs/Sign Backgrounds A.png` + `Sign Icons A.png` (revisar si hay icono de frasco; si no, CÓDIGO) |
| Frascos de colores con brillo | CÓDIGO | a partir de `assets/propio/pocion.png` |
| Fragua, fuelle, yunque, carbón, piedra de afilar | EN JUEGO | LR `Furniture/Smithing/*` (también `Furnace A`, `Smelter`) |
| Alero sobre postes (fragua afuera) | CÓDIGO | techo de LR recortado + postes |
| Humo, chispas, vapor, brasas | CÓDIGO | partículas con texturas propias de 2–4 px |
| Posada: mesas, banquetas, barriles, chimenea | EN JUEGO | LR `Table, Rough Wood`, `Bar Stools`, `Barrel`, `Fireplace` |
| Farol grande de la posada | CÓDIGO | dibujarlo al doble tomando de modelo LR `Furniture/Lighting, Outdoors.png` (escalarlo rompería el píxel) |
| Carpintería y aserradero | EXISTE | LR `Sawhorse.png`, `Workbench, Carpentry.png`, `Lumber.png`, `Sawdust.png`, `Tools, Carpentry.png` |
| Telar de Clara | EXISTE | LR `Sewing & Weaving/Loom.png`, `Spinning Wheel.png` |
| Tendedero con ropa que flamea | CÓDIGO | soga + rectángulos de tela con vaivén |
| Muelle de madera | EXISTE | armado con LR `Bridges/Wood Bridge A - No Rails.png` + pilotes CÓDIGO |
| Bote | CÓDIGO | 1 sprite quieto + balanceo |
| Cabaña sobre pilotes, redes | CÓDIGO | casa de LR + pilotes y redes propias |
| Puente colgante roto (salida X) | EXISTE | LR `Bridges/Rope Bridge A - Rails.png` + roto CÓDIGO |
| Pozo de la plaza | CÓDIGO | anillo de piedra con techito |
| Fuente de la plaza | EN JUEGO | LR `Misc/Fountain A.png` |
| Altar de los Diez | HECHO (R3.12c) | `tools/arte/altar.js`: retablo con los diez sellos, velas, ofrendas, flores, losas, faroles y letrero |
| Lápidas | CÓDIGO | 3 variantes |
| Telescopio de Elías | CÓDIGO | |
| Molino (quieto, le falta una pieza) | COMPRAR o CÓDIGO | no hay en LR; es grande y llamativo |
| Colmenas | CÓDIGO | |
| Tablero de pedidos | CÓDIGO | madera de LR + papelitos |

### Fauna

| Pieza | Estado | Fuente o cómo |
|---|---|---|
| Gallinas, perro, gato, patos, ardillas, pájaros, ciervo | VERIFICAR / COMPRAR | los animales LPC de OpenGameArt suelen ser CC-BY-SA o GPL. Buscar CC0/OGA-BY; si no hay, COMPRAR un pack de animales en estilo LPC de 32 px (es lo más probable de encontrar), y si tampoco, los chicos por CÓDIGO y los grandes, ENCARGAR |
| Peces que saltan, mariposas, libélulas, luciérnagas | CÓDIGO | 2–4 cuadros o partículas |

## 2. NPCs (mundo.md §4)

| Pieza | Estado | Fuente o cómo |
|---|---|---|
| Los 12 NPCs (cuerpo, ropa, pelo) | EN JUEGO / EXISTE | GEN, como los actuales; faltan Ramiro, Fermín, Marga y Simón (ver abajo) |
| Simón | EXISTE | GEN; tiene que ser lindo y amable a la vista: ropa clara, bolso de mapas. Nada de capucha ni colores oscuros |
| Animaciones de trabajo: martillar, regar, barrer, pescar, leer, tejer, cortar leña | VERIFICAR | el GEN tiene `slash`, `thrust`, `spellcast` y `sit`. Martillar y cortar = `slash` con herramienta; regar y barrer = `thrust`; leer y tejer = `sit` + objeto en las manos (CÓDIGO) |
| Herramientas en la mano: martillo, regadera, escoba, hacha, caña, libro | VERIFICAR / CÓDIGO | buscar en el GEN (filtrar CC0/OGA-BY) ❓; lo que falte, CÓDIGO como capa del paper doll |
| Retratos de diálogo | EN JUEGO | recorte del paper doll (`DialogBox`) |

## 3. Día y noche (mundo.md §8)

| Pieza | Estado | Fuente o cómo |
|---|---|---|
| Colores por hora | CÓDIGO | `CanvasModulate` + `data/dia.json` |
| Luces de faroles, ventanas y fragua | EN JUEGO | `PointLight2D` y texturas con emisión |
| Luciérnagas, estrellas en el agua | CÓDIGO | partículas |
| Hongos que brillan de noche | CÓDIGO | capa de emisión sobre LR `mushrooms.png` |

## 4. Pesca (mundo.md §9)

| Pieza | Estado | Fuente o cómo |
|---|---|---|
| Caña en la mano (3 cañas) y línea | CÓDIGO | capa del paper doll + `Line2D` |
| Animación de lanzar | VERIFICAR | `thrust` o `slash` del GEN + la caña ❓ |
| Corcho, "!", barra de fuerza, arco de tensión | CÓDIGO | |
| 12 peces (icono y salto) | CÓDIGO | 3 formas × 4 colores; LR `Small Items/Food/Seafood A.png` puede servir de referencia o de icono (VERIFICAR) |
| El Viejo Bigotes (más grande) | CÓDIGO | |
| Registro de pesca | CÓDIGO | `UiKit` |

## 5. Misiones e interfaz (mundo.md §10, mazmorra §4–5)

| Pieza | Estado | Fuente o cómo |
|---|---|---|
| "!" sobre los NPCs, diario, marcas en el mapa | CÓDIGO | con `simbolos.fnt` y `UiKit` |
| Mapa de la región y de la mazmorra | CÓDIGO | dibujado en tiempo real desde los datos de las salas |
| Pergamino de regreso (ícono) | EN JUEGO (CÓDIGO) | `assets/propio/pergamino.png` (M4) |
| Iconos: llave chica, llave grande, mapa, brújula, bomba, caña | CÓDIGO | el pack de iconos está bloqueado; la bomba ya tiene borrador (`_previews/borrador-objetos.png`) |
| Bufanda, corona, martillo (cosméticos) | VERIFICAR / CÓDIGO | buscar en el GEN; la corona es CÓDIGO (la del GEN es CC-BY-SA) |

## 6. Mazmorra (mazmorra-zona1.md)

### Escenario

| Pieza | Estado | Fuente o cómo |
|---|---|---|
| Piso, paredes y topes de cueva | EN JUEGO | receta `mazmorra.json` (LR `Gritty Dirt`, `Subfloor`, `Jagged Stone Walls`) |
| Columnas, barriles, cajas, huesos, antorchas | EN JUEGO | LR `Stone Pillar A`, `Barrel`, `Crate`, `Skeletons A`, `Lighting, Wall` |
| Variantes por piso: rieles y vigas (3), nichos y velas (4), piedra tallada (5) | CÓDIGO / EXISTE | rieles, vigas, nichos y tallas por CÓDIGO; velas de LR `Lighting, Table.png` (VERIFICAR) |
| Piso 2: hongos del piso que brillan | EN JUEGO + CÓDIGO | LR `mushrooms.png` + resplandor aditivo (`"brillo"` en la receta; M5.1) |
| Piso 2: hongos de repisa en la pared (luz, en vez de antorchas) | EN JUEGO (CÓDIGO) | `assets/propio/hongos_pared.png` (`tools/arte/gruta.js`; M5.1). Provisorio digno: tres cuadros que laten; mejora posible: más especies y gotas que caen |
| Piso 2: estalagmitas (en vez de columnas) | EN JUEGO (CÓDIGO) | `assets/propio/estalagmitas.png`, tres variantes (`tools/arte/gruta.js`; M5.1) |
| Piso 2: placa de baba, nido de babas, polvo del muro falso, onda de la caída | EN JUEGO (CÓDIGO) | `PressurePlate.slime_only`, `RoomPuzzle.SlimeNest`, `DungeonFloor._dust_hint`, `DungeonFx.shockwave` (M5.1) |
| Piso 2: charcos de baba que reflejan la luz de los hongos | CÓDIGO | hoy son manchas claras de `suciedad:charco`; falta el reflejo animado (como el charco del eco) |
| Rejas | EXISTE | LR `Misc/Prison A.png`, `Doors/32x48px Doors/Barred Prison Door A.png` |
| Puerta de madera con candado | EN JUEGO + CÓDIGO | `assets/propio/puerta.png` + candado propio |
| Puerta grande con emblema | EXISTE + CÓDIGO | LR `Doors/64x64px Arched Doors/Arched Double Doors A.png` + emblema y candado grande propios |
| Arco de puerta abierta | EXISTE | LR `Arched Doorway A.png` |
| Cofre chico | EN JUEGO | LR `Chest.png` y `assets/propio/cofre.png` |
| Cofre grande con brillo | CÓDIGO | versión grande de `cofre.png` |
| Palancas (2 estados, colores) | CÓDIGO | |
| Placas de presión | CÓDIGO | |
| Bloques empujables (liviano y pesado) | EXISTE / CÓDIGO | LR `Stone Slab.png` o `Crate.png` como base ❓ |
| Brasero encendido | EXISTE | LR `Small Items/Fire, Camp.png` sobre una base de piedra (CÓDIGO) |
| Espada en llamas | CÓDIGO | partículas sobre la estela actual |
| Cristales giratorios, ojo de piedra, rayo y puentes de luz | CÓDIGO | `Line2D` aditivo |
| Pared agrietada y muro falso | CÓDIGO | grieta sobre la pared; polvo con partículas |
| Barril explosivo | CÓDIGO | LR `Barrel.png` recoloreado + marca |
| Pozo con poste | CÓDIGO | borde sobre el piso de la cueva |
| Agua honda y pasillo de oscuridad total | CÓDIGO | |
| Fuente que cura, altar de bendición | EXISTE + CÓDIGO | LR `Platforms/Dias with Steps A.png` para el altar; la fuente, `Fountain A` reducida a mano (CÓDIGO) |
| Portal | CÓDIGO | ya existe uno en `exits.gd` |
| Portal del pergamino (anillo de runas, grieta de luz, cierre) | EN JUEGO (CÓDIGO) | `game/fx/return_portal.gd` (M4) |
| Escalera | EN JUEGO | `assets/propio/escalera.png` |
| Escalera de subida (hueco con arco en la pared, luz de afuera) | EN JUEGO (CÓDIGO) | `assets/propio/escalera_subida.png` (M4) |
| Cofre de guardado de la plaza | EN JUEGO (CÓDIGO) | `assets/propio/casa.png`, piezas `cofre` y `cofre_abierto` (R3.12b): el mismo de la casa, con tapa que se abre |
| Altar de bendiciones | EN JUEGO (CÓDIGO) | `assets/propio/altar.png` + luz y motas por código (M4.5) |
| Charco y hongos del eco | EN JUEGO (CÓDIGO) | `game/dungeon/eco_egg.gd` (M4.5) |
| Piedra de la boca (partida) y dibujos de los Diez | CÓDIGO | |
| Easter eggs: nota, leche, firma, caja de música | CÓDIGO | la caja de música, EN JUEGO (eco, M4.5); falta el esqueleto de la nota con la botella de leche (piso 2): esqueleto sentado, nota y botella |

### Personaje (M4)

| Pieza | Estado | Fuente o cómo |
|---|---|---|
| Animación de leer el pergamino (brazos en alto) | EN JUEGO | `spellcast` del generador: todas las capas del protagonista con opción OGA-BY 3.0 (sombra CC0); la espada no la tiene (M4.5) |
| Escudo del Capitán | EN JUEGO (CÓDIGO) | `assets/propio/escudo_capitan.png` (M4.5) |
| Coraza del Capitán (ícono) | EN JUEGO (CÓDIGO) | `assets/propio/icono_coraza_capitan.png` (M4.5) |
| Hoja de la Reina (ícono) | EN JUEGO (CÓDIGO) | `assets/propio/icono_hoja_reina.png` (`tools/arte/gruta.js`; M5.1). El arma en la mano usa la espada del jugador con tinte verde (`"tinte"`) |
| Farol (pasillos oscuros) | CÓDIGO | todavía no existe; el pasillo oscuro del piso 2 quedó para cuando esté (M5.1) |

### Enemigos y jefe

| Pieza | Estado | Fuente o cómo |
|---|---|---|
| Baba | EN JUEGO | propia (`tools/arte/baba.js`) |
| Murciélago | EN JUEGO | EVERT |
| Esqueleto | EN JUEGO | GEN |
| Escudo del esqueleto | VERIFICAR | escudos del GEN, filtrar por licencia (varios son CC-BY-SA) ❓ |
| Esqueleto arquero (arco y flecha) | EN JUEGO | GEN: arco normal (OGA-BY 3.0+; el recurvo y el largo son CC-BY-SA y no se usan) con la animación `shoot` (M5.3). La flecha, la línea de aviso y la flecha partida, CÓDIGO |
| Gusano de roca | EN JUEGO (CÓDIGO) | `assets/propio/gusano.png` (`tools/arte/minas.js`, M5.2): salir, quieto, morder, muerte. Montículo con surco, grietas de aviso y piedras por código. Falta: un material propio (vetas, brillo) y sonido de excavar |
| Capitanes gemelos (élite del piso 4) | EN JUEGO (CÓDIGO) | los sprites del Capitán; el rombo rojo del turno, por código (M5.3) |
| Élites (Capitán Esqueleto, Gusano grande) | EN JUEGO (CÓDIGO) | el Capitán: sprites del esqueleto + escudo y aura. El Gusano de Roca: `gusano_grande.png`, dibujado al doble con cristales en el lomo (M5.2); remate en lajas y cristales (`RockBurst`) |
| Baba coronada | EN JUEGO (CÓDIGO) | la hoja de la baba + corona dibujada por código (M5.2) |
| Baba Reina | EN JUEGO (CÓDIGO) | `assets/propio/baba_reina.png` (`tools/arte/baba.js --reina`, dibujada al doble y con corona; M5.1). Aura, aviso y remate (gotas y corona, `GooBurst`) por código |
| Babitas (las que suelta la Reina) | EN JUEGO | la hoja de la baba a 0,65 (escala no entera: provisorio). Mejora: una hoja propia de 20 px |
| La Encapuchada | EN JUEGO (CÓDIGO) | `assets/propio/encapuchada.png` (`tools/arte/osario.js`, M5.3): de espaldas (dos cuadros), se da vuelta y levanta la mano; luz del sello y jirones por código. Mejora para las zonas 2 y 3: una hoja propia con más cuadros (caminar, huir) |
| El Rey Esqueleto (corona, capa, escudo que se parte) | EN JUEGO + CÓDIGO | `SkeletonBoss` actual + corona y escudo propios |
| Huesos que vuela, piedras del techo, sombras de aviso | CÓDIGO | `hueso.png` ya existe |

### Piso 3, Las Minas (M5.2)

| Pieza | Estado | Fuente o cómo |
|---|---|---|
| Suelo de tierra, puntales, viga, faroles, vagonetas, vías (rectas, topes, curva, cruce), carretilla, pico, mineral | EN JUEGO (CÓDIGO) | `tools/arte/minas.js` → `suelo_mina.png`, `puntales.png`, `farol_pared.png`, `minas.png` |
| Rocas que se rompen y escombros | EN JUEGO (CÓDIGO) | `rocas.png` |
| Bomba (y su ícono en el botón) | EN JUEGO (CÓDIGO) | `bomba.png`, dos cuadros |
| Ícono de la Coraza de Cristal | EN JUEGO (CÓDIGO) | `icono_coraza_cristal.png` |
| Pared de mina | PROVISORIO | la piedra de las galerías teñida (`"tinte"`). Mejora: una pared de roca con vetas y entibado propio (pide redibujar las tres filas de la cara y los topes; no salió barata en el M5.3) |
| Vasijas que se rompen | EN JUEGO (CÓDIGO) | `assets/propio/vasijas.png` (`tools/arte/vasijas.js`, M5.3): redonda, ánfora, jarra y pedazos; en todos los pisos |
| Curva amplia de la vía | PROVISORIO | hoy, una curva de una celda (radio de media celda). Mejora: curva de 2 × 2 (pide otra forma de leer `"rieles"`; no salió barata en el M5.3) |
| Sonido de la mecha y de la roca que se parte | PROVISORIO | se usan el "boom" y los golpes que ya estaban |

### Piso 4, El Osario (M5.3)

| Pieza | Estado | Fuente o cómo |
|---|---|---|
| Nichos con huesos, vitral roto, velas, huesera, urna, lápida | EN JUEGO (CÓDIGO) | `tools/arte/osario.js` → `osario.png` |
| Candelabro de pared (tres velas, tres cuadros) | EN JUEGO (CÓDIGO) | `candelabro.png` |
| Haz de luz del vitral | EN JUEGO (CÓDIGO) | polígono aditivo (`DungeonFloor._build_window`) |
| Pozo de los deseos | EN JUEGO (CÓDIGO) | `pozo_deseos.png`; la onda del agua, por código |
| Ícono de la Hoja Gemela | EN JUEGO (CÓDIGO) | `icono_hoja_gemela.png` |
| Agua honda (aletas) | FALTA | el diseño la pide en el piso 4; necesita el objeto (aletas) y su arte. Quedó para cuando estén |
| Pasillo oscuro (farol) | FALTA | igual que en el piso 2: espera el farol |
| Piso propio del osario | PROVISORIO | las losas de las galerías con ambiente cálido. Mejora: losas con inscripciones y tumbas en el piso |
| Sonido del arco y de la flecha | PROVISORIO | se usan el silbido y el yunque que ya estaban |

### Piso 5, La Cámara del Juramento (M5.4a)

| Pieza | Estado | Fuente o cómo |
|---|---|---|
| Piso tallado con borde de oro | EN JUEGO | Tile C de LPC Revised (ElizaWy, OGA-BY), oscurecido con `"tinte"` en la receta |
| Estandarte, medallón, clave de las puertas, brasero de pie, alfombra, poste del gancho, mosaico del sol, rombos de oro, mochila de Simón y estela de la firma | EN JUEGO (CÓDIGO) | `tools/arte/camara.js` → `camara.png` |
| Brasero de pared (tres cuadros) | EN JUEGO (CÓDIGO) | `brasero_pared.png` |
| Candelabro de pie | EN JUEGO | LPC Revised (Lighting, OGA-BY), recorte `luz_pie` |
| Caballero del Juramento | EN JUEGO (CÓDIGO) | los sprites del Capitán a escala 1,5 + `escudo_juramento.png` y aura dorada. Mejora: una hoja propia con armadura |
| Ícono de la Coraza del Juramento | EN JUEGO (CÓDIGO) | `icono_coraza_juramento.png` |
| Música de la Cámara | EN JUEGO (CÓDIGO) | `musica_camara.wav` (`tools/arte/musica.js`): re menor, 50 bpm, graves y campanas |
| Pared propia de la Cámara | PROVISORIO | la piedra de las galerías teñida. Mejora: sillares tallados con friso de oro |
| Columnas propias | PROVISORIO | las de las galerías teñidas (`"color"`). Mejora: columnas con capitel dorado |
| Trono y tumbas de la Sala del Rey | FALTA | van con el Rey (M5.4b) |


| Pieza | Estado | Fuente o cómo |
|---|---|---|
| Prólogo (texto sobre negro) | CÓDIGO | solo letra, con fundidos |
| Brújula de Alma, nota de Simón, página arrancada, tablilla | CÓDIGO | iconos y una vista grande para leer |
| Escenas de los momentos lindos | CÓDIGO | con los personajes y emociones del GEN (ya hay caras `happy`, `sad`, `shock`) |
| Ilustraciones de la leyenda (3 o 4 cuadros) | ENCARGAR | opcional; si hay plata, primero el prólogo y el giro, donde más rinden |
| Guardianes de las zonas 2 a 10 | COMPRAR / ENCARGAR | no hay jefes grandes CC0/OGA-BY. Buscar packs de jefes en estilo LPC; lo que no exista, ENCARGAR. Los de las zonas 2 y 3 (lanzamiento) van primero |
| Simón como jefe (pelea antes del Devorador) | EN JUEGO + CÓDIGO | su paper doll del GEN con espada; la sombra que lo envuelve en la fase 3, CÓDIGO (shader) |
| El Devorador de Luz | CÓDIGO + ENCARGAR | la "ausencia de luz" puede ser shader; si tiene cuerpo, ENCARGAR |

## 8. Sonido y música

| Pieza | Estado | Fuente o cómo |
|---|---|---|
| Música de aldea y mazmorra | EN JUEGO | propia (`tools/arte/musica.js`) |
| Música de noche, lago, bosque, posada, jefe, giro | CÓDIGO / COMPRAR / ENCARGAR | se pueden generar como las actuales; para los jefes y el giro, COMPRAR un pack de música o ENCARGAR a un músico daría otro nivel |
| Caja de música (easter egg) | CÓDIGO | la melodía de la aldea en otro timbre |
| Agua, cascada, pájaros, grillos, ranas, viento | EXISTE | buscar en OpenGameArt filtrando por CC0; también KENNEY |
| Martillo, fragua, vapor, chapoteo, carrete | EXISTE | KENNEY (`Impact Sounds`, `RPG Audio`) |
| Palancas, placas, rejas, bloques, cerrojos, cofre, tintineo de la brújula | EXISTE | KENNEY (`Interface Sounds`, `RPG Audio`) |
| Explosión | EXISTE | KENNEY o OpenGameArt CC0 |
| Portal del pergamino (abrirse) | EN JUEGO (CÓDIGO) | `assets/propio/portal.wav`, sintetizado por `tools/arte/musica.js` (zumbido grave y arpegio que sube). Alcanza; uno grabado con más cuerpo (viento, cristal) daría otro nivel: EXISTE en KENNEY `Sci-Fi Sounds` o COMPRAR |
| Canalizar el pergamino | EN JUEGO (CÓDIGO) | `assets/propio/lectura.wav` (M4.5) |
| Pantalla de muerte | EN JUEGO (CÓDIGO) | `assets/propio/caer.wav`: acorde y latidos (M4.5) |
| Caja de música (eco) | EN JUEGO (CÓDIGO) | `assets/propio/musica_caja.wav` (M4.5) |

## 9. Resumen

**Ya alcanza con lo que hay** (LR + GEN + propio) para: la región entera salvo los animales, los 12 NPCs, la herrería, la tienda, la posada, el muelle, el día y la noche, toda la mazmorra de la zona 1 y su jefe.

**Por código, en orden de prioridad:**
1. Piezas de puzzle: palancas, placas, bloques, cristales y rayo, grietas, barril explosivo y brasero.
2. Iconos: llaves, mapa, brújula, bomba y caña.
3. Pesca: caña, corcho, 12 peces e interfaz.
4. Efectos: humo, chispas, vapor, luciérnagas, espada en llamas y sombra de copas.
5. Región: juncos, pozo, lápidas, altar de los Diez, tendedero, bote y secadero.
6. Enemigos nuevos: gusano de roca y élites.

**A verificar antes de dibujar nada:** bordes de agua en `terrain_summer`, herramientas, escudos, arcos y túnica con capucha en el GEN, y animales CC0/OGA-BY.

**A comprar o encargar** (todo como COMERCIAL-VERIFICADA):
- animales, si no aparecen libres;
- guardianes de las zonas 2 y 3;
- opcional: molino, ilustraciones de la leyenda y música de los jefes y del giro.

**Comprar y encargar (decidido el 2026-11-30):** se puede, con la categoría COMERCIAL-VERIFICADA. Antes de pagar un pack, leer la licencia y confirmar los tres permisos. Muchos packs de itch.io no dicen nada sobre la IA, y algunos la prohíben (Mana Seed, por ejemplo). Si no lo dice, se le pregunta al autor antes de comprar.
