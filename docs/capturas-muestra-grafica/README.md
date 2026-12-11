# Muestra del salto gráfico (R3.3)

Investigación y muestra, sin cambiar el juego. La herramienta arma tres encuadres del juego tal como está, los captura, les aplica la luz 2D (camino A) y los vuelve a capturar con el mismo encuadre:

```
godot --path . --windowed --resolution 1280x720 --script res://tools/muestra/muestra_grafica.gd
```

Todo está en `tools/muestra/`: `muestra_grafica.gd` (encuadres, capturas, FPS y lado a lado) y `luz2d.gd` (el camino A, aplicado en caliente). `normales.gdshader` quedó como registro de un intento descartado. No se tocó nada de `game/`, `data/` ni la partida guardada.

## Capturas (izquierda, el juego de hoy; derecha, solo A)

| Encuadre | Lado a lado |
|---|---|
| Casa de la herrería y un pedazo de la plaza, de día | `lado_a_lado_aldea_dia.png` |
| Lo mismo al atardecer (19:12) | `lado_a_lado_aldea_atardecer.png` |
| Entrada del piso 1 de la mazmorra, con su pared | `lado_a_lado_mazmorra.png` |

Cada captura también está suelta (`antes_*.png`, `solo_a_*.png`), a 1280 × 720 (el celular en horizontal) y sin interfaz.

**No hay versión completa (A + B + C).** Blender no está instalado, no hay ningún pack comercial verificado (`docs/licencias/packs.json` está vacío) y en esta sesión no hay cómo generar imágenes con IA. Solo se puede mostrar A.

## Qué se ve

- **Mazmorra: mejora clara.** Antes, la sala estaba pareja y clara. Con A, las antorchas y los braseros dejan charcos de luz cálida, los ladrillos y las losas toman relieve con la luz rasante, el centro queda en penumbra y los haces fríos cruzan la sala. Gana atmósfera y se lee mejor de dónde sale la luz.
- **Aldea de día: casi igual, y un poco más apagada.** El arte ya trae la luz pintada (arriba a la izquierda, sombras propias): el relieve calculado agrega poco y el sol no se nota. Las sombras desde la huella de las casas casi no se ven.
- **Aldea al atardecer: distinta, pero no mejor.** Los faroles iluminan la calle con más fuerza, pero el conjunto pierde el dorado del original y se vuelve más rojizo y oscuro. Haría falta diseñar la luz lugar por lugar, no aplicarla igual en todo.

## FPS (PC, sin vsync, 2,5 s por encuadre; `fps.txt`)

| Encuadre | Antes | Solo A | Diferencia |
|---|---|---|---|
| Aldea de día | 232 (p95 5,3 ms) | 151 (p95 8,9 ms) | −35 % |
| Aldea al atardecer | 216 (p95 9,8 ms) | 119 (p95 16,9 ms) | −45 % |
| Mazmorra | 337 (p95 4,0 ms) | 129 (p95 13,5 ms) | −62 % |

En la PC sobra, pero el celular es varias veces más lento: con estos números, la mazmorra con A probablemente no llegue a 60 cuadros en un teléfono de gama media sin optimizar (menos luces con sombra, sombras más simples y las normales hechas de antemano).

## Qué se puede y qué no, camino por camino

### A) Luz 2D en todo (probado)

- **Sí:** mapas de normales y `Light2D`. Para la muestra, cada mapa se calcula del propio dibujo: el brillo y el borde hacen de altura. En el juego se harían de antemano, con un script de node en `importar.js`. También funcionan las sombras con `LightOccluder2D` desde la huella de lo grande, el brillo en HDR (glow), la gradación de color (contraste, saturación y una curva por lugar), los haces aditivos que respiran y una oclusión falsa, una banda oscura al pie de cada cosa.
- **Límites encontrados:**
  - Godot reparte un máximo de luces por pedazo de dibujo. Con todo el piso de la mazmorra prendido (más de cien luces), el piso dejaba de recibir luz; hubo que prender solo las de la sala visible. En el juego, cada sala tendría que prender solo las suyas.
  - Muchas luces del juego están dentro de los oclusores de la pared, y una luz dentro de un oclusor queda apagada. En la muestra, solo hacen sombra las huellas nuevas.
  - El piso de la región, los personajes (que ya usan un shader de paleta) y el viento no reciben normales: haría falta sumarlas a sus shaders.
  - El relieve calculado del dibujo es una aproximación: marca las juntas y los bordes, pero no sabe la forma real de las cosas (un techo no sabe que es un techo).
  - Una sombra 2D sale de la huella y no del volumen: alcanza para lo que está apoyado en el piso, no para un techo alto.

### B) Modelos de Blender renderizados a sprites con normales (no probado: Blender no está instalado)

