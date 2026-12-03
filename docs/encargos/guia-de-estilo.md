# Guía de estilo para prompts

Todo prompt empieza con **uno de estos bloques, copiado tal cual**, y después va el pedido de cada encargo. Así las imágenes y los temas se parecen entre sí aunque salgan de días y semillas distintas. Basado en [biblia-de-arte.md](../diseno/biblia-de-arte.md).

Los bloques van en inglés porque Gemini y ACE-Step responden mejor así. Las notas para vos van en español.

---

## 1. Lo que define al juego (para tener en la cabeza)

- **Tono:** cálido, amable, de cuento. Una aldea chica con gente querible, encima de algo antiguo y oscuro. La oscuridad existe, pero la luz siempre gana en pantalla.
- **Luz:** viene de arriba a la izquierda. De noche, azul lavanda (`#7078b0`), **nunca negro**; faroles y ventanas en ámbar. Atardecer naranja dorado (`#ffb27a`), amanecer rosado (`#e2a6b4`).
- **Mazmorra:** cálida y luminosa, ámbar de antorchas (`#f4d2a2`), piedra beige y gris tibio. **Nunca violeta ni gris azulado.** Da curiosidad, no terror.
- **Paleta:** verdes vivos y tierras cálidas de día; ámbar, miel y cobre en las luces; contornos marrón muy oscuro (`#3a2c28`), no negro puro. Pocos colores por material (2 o 3 tonos).
- **Época:** fantasía rural sin pólvora ni nada moderno. Madera, piedra, tela, hierro, cerámica, velas, faroles de aceite.
- **Escala:** el personaje mide unos 48 px en el juego; los tiles son de 32 px, estilo LPC (vista de arriba en 3/4, como los RPG de 16 bits).

---

## 2. Bloque A: ilustración pintada

Para título, pantallas de carga, cinemática, cuadros grandes y arte de tiendas. Es el estilo de las imágenes actuales del prólogo y del título (cuento ilustrado, pincel suave).

```
STYLE: painted storybook illustration for a cozy fantasy adventure game. Soft gouache and digital watercolor brushwork, gentle visible brush texture, rounded friendly shapes, clear silhouettes, simple readable composition with one focal point. Warm palette: lush greens, warm earth browns, honey and amber light, soft peach skies. Light comes from the upper left. Night scenes are deep lavender blue, never black, with warm amber window and lantern light. Dungeons are warm amber stone lit by torches, never purple or grey-blue. Rural medieval fantasy village, wood, stone, cloth, iron, oil lanterns and candles. Hopeful, cozy and slightly mysterious mood.
AVOID: text, letters, numbers, logos, watermarks, signatures, frames, borders, UI elements, photorealism, 3D render look, anime big eyes, chibi proportions, glossy plastic look, neon colors, pure black shadows, gore, blood, horror, modern objects, guns, cars, electric lights, famous characters, copyrighted designs.
```

Notas:
- Pedí siempre la relación de aspecto: "16:9, 1920x1080" (o la del encargo).
- Para dejar espacio al texto o al logo, decilo con lugar: "leave the lower third calm and empty for text".
- Si sale algo que no querés, agregalo al final de la línea AVOID de ese prompt, no al bloque fijo.

---

## 3. Bloque B: pixel art

Para retratos, íconos, cuadros chicos dentro del juego y cualquier cosa que se vea al lado de los sprites.

```
STYLE: clean pixel art in the style of classic 16-bit top-down fantasy RPGs and the LPC (Liberated Pixel Cup) art style. Hard pixel edges, no anti-aliasing, no blur, no gradients except stepped dithering-free shading with 2 to 3 tones per material. Every logical pixel is a perfect square block of exactly {N}x{N} screen pixels on a strict grid. 1-pixel dark warm brown outline (#3a2c28) around the shape, never pure black. Light from the upper left: highlights on top-left edges, shading on bottom-right. Warm friendly palette, limited to about 24 colors. Flat solid {COLOR} background filling the whole canvas, no gradient, no shadow, no glow, no texture on the background.
AVOID: text, letters, watermarks, signature, frame, border, blur, soft edges, anti-aliasing, painterly brush strokes, photorealism, 3D render, noise, half pixels, inconsistent pixel sizes, pure black outlines, colors similar to the background color.
```

Reemplazá `{N}` por el tamaño del bloque que pide el encargo (por ejemplo 16) y `{COLOR}` por `magenta #FF00FF` o `pure green #00FF00`.

Notas:
- Gemini no respeta del todo la grilla. El resultado es una **base para retocar**: se baja al tamaño lógico con vecino más cercano y se limpia a mano.
- Si el sujeto tiene rosa, violeta o magenta (la ropa lavanda de Doña Inés, el púrpura de su pollera), usá fondo verde.

---

## 4. Bloque C: música (ACE-Step 1.5)

Va al principio del campo de **estilo / caption / tags**. En el campo de **letra** va `[instrumental]` (salvo los temas con voz, que lo dicen).

```
cozy fantasy adventure game soundtrack, warm acoustic, hand-played feel, folk instruments, intimate small ensemble, gentle dynamics, clean mix, soft natural reverb, melodic, memorable simple motif, loopable, no vocals, no drums machine, no EDM, no dubstep, no trap, no rock guitar distortion, no synth bass
```

Notas:
- ACE-Step 1.5 acepta BPM, tonalidad, compás y duración como parámetros aparte: cargalos siempre (cada tema de [musica.md](musica.md) los trae). Si tu interfaz no tiene esos campos, agregalos al texto: `92 bpm, G major, 4/4`.
- Para los temas de jefe se cambia una parte del bloque: donde dice `intimate small ensemble, gentle dynamics` va `full orchestral ensemble, strong dynamics, heroic`. Lo demás queda igual.
- **No** nombres compositores, juegos, películas ni bandas.
- Anotá la semilla de cada toma buena. Para las variantes (día/noche, calma/combate) se reutiliza (ver [musica.md](musica.md) §2).

---

## 5. Bloque D: efectos con IA (si se usan)

Para generadores de efectos de sonido. Va **después** de la descripción del efecto, no antes (estos generadores le dan más peso al principio).

```
, close-miked, dry, clean, isolated single sound, no music, no voice, no background ambience, starts immediately with no silence, short natural tail
```

Para ambientes en loop se cambia `isolated single sound … short natural tail` por `continuous ambience, steady, no sudden events, seamless`.

---

## 6. Qué no tiene que aparecer nunca

- Texto, letras o números dentro de las imágenes (el texto lo pone el juego, traducido).
- Nada que se parezca a personajes, logos o diseños de otros juegos o películas.
- Sangre, vísceras, terror. Los esqueletos son de cuento, no de película de miedo.
- Negro puro en sombras o en la noche.
- Objetos modernos, armas de fuego, luz eléctrica.
- El protagonista (lo elige el jugador; además su arte es solo CC0/OGA-BY). En las escenas no aparece o aparece de espaldas y sin rasgos.
- Cualquier cosa sobre secretos de la historia que no esté en el encargo. Si dudás, no lo agregues.
