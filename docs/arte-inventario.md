# Inventario de arte (LPC) y personaje por capas

Actualizado: 2026-11-27. Acompaña al [GDD](gdd-roguelite.md).

- [arte-licencias.csv](arte-licencias.csv): registro de cada pieza usada o prevista, con licencia, autores, fuente y prioridad de reemplazo.
- [arte-catalogo-lpc.md](arte-catalogo-lpc.md): catálogo completo del generador, pieza por pieza.

Las rutas `assets_src/` son locales y no se suben al repositorio. De dónde salió cada cosa y cómo reconstruirlas: [arte-fuentes.md](arte-fuentes.md).

## 0. Fuentes

| Fuente | Carpeta en `assets_src/lpc/` | Licencia | Cómo se verificó |
|---|---|---|---|
| Generador LPC (commit `86a3719ee`) | `generator/` | por archivo | `CREDITS.csv` y `sheet_definitions/`, archivo por archivo |
| LPC Tile Atlas | `tile-atlas/` | CC-BY-SA 3.0 / GPL 3.0 | `Attribution.txt` del zip |
| LPC Monsters | `monsters/` | CC-BY-SA 3.0+ / GPL 3.0+ | **Sin confirmar:** el zip no trae licencia (dato de búsqueda) |
| [LPC] Items and game effects | `items-effects/` | CC-BY-SA 3.0 / GPL | **Sin confirmar:** `credits.txt` trae autores, no licencia |
| [LPC] Dungeon Elements | `dungeon-elements/` | CC-BY 3.0 o 4.0; quizás OGA-BY 3.0 | **Sin confirmar:** `credit.txt` no la nombra y las fuentes difieren |

El responsable del proyecto indica que todos los packs son LPC (2026-11-27). "LPC" nombra el proyecto, no una licencia concreta, así que las tres siguen marcadas sin confirmar: OpenGameArt rechaza la lectura automática y hay que mirarlas a mano en el recuadro "License(s)" de cada página.

## 1. Reglas de licencia del proyecto

| Qué | Licencias aceptadas |
|---|---|
| Protagonistas, NPCs y cosméticos | **Solo CC0 y OGA-BY** |
| Monstruos y tiles | CC-BY-SA si no hay alternativa, registrada pieza por pieza |
| Nada | Solo GPL, ni piezas sin atribución |

**Riesgo aceptado:** CC-BY-SA y CC-BY tienen una cláusula anti-DRM cuya compatibilidad con tiendas que cifran las apps no está clara (lo advierte el README del generador). OGA-BY y CC0 no tienen ese problema. No es asesoramiento legal.

**Cuidados:**
- Pantalla de créditos con autores, licencia y enlace de cada imagen.
- Las modificaciones de arte CC-BY-SA (recolores, jefes agrandados, normal maps del tileset) se comparten bajo CC-BY-SA.
- CC-BY-SA y arte libre no se mezclan en un mismo PNG: así cada archivo se puede reemplazar solo.
- No encontré restricciones sobre productos hechos con IA (GDD §11) en el generador ni en los textos de los zips. En las páginas de OpenGameArt no lo pude revisar.

**Del generador:**
- De 657 piezas, **512 sirven para personajes** (todos sus archivos ofrecen CC0 u OGA-BY en los cuerpos hombre, mujer, adolescente y niño). La columna "Personajes" del catálogo lo marca.
- No encontré piezas acreditadas que sean solo GPL.
- Hay unos 3.200 PNG sin atribución (sobre todo `eyes/human/`): no se usan.
- `torso_clothes_longsleeve` tiene licencias distintas según el archivo: no usarla sin revisar.

### Qué reemplazar primero (si hiciera falta)

| Prioridad | Qué | Por qué | Reemplazo |
|---|---|---|---|
| **1** | Iconos de objetos y efectos | CC-BY-SA, y no son monstruos ni tiles | Dibujar por código y partículas; o confirmar OGA-BY (un comentario del autor lo ofrece para lo suyo) |
| **1** | Dungeon Elements | Licencia sin confirmar | Si es OGA-BY, sale de la lista |
| **2** | Monstruos (salvo murciélago) | CC-BY-SA; se cambian de a un sprite | Otros sprites o dibujo propio |
| **3** | Murciélago | Puede ser OGA-BY | Confirmar |
| **3** | Los dos atlas de tiles | CC-BY-SA; es lo más caro de cambiar | Parte del arte de Sharm podría tomarse como CC-BY u OGA-BY desde los assets base (sin confirmar) |

Las 74 piezas del registro sin prioridad (personajes del generador y arte propio previsto) no necesitan reemplazo.

## 2. Generador: personajes

