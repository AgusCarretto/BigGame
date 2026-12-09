# Encargos de assets (hito E1)

En esta carpeta está todo lo que hace falta para generar la música, los efectos y las imágenes que faltan o que hoy son provisorias. Se puede trabajar sin el código: cada encargo dice qué archivo entregar, con qué nombre, de qué tamaño y con qué prompt. Después se pide la integración y se trae todo de una vez.

| Archivo | Qué tiene |
|---|---|
| [guia-de-estilo.md](guia-de-estilo.md) | Los bloques fijos que van al principio de **todos** los prompts (imagen, pixel art, música, efectos). |
| [musica.md](musica.md) | Cada tema: dónde suena, duración, loop, BPM, tonalidad, instrumentos, emoción y prompt de ACE-Step 1.5. Motivos compartidos y variantes. |
| [efectos.md](efectos.md) | Cada efecto de sonido: nombre, descripción, duración, variantes y fuente sugerida. Marca lo que reemplaza sonidos sintetizados hoy. |
| [arte.md](arte.md) | Pantallas de carga, título, retratos, íconos, ilustraciones del diario, cartas, cuadros y arte de tiendas. |
| [cinematica-leyenda.md](cinematica-leyenda.md) | El prólogo rehecho como cinemática con capas, plano por plano, y el guion de la voz. |
| [checklist.md](checklist.md) | Todo con casillas, por prioridad y por herramienta. |

Datos de este relevamiento: [docs/diseno/assets-faltantes.md](../diseno/assets-faltantes.md), [biblia-de-arte.md](../diseno/biblia-de-arte.md), [historia.md](../diseno/historia.md) (interno, tiene el giro), [mundo.md](../diseno/mundo.md), [mazmorra-zona1.md](../diseno/mazmorra-zona1.md), `data/sounds.json`, `data/credits.json`, `data/art/seleccion.json`.

---

## 1. Qué hay hoy

| Tipo | Qué suena o se ve | Origen | Estado |
|---|---|---|---|
| Música | `aldea`, `aldea_noche`, `mazmorra`, `prologo`, `caja` | sintetizada por `tools/arte/musica.js` (arte propio, WAV) | provisoria en calidad: se reemplaza |
| Ambiente | `ambiente_dia.wav`, `ambiente_noche.wav` | sintetizado (`musica.js`) | se reemplaza |
| Efectos sintetizados | `step_*` (pasos, 4 pisos × 3), `swish` (2), `victory`, `portal_open`, `scroll_read`, `death` | `musica.js` | se reemplazan (marcados ♻ en [efectos.md](efectos.md)) |
| Efectos de packs | golpe, daño, huesos, poción, moneda, portal, tienda, compra, escalera, yunque, nivel, hablar, puerta, piedrita, clic, palanca, empujar, hueco, derrumbe, explosión, cristal, encender | Kenney (CC0) y otros CC0 | sirven; algunos se mejoran |
| Imágenes grandes | `assets/prologo/carga.jpg`, `prologo_01..05.jpg`, `titulo_dia.jpg`, `titulo_noche.jpg` | Gemini | **PROVISORIA** (bloquean el export final) |
| Voces | `assets/voz/prologo_{es,en}.wav` (narración del prólogo, R2.6) | entregada por el usuario, sin registrar cómo se hizo | **PROVISORIA** |
| Retratos | el diálogo dibuja el muñeco del NPC ×3 (cabeza y hombros) | paper doll LPC | no hay imágenes; el de Don Elías no coincide (se ve la camisa azul y no la capa bordó) |
| Íconos | poción, pergamino, materiales, bendiciones | dibujados por código o sin ícono | faltan (pendiente 1 de CLAUDE.md) |
| Tiendas | ícono de app, capturas, banners | — | faltan |

`docs/estado.md` no existe; el estado vive en `CLAUDE.md` y en las decisiones de cada hito.

---

## 2. Carpeta de entrada: `entrantes/`