- **Instalarlo:** `winget install BlenderFoundation.Blender`, o el instalador de blender.org. Es gratis y no cambia la licencia de lo que se renderiza.
- **Cómo sería:** un script de Python (`blender --background --python ...`) pone una cámara ortográfica a 3/4, como la del juego. Renderiza cada objeto a la escala del juego (32 px por tile, el jugador de 48 px) en dos pasadas, color y normales. Después, un script de node pasa el color a la paleta de la biblia y le pone el contorno de 1 px.
- **Sirve para:** casas, la fuente, estatuas, rocas, el trono, la puerta grande. Da formas y normales exactas, sombras propias coherentes y variantes baratas (girar, cambiar el material).
- **No sirve para:** los personajes (el paper doll LPC tiene todas sus animaciones; rehacerlo en 3D es otro proyecto) ni lo orgánico chico (pasto, flores), que en 3D bajado a pocos píxeles queda con aspecto de computadora.
- **Costo:** armar las herramientas, 2 o 3 días. Después, cada modelo lleva horas de modelado, o hay que comprar modelos con licencia que permita juegos comerciales.

### C) Lo orgánico con IA o con packs (no probado)

- **Con IA:** árboles, arbustos, flores y rocas generados en otro lado, recortados, pasados a la paleta (cuantizar a los colores de la biblia y sumar el contorno) y marcados PROVISORIA, como la voz del prólogo. Las licencias de las imágenes hechas con IA siguen sin resolverse para Play Store: no entran en la versión final sin revisar.
- **Con packs comprados:** van como COMERCIAL-VERIFICADA, con el procedimiento de `docs/licencias/README.md` (licencia guardada, sha256 y una cita que permita juegos comerciales, Play Store y productos hechos con IA). Hoy no hay ninguno.
- **Riesgo:** mezclar estilos. Todo tiene que pasar por la misma paleta, la misma escala y el mismo contorno, o se nota el remiendo.

## Costo de llevar A a todo el juego (estimado)

| Parte | Trabajo |
|---|---|
| Hacer las normales de antemano en `importar.js` (archivos `_n.png`) y usarlas en `Room`, `Village`, `Interior` y los props | 2 días |
| Normales en los shaders propios (piso de la región, viento, personajes) | 1 o 2 días |
| Diseñar la luz por lugar en `data/` (aldea de día, atardecer y noche; 9 interiores; 5 pisos y la Sala del Rey) | 4 a 6 días |
| Rendimiento en el celular: cada sala prende solo sus luces, pocas sombras, medir en el teléfono | 2 o 3 días |
| Tests (luces por sala, FPS mínimos) y una ronda de pulido por lugar | 2 o 3 días |
| **Total** | **unas 2 o 3 semanas de sesiones** |

## Recomendación

Hacer A primero en la mazmorra y los interiores, donde la luz cuenta la escena y la mejora se ve. En la aldea, dejar el arte como está de día y usar A solo de noche, con los faroles y las ventanas. B, solo para piezas grandes y únicas, si querés invertir en modelado. C, solo para la vegetación y recién cuando esté resuelta la licencia. Lo decidís vos con las capturas: no se cambió nada del juego.

---

# Camino B probado (R3.4b)

Blender 5.3 ya está instalado. Modelé por código dos piezas:
- la **casa H de la aldea** (la del jugador: madera, cinco tiles de ancho y un piso);
- un **tramo de pared del piso 1 con una columna**.

Las rendericé a la escala y la perspectiva del juego, con su mapa de normales, la paleta del arte original y un contorno de 1 px. Después las puse en el juego, en el lugar de la original, con la luz prendida. El juego no cambia: todo está en `camino_b/` y en las herramientas.

## Capturas (izquierda, el juego de hoy; en el medio, solo A; a la derecha, A con las piezas de B)

| Momento | Archivo |
|---|---|
| Aldea de día | `camino_b/lado_a_lado_aldea_dia.png` |
| Aldea al atardecer | `camino_b/lado_a_lado_aldea_atardecer.png` |
| Aldea de noche | `camino_b/lado_a_lado_aldea_noche.png` |
| Mazmorra (piso 1, con la luz 2D del juego, R3.4a) | `camino_b/lado_a_lado_mazmorra.png` |

Las piezas sueltas:

| Pieza | Archivos |
|---|---|
| Render de Blender | `camino_b/casa_crudo.png`, `camino_b/pared_crudo.png` |
| Ya en paleta | `camino_b/casa.png` y `camino_b/pared.png`, con sus normales en `*_n.png` |
| La casa H del juego | `camino_b/casa_original.png` |

## Cómo se repite