### Formato
- Cuadros de **64×64**, cuatro direcciones en filas: arriba, izquierda, abajo, derecha. El personaje mide unos 32×48 px.
- Algunas armas usan hojas de **128×128 o 192×192**, centradas sobre el cuerpo.
- Recoloreo por paletas de 6 tonos: 22 pieles, 26 colores de pelo, 24 de ropa, 8 metales (y 8 de ojos, 3 tonos).

### Animaciones

| Animación | Cuadros | Direcciones | Uso |
|---|---|---|---|
| `idle` | 2 | 4 | Quieto |
| `walk` | 9 (el 0 es de pie) | 4 | Moverse |
| `slash` | 6 | 4 | Espada |
| `thrust` | 8 | 4 | Lanza |
| `shoot` | 13 | 4 | Arco |
| `spellcast` | 7 | 4 | Bastón, encantar |
| `halfslash` / `backslash` | 6 / 13 | 4 | Lanzar shuriken, combos |
| `jump` | 5 | 4 | Botas de salto |
| `hurt` | 6 | **solo abajo** | Morir |
| `run`, `sit`, `emote`, `combat_idle`, `climb` | 8 / 3 / 3 / 2 / 6 | 4 (climb: 1) | Aldea y adornos |

**No hay animación de rodada** (ver §5).

No todas las piezas tienen todas las animaciones. Casi ningún arma tiene `idle`: se usa el cuadro 0 de `walk`.

### Piezas

| Categoría | Cantidad | Ejemplos |
|---|---|---|
| Cuerpos | 6 humanos + esqueleto y zombie | hombre, mujer, adolescente, niño, musculoso, embarazada |
| Cabezas | 45 | 10 humanas, orco, goblin, troll, lagarto, lobo, minotauro, vampiro, esqueleto |
| Expresiones | 16 | neutral, feliz, enojo, tristeza, sorpresa |
| Peinados | 91 + 18 extensiones | rapado, corto, bob, largo, trenzas, rulos, afro, coletas |
| Barbas y bigotes | 13 | |
| Torso | 41 remeras y camisas, 11 vestidos, 11 sacos, 3 armaduras + cota de malla | cuero, placas, legión |
| Piernas / pies | 22 / 17 | pantalones, calzas, polleras, grebas, botas, sandalias |
| Cabeza (accesorios) | 155 | sombreros, 44 cascos y viseras, capuchas, lentes, máscaras, collares |
| Armas | 9 espadas, 7 arcos y proyectiles, 7 bastones y varitas, 7 de asta, 4 contundentes | |
| Escudos y extras | 63 escudos | capas, mochilas, carcaj, alas, colas, sombra, herramientas |

## 3. Qué usamos para los personajes

Todo lo de esta sección es CC0 u OGA-BY, verificado archivo por archivo. Vista previa local: `assets_src/lpc/_previews/preview-personajes.png` (no incluye el arco ni muestra ataques).

### Protagonista (chico y chica)
- **Base:** cuerpo hombre o mujer, `heads_human_male` / `female`, `face_neutral`.
- **Creador:** piel, ojos, color de pelo, ropa inicial y 17 peinados.
  - CC0: `hair_cowlick`, `idol`, `bob`, `long_straight`, `long_center_part`, `natural`
  - OGA-BY: `hair_plain`, `buzzcut`, `parted3`, `swoop_side`, `curly_short`, `page`, `ponytail2`, `high_ponytail`, `braid`, `wavy`, `princess`
- **Ropa inicial:** `torso_clothes_longsleeve2` / `tshirt` / `sleeveless2`, `legs_pants` / `leggings` / `skirts_plain`, `feet_boots_basic` / `shoes_basic`.
- **Armadura:** cuero → cota de malla → placas → legión, con brazales, grebas, botas, hombreras y cascos (`hat_cap_leather`, `helmet_nasal`, `helmet_greathelm`).
- **Rareza visible:** recolor de metal (bronce, hierro, acero, oro).
- **Amuleto:** collares y gemas CC0. Casi no se ven a este tamaño.

### Armas

| Arma (GDD §7) | Pieza | Animación | Estado |
|---|---|---|---|
| Espada | `weapon_sword_arming` (OGA-BY) | `slash`, hoja 128 | Lista; tiene idle y combos |
| Lanza | derivada de `weapon_magic_simple` (CC0) | `thrust` | **Hay que hacerla:** las 7 armas de asta del generador son CC-BY-SA |
| Arco | `weapon_ranged_bow_normal` + `bow_arrow` + `quiver` (OGA-BY) | `shoot` | Lista; camina con su hoja `walk_128` |
| Bastón | `weapon_magic_simple` (CC0) | `spellcast` | Lista. `gnarled` y `crystal` (OGA-BY) solo tienen estocada |
| Shuriken | sin capa en la mano | `halfslash` | Falta el proyectil (§6) |

