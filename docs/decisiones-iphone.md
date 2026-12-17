# Decisiones del hito iPhone (v0.20.0)

Pedido del 2026-12-16: que BigGame cargue y se juegue en iPhone (Safari). Se trabajó en la rama `hito-iphone` y se pasó a `main` al cerrar. No se tocó `.claude/settings.json` ni la regla del oro de la aldea.

## 1. Diagnóstico

- **Hilos:** el export ya era sin hilos (`thread_support=false`): no necesita SharedArrayBuffer ni encabezados especiales. La página de itch tiene contraseña, así que no se pudo ver si la opción "SharedArrayBuffer support" está prendida. Conviene apagada: con el export sin hilos no hace falta, y en Safari esa opción puede impedir que cargue.
- **Causa más probable: el iOS del teléfono.** La plantilla oficial de Godot 4.7.2 **exige WebAssembly SIMD**, además de excepciones, bulk memory, sat-float y sign-ext. Se comprobó con wabt sobre `index.wasm`: no valida si se apaga cualquiera de esas cinco, y sí valida sin reference types, multi value, tail call ni hilos. Safari tiene SIMD recién desde **iOS 16.4**. Con un iOS anterior, el wasm no compila y la página queda girando para siempre. Android (Chrome 91+) y la PC lo tienen hace años.
- **Segunda causa posible: la memoria.** Al llegar al título había 72 MB de texturas en la PC (83 MB en WebKit). Eran 8 ilustraciones de 1920×1080 que quedaban cargadas para siempre, incluido el prólogo pedido por adelantado aunque hubiera partida. Además, al arrancar había 27 MB de sonido decodificado. Safari en iPhone mata la pestaña si se pasa, y en los modelos con poca memoria el límite está cerca.
- **Sonido en la web:** en Godot 4.7.2, cada sonido en modo "sample" se decodifica en el navegador y **nunca se libera**. Recargar el mismo archivo lo registra de nuevo y duplica la copia. `unregister_stream_as_sample` no existe en GDScript.
- **Peso:** wasm de 39,5 MB (9,7 MB en gzip) y pck de 9,4 MB (7,5 MB en gzip). Lo más pesado del pck: las voces del prólogo (0,9 MB por idioma), la música (QOA, de 0,1 a 0,5 MB cada tema), `credits.json` (288 KB), las ilustraciones del prólogo (120 a 200 KB) y `parts.json` (188 KB).
- **Texturas:** ninguna usa compresión de VRAM (566 sin pérdida y 8 ilustraciones JPG con pérdida), así que ETC2 o ASTC no aplican. Todo el arte es pixel art chico, salvo las ilustraciones.
- **Lo que cargaba al arrancar sin hacer falta:** las dos ilustraciones del título (de día y de noche), el prólogo entero (8 planos y la voz), toda la música (11 temas en `Audio._ready`) y los mapas de normales de todas las salas visitadas (el caché de `Lighting` no se vaciaba).

## 2. Arreglos

### Sin hilos y sonido

- El export ya era sin hilos; se dejó así. No se armó una plantilla propia sin SIMD: compilar Godot para la web es una tarea grande, sería un archivo más que mantener en cada versión y los iPhone sin iOS 16.4 son pocos. La página lo detecta antes de bajar nada y lo dice ("necesita iOS 16.4 o más nuevo").
- **Audio en iOS:** la página crea el `AudioContext` y lo reanuda en el primer toque, dentro del mismo gesto (que es lo que exige Safari). Nada del juego espera al sonido: si el contexto sigue suspendido, el juego anda igual y el sonido arranca con el primer toque.

### Memoria y peso

- **Título:** carga solo la ilustración que se ve (día o noche). El prólogo se pide por adelantado solo si no hay partida para seguir; **Continuar** lo suelta (`Prologue.drop_prefetch`).
- **Prólogo:** carga de a dos planos por delante (`Prologue.AHEAD`) y guarda la voz una sola vez. Al terminar o saltearlo, no queda nada cargado.
- **Audio a 24 kHz en iPhone:** Godot 4.7.2 guarda cada sonido que suena decodificado a la frecuencia de mezcla, en estéreo y en float, y no lo suelta nunca. A 48 kHz eso es 384 KB por segundo de sonido: la voz del prólogo (97 s) ocupaba 35 MB y cada música entre 6 y 20 MB. Además, al sonar, copia el buffer entero (`_duplicateAudioBuffer`) y, al registrarlo, arma dos copias más en la memoria del wasm, que crece y no vuelve a bajar.
  - En iPhone, la página crea el contexto de audio a 24 kHz (`web/shell.html`, `AUDIO_RATE`). Godot toma la frecuencia real del contexto, y si el navegador no la acepta sigue con la de siempre.
  - La música, la voz y los ambientes ya son de 22 y 24 kHz, así que no pierden nada. Los efectos cortos de 44 y 48 kHz (golpes de metal, vidrio) pierden lo que pasa de 12 kHz, que el parlante del iPhone casi no da.
  - Resultado (Chromium presentándose como iPhone): el audio registrado al llegar a la mazmorra baja de 88 a 44 MB y el wasm, de 166 a 138 MB.
  - En Android y PC no cambia nada.
  - No se tocó el JavaScript del motor (la copia en cada reproducción) ni se pasó la música a modo "stream": sin hilos, el modo stream se corta cuando el juego se traba un momento (al cargar un lugar), y el pedido era que nada se corte.
