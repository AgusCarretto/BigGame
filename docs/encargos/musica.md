# Música

Todos los temas se generan con **ACE-Step 1.5** en local. Cada prompt va **después del Bloque C** de [guia-de-estilo.md](guia-de-estilo.md) (`Caption = Bloque C + lo de cada tema`). En **Letra** va `[instrumental]` salvo que el tema diga otra cosa. Formatos, loop y nombres: [README.md](README.md) §3.

Hoy suenan cinco temas sintetizados por `tools/arte/musica.js` (`aldea`, `aldea_noche`, `mazmorra`, `prologo`, `caja`). Todos se reemplazan.

**Columnas de cada tema:** archivo · dónde suena · duración del loop (y cuánto generar) · loop o no · BPM · tonalidad y compás · instrumentos · emoción · prompt.

---

## 1. Motivos compartidos

Tres melodías cortas que se repiten en varios temas. Son lo que hace que la banda sonora suene a un solo juego.

ACE-Step no toma notas escritas. Para que un tema use el motivo, hay dos caminos:
1. **Referencia de audio** (recomendado): tocá el motivo en cualquier piano (MuseScore, un piano en línea, un teclado) a su BPM, exportalo a WAV y usalo como audio de referencia (modo *cover* / *audio2audio* / referencia, según tu interfaz) con fuerza media (0,4–0,6). Probá varias semillas; quedate con la que lo conserve.
2. Si no sale, se genera el tema sin el motivo y en la integración se suma el motivo con un instrumento propio encima (lo puede hacer `musica.js`).

Guardá los WAV de referencia en `entrantes/musica/motivos/`.

### 1.1 Motivo del eco (la caja de música)
- **Ya existe**: es el punteo del tema actual de la mazmorra, en **La menor, 66 BPM, 4/4**, sobre `Am | F | Dm | E`. La caja de música del piso 1 lo toca dos octavas arriba, a 56 BPM.
- Notas (tiempo dentro del compás entre paréntesis, de 0 a 4):
  - c1 `La3 (0) · Do4 (1,5) · Si3 (2) · Mi3 (3)`
  - c2 `La3 (0) · Fa3 (1) · Do4 (2,5)`
  - c3 `Re4 (0) · Do4 (1) · La3 (1,5) · Fa3 (3)`
  - c4 `Sol#3 (0) · Si3 (2)`
- **Dónde va:** todos los temas de la zona 1 (puede ser lejano, en un instrumento de fondo) y la caja de música. Es la "voz" de la mazmorra.

### 1.2 Tema de los Diez
- **Re mayor, 3/4, 72 BPM**, como un himno. Solemne y luminoso, no triste.
- Notas: `Re4 La4 Si4 | La4 Fa#4 Mi4 | Re4 Mi4 Fa#4 | Mi4 (compás entero)` y la respuesta `Re4 La4 Si4 | Re5 Do#5 Si4 | La4 Fa#4 Mi4 | Re4 (entero)`.
- Acordes: `D | A | Bm | A | D | G | A | D`.
- **Dónde va:** título, leyenda (cinemática), plaza con la estatua de noche, festival, Cámara del Juramento (piso 5) y créditos.
- Si aparece o no en las peleas contra jefes es una decisión de historia: consultar [historia.md](../diseno/historia.md) antes. **Por defecto, no.**

### 1.3 Tema de Simón
- **Sol mayor, 4/4, 104 BPM**, saltarín y cálido. Su frase es "Vamos que se puede" y el motivo tiene ese ritmo (6 sílabas: corchea, corchea, corchea, corchea, negra, blanca).
- Notas: `Sol4 Sol4 La4 Si4 Re5 – Si4 | Do5 Si4 La4 Sol4 La4 – (larga)`.
- Acordes: `G | C | G | D`.
- **Siempre en mayor, cálido, sin disonancias ni versiones oscuras.** Nunca en modo menor, ni lento y triste, ni distorsionado.
- **Dónde va:** cuando aparece Simón (llegada a la plaza, la brújula), el tema del lago y la pesca (él pesca) y los créditos.

---

## 2. Variantes que suenan a la misma pieza

Algunos temas tienen pareja: día y noche, calma y combate, las tres fases del jefe. El juego pasa de una a otra con un fundido **en el mismo punto del compás**, así que tienen que coincidir.

