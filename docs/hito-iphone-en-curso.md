# Hito iPhone (v0.20.0): EN CURSO, para seguir

Pedido del 2026-12-16: que BigGame cargue y se juegue en iPhone (Safari). Se cortó a la mitad por tiempo. Está en la rama **`hito-iphone`** (subida a GitHub; `main` no cambió). Al cerrarlo, se pasa a `main`.

## Diagnóstico (hecho)

- **Hilos:** el export ya era sin hilos (`thread_support=false`). No hace falta SharedArrayBuffer. La página de itch tiene contraseña: no se pudo ver si tiene la opción de SharedArrayBuffer prendida (conviene apagada).
- **Causa más probable:** Godot 4.7.2 (plantilla oficial) **exige WebAssembly SIMD** (y excepciones, bulk memory, sat-float, sign-ext; comprobado con wabt sobre `index.wasm`). Safari tiene SIMD recién desde **iOS 16.4**. Con un iOS más viejo, el wasm no compila: no carga nunca. En Android (Chrome 91+) anda.
- **Segunda causa posible (memoria):** al título había 72 MB de texturas (8 ilustraciones de 1920×1080 que quedaban cargadas para siempre, incluido el prólogo pedido por adelantado) y 27–36 MB de sonido decodificado. En Godot 4.7.2 los sonidos en modo sample (web) **nunca se liberan** del navegador y recargarlos los duplica (no hay `unregister_stream_as_sample` en GDScript).
- **Peso:** wasm 39,5 MB (9,7 MB en gzip), pck 9,4 MB (7,5 en gzip). Lo más pesado del pck: voces del prólogo (0,9 MB por idioma) y la música (QOA).
- **Texturas:** ninguna usa compresión de VRAM (todas Lossless o Lossy): no aplica ETC2/ASTC.
- WebKit de Playwright en Windows **no tiene Web Audio** (el audio no se puede probar ahí).

## Hecho (sin commitear)

- `core/web_shell.gd` (`WebShell.step`): el juego le avisa a la página su paso y la memoria.
- Pantalla de carga con porcentaje (`LOADING_PERCENT`) y la barra que antes quedaba tapada.
- Título: carga solo la ilustración que se ve; el prólogo se pide por adelantado solo sin partida para seguir; Continuar lo suelta (`Prologue.drop_prefetch`); el prólogo carga de a dos planos (`AHEAD`) y guarda la voz una sola vez.
- `Audio`: la música se carga al sonar por primera vez y no se recarga (`_music_stream`).
- `Lighting.release()` al cambiar de lugar.
- Página propia `web/shell.html` (preset: `custom_html_shell`, `canvas_resize_policy=0`, `web/*` excluido): requisitos (SIMD, excepciones, WebGL 2) con mensaje claro, error en texto (paso, mensaje, navegador, versión, memoria), vigilantes de tiempo, aviso de cierre anterior (sessionStorage), lienzo dentro del área segura (notch y barra), "Girá el celular", cartel "Compartir › Agregar a inicio" solo en el título, wasm y pck bajados en `.gz` (`tools/web/comprimir.js`), audio que se reanuda en el mismo toque.
- Ícono propio (`tools/arte/icono.js`, `config/icon`), registrado en `seleccion.json`.
- `tools/export_web.ps1` (versión, letra, íconos, .gz), `tools/publish_pages.ps1` (sin probar todavía con -DryRun), `tools/medir_memoria.gd`, `tools/web/probar_iphone.js` (+ `medir.js`, `package.json`).

## Medido

PC (Godot, `tools/medir_memoria.gd`), texturas antes → después: título 72 → 33 MB, aldea 101 → 54, mazmorra 107 → 60, piso 5 122 → 75; sonido cargado al arrancar 27 → 4 MB.
WebKit iPhone (texturas GL al título): 83 → 44 MB. Hasta el título: ~5 s en local, igual que antes.

## Falta

1. La prueba de WebKit no llegó al piso 1: el toque al botón "1" del menú de desarrollo (`vw/2 - 147, 106`) no cambió de lugar. Mirar `build/prueba-iphone/despues/12-mazmorra.png` y corregir la coordenada.
2. Volver a exportar (el cartel cambió) y repetir la prueba; correr `publish_pages.ps1 -DryRun` y probar `build/pages` con `probar_iphone.js`.
3. Comparar Android (Chromium, `--motor chromium`) y PC antes/después (el build de antes está en `build/web-antes-v0.19.7/` y su memoria en PC en `build/mem_antes.json`).
4. Suite `-All` (quedó corriendo; repetir), tests nuevos (prólogo por partes, música al sonar, carga con %), decisiones (`docs/decisiones-iphone.md`), `estado.md`, `CLAUDE.md`, commit, push, captura e itch.
5. Pasos para el repo público del build (GitHub Pages) y la lista de pruebas para el iPhone del hermano.
