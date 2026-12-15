# Decisiones de R3.7: corazones, atributos y dash aprendido

Pedido del 2026-12-15. Tres sub-hitos, cada uno cerrado con suite completa, commit, push, capturas e itch. La regla de
fondo queda en `docs/diseno/progresion.md` (§8 corazones).

No se tocó `.claude/settings.json` ni la regla del oro de la aldea.

## R3.7a, corazones (v0.19.0)

### Qué cambió

- **La vida son corazones partidos en cuartos.** Por dentro sigue siendo un número (`Health`): 1 corazón = 20, un
  cuarto = 5. Las reglas están en `Hearts` (`game/combat/hearts.gd`): todo daño y curación al jugador se redondea al
  cuarto más cercano y nunca es menos de uno.
- **Se empieza con 5** (`data/progresion.json` → `corazones.inicial`) y el tope es 20.
- **HUD:** los corazones reemplazan la barra y el número. Diez por fila, dos filas como mucho; con dos filas el bloque
  crece 8 px hacia abajo (`Hud._extra_y`). Arte dibujado por código (`HeartArt`, 12×10, nunca escalado).
  Animaciones: el cuarto perdido destella en blanco y el corazón tiembla un píxel; al curar salta un píxel; al
  completarse brilla con cuatro chispitas; uno nuevo aparece primero como aro titilando y después con chispas; con un
  corazón o menos, el último late (lub-dub, 0,9 s).
- **Números que flotan sobre el jugador:** en corazones ("-1/2", "+3") con un corazoncito al lado, no en vida.
- **Pedazos con id propio** (`corazones.pedazos`; `Progress.heart_pieces`): cada uno se da una sola vez
  (`Progress.add_heart_piece` no repite), así que un élite que reaparece no lo vuelve a dar. No se pierden al morir.
  Cuatro hacen un corazón y llenan la vida (`Main.give_heart`).
- **Zona 1: 4 pedazos y un corazón entero**, nada más:

| Id | De dónde | Pista o cómo |
|---|---|---|
| `z1_reina` | cofre de la Baba Reina (piso 2) | élite |
| `z1_minas` | piso 3, el nicho detrás de la pared agrietada del polvorín | las grietas laten en rojo, con un halo rojo detrás (`Door.set_beat`, `"pista": {"latido": "este"}`) |
| `z1_gemelos` | cofre de los Capitanes gemelos (piso 4) | élite |
| `z1_estanque` | aldea: el estanque escondido de las piedras rúnicas | al abrirse el cerco, el pedazo brilla en la orilla (`HeartPickup`) |
| `z1_rey` | el Rey Esqueleto | se gana al caer; se ve al final del remate |

- **Se quitaron las otras fuentes de vida máxima:** el punto de Vida del nivel (queda Fuerza y Velocidad hasta R3.7b) y
  el fragmento del cuaderno de Leo (ahora da 120 de oro). Los élites que no dan pedazo ya daban materiales (Capitán,
  Gusano, Caballero).
- **Coraza en cuartos:** resta cuartos enteros (Jubón 0, Cota de Hueso 1, Coraza Honda 2) y siempre llega al menos un
  cuarto. Las mejoras de Bruno suman un cuarto cada tres (+3 y +6).
- **Poción:** 3 corazones; con el Amuleto de Marta, 4 (`efecto.pocion_corazones`).
- **Bendiciones y lo demás:** Vigor y los hongos dan un corazón durante la bajada; Piedra resta un cuarto; Sangre cura
  un cuarto cada 3 golpes que entran (antes 2 de vida por golpe: con cuartos no se puede dividir menos); revivir
  devuelve 3 corazones; las explosiones sacan 2 cuartos (barril) y 1 (bomba).
- **El daño de todos los enemigos es de cuartos enteros** (`data/enemies.json`) y la curva del piso lo redondea a
  cuartos (`Difficulty.scaled`). `data/dificultad.json` mide el daño en cuartos con la defensa esperada (ver la tabla
  de R3.7c para el balance final).
- **Pausa:** la pestaña Equipo muestra los corazones, la defensa en cuartos y, en Herramientas, los pedazos (2/4).
- **Textos** de vida pasados a corazones en español e inglés (descanso, poción, revivir, bendiciones, hongos, amuleto,
  coraza, Colección).