**Reglas:**
- Misma tonalidad y mismo compás.
- **Mismo largo en segundos.** Si cambia el BPM, se compensa con compases: 8 compases a 66 = 16 compases a 132 (29,09 s).
- Misma progresión de acordes. Lo que cambia es la instrumentación, la densidad y la energía.

**Cómo generarlas en ACE-Step:**
1. Generá la base y elegí la mejor toma. Anotá la semilla.
2. Usá la base como **audio de referencia** (cover / audio2audio) con fuerza 0,5–0,7 y cambiá **solo** las etiquetas de instrumentos y ánimo. Así hereda la melodía y la forma.
3. Si tu versión no tiene referencia: misma semilla, mismo BPM, tonalidad y duración, y el caption igual salvo los instrumentos. Funciona a veces; probá 3–4 semillas cercanas.
4. Si existe *repaint*, sirve para arreglar una sección que se fue de tono sin rehacer todo.
5. **Prueba:** en Audacity, las dos en pistas paralelas, alineadas en 0 y recortadas al mismo largo. Pasá de una a otra con fundido de 1 s en varios puntos: si no hay salto de armonía, sirven.

Anotá en `registro.csv` qué archivo es la base de cada variante (columna `notas`: `variante de mus_aldea_dia, ref 0.6`).

---

## 3. La aldea y la región

### M01 · Título
- `mus_titulo.ogg` · pantalla de título (día y noche) y creación de personaje · loop 1:30 (generar 2:30) · **loop** · 72 BPM · Re mayor, 3/4.
- Instrumentos: arpa, flauta de madera, cuerdas suaves, celesta muy baja, un cello que entra a la mitad.
- Emoción: asombro, esperanza, un poco de nostalgia. Que invite a entrar.
- Motivo: **Tema de los Diez** (completo, en la flauta).
- Caption: `+ main title theme, gentle waltz, harp arpeggios, wooden flute melody, warm string section, soft celesta, cello countermelody, hopeful, wonder, nostalgic, 3/4 time`
- BPM 72 · `D major` · 3/4 · duración 150.

### M02 · Leyenda (cinemática)
- `mus_leyenda.ogg` · la cinemática del prólogo ([cinematica-leyenda.md](cinematica-leyenda.md)) · ≈ 80 s · **no loop**, termina en un acorde largo · 72 BPM · Re menor que termina en Re mayor, 3/4.
- Instrumentos: arpa, cello solo, flauta, coro sin palabras muy suave ("ooh"), timbal lejano en el sellado.
- Emoción: cuento antiguo junto al fuego. Crece en el sellado, se apaga en "la noche sin luz", y la última nota se abre a mayor (la luz vuelve).
- Estructura (para la letra, que en ACE-Step marca secciones aunque sea instrumental):

```
[intro]
[instrumental]
[verse]
[instrumental]
[build]
[instrumental]
[climax]
[instrumental]
[breakdown]
[instrumental]
[outro]
[instrumental]
```

- Caption: `+ cinematic storytelling underscore, ancient legend, solo cello, harp, wooden flute, very soft wordless choir pad, distant timpani swell in the middle, quiet sparse ending that resolves to a major chord, D minor to D major, 3/4`
- BPM 72 · `D minor` · 3/4 · duración 90. Si no cuadra con los tiempos de la cinemática, se corta y se estira en la integración.
- Motivo: **Tema de los Diez** en el clímax (el sellado), en menor; el final, en mayor.

### M03 · Aldea, de día
- `mus_aldea_dia.ogg` · región de la aldea, de 7 a 19 h · loop 2:00 (generar 3:00) · **loop** · 92 BPM · Sol mayor, 4/4.
- Instrumentos: guitarra acústica rasgueada suave, violín (fiddle), silbato de hojalata, acordeón de fondo, pandero muy bajo.
- Emoción: mañana tranquila, gente trabajando, ganas de explorar.
- Caption: `+ village day theme, acoustic guitar strumming, fiddle melody, tin whistle, light accordion, soft frame drum, pastoral, cheerful, sunny morning, relaxed`
- BPM 92 · `G major` · 4/4 · duración 180.

