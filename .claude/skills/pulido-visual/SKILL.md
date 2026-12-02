---
name: pulido-visual
description: Ronda de pulido visual de un lugar del juego (aldea, región, interiores, mazmorra...) contra la biblia de arte, con capturas de antes y después. Solo se usa cuando el usuario escribe /pulido-visual.
argument-hint: "[lugar, por ejemplo: mazmorra, aldea, interiores, bosque]"
disable-model-invocation: true
---

# Pulido visual

Pulido de un lugar del juego hasta que cumpla con `docs/diseno/biblia-de-arte.md`. Es manual: solo corre cuando el usuario escribe `/pulido-visual` (con un lugar opcional, por ejemplo `/pulido-visual mazmorra`). Sin lugar, se revisan todos: aldea de día y de noche, región, interiores y mazmorra.

Las reglas de CLAUDE.md siguen valiendo (español, licencias, `data/` para los valores, `tr()`, tests). Las dudas chicas se deciden y se anotan al final.

## Antes de empezar

1. Leer `docs/diseno/biblia-de-arte.md` entera, en especial la vara de calidad (§1), la luz del lugar (§2) y las reglas (§3).
2. Medir los FPS de antes: `godot --path . --windowed --script res://tools/medir_fps.gd`. Para la mazmorra, medir también en una sala con muchas piezas (por ejemplo, la galería del piso de prueba). Anotar los números.
3. Carpeta del lugar: `docs/capturas-pulido/<lugar>/`.

## Rondas (mínimo 2)

En cada ronda N (`ronda-N/` dentro de la carpeta del lugar):

1. **Capturas de antes**, en el tamaño del celular: ventana de 1280 × 720 (base 640 × 360, escala ×2, como en el teléfono en horizontal).
   - Varias por lugar: el centro, los bordes, de día y de noche si corresponde, y con el jugador en escena.
   - Usar las herramientas que ya existen (`tools/screenshot.gd`, `tools/capturas_mazmorra.gd`, `tools/capturas_puzzles.gd`, `tools/capturas_puertas.gd`, `tools/capturas_misiones.gd`, `tools/capturas_pesca.gd`) o sumar un modo nuevo si falta.
   - Se guardan como `antes_XX_<qué>.png`.
2. **Defectos:** mirar cada captura al lado de la vara de calidad y listar **al menos 10 defectos concretos**.
   - Cada uno dice qué se ve mal (básico, plano, repetido, vacío, mal integrado, sin vida), dónde (captura y zona) y qué regla de la biblia rompe.
   - Ordenarlos por cuánto se notan.
   - Se guardan en `ronda-N/defectos.md`.
3. **Corregir**, de los que más se notan a los que menos:
   - **Primero buscar assets con licencia válida** (CC0, OGA-BY o packs comerciales verificados; LPC Revised de ElizaWy, OpenGameArt filtrado por licencia). Se suman al manifiesto (`docs/arte-fuentes.md`), a `data/art/seleccion.json` y a `tools/arte/registry.js` si hace falta. Después, `node tools/arte/importar.js` y `godot --headless --path . --import`.
   - Si no hay, dibujar por código con las reglas de la biblia (contorno, tres tonos, luz arriba a la izquierda, desgaste).
   - Correr los tests del área después de cada cambio.
4. **Capturas de después**, con el mismo encuadre: `despues_XX_<qué>.png`.
   - En `defectos.md`, marcar cada defecto como arreglado, mejorado o pendiente (con el motivo).

Se repite hasta que no queden defectos importantes, con un mínimo de 2 rondas. La ronda siguiente arranca de las capturas de después de la anterior y busca defectos nuevos, no solo los pendientes.

## Al terminar

1. Medir los FPS de después con el mismo comando y anotar antes y después en `docs/capturas-pulido/<lugar>/resumen.md`. Si bajaron más de un 10%, optimizar antes de cerrar.
2. En `resumen.md`, también: las rondas, cuántos defectos se arreglaron y las decisiones tomadas.
3. Tests: la suite completa (`powershell -File tools/run_tests.ps1 -All`).
4. Commit (uno por ronda o por grupo de arreglos), push y publicar en itch (`powershell -File tools/publish_itch.ps1`).
5. Si cambió algo que la biblia debería registrar (una vara nueva, una regla que faltaba), actualizar `docs/diseno/biblia-de-arte.md`.