- **Partidas guardadas:** no se migra nada. La partida lleva versión (`"v"`, `Progress.PARTIDA_V` = 2). Una de antes
  se descarta al cargar: el título no ofrece Continuar y muestra "Partida de una versión anterior" con la explicación.
  Las opciones (idioma, volumen, controles) están en otra sección (`settings`) y no se tocan. Además queda una copia
  intacta del archivo viejo (`save.antes_v2.json`, la de siempre de `Save`), por si hace falta.
- Se borró la adaptación de equipo de R3.1 (`migrate_gear`) y los objetos "legado" que solo servían para ella (queda
  la espada ósea, que usa el jefe viejo de las salas de una pieza).

### Decisiones chicas

1. El pedazo de la aldea es el del **estanque escondido** (secreto de las runas), en la orilla donde estaba el arbusto
   de más al sur. Se eligió un secreto y no la pesca porque ya enseña a mirar la estatua.
2. El pedazo escondido de la mazmorra es el **nicho del piso 3** (antes 60 de oro): es la primera pared agrietada que
   se puede romper con las bombas recién ganadas en el mismo piso. Pista: latido rojo en las grietas (un corazón detrás
   de la pared).
3. El corazón del Rey se suma apenas cae (aunque se salga antes de que termine el remate) y se ve al final, con el
   cartel "Zona 1 completada".
4. Los cuartos se llenan en el sentido del reloj desde abajo a la izquierda: con dos queda la mitad izquierda, el medio
   corazón de siempre.
5. El número que flota sobre el jugador usa fracciones ("-1/4", "-1 1/2"); la letra no tiene ¼ ni ½.
6. El pozo de los deseos no tocaba la vida (da oro a la décima moneda): queda igual.
7. Las mejoras de la armadura suman un cuarto cada 3 niveles: sumar uno por nivel hacía que +5 valiera más que dos
   tiers de coraza.
8. El aviso de partida vieja va debajo del título, en dos líneas: abajo chocaba con los botones. Nombra lo que se
   conserva (idioma, volumen y controles).
9. El efecto del Amuleto de Marta se escribe corto ("Pociones: +1 corazón") para que entre en la tarjeta de Equipo.
10. El latido de la pared agrietada es más fuerte que el primer intento: en la sala iluminada del polvorín no se veía.
11. El test del Rey miraba la Espada del Rey suelta (de antes de R3.1); ahora mira la Hoja del Juramento y el
    corazón entero.

### Capturas

`docs/capturas-r3/r3-7/a/` (`tools/capturas_r3_7.gd -- a`): título con partida vieja, HUD con 5, 12 y 20
corazones, un corazón que se completa, uno que se pierde, uno nuevo, el latido con un corazón, la pestaña Equipo, el
pedazo en Herramientas y la pared con la pista.

## R3.7b, atributos (v0.19.1)

### Qué cambió

- **Tres atributos, sin Vida:** Fuerza, Agilidad y Suerte (`data/atributos.json`, `Attributes`). Cada efecto vale
  lo de base, más lo de cada punto, más lo que sume una bendición del mismo efecto, y nunca pasa su tope. Máximo 10
  puntos por atributo; cada nivel sigue dando 2 puntos.

| Atributo | Efecto | Por punto | Tope |
|---|---|---|---|
| Fuerza | daño de cada tajo | +3 % | +50 % (con la bendición de daño) |
| Agilidad | velocidad al caminar | +1,5 % | +25 % (con la bendición de la brisa) |
| | velocidad de ataque (la animación del tajo y el corte del combo) | +2 % | +20 % |
| | recarga del dash (recién cuando se aprende, R3.7c) | −3 % | −30 % |
| Suerte | golpe crítico ×1,5 | +2 % (base 3 %) | 25 % |
| | botín: probabilidad de material y oro de los enemigos | +4 % | +40 % |

- **Fuerza sube poco:** diez puntos son +30 %; el primer tier de espada (Hoja del Juramento) duplica el daño del tajo.
- **El crítico se ve:** número dorado con "!" en la letra grande, pausa un poco más larga, sacudida y empujón de
  cámara más fuertes, el doble de chispas y doradas, y el golpe suena más grave. Con "Reducir efectos" no hay
  chispas ni sacudida, pero sí el número.