### M04 · Aldea, de noche (variante de M03)
- `mus_aldea_noche.ogg` · región de 20 a 5 h (el amanecer y el atardecer funden entre las dos) · mismo largo que M03 · **loop** · 92 BPM · Sol mayor.
- Instrumentos: guitarra punteada (no rasgueada), arpa, flauta grave, clarinete bajo; sin percusión.
- Emoción: calma, faroles prendidos, la aldea a salvo.
- Caption: `+ village night theme, fingerpicked acoustic guitar, harp, low soft flute, bass clarinet, no percussion, calm, sleepy, safe, lantern light, peaceful`
- Generar **como variante** de M03 (§2).

### M05 · Casa
- `mus_casa.ogg` · tu casa, la de Doña Inés y las de los vecinos · loop 1:20 (generar 2:00) · **loop** · 76 BPM · Do mayor, 4/4.
- Instrumentos: guitarra de nylon, cello en pizzicato, glockenspiel suave, flauta dulce.
- Emoción: hogar, abrigo, una sopa en el fuego.
- Caption: `+ cozy home interior theme, nylon guitar, pizzicato cello, soft glockenspiel, recorder, warm, homely, fireplace, gentle and quiet`
- BPM 76 · `C major` · 4/4 · duración 120.

### M06 · Posada El Farol
- `mus_posada.ogg` · la posada de Marga · loop 1:30 (generar 2:30) · **loop** · 112 BPM · Re mayor, 6/8.
- Instrumentos: violín, acordeón, bodhrán, guitarra rítmica, mandolina.
- Emoción: ronda de taberna, risas, calor de gente.
- Caption: `+ tavern inn music, lively jig in 6/8, fiddle lead, accordion, bodhran, rhythm guitar, mandolin, festive, friendly, warm crowded room`
- BPM 112 · `D major` · 6/8 · duración 150.

### M07 · Tienda de Rosa
- `mus_tienda.ogg` · tienda y puesto de Rosa · loop 1:00 (generar 1:40) · **loop** · 100 BPM · Fa mayor, 4/4.
- Instrumentos: mandolina, cuerdas en pizzicato, clarinete, triángulo.
- Emoción: simpática, ordenada, un poco juguetona. Hierbas colgando.
- Caption: `+ shop theme, mandolin, pizzicato strings, playful clarinet, light triangle, bouncy, friendly, charming`
- BPM 100 · `F major` · 4/4 · duración 100.

### M08 · Herrería de Bruno
- `mus_herreria.ogg` · herrería · loop 1:00 (generar 1:40) · **loop** · 96 BPM · La mixolidio, 4/4.
- Instrumentos: cuerdas graves marcadas, tambores de mano, percusión metálica liviana (como martillo lejano en el tiempo 1), tuba suave.
- Emoción: trabajo firme, fuego, oficio.
- Caption: `+ blacksmith forge theme, steady working rhythm, low staccato strings, hand drums, light metallic percussion like a distant hammer on the downbeat, soft tuba, sturdy, determined, warm`
- BPM 96 · `A mixolydian` (si no lo toma, `A major`) · 4/4 · duración 100.

### M09 · Bosque Viejo
- `mus_bosque.ogg` · Bosque Viejo (sin enemigos; cascada, árbol hueco, hongos) · loop 2:00 (generar 3:00) · **loop** · 80 BPM · Mi dórico, 4/4.
- Instrumentos: arpa, flauta de madera, cuerdas tenues, campanitas de viento.
- Emoción: misterio amable, lugar viejo y vivo. Curiosidad sin peligro.
- Caption: `+ ancient forest theme, harp, breathy wooden flute, soft sustained strings, wind chimes, mysterious but gentle, magical, curious, green and alive`
- BPM 80 · `E dorian` (o `E minor`) · 4/4 · duración 180.

### M10 · Lago Espejo
- `mus_lago.ogg` · lago, muelle, cabaña de Ramiro, la isla · loop 1:40 (generar 2:30) · **loop** · 70 BPM · Sol mayor, 4/4.
- Instrumentos: laúd, silbato suave, guitarra, shaker muy bajo, contrabajo en pizzicato.
- Emoción: tarde larga, agua quieta, sin apuro.
- Motivo: **Tema de Simón**, lento, una vez cada vuelta.
- Caption: `+ lakeside theme, lute, soft whistle melody, acoustic guitar, quiet shaker, pizzicato upright bass, relaxed, lazy afternoon, calm water, content`
- BPM 70 · `G major` · 4/4 · duración 150.