- **Música:** cada tema se carga la primera vez que suena (`Audio._music_stream`) y **no se suelta nunca**, porque Godot 4.7.2 no libera el sample del navegador y recargarlo lo duplicaría. Así, la música que nunca suena no ocupa memoria.
- **Normales:** `Lighting.release()` vacía el caché de mapas de normales en cada cambio de lugar.
- **Bajada:** `index.wasm` e `index.pck` se suben también en `.gz` (`tools/web/comprimir.js`, nivel 9). La página los baja comprimidos y los descomprime con `DecompressionStream`. Si el servidor ya los manda descomprimidos (itch a veces pone `Content-Encoding`), la página se da cuenta por los primeros bytes y los usa tal cual. Si el navegador no tiene `DecompressionStream`, baja los originales.
- Las texturas no se achicaron: el pixel art ya está a su tamaño y las ilustraciones ya estaban en 1920×1080 como máximo, con pérdida. Achicarlas más se notaría en pantallas grandes.

### Pantalla de carga y errores

- **Carga del juego:** la pantalla de Godot ahora muestra el porcentaje (`LOADING_PERCENT`). La barra antes quedaba tapada por la ilustración (error de antes): ahora va en su propio nodo, encima.
- **Carga de la página** (`web/shell.html`): logo, barra con "Bajando… N %" y después "Preparando…".
- **Si algo falla, un texto en vez de una rueda:** el paso en que estaba, el mensaje, el navegador, la versión del juego, la memoria y las últimas líneas de la consola. Tiene los botones Seguir esperando, Reintentar y Copiar.
  - Lo disparan los errores de JavaScript, el contexto WebGL perdido y tres vigilantes de tiempo: 30 s sin bajar nada, 40 s desde que terminó de compilar sin que el juego avise, y 90 s desde la carga sin llegar al título.
- **Cierre anterior:** si la pestaña se cerró sola en medio del juego (típico de Safari cuando se queda sin memoria), al volver a abrir avisa en qué paso estaba (`sessionStorage`).
- `WebShell.step` (`core/web_shell.gd`): el juego le avisa a la página cada paso (carga, escena, título, prólogo y cada lugar) con la memoria del momento. Eso alimenta el informe de error y los vigilantes.

### Versión instalable

- **Página propia:** `web/shell.html` (preset: `html/custom_html_shell`). Tiene `viewport-fit=cover`, las etiquetas de Apple y el manifiesto con el ícono, en pantalla completa y horizontal. El manifiesto lo agrega solo `publish_pages.ps1`: en itch no se usa.
- **Notch y barra de abajo:** el lienzo ocupa solo el área segura (`env(safe-area-inset-*)`) y la página fija su tamaño en píxeles reales (`canvas_resize_policy=0`). El juego, el HUD y los botones quedan dentro sin cambiar nada en Godot. Las franjas de los costados son del color de la mazmorra.
- **"Girá el celular":** en vertical y con pantalla táctil.
- **Cartel de instalar:** en iPhone, "Para jugar en pantalla completa: Compartir › Agregar a inicio". En Android, "¿Pantalla completa?" con un botón Sí. Sale solo en el título, una vez por sesión, se cierra solo a los 10 s, con la ✕ o al empezar a jugar. No sale si ya está instalado ni dentro de un iframe (itch).
- **Sin service worker:** cada versión se publica en su propia carpeta (`v0.20.0/`) y `index.html` apunta a ella. Un navegador con la página vieja en caché nunca mezcla archivos de dos versiones. La versión anterior se conserva una publicación más, para quien la tenga abierta. Un service worker hubiera permitido jugar sin conexión, pero es lo que más se queda pegado con versiones viejas en iOS.
- **Ícono propio:** espada delante de la boca de la cueva (`tools/arte/icono.js`), 32×32 ampliado sin suavizado. Es también el ícono del proyecto (`config/icon`).
- **`tools/publish_pages.ps1`:**
  - exporta y comprueba que todos los packs comerciales permitan distribuir el build en la web (`distribucion_web` en `docs/licencias/packs.json`);
  - arma `build/pages/` y lo sube a un repo público aparte;
  - se niega si el destino es el repo del código;
  - cada vez sube un solo commit sin historia (forzado), para que el repo no crezca 57 MB por versión.
  - El código y el repo BigGame no se tocan.