- **Repartir:** en Equipo, cada atributo es una tarjeta con lo que mejora y sus puntos. El "+" no gasta: muestra
  cada efecto de antes y de después ("+3% → +4,5%", o "(tope)" si ya no sube) con Cancelar y Confirmar.
- **El primer aviso:** la primera vez que hay puntos sin repartir, en un momento tranquilo (sin pelea ni remate,
  sin diálogo, menú, pantalla ni escena de historia abierta), un cartel ofrece "Ver ahora" (Equipo, en los puntos) o
  "Después". Sale una sola vez por partida (`Progress.story["aviso_puntos"]`).
- **Habilidades:** la partida guarda las aprendidas (`Progress.skills`, clave `habilidades`); por ahora, ninguna.
- **Guardado v3:** los puntos de Velocidad no pasan a Agilidad: una partida de R3.7a se descarta con el mismo aviso.
- **Magia:** no se agrega; queda anotada en `docs/diseno/progresion.md` §11 como sistema propio para la zona 2 o 3.

### Decisiones chicas

1. La velocidad de ataque acelera la animación del tajo entero (ventanas de golpe, estela y corte del combo), no
   solo la espera entre tajos: es lo que se siente.
2. El crítico se tira una vez por ventana de golpe: si el tajo alcanza a varios, es crítico para todos.
3. Las bendiciones de daño y de velocidad ahora suman al atributo (antes multiplicaban) y cuentan para el tope.
4. El aviso de puntos está apagado en los tests headless (`Main.points_hint`), como la creación de personaje: si no,
   aparecía solo en medio de cualquier test con puntos.
5. La vista previa muestra un punto por vez (no se acumulan varios antes de confirmar): así cada punto dice qué cambia.
6. El "+" de las tarjetas va en la letra grande: en 16 px era un puntito.
7. El texto de subir de nivel dice "en Equipo" (decía "en la Bolsa", de antes del menú nuevo).

### Capturas

`docs/capturas-r3/r3-7/b/` (`tools/capturas_r3_7.gd -- b`): los atributos en Equipo, la vista previa de Agilidad y
de Suerte, el punto confirmado, el cartel de puntos y un crítico.

## R3.7c, dash aprendido (v0.19.2)

### Qué cambió

- **El esquive ya no está al empezar.** Se aprende como **dash** al vencer al Gusano de Roca (piso 3). Quién lo
  enseña está en `data/habilidades.json` (`aprende_al_vencer`, un id de enemigo): cambiarlo ahí cambia el momento.
  Antes de aprenderlo, su botón táctil no se ve, la tecla no hace nada y ningún texto lo nombra (el murciélago de la
  plaza y Simón ahora dicen "correte caminando" y "probá rodearlos").