### M11 · Pesca, tensión (variante de M10)
- `mus_pesca_tension.ogg` · mientras se recoge un pez · loop 0:27 (16 compases a 140; generar 1:00) · **loop** · 140 BPM · Sol mayor.
- Instrumentos: los de M10 más cuerdas en ostinato y tambor de mano.
- Emoción: emoción divertida, no peligro.
- Caption: `+ fishing minigame tension, fast string ostinato, plucked lute, hand drum pulse, playful suspense, exciting, fun`
- Largo: el mismo que 8 compases de M10 multiplicado por dos (8 compases a 70 = 27,4 s = 16 a 140).

### M12 · Colina de Elías
- `mus_colina.ogg` · la colina (telescopio, cementerio) y la casa de Elías · loop 1:40 (generar 2:30) · **loop** · 60 BPM · Re mayor, 4/4.
- Instrumentos: arpa, cello, cuerdas largas, coro sin palabras muy lejano, un fagot que hace una frase con humor de vez en cuando.
- Emoción: estrellas, memoria, ternura, la ironía amable de un viejo sabio.
- Caption: `+ contemplative hilltop night theme, harp, warm solo cello, long sustained strings, very distant wordless choir, occasional playful bassoon phrase, starry sky, wise, tender, nostalgic`
- BPM 60 · `D major` · 4/4 · duración 150.

### M13 · Festival de la Vuelta de la Luz
- `mus_festival.ogg` · el día del festival en la aldea · loop 1:30 (generar 2:30) · **loop** · 120 BPM · Sol mayor, 4/4.
- Instrumentos: banda de pueblo entera: violines, flautas, acordeón, panderos, tambor grande, palmas.
- Emoción: fiesta, faroles, baile en la plaza.
- Motivo: **Tema de los Diez**, alegre, en los violines (en 4/4 en vez de 3/4).
- Caption: `+ village festival dance, full folk band, fiddles, flutes, accordion, tambourines, big drum, handclaps, joyful celebration, lanterns, dancing in the square`
- BPM 120 · `G major` · 4/4 · duración 150.

### M14 · Tema de Simón
- `mus_simon.ogg` · escenas con Simón (llegada a la plaza, la brújula) · loop 0:55 (generar 1:30) · **loop** · 104 BPM · Sol mayor, 4/4.
- Instrumentos: silbido o silbato, guitarra acústica, contrabajo, pandero suave.
- Emoción: amigo de siempre, entusiasmo, "vamos que se puede".
- Motivo: **Tema de Simón** (completo, al frente).
- Caption: `+ cheerful friend character theme, whistled melody, bright acoustic guitar, walking upright bass, light tambourine, upbeat, warm, encouraging, adventurous, major key`
- BPM 104 · `G major` · 4/4 · duración 90.

### M15 · Tema de Elías
- `mus_elias.ogg` · cuando Elías cuenta algo importante · loop 1:00 (generar 1:40) · **loop** · 72 BPM · Re mayor, 4/4.
- Instrumentos: cello, arpa, fagot, cuerdas.
- Emoción: abuelo que sabe más de lo que dice, cálido e irónico.
- Caption: `+ wise old storyteller theme, warm cello melody, harp, bassoon with gentle humor, soft strings, kind, knowing, slightly whimsical, grandfatherly`
- BPM 72 · `D major` · 4/4 · duración 100.

### M16 · La Encapuchada
- `mus_encapuchada.ogg` · escenas de la figura encapuchada · loop 0:50 · **loop** · 70 BPM · Mi menor, 4/4 · **prioridad baja**.
- Instrumentos: flauta grave, arpa con notas sueltas, cuerdas en armónicos.
- Emoción: intriga, pregunta. No amenaza.
- Caption: `+ mysterious hooded stranger theme, low breathy flute, sparse harp notes, string harmonics, intriguing, questioning, quiet, not threatening`