**Lanza:** probé agregarle una punta por código al bastón CC0 (`_previews/borrador-lanza.png`). Sigue bien la estocada de costado y hacia arriba. Falta borrar la cabeza curva del bastón y corregir a mano los primeros cuadros hacia abajo, donde la punta queda en el extremo equivocado.

### NPCs

| NPC | Receta |
|---|---|
| Anciano | `heads_human_male_elderly`, `hair_long_straight` blanco, `beards_winter`, camisa, `cape_solid`, bastón `weapon_magic_simple`. No hay túnica masculina |
| Tendera | `torso_aprons_apron_full` (sin idle) o `overalls` |
| Herrero | `torso_aprons_overalls`, `beards_trimmed`, camiseta sin mangas |
| Hechicera | `dress_bodice` + `legs_skirts_plain` + `hat_hood_cloth` violeta |
| Encapuchado | todo negro: `hat_hood_cloth`, `facial_mask_plain`, `cape_solid` o `tattered` |
| Aldeanos | mezcla de peinados y ropa; los niños solo caminan |
| Retratos | recorte de cabeza + pelo + expresión, escalado |

Los sombreros de mago del generador son CC-BY o CC-BY-SA: quedan afuera.

## 4. Monstruos, tiles, objetos y efectos

### Monstruos (LPC Monsters)

Mismo orden de direcciones que los personajes. Los cuadros de ataque son los últimos en los que revisé a ojo (ojo, fantasma, calabaza, gusano grande); la separación exacta se ajusta al animarlos. **No hay animación de muerte:** destello, fundido y partículas.

| Monstruo | Cuadro | Hoja (cuadros × direcciones) | Uso propuesto |
|---|---|---|---|
| `slime` + `slime-projectile` | 64 (proyectil 16) | 8 × 4 (arriba y abajo usan 6) | Zona 1: saltador. Base del Rey Baba |
| `bat` | 64 | 7 × 4 | Zona 1: cargador volador |
| `snake` | 64 | 7 × 4 | Zona 1: cargador |
| `eyeball` | 64 | 7 × 4, trae rayo y proyectil | Zona 1: tirador |
| `small_worm` | 64 | 11 × 4, entra y sale del piso | Zona 1: emboscada |
| `big_worm` | 64 | 6 × 4 | Élite o zonas siguientes |
| `bee` | 32 | 6 × 4 | Zona 2 |
| `man_eater_flower` | 128 | 6 × 4 | Zona 2: planta fija |
| `ghost` | 64 | 6 × 4 | Zona 6 |
| `pumpking` | 64 | 6 × 4, escupe | Zonas futuras |

- **Zona 1:** baba, murciélago, serpiente, ojo y gusano chico. Élites: el mismo sprite agrandado, recoloreado y con aura.
- **Jefe de zona 1:** Rey Baba, baba agrandada con corona dibujada por código (la corona del generador es CC-BY-SA).
- **Más adelante, con el generador:** esqueletos armados, caballero de la muerte, liche, rey no-muerto, zombies y hombres lagarto.

### Tiles y mazmorra

Revisé las hojas a ojo; **no armé todavía un mapa de prueba** que confirme que los bordes encajan.

| Necesidad | ¿Está? | Dónde |
|---|---|---|
| Piso y paredes de cueva, entradas, hoyos | Sí | atlas: acantilados y tierra |
| Escaleras y escaleras de mano | Sí | atlas |
| Agua, lava, cascadas, puentes | Sí | atlas |
| Ruinas: columnas, muros rotos, bloques, cabeza de piedra | Sí | `terrain_atlas` |
| Cofres abiertos y cerrados, barriles | Sí | atlas |
| Fuente de descanso | Sí, quieta | `base_out_atlas` |
| Antorchas y poste con llama (faroles) | Sí | atlas; `dungeon-elements/fire.png` animado |
| Casas, techos, puertas, ventanas, carteles, árboles | Sí | `base_out_atlas` |
| Interiores: camas, mesas, sillas, cocina | Sí | Dungeon Elements y atlas |
| Huesos, telarañas, rejas, cadenas | Sí | Dungeon Elements |
| Pared agrietada | Parcial | hay muros rotos de ruinas; en cueva, grieta superpuesta propia |
| Puertas de sala que se cierran | Parcial | rejas de Dungeon Elements |
| Altar, portal, piedra selladora | No | armar con pedestal o monolito + luz y partículas |
| Trampas de pinchos, interruptores, orbes | No | dibujar |

Los cristales de la zona 7 salen de recolores y luces.

### Objetos (iconos de 32×32)
- **Están:** espadas, hachas, arcos, escudos, armaduras, cascos, guantes, botas, pociones, pergaminos, libros, llaves, amuletos, anillos, gemas, comida, bolsa de oro, mapa.
- De los cuatro que faltaban, en `items1.png` (columna, fila desde 0):

