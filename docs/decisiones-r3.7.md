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
- **Magia:** no se agrega; queda anotada en `docs/diseno/progresion.md` §10 como sistema propio para la zona 2 o 3.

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