### M17 · Créditos
- `mus_creditos.ogg` · créditos finales · 3:00 · **no loop** · 88 BPM · Sol mayor, 4/4.
- Mezcla de los motivos: aldea, Simón, los Diez (en mayor) y el eco al final, en la caja de música.
- Caption: `+ end credits medley, warm folk ensemble, fiddle, guitar, flute, strings, bittersweet, grateful, journey's end`

---

## 4. La mazmorra, zona 1

Todos en **La menor** (salvo el piso 5), con el **motivo del eco** de fondo. Los temas de calma y de combate de un piso son pareja (§2). Si no hay tiempo para cinco pisos, **M20 y M21 alcanzan para empezar**: los pisos 2 a 5 pueden reusar M20 con otro filtro.

### M20 · Piso 1, Las Galerías (calma)
- `mus_z1_galerias.ogg` · piso 1 sin pelea · loop 1:56 (32 compases a 66; generar 3:00) · **loop** · 66 BPM · La menor, 4/4, acordes `Am F Dm E`.
- Instrumentos: bordón grave, laúd o arpa punteados con eco, cello suave, gotas o campanitas lejanas.
- Emoción: galerías viejas, antorchas, curiosidad. Cálido aunque esté en menor.
- Motivo: **eco** en el laúd.
- Caption: `+ underground dungeon exploration, warm torchlit stone halls, low drone, plucked lute with echo, soft cello, distant glassy chimes, curious, ancient, adventurous, not scary, A minor`
- BPM 66 · `A minor` · 4/4 · duración 180.

### M21 · Zona 1, combate (variante de M20)
- `mus_z1_combate.ogg` · cuando una sala se cierra por pelea, en cualquier piso de la zona 1 · mismo largo que M20 (64 compases a 132) · **loop** · 132 BPM · La menor.
- Instrumentos: los de M20 más cuerdas en staccato, tambores de marco y un taiko liviano.
- Emoción: pelea con ritmo, emocionante, nunca terror.
- Caption: `+ dungeon battle music, driving staccato strings, frame drums, light taiko, plucked lute riff, energetic, brave, urgent but fun, A minor`
- Generar como variante de M20.

### M22 · Piso 2, Gruta de los Hongos
- `mus_z1_gruta.ogg` · loop 1:56 · **loop** · 66 BPM · La menor (dórico si sale).
- Instrumentos: marimba, kalimba, cuerdas en armónicos, burbujas suaves.
- Emoción: hongos que brillan verde y ámbar, raro y simpático.
- Caption: `+ glowing mushroom cave theme, soft marimba, kalimba, string harmonics, bubbly textures, whimsical, strange but friendly, A minor`

### M23 · Piso 3, Las Minas
- `mus_z1_minas.ogg` · loop 1:47 (32 compases a 72) · **loop** · 72 BPM · La menor.
- Instrumentos: dulcémele martillado, metales graves suaves, percusión metálica (picos lejanos), contrabajo.
- Emoción: trabajo abandonado, rieles, faroles de minero.
- Caption: `+ abandoned mine theme, hammered dulcimer, soft low brass, distant metallic pick clinks as percussion, upright bass, rhythmic, dusty, old, adventurous, A minor`

### M24 · Piso 4, El Osario
- `mus_z1_osario.ogg` · loop 2:00 (30 compases a 60) · **loop** · 60 BPM · La menor.
- Instrumentos: armonio, coro grave tarareado, arpa, velas (campanitas muy suaves).
- Emoción: respeto, quietud, rayos de sol por vitrales. Solemne, no terror.
- Caption: `+ reverent ossuary crypt theme, harmonium, low hummed choir, harp, faint bells, candlelit, solemn, peaceful respect, sunbeams through stained glass, not horror, A minor`

### M25 · Piso 5, Cámara del Juramento
- `mus_z1_camara.ogg` · antesala del jefe · loop 1:40 · **loop** · 72 BPM · Re menor, 3/4.
- Instrumentos: arpa, cuerdas, metales graves, timbal lejano.
- Emoción: lugar sagrado, dorado, grande. Algo importante va a pasar.
- Motivo: **Tema de los Diez** en menor, lento.
- Caption: `+ golden ancient oath chamber, grand harp, solemn strings, low brass chords, distant timpani, sacred, majestic, anticipation, D minor, 3/4`