1. `"C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" -b --factory-startup -P tools/blender/muestra_b.py -- docs/capturas-muestra-grafica/camino_b todo` (3 s).
2. `godot --headless --path . --script res://tools/muestra/muestra_b.gd -- originales` guarda la casa H del juego, de donde sale su paleta.
3. Paso a paleta y contorno:
   - casa: `node tools/blender/pixelar.js casa_crudo.png casa_normal_crudo.png casa 32 casa_original.png`;
   - pared: `node tools/blender/pixelar.js pared_crudo.png pared_normal_crudo.png pared 0 <pared.png de las galerías> <columna.png>`.

   Los dos comandos se corren desde `camino_b/`.
4. `godot --path . --windowed --resolution 1280x720 --script res://tools/muestra/muestra_b.gd` arma las capturas.

**Cómo se logra la perspectiva:** la escena cuelga de un vacío escalado (1, √2, √2) y la cámara ortográfica mira a 45°. Así un tile de piso y uno de pared miden los dos 32 px y los costados no se ven, como en LPC.

**Las normales:**
- salen de la geometría (no del dibujo), en el espacio de la cámara;
- están giradas 22,5° para que el frente de un muro quede casi de cara;
- usan el formato de Godot y el de las de R3.4a.

**La paleta:** la casa usa los 32 colores que mejor resumen la casa H del juego (todos colores reales de ella). La pared, los 9 colores exactos de la pared y la columna de las galerías.

**El contorno:** el borde de la silueta lleva el tono más oscuro de su material. Una limpieza saca los píxeles sueltos.

**Camino C:** no hay carpeta `entrantes/` con `registro.csv`; solo están las voces del prólogo en `assets/audio/entrantes/`. No había nada nuevo para sumar como C.

## Veredicto honesto

**¿Se integra con el personaje LPC?** Sí, más de lo que esperaba. No desentona, pero tampoco mejora lo que hay.
- **La casa:**
  - Lo que la integra: la misma paleta, el contorno, la luz de arriba a la izquierda y la escala (puerta de 2 tiles, ventanas a la altura del pecho del personaje). Al lado del personaje y de las otras casas se lee como del mismo juego, de día, al atardecer y de noche (prende sus ventanas como las demás).
  - Lo que la delata:
    - es más prolija y regular;
    - el techo es de tejuelas de madera, no de las tejas de LPC;
    - la puerta es lisa, sin tachas;
    - los marcos de las ventanas son más gruesos.
  - Le falta la "mano" del dibujo LPC: los brillos sueltos, el desgaste y las imperfecciones. Se nota más si se mira de cerca que en el juego a escala.
- **La pared con columna:**
  - Con los 9 colores de las galerías y los ladrillos de 8 × 4 px, la pared se confunde con la original.
  - La columna se lee bien y proyecta su sombra sobre la pared, algo que el arte plano no tiene.
  - Lo que falla: la columna queda casi blanca junto a una antorcha (la paleta de la columna termina en blanco) y los ladrillos se ven un poco más densos que los del juego.
- **En resumen:** B sirve para **hacer muchas variantes coherentes rápido**, con normales exactas (las sombras y la luz de A quedan mejor que con las normales sacadas del dibujo), y para **piezas grandes y únicas** (la boca de la mazmorra, el trono, un molino, un puente). Para que una casa de B se vea **mejor** que una de LPC Revised falta trabajo de detalle que hoy no tiene: tejas con forma, puertas con herrajes, desgaste por semilla y madera con vetas.

## Cuánto costaría hacer las 22 casas así (estimado)

| Parte | Trabajo |
|---|---|
| Generador de casas en Blender con los mismos parámetros que `HouseGen`: ancho 4 a 7, 1 o 2 pisos, madera, ladrillo o piedra, colores, ventanas simples, con postigos o con maceteros, chimenea, toldo y farol | 2 o 3 días |
| Detalle para que se vea mejor que LPC: tejas con forma, puerta con herrajes, desgaste por semilla, vetas | 2 o 3 días |
| Exportar el "modelo" que usa `Village` (puerta, ventanas, chimenea y huellas) junto con la imagen, y que `Village` lo lea en vez de `HouseGen` | 1 día |
| Los edificios únicos de la región (tienda, herrería, posada, etc.), uno por uno | 2 o 3 días |
| Revisar las 22 contra la paleta y el personaje, más una ronda de pulido | 2 días |
| **Total** | **unas 2 semanas de sesiones** |

- **Normales:** para aprovecharlas, la aldea tiene que tener la luz 2D (A). Sin A, B solo cambia el dibujo.
- **Render:** cuesta segundos, no horas: un cambio en todas las casas se rehace en un minuto.
- **Licencia:** es arte propio hecho por código, como `tools/arte/*.js`, no una imagen generada con IA, así que no es PROVISORIO.

**Mi recomendación:** no rehacer las 22 casas con B por ahora. El salto que se ve en las capturas lo da A, no B. B conviene para las piezas grandes y únicas, y para la zona 2 si se necesitan muchas variantes nuevas. **Decidís vos con las capturas.**