| Objeto | ¿Está en el pack? | Posición |
|---|---|---|
| Shuriken | Sí, como icono | (12, 6) |
| Linterna | Sí, como icono (también antorcha en (8, 1)) | (8, 2) |
| Bomba | **No** (hay un barril explosivo) | |
| Gancho | **No** (hay soga en (10, 6)) | |

- Tampoco hay botas de salto específicas ni materiales de monstruo como la gelatina de baba.

### Efectos (`effects.png`)
Fuego, hielo, rayo, teletransporte, veneno, maldición, estelas de corte, golpe errado, luz y globos de diálogo. Cubren los tres elementos del hechicero.

## 5. Qué falta

| Falta | Para qué | Propuesta |
|---|---|---|
| Rodada de esquivar | GDD §7 | No existe en LPC. Impulso corto con cuadros de `jump` o `run`, estela de siluetas e invulnerabilidad |
| Lanza libre | GDD §7 | Derivarla del bastón CC0 (§3) |
| Bomba y gancho | objetos Zelda | Dibujar por código (§6) |
| Altar, portal, piedra selladora, pinchos, interruptores | pisos | Armar o dibujar |
| Interfaz: barra de vida, joystick, botones, fuente | HUD | Buscar CC0 o dibujar |
| Escarabajo y arañas | zona 2 (lanzamiento) | Existe un "[LPC] Beetle" en OpenGameArt (sin revisar); arañas sin ubicar |
| Gólem y estatuas que se mueven | zona 3 (lanzamiento) | Existe un "[LPC] Golem" (sin revisar); las estatuas, animar la cabeza de piedra |
| Criaturas de agua, escorpión, momia, drakes, diablillos | zonas 4 a 9 | Después del lanzamiento |
| Música y sonido | todo | GDD §13 |

## 6. Objetos dibujados por código (propuesta)

Borradores locales: `_previews/borrador-objetos.png` (bomba, gancho, shuriken).

**Cómo:** una herramienta de desarrollo describe cada objeto con formas y genera el PNG, siempre igual. Reglas de estilo LPC: contorno oscuro (no negro puro), rampas de 3 o 4 tonos tomadas de las paletas del generador, luz desde arriba a la izquierda, sin suavizado, a tamaño real.

| Pieza | Qué se genera |
|---|---|
| Bomba | icono, mecha en 2 cuadros; la explosión con partículas |
| Gancho | icono, garra en 4 direcciones y tramo de soga repetible |
| Shuriken | icono y 2 cuadros de giro. El del pack sirve de icono, pero es CC-BY-SA |
| Linterna | usar la del pack; si se reemplaza, dibujarla |
| Punta de lanza, corona del jefe, grieta de pared, botas de salto | piezas chicas sobre arte existente |

El arte dibujado por nosotros es propio del proyecto y no suma obligaciones.

## 7. Paper doll en Godot (aprobado)

- **Resolución base:** 640×360.
- **Capas en tiempo real:** un `Sprite2D` por capa, sincronizadas por un script, con shader de colores.

```
CharacterVisual (Node2D)           <- única fuente de verdad: animación, dirección, cuadro
 ├─ sombra
 ├─ capa trasera del arma / escudo / capa / pelo
 ├─ cuerpo, piernas, pies, torso, brazos
 ├─ cabeza, cara, barba, pelo
 ├─ casco o sombrero
 └─ capa delantera del arma / escudo
```

- Las capas se crean desde datos y se ordenan **por orden de hijos** según el `zPos` del generador (de -1 a 150). No usar `z_index`: rompería el orden por Y entre personajes.
- Un solo script avanza el cuadro y lo copia a todas las capas. Cada capa usa `hframes` / `vframes` sobre la hoja de la animación actual.
- Todas centradas en el mismo origen: las hojas grandes se alinean solas (probado con la de 128; falta la de 192).
- Si una capa no tiene la animación pedida, usa su reemplazo declarado o se oculta, con aviso en modo debug.
- Shader de reemplazo de paleta para piel, pelo, ojos, ropa y metal, y para el destello de golpe. Texturas sin pérdida, filtro `nearest`, sin mipmaps. Las armas con variantes ya pintadas usan su PNG.
- **Importación:** `assets_src/` no entra al juego (tiene `.gdignore`). Una herramienta lee las piezas elegidas, copia solo esos PNG, genera `data/art/parts.json` y los créditos.
- **Test de licencias:** falla si un PNG del juego no tiene crédito, o si una pieza de personaje o cosmético no es CC0 u OGA-BY.
- **Apariencia:** por ranura se ve `cosmético elegido > equipo puesto > ropa inicial`. Las estadísticas salen solo del equipo. Un cosmético de arma solo reemplaza a otra con la misma animación.