### M26 · Sala de puzzle
- `mus_puzzle.ogg` · salas con puzzle (todas las zonas) · loop 1:05 (24 compases a 88) · **loop** · 88 BPM · La menor, 4/4.
- Instrumentos: cuerdas en pizzicato, marimba, tic-tac de madera suave, celesta.
- Emoción: pensar, probar, "¿y si…?".
- Caption: `+ puzzle room theme, pizzicato strings, marimba, soft woodblock ticking, light celesta, thoughtful, curious, clever, light tension, A minor`

### M27 · Descanso (fuente)
- `mus_descanso.ogg` · salas con fuente de descanso · loop 1:00 · **loop** · 60 BPM · Do mayor.
- Instrumentos: arpa, cuerdas suaves, campanita.
- Emoción: a salvo. Respirar.
- Caption: `+ safe room rest theme, gentle harp, soft strings, quiet bell, peaceful, healing, safe haven`

### M28 · Élite
- `mus_elite.ogg` · Capitán Esqueleto, Baba Reina, Gusano de Roca y los dos Capitanes · loop 1:27 (48 compases a 132) · **loop** · 132 BPM · La menor.
- Instrumentos: cuerdas enteras, metales, tambores grandes, el laúd del eco.
- Emoción: desafío de verdad, emocionante.
- Caption (con el cambio de bloque para jefes de la guía §4): `+ mini boss battle, powerful strings, brass stabs, big drums, plucked lute riff, intense, heroic, challenging, A minor`

---

## 5. Rey Esqueleto (jefe de la zona 1)

Tres fases de la misma pieza. Al pasar de fase el juego corta con un golpe (el escudo que se rompe), así que **pueden tener BPM distinto**; lo que importa es que se reconozca la misma melodía.

1. Generá primero la fase 1.
2. Las fases 2 y 3 se generan con la fase 1 como referencia (§2).

| # | Archivo | Cuándo | Loop | BPM | Tono | Instrumentos | Emoción |
|---|---|---|---|---|---|---|---|
| M30 | `mus_rey_intro.ogg` | entrada del Rey (6–8 s, **no loop**) | — | 120 | Re menor | timbales, metales, cuerdas que suben | "acá está" |
| M31 | `mus_rey_fase1.ogg` | espada y escudo (100–66% de vida) | 1:36 | 120 | Re menor | orquesta, metales, tambores | duelo, firme |
| M32 | `mus_rey_fase2.ogg` | huesos y refuerzos (66–33%) | 1:28 | 132 | Re menor | más percusión, coro grave sin palabras | se complica |
| M33 | `mus_rey_fase3.ogg` | sin escudo, más rápido, salto que sacude (33–0%) | 1:20 | 144 | Re menor | todo, con ostinato urgente | todo o nada |

Captions (bloque de jefe):
- **M30:** `+ boss entrance stinger, timpani roll, rising strings, brass fanfare in minor, dramatic, short, D minor`
- **M31:** `+ epic boss battle, skeleton king, full orchestra, brass melody, driving drums, strings ostinato, heroic duel, D minor`
- **M32:** `+ epic boss battle phase two, same theme more intense, heavier percussion, low wordless male choir, brass, strings, escalating, D minor`
- **M33:** `+ epic boss battle final phase, same theme fastest, urgent string ostinato, pounding drums, full brass and choir, desperate, climactic, D minor`

---

## 6. Stingers (cortos, sin loop)