Todo lo que generes va a `entrantes/`, en la raíz del repo, con esta forma. Adentro conviene un archivo vacío `.gdignore` para que Godot no lo importe, y **no se sube a git** hasta la integración (los originales pesan; se guardan en tu disco o en un zip aparte).

```
entrantes/
  .gdignore
  registro.csv              ← una fila por archivo entregado (ver §4)
  musica/                   ← mus_*.ogg
  sfx/                      ← sfx_*.wav o .ogg
  arte/
    pantallas/              ← carga_*.png, titulo_*.png
    retratos/               ← retrato_*.png
    iconos/                 ← icono_*.png
    diario/                 ← diario_*.png, carta_*.png, cuadro_*.png
    tiendas/                ← play_*.png, steam_*.png, itch_*.png
    cinematica/             ← leyenda_<plano>_<capa>.png
  voz/
    es/                     ← leyenda_es_01.wav …
    en/
  descartes/                ← lo que no quedó (sirve para no repetir semillas)
```

**Nombres:** exactamente los de cada encargo, en minúsculas, sin espacios ni tildes. Las variantes llevan `_1`, `_2`, `_3`. Si generás varias tomas del mismo encargo, la elegida lleva el nombre limpio y las otras van a `descartes/` con `_tomaN`.

---

## 3. Formatos

### Música
- **OGG Vorbis**, 44,1 kHz, estéreo, calidad 6 (≈192 kbps). ACE-Step entrega WAV/FLAC/MP3: se convierte con Audacity o `ffmpeg -i in.wav -c:a libvorbis -q:a 6 -ar 44100 mus_x.ogg`.
- **Loop sin costura:** el archivo empieza y termina en el borde de un compás. Lo más simple: el archivo entero es el loop (Godot lo repite desde 0). Si el tema tiene intro, anotá en `registro.csv` el **punto de loop en segundos** (columna `loop_desde`): Godot vuelve ahí al terminar.
- **Cómo sacar el loop de ACE-Step** (no genera loops por sí solo):
  1. Generá más largo de lo pedido (por ejemplo 2:30 para un loop de 1:30) con BPM fijo.
  2. Largo de un compás de 4/4 = `240 / BPM` segundos (a 90 BPM, 2,667 s; a 66 BPM, 3,636 s).
  3. En Audacity, elegí un tramo de 16 o 32 compases que empiece en un tiempo fuerte y cortá justo en el borde del compás siguiente.
  4. Copiá los últimos 50–100 ms antes del corte y probá el loop (`Shift+Espacio`). Si hace clic, corré el corte al cruce por cero más cercano.
  5. Las colas (reverb) que se cortan: pegá los 0,5–1 s que siguen al corte **mezclados** sobre el principio (así lo hace `musica.js`).
- **Volumen:** cerca de −14 LUFS integrados, pico −1 dBTP. Los stingers (victoria, muerte) un poco más fuertes, −12 LUFS.
- Stingers y temas que no repiten: sin silencio al principio, final con su cola natural.

### Efectos (SFX)
- **WAV 44,1 kHz, 16 bit, mono** (OGG si pesa mucho, como los ambientes largos).
- **Sin silencio al principio:** el sonido arranca en los primeros 5 ms. El final baja a cero (fade de 10–30 ms), nunca cortado.
- Pico −1 dBFS; normalizar por grupo para que las variantes suenen parejas.
- Ambientes en loop: misma regla que la música (borde sin clic), estéreo, 20–60 s.
- **Variantes:** `_1`, `_2`, `_3`. Que difieran de verdad (otra toma, otro golpe), no solo en tono: el juego ya varía el tono al azar.