- **Licencias:** hoy no hay packs comerciales (`packs.json` está vacío). Todo es CC0, OGA-BY, SIL OFL o propio, y todas esas licencias permiten publicar el juego compilado. OGA-BY pide crédito: `CREDITS.md` va junto al build y los créditos están dentro del juego. El export ya se frena si falta un crédito (`importar.js --check`). Si algún día entra un pack comercial, `publish_pages.ps1` exige que su entrada diga `"distribucion_web": true`, puesto a mano después de leer su licencia.

### Menú de desarrollo

- Los botones de piso del menú de desarrollo (F10) ahora hacen una bajada de verdad (`Main._new_incursion`), igual que la boca, en vez de abrir el piso viejo de una sala. Hacía falta para que la prueba de WebKit llegara a la mazmorra nueva.

## 3. Verificación

- `tests/web_iphone_test.gd` cubre: el porcentaje y el orden de la barra, el título (qué carga y qué suelta, con partida y sin partida), el prólogo por partes, la música al sonar, el caché de normales, `WebShell` y las marcas del preset y de la página.
- `tools/web/probar_iphone.js` (Playwright WebKit, iPhone 13 apaisado, con toques) recorre: carga, título, Nueva partida, prólogo, casa, menú, aldea, piso 1 y mapa. Guarda capturas y el registro de memoria. Con `--motor chromium` hace lo mismo como un Pixel 7.
  - **Es una aproximación:** WebKit en Windows no tiene el límite de memoria del iPhone ni Web Audio, y el GPU es el de la PC.
- `tools/web/comparar.js` compara dos builds: tiempo hasta el título, bytes bajados, memoria wasm, texturas GL, sonido y heap de JS.
- `tools/medir_memoria.gd` mide en Godot (PC) las texturas, la memoria estática, el video y el sonido al arrancar, en el título, la aldea, la mazmorra y el piso 5.
- `hooded_gate_test` tarda 58,5 s, también en `main` (es de antes): con la máquina ocupada pasaba el límite de 60 s. `run_tests.ps1` ahora acepta `## @tiempo N` en el encabezado de un test, y ese tiene 150 s.
- Playwright es una dependencia **solo de herramientas** (`tools/web/package.json`, `npm install --prefix tools/web`). No entra al juego.

### Antes y después

Antes: v0.19.7 (`build/web-antes-v0.19.7/`, el build que estaba en itch). Después: v0.20.0. El tiempo hasta el título es la mediana de 3 corridas en esta PC, salvo la de red lenta (1 corrida).

| Medida | Antes | Después |
|---|---|---|
| Se baja | 47,4 MB | 17,5 MB |
| Hasta el título, servidor local (WebKit iPhone / Chromium Android / PC) | 7,4 / 7,3 / 7,0 s | 6,9 / 7,1 / 7,3 s |
| Hasta el título con 20 Mbit/s (Chromium Android) | 28,5 s | 14,4 s |
| Texturas en WebGL al título (WebKit iPhone / Chromium Android / PC) | 83 / 84 / 77 MB | 44 / 44 / 37 MB |
| Texturas en Godot, PC (título / aldea / mazmorra / piso 5) | 72 / 101 / 107 / 122 MB | 33 / 38 / 44 / 59 MB |
| Video en Godot, PC (título / aldea / mazmorra / piso 5) | 80 / 166 / 188 / 204 MB | 41 / 81 / 91 / 108 MB |
| Sonido cargado en Godot al arrancar, PC | 27 MB | 4 MB |
| Audio registrado en el navegador al llegar a la mazmorra (Chromium como iPhone, 24 kHz) | — | 44 MB (88 MB a 48 kHz) |
| Memoria del wasm en la mazmorra (Chromium como iPhone) | — | 138 MB (166 MB a 48 kHz) |

- El build de antes usaba la página de Godot, sin los avisos de paso: el recorrido completo (`probar_iphone.js`) solo corre en el de después. Por eso las dos filas de audio y wasm no tienen el "antes". En el de antes, además, toda la música se cargaba al arrancar.
- En servidor local, el tiempo hasta el título es parejo: la bajada no pesa y descomprimir el `.gz` cuesta unas décimas. Con una red de celular, la bajada manda.
- Android y PC no empeoran: bajan lo mismo que el iPhone, usan la mitad de texturas y el audio sigue igual.