- **La escena** (`docs/diseno/historia.md` §11.7b): entre las piedras del gusano aparece la mochila del aventurero
  que le enseñó a Ramiro, con unas botas gastadas y una nota ("El gusano se quedó con mis botas, no con mis piernas.
  Un paso largo justo cuando viene el golpe, y lo atravesás."). No dice quién era ni adelanta el giro.
- **La práctica:** tres marcas doradas en línea, en la sala del gusano (ya vacía); un dash que pasa por encima las
  prende. Se elige una dirección libre de paredes. Al prender las tres, "¡Así se hace!". Si el jugador se fue de la
  sala o murió antes de la escena, lo aprende igual con un aviso, sin práctica.
- **Números** (`data/combat.json` → `dodge`): invulnerable 0,15 s (antes 0,3), recarga de 1 s (antes 0,8) que se
  ve en el botón, sin encadenar. El dash dura 0,18 s: la invulnerabilidad no lo cubre entero y entre dash y dash
  queda al descubierto, así que apretarlo sin parar no evita todo (`tests/dash_test.gd`: tres segundos seguidos
  contra golpes cada 0,2 s reciben al menos 3). La Agilidad acorta la recarga hasta un 30 % (R3.7b).
- **Pisos 1 a 3 sin dash:** `tests/avoid_test.gd` toma cada ataque de cada enemigo y jefe de esos pisos, con los
  números del piso, y comprueba que el aviso alcance para salir caminando desde parado (aceleración y velocidad del
  jugador, sin Agilidad), con 0,1 s de reacción y 0,05 s de margen. Los mordiscos de los gusanos eran lo único que
  no llegaba: el del gusano chico pasa de 0,35 a 0,48 s y el del Gusano de Roca de 0,45 a 0,6 s. Ningún puzzle ni
  sala pide el esquive: ninguna pieza de la mazmorra lo mira y los tests de los pisos 1 a 3 los recorren sin dash.

| Ataque (piso) | Aviso | Salir caminando |
|---|---|---|
| Esqueleto, tajo (1 / 3) | 0,45 / 0,41 s | 0,31 s |
| Murciélago, picada (1 / 3) | 0,60 / 0,57 s | 0,36 s |
| Baba, salto | 0,63 s | 0,35 s |
| Babita, salto (2) | 0,58 s | 0,30 s |
| Capitán: tajo / golpe / embestida (1) | 0,60 / 1,00 / 0,80 s | 0,42 / 0,57 / 0,31 s |
| Baba Reina: salto / salto grande (2) | 1,05 / 1,75 s | 0,44 / 0,69 s |
| Gusano: sale / mordisco (3) | 0,75 / 0,44 s | 0,35 / 0,37 s |
| Gusano de Roca: sale enojado / mordisco / piedra (3) | 0,70 / 0,55 / 0,75 s | 0,53 / 0,49 / 0,36 s |

- **Rebalance** (`data/dificultad.json`): el equipo esperado cuenta los **puntos de Fuerza** (0 a 4) en vez de un
  multiplicador, y los corazones sin los pedazos escondidos (5 en todos los pisos: los de la Reina y los gemelos
  suman 2 pedazos, no un corazón). La agresividad de los pisos 4 y 5 sube a 1,2 y 1,25 (antes 1,15 y 1,2): ya hay
  dash. Vida y daño por piso no cambian; los rangos de golpes y de daño de cada clase siguen pasando
  (`tests/difficulty_test.gd`).
- **Guardado v4:** una partida de R3.7b se descarta con el aviso de siempre (podía haber vencido al Gusano sin
  aprender el dash).

### Simulación con daño real

El robot del recorrido no recibe daño, así que no sirve para juzgar la dificultad. `tools/simular_dificultad.gd`
pone de verdad el equipo esperado de cada piso (espada y mejora, coraza, corazones y puntos de Fuerza) y usa el
jugador real: recibe cada golpe de cada enemigo con los números del piso (`Player.take_hit`, la coraza resta sus
cuartos) hasta caer, y le pega con su daño real (`Player.strike_damage_for`, el combo en orden) hasta vencerlo.

"Golpe más fuerte": lo que saca con la coraza puesta. "Cae con": golpes de un mismo ataque que tumban al jugador con
la vida llena (de su golpe más fuerte a su golpe más flojo). "Para vencerlo": tajos del combo en orden (el segundo
pega dos veces), sin críticos. Se vuelve a generar con
`godot --headless --path . --script res://tools/simular_dificultad.gd -- <archivo.md>`.

#### Piso 1

Equipo: espada tier 0 +0, coraza Jubón de cuero (no resta), 5 corazones, 0 puntos de Fuerza; daño del tajo 10 / 6 / 18.

| Enemigo | Golpe más fuerte | Cae con (coraza) | Cae con (sin coraza) | Para vencerlo |
|---|---|---|---|---|
| Esqueleto | 1/2 | 10 | 10 | 9 |
| Murciélago | 1/4 | 20 | 20 | 3 |
| Baba | 1/2 | 10 | 10 | 4 |
| Capitán Esqueleto | 1 | 5 a 20 | 5 a 20 | 32 |

#### Piso 2

Equipo: espada tier 0 +1, coraza Cota de Hueso (−1/4 por golpe), 5 corazones, 1 punto de Fuerza; daño del tajo 14 / 10 / 23.

| Enemigo | Golpe más fuerte | Cae con (coraza) | Cae con (sin coraza) | Para vencerlo |
|---|---|---|---|---|
| Esqueleto | 1/2 | 10 | 7 | 8 |
| Murciélago | 1/4 | 20 | 20 | 2 |
| Baba | 1/2 | 10 | 7 | 4 |
| Babita | 1/4 | 20 | 20 | 2 |
| Baba Reina | 1 | 5 a 10 | 4 a 7 | 30 |

#### Piso 3

Equipo: espada tier 0 +2, coraza Cota de Hueso (−1/4 por golpe), 5 corazones, 2 puntos de Fuerza; daño del tajo 19 / 15 / 28.

| Enemigo | Golpe más fuerte | Cae con (coraza) | Cae con (sin coraza) | Para vencerlo |
|---|---|---|---|---|
| Esqueleto | 1/2 | 10 | 7 | 8 |
| Murciélago | 1/4 | 20 | 10 | 2 |
| Baba | 1/2 | 10 | 7 | 4 |
| Gusano | 1/2 | 10 | 7 | 4 |
| Gusano de Roca | 1 | 5 a 20 | 4 a 10 | 28 |

#### Piso 4

Equipo: espada tier 0 +2, coraza Cota de Hueso (−1/4 por golpe), 5 corazones, 3 puntos de Fuerza; daño del tajo 20 / 15 / 28.

| Enemigo | Golpe más fuerte | Cae con (coraza) | Cae con (sin coraza) | Para vencerlo |
|---|---|---|---|---|
| Esqueleto | 3/4 | 7 | 5 | 8 |
| Murciélago | 1/4 | 20 | 10 | 2 |
| Esqueleto arquero | 3/4 | 7 | 5 | 4 |
| Capitán gemelo (cada uno) | 3/4 | 7 a 20 | 5 a 20 | 16 |

#### Piso 5

Equipo: espada tier 0 +3, coraza Cota de Hueso (−1/4 por golpe), 5 corazones, 4 puntos de Fuerza; daño del tajo 25 / 20 / 34.

| Enemigo | Golpe más fuerte | Cae con (coraza) | Cae con (sin coraza) | Para vencerlo |
|---|---|---|---|---|
| Esqueleto | 3/4 | 7 | 5 | 8 |
| Murciélago | 1/4 | 20 | 10 | 2 |
| Baba | 3/4 | 7 | 5 | 3 |
| Esqueleto arquero | 3/4 | 7 | 5 | 4 |
| Gusano | 3/4 | 7 | 5 | 4 |
| Caballero del Juramento | 1 | 5 a 20 | 4 a 20 | 27 |

#### El Rey (piso 5, equipo del jefe)

Equipo: espada tier 0 +3, coraza Coraza Honda (−1/2 por golpe), 5 corazones, 4 puntos de Fuerza; daño del tajo 25 / 20 / 34.

| Enemigo | Golpe más fuerte | Cae con (coraza) | Cae con (sin coraza) | Para vencerlo |
|---|---|---|---|---|
| Rey Esqueleto | 1 1/4 | 4 a 20 | 3 a 20 | 61 |

Lectura: un enemigo común tumba al jugador con 7 a 10 golpes y cae con 2 a 9 tajos; los élites y el Rey, con 4 a 5
de su golpe más fuerte (y 20 de los más flojos), y caen con 16 a 32 tajos (61 el Rey, en tres fases). La coraza
esperada pesa más cuanto más fuerte pega el piso: en el piso 3 el murciélago pasa de 10 a 20 golpes. Con los dos
pedazos escondidos (6 corazones), todo aguanta un 20 % más.

### Decisiones chicas

1. El dash es el esquive de antes (mismo impulso, cuadros de `jump`, estela de siluetas y atraviesa enemigos); solo
   cambian el nombre, cuándo está y sus números.
2. "Lo enseña un enemigo" (`aprende_al_vencer`) y no un piso: así se mueve a otro jefe cambiando un id.
3. La escena espera a que termine el remate del gusano y a que no haya diálogo, menú ni pausa; muestra la mochila un
   segundo antes del diálogo (el cuadro tapa la mitad de abajo y en la mazmorra la cámara no se corre de la sala).
4. Las marcas de la práctica aparecen con el cartel "¡Aprendiste el dash!" y el aviso "Probalo" sale cuando el
   cartel se va (se encimaban).
5. Mientras se enseña, el cartel de puntos de R3.7b espera (`Main._calm`).
6. Las habilidades guardadas se filtran con las de `data/habilidades.json`: una que desaparezca del archivo no rompe
   la partida.
7. `avoid_test` pide 0,05 s de margen además de la reacción: el mordisco del gusano chico quedaba con 0,01 s.

### Capturas

`docs/capturas-r3/r3-7/c/` (`tools/capturas_r3_7.gd -- c`): los botones antes (plaza y mazmorra, sin dash), la
mochila, las tres líneas de la escena, "¡Aprendiste el dash!", las marcas de la práctica, un dash por las marcas, la
recarga en el botón y los botones después.

## Arreglo urgente (v0.19.3): el menú trabado con el dedo

Visto en un celular con la 0.19.2 de itch: al abrir el menú del jugador solo respondía el personaje de Equipo (prueba
la espada); ni las pestañas, ni Cerrar, ni ningún otro botón. El jugador quedaba trabado.

### Causa

`InventoryPanel._input`, con cada toque o clic, pedía soltar el foco al final del cuadro
(`gui_release_focus.call_deferred()`) para que no quedara el contorno. Pero un botón toma el foco al apretar y, si lo
pierde antes de que se levante el dedo, Godot cancela la pulsación (`BaseButton` en `FOCUS_EXIT`): al soltar ya no se
aprieta. Por eso fallaba todo lo que actúa al soltar (todos los botones) y solo andaba lo que actúa al apretar (el
escenario del personaje, `EquipPage` → `Stage.gui_input`).

- No es de R3.7: está desde R3.6b (v0.18.3, `fd6338a`). Con el mismo toque simulado, la 0.18.4 falla igual (worktree
  en `71c08fd`). Los tests del menú no lo vieron porque apretaban con `pressed.emit()`; también fallaba con mouse.
- Los otros sospechosos se descartaron con el test: nada tapa los botones (el dedo cae en cada uno), los controles
  táctiles están en pausa debajo del menú y la emulación del clic desde el toque llega bien.

**Segunda vía, encontrada al probar con puntos:** el aviso de puntos (R3.7b) se revisa cada 0,5 s. Si salía justo
mientras el dedo estaba en Menú, el menú se abría debajo del cartel (capa 12 sobre 8); al elegir en el cartel, este
despausaba el juego con el menú abierto, y al cerrar el menú la pausa volvía a quedar puesta: el jugador no se podía
mover más.

### Arreglo

- `InventoryPanel`: no se suelta el foco al tocar. Godot 4.7 ya esconde el contorno cuando el foco llega por un toque o
  un clic (`has_focus(true)` da falso); el del mando y el teclado se sigue viendo. Para decidir si el mando pone el foco
  en la pestaña se mira si hay un foco **a la vista** (`_focus_shown`), no si hay foco.
- `BagPage.tap`: el foco sigue a la casilla solo si estaba a la vista (con el dedo no aparece el contorno).
- Con un cuadro de diálogo abierto, el menú no se abre (`InventoryPanel.open_tab`; `DialogBox` en el grupo
  `dialog_box`). El cartel es modal y va arriba; el "Ir" del aviso de puntos cierra el cartel antes, así que sigue
  llevando a los puntos.

### Cómo se comprobó

- `tests/menu_touch_test.gd`, solo con toques (`InputEventScreenTouch` por `Input.parse_input_event`, que genera el clic
  emulado como en el celular, en la posición de pantalla de cada botón): abrir con Menú, el personaje, las seis
  pestañas, cerrar desde cada una, el "+" con Cancelar y Confirmar, tomar una poción, el aviso de puntos con el dedo en
  Menú, y volver a caminar con el joystick; recién empezada, con puntos y con el dash (también tocar el botón del dash).
  Antes del arreglo fallaba igual que en el celular.
- El mismo test en ventana de celular horizontal: 1560×720 y 1600×720 (escala 2) y 1170×540 (escala 1). 2340×1080 no
  entra en el monitor de la PC (Windows achica la ventana).
- La exportación web en Chrome con emulación táctil (800×360, `devicePixelRatio` 2, toques por CDP): título, Saltar,
  creación, el diálogo de Simón, Menú, pestañas, Cerrar y el joystick. Capturas en
  `docs/capturas-r3/r3-7/arreglo-0.19.3/` (el número de versión de la captura dice 0.19.2: se exportó antes de subirlo).

### Decisiones chicas

1. Se sacó el soltar del foco en lugar de pasarlo al momento de levantar el dedo: Godot ya esconde el contorno solo.
2. "Dónde cayó el dedo" es un diagnóstico del test, no un check: en una ventana, el cursor del sistema también mueve el
   hover.
3. El test va en la tanda rápida (unos 25 s): es lo único que prueba el menú con toques de verdad.
4. Versión 0.19.3.