| # | Archivo | Cuándo | Dura | Tono | Caption (después del bloque C) |
|---|---|---|---|---|---|
| M40 | `mus_victoria_corta.ogg` | vencer a una élite, sala limpia importante (hoy `victoria.wav` sintetizado) | 4–5 s | Do mayor | `short victory fanfare jingle, brass and strings, triumphant, bright, ends on a held chord` |
| M41 | `mus_victoria_jefe.ogg` | vencer al Rey Esqueleto | 8–10 s | Re mayor | `boss defeated victory fanfare, full orchestra, triumphant, relief, glorious, ends on a long major chord` |
| M42 | `mus_muerte.ogg` | caer (hoy `caer.wav` sintetizado; se puede sumar al efecto) | 3–4 s | La menor | `short defeat sting, descending harp and cello, soft, sad but gentle, not dramatic` |
| M43 | `mus_pantalla_muerte.ogg` | panel de muerte (revivir o volver), **loop** 0:40 | 0:40 | La menor | `quiet reflective loop, solo harp and soft strings, calm, consoling, second chance` |
| M44 | `mus_nivel.ogg` | subir de nivel | 2–3 s | Sol mayor | `level up jingle, sparkling harp glissando and bells, bright, rewarding, very short` |
| M45 | `mus_secreto.ogg` | descubrir un secreto | 2–3 s | Mi mayor | `secret discovered jingle, celesta and harp, magical, curious, very short` |
| M46 | `mus_mision.ogg` | misión cumplida | 3 s | Re mayor | `quest complete jingle, fiddle and guitar flourish, cheerful, satisfying, short` |
| M47 | `mus_objeto.ogg` | llave grande, equipo, objeto importante | 3 s | Fa mayor | `important item get fanfare, short brass and harp, proud, rewarding` |
| M48 | `mus_pez_grande.ogg` | pez récord o raro | 3 s | Sol mayor | `big catch jingle, lute and whistle flourish, playful triumph, short` |
| M49 | `mus_puzzle_resuelto.ogg` | puzzle resuelto | 2 s | La mayor | `puzzle solved chime, marimba and bells ascending, clever, short` |
| M50 | `mus_nuevo_dia.ogg` | despertar en la cama | 3 s | Do mayor | `new morning jingle, flute and harp, sunrise, fresh, short` |

Para los stingers, generá 15–20 s y recortá: ACE-Step no hace bien piezas de 3 s. Buscá en la toma un remate que cierre y cortá ahí con una cola natural.

---

## 7. Caja de música del eco

- `mus_caja.ogg` · sala del eco (easter egg del piso 1) · 8 compases a 56 (34 s) · **loop**.
- Tiene que tocar **exactamente** el motivo del eco (§1.1). ACE-Step difícilmente lo respete nota por nota.
- **Recomendado:** no usar IA. O se queda la versión propia de `musica.js`, o tocás el motivo con un instrumento de caja de música (cualquier sampler libre de caja de música o celesta) y lo exportás.
- Si probás con ACE-Step: referencia = el motivo tocado, fuerza alta (0,8), caption `+ antique music box, solo, delicate, nostalgic, slow, lots of room reverb`.

---

## 8. Zonas 2 a 10 (prioridad baja)

Para cuando existan. Mismo método: calma + combate de pareja, una sala de puzzle compartida y un jefe en tres fases. Tonalidad sugerida distinta por zona para que se sientan lugares distintos.

| Zona | Jefe | Tono | BPM calma | Instrumentos y ánimo (caption) |
|---|---|---|---|---|
| 2 | Madre Raíz | Mi menor | 70 | `overgrown root caverns, wooden flutes, marimba, earthy hand drums, organic, alive, mysterious` |
| 3 | Coloso | Do menor | 64 | `giant stone ruins, low brass, taiko, deep strings, monumental, heavy, awe` |
| 4 | Serpiente del Espejo | Si menor | 76 | `mirror lake temple, harp glissandi, glass harmonica, shimmering strings, reflective, eerie but beautiful` |
| 5 | Rey Momia | Re frigio | 80 | `desert tomb, oud, frame drums, ney flute, ancient, dry, golden` |
| 6 | Dama Velada | Fa# menor | 66 | `veiled ballroom halls, waltz, solo violin, harpsichord, melancholic elegance` |
| 7 | Prisma | Mi mayor | 90 | `crystal caves, celesta, vibraphone, bell tree, prismatic, sparkling, wonder` |
| 8 | Caballero Hueco | Sol menor | 72 | `fallen knight fortress, horns, snare drums, strings, honor, sorrow, march` |
| 9 | Forja Viva | Do# menor | 96 | `living forge, anvils as percussion, low brass, driving strings, fiery, relentless` |
| 10 | El Primero | Re menor | 72 | `the deepest place, choir, organ, full orchestra, final, ancient, everything at stake` |

Lo que no tiene que aparecer en ningún prompt: nombres de personajes de la historia ni nada sobre lo que son los jefes. Solo lugar, instrumentos y ánimo.