### Imágenes
- **PNG**, RGB (sin transparencia real; ver abajo). Tamaño exacto del encargo. Si Gemini entrega otro tamaño, se recorta o escala **antes** de guardarlo con el nombre final y se anota en `notas`.
- **Transparencia:** Gemini no da PNG transparente confiable. Todo lo que necesita recorte se pide sobre **fondo plano magenta `#FF00FF`** o, si el dibujo lleva rosas, violetas o magentas, sobre **verde puro `#00FF00`**. Pedí "flat solid background, no gradient, no shadow on the background, no glow at the edges". El recorte (croma) se hace en la integración.
- **Lo suave no se pinta sobre croma:** niebla, humo, brillos, rayos de luz, partículas y halos los hace Godot (partículas, shaders, luces). En las capas solo van formas con borde definido.
- **Pixel art de Gemini** (retratos, íconos, cuadros): se pide a un tamaño grande con "cada píxel lógico = bloque de N×N". En la integración se baja con vecino más cercano al tamaño lógico y se limpia la paleta (Gemini no respeta la grilla; casi siempre hay que retocar a mano en Aseprite o Pixelorama).
- Las imágenes ilustradas grandes entran con pérdida (regla de `CLAUDE.md`): máximo 1920×1080, JPG de calidad 0,8. Entregalas en PNG igual; la conversión la hace la integración.

### Voz
- WAV 44,1 kHz, 16 bit, mono, sin silencio al principio ni al final (≤ 50 ms), sin música de fondo. Un archivo por línea.

---

## 4. Registro de licencia (obligatorio por archivo)

Una fila por archivo entregado en `entrantes/registro.csv` (UTF-8, separado por comas, comillas dobles donde haya comas):

```
archivo,encargo,herramienta,version,fecha,prompt,prompt_negativo,semilla,parametros,fuente_licencia,loop_desde,editado,notas
mus_aldea_dia.ogg,M03,ACE-Step,1.5 (turbo),2026-12-04,"<texto completo>",,123456789,"bpm=92;key=G major;dur=150;steps=8;cfg=…",Apache-2.0 (modelo),0.0,"cortado a 32 compases en Audacity",
sfx_paso_piedra_1.wav,S020,Kenney Impact Sounds,1.0,2026-12-04,,,,,CC0,,"recortado y normalizado",
carga_lago.png,A-C02,Gemini,"2.5 Flash Image / app web",2026-12-04,"<bloque A + prompt>","<lo que no>",,"aspect=16:9",Términos de Google (ver §5),,"escalado a 1920x1080",
```

- **herramienta / version:** exacta (la versión del modelo, no solo "Gemini"). Si es un pack, su nombre y versión; si es Freesound, la URL del sonido y su autor.
- **prompt:** el texto completo que se pegó, **con** el bloque fijo de la guía de estilo.
- **semilla:** si la herramienta la muestra. Gemini no la muestra: dejala vacía y guardá el enlace a la conversación en `notas`.
- **editado:** qué se hizo a mano después (recorte, retoque, mezcla). Importa para la decisión de §5.
- Guardá también una **captura de los términos de uso** de cada herramienta el día que la usás (PDF o PNG en `entrantes/terminos/<herramienta>_<fecha>.pdf`).

---

## 5. DECISIÓN PENDIENTE: el contenido hecho con IA

**Hoy:** todo lo generado con IA es **PROVISORIA**. Solo se acepta en `assets/prologo/` y `assets/voz/` (`game/credits.gd`, `PROVISIONAL_DIRS`), y `importar.js --check --final` **bloquea el export final** si queda algo provisorio. La regla de arte del proyecto acepta solo CC0, OGA-BY, COMERCIAL-VERIFICADA, propio y SIL OFL; la IA no entra en ninguna. Esto no se decide acá: se presentan las opciones.