## 4. Qué no se pudo comprobar

- **Un iPhone de verdad.** WebKit en Windows no tiene el límite de memoria de iOS, ni Web Audio, ni el GPU de Apple. Que la página detecte iOS viejo y lo diga sí se probó, simulándolo (`docs/capturas-iphone/ios-viejo.png`).
- **El sonido en Safari:** que arranque con el primer toque y que la mezcla a 24 kHz suene bien. En Chromium sí suena, y a 24 kHz registra la mitad.
- **La opción de SharedArrayBuffer en itch:** la página tiene contraseña. Conviene apagada.
- **GitHub Pages de verdad:** la subida se probó contra un repo local vacío (primera vez, versión nueva conservando la anterior, un solo commit), y el sitio armado se probó en WebKit desde un servidor local. Falta crear el repo.
- **Una vez, con la máquina ocupada (suite y export a la vez), WebKit perdió WebGL al entrar al piso 1**, después de quedarse 17 s trabado. La página mostró el cartel de error con el paso, que es lo que tenía que hacer. Con la máquina libre no se repitió en tres corridas (la mazmorra entra en menos de 1 s). Si en el iPhone pasa algo parecido, el cartel lo va a decir.

## 5. Prueba en el iPhone (para el hermano)

1. Ajustes > General > Información: anotar el modelo y la versión de iOS. Tiene que ser **16.4 o más**. Si es más vieja, el juego no puede andar: actualizar en Ajustes > General > Actualización de software.
2. Que **no** esté prendido el Modo de bloqueo (Ajustes > Privacidad y seguridad > Modo de bloqueo): apaga WebAssembly.
3. Abrir el link del juego en **Safari** (no en Chrome ni dentro de otra app). En itch, poner la contraseña de la página y tocar "Run game".
4. Mientras carga: tiene que verse una barra con "Bajando… N %" y después "Cargando… N %". Si en algún momento aparece "No pudo arrancar" o "Está tardando mucho", tocar **Copiar** y mandar el texto (o una captura).
5. En el título, sacar el iPhone del modo silencio (el botón del costado) y tocar **Nueva partida**: tiene que sonar la música con ese primer toque.
6. Mirar el prólogo entero (o Saltar), crear el personaje y jugar un rato: caminar, abrir el Menú, salir a la aldea.
7. Bajar a la mazmorra y pelear con un par de enemigos. Abrir el mapa.
8. Girar el celular a vertical: tiene que decir "Girá el celular". Volver a horizontal y seguir jugando.
9. Ir a otra app y volver: el juego tiene que seguir (y el sonido, después de tocar la pantalla).
10. Solo con la versión de GitHub Pages: tocar Compartir › **Agregar a inicio**, abrirlo desde el ícono y comprobar que ocupa toda la pantalla, sin la barra de Safari, y que nada queda debajo del notch ni de la barra de abajo.
11. Si Safari se cierra solo o recarga la página en el medio, al volver a abrir el juego va a avisar en qué paso se cerró: mandar captura de ese aviso.

Mandar: modelo, versión de iOS, hasta dónde llegó y las capturas o el texto copiado.

## 6. Publicar en GitHub Pages la primera vez

El código sigue privado: solo se sube el build, a un repo público aparte. Desde R3.10a ese repo es **the-ten-seals** y `publish_pages.ps1` lo usa por defecto.

1. En GitHub, con la cuenta AgusCarretto: **New repository**. Nombre: `the-ten-seals`; **Public**; tildar "Add a README file" (así nace la rama `main`). Create.
2. En ese repo: **Settings › Pages**. En "Build and deployment", Source: **Deploy from a branch**; Branch: **main** y carpeta **/ (root)**. Save.
3. En la PC, desde la raíz de BigGame: `powershell -File tools/publish_pages.ps1`. Exporta, revisa las licencias, arma el sitio y lo sube como un solo commit (reemplaza el README). La primera vez, git puede pedir la sesión de GitHub en el navegador. Si el repo estuviera en otra cuenta, su URL va en `tools/pages_target.txt` (una línea) o en `-Repo`.
4. Esperar 1 o 2 minutos y abrir `https://aguscarretto.github.io/the-ten-seals/` (Settings › Pages muestra la dirección exacta).
5. Cada versión nueva: el mismo comando. La anterior queda una publicación más, para quien la tenga abierta.