Lo que hay que saber antes de elegir (verificar siempre en los términos vigentes, cambian seguido):
- **Derecho de autor:** en varios países (EE. UU. sobre todo) lo generado por IA sin aporte humano sustancial no tiene derecho de autor. No impide venderlo, pero cualquiera podría copiarlo. Retocar a mano y componer capas suma aporte humano.
- **Términos de cada herramienta:** quién es dueño de la salida, si permite uso comercial, si la versión gratuita tiene otras condiciones. ACE-Step publica código y pesos con licencia abierta (verificar cuál en el repo de la versión usada); Gemini se rige por los términos de Google para IA generativa, que pueden diferir entre la app gratuita y la API.
- **Datos de entrenamiento:** hay juicios abiertos sobre modelos entrenados con material con derechos. El riesgo es más reputacional que legal para un juego chico, pero existe.
- **Steam:** desde 2024 acepta contenido generado con IA, pero **exige declararlo** en el formulario de contenido (contenido pregenerado y generado en vivo) y lo muestra en la página del juego. Lo pregenerado tiene que respetar derechos de terceros. Parte del público reacciona mal al aviso.
- **Google Play:** no prohíbe arte o música hechos con IA dentro de un juego; su política de contenido generado por IA apunta sobre todo a apps que generan contenido en vivo. Rige igual la política de propiedad intelectual (no imitar obras o marcas ajenas) y la de metadatos engañosos (las capturas de la ficha tienen que mostrar el juego real).
- **Marcas invisibles:** las imágenes de Gemini llevan SynthID. No impide usarlas; significa que se puede detectar que son IA.

### Opciones

| Opción | Qué es | A favor | Riesgos y costos |
|---|---|---|---|
| **A. Todo provisorio** | La IA es solo maqueta. Antes del lanzamiento se reemplaza todo por encargos pagos, CC0 o arte propio. | Cero riesgo; la regla actual no cambia; nada que declarar en Steam. | Costo y tiempo de reemplazar música, pantallas y voz. Mientras tanto el export final queda bloqueado. |
| **B. Categoría IA-REVISADA** | Nueva licencia en el registro, como COMERCIAL-VERIFICADA: por herramienta, copia de los términos con sha256 y una cita que pruebe uso comercial y propiedad de la salida; por archivo, el registro de §4 y un retoque humano obligatorio. `--final` la acepta. | Rápido; se publica con lo que ya se hizo. Trazabilidad completa. | Declaración obligatoria en Steam y posible rechazo del público. Derecho de autor débil. Si la herramienta cambia sus términos, lo ya hecho queda con los términos guardados, pero hay que revisarlo. |
| **C. Mixta por tipo** | IA-REVISADA solo para algunos tipos (por ejemplo música y efectos, o solo ilustraciones grandes), y el resto como hoy. | Concentra el riesgo donde la IA ahorra más. | Igual hay que declararlo en Steam (alcanza un solo archivo). Dos reglas para recordar. |
| **D. IA como boceto** | La IA hace bocetos y referencias; lo final se redibuja o se re-toca a mano (o se encarga a alguien con el boceto). Cuenta como arte propio o comercial. | Arte con derecho de autor claro; nada que declarar si lo final no tiene salida de IA. | El trabajo más largo. La frontera "cuánto retoque alcanza" es gris. |

Lo que no cambia con ninguna opción: **el protagonista sigue siendo solo CC0/OGA-BY** (ningún encargo de IA lo dibuja), y no se usan nombres, estilos nombrados ni marcas de artistas o juegos reales en los prompts.

---

## 6. Cómo se integra después

Cuando pidas la integración, traé la carpeta `entrantes/` completa. Lo que va a hacer falta (para que no sorprenda):
- Ampliar `PROVISIONAL_DIRS` o crear la categoría de §5 si las imágenes van fuera de `assets/prologo/`.
- Registrar cada archivo en `data/art/seleccion.json` (`provisorios` o la categoría nueva) y correr `node tools/arte/importar.js`.
- Música: pasar de los WAV de `musica.js` a OGG y cargar el punto de loop en `data/sounds.json`.
- Retratos: hoy el diálogo usa el muñeco; hace falta un campo `retrato` por NPC en `data/npcs.json`.
- La cinemática nueva es código nuevo (ver [cinematica-leyenda.md](cinematica-leyenda.md) §6).
