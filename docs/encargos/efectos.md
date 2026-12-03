# Efectos de sonido

Formato: WAV 44,1 kHz, 16 bit, mono, **sin silencio al principio**, final que baja a cero, pico −1 dBFS ([README.md](README.md) §3). Las variantes llevan `_1`, `_2`, `_3`.

**Marcas:**
- ♻ reemplaza un sonido **sintetizado por código** hoy (`tools/arte/musica.js`);
- ↑ mejora uno que ya existe de un pack (sirve, pero se puede mejorar);
- ★ nuevo, hoy no suena nada.

Entre corchetes, el id actual en `data/sounds.json` si ya existe.

---

## 0. Fuentes

| Fuente | Licencia | Para qué | Nota |
|---|---|---|---|
| **Grabación propia** (celular, en un cuarto sin eco) | propio | pasos, tela, madera, agua, papel, llaves, monedas, puertas | La más limpia en licencia y suena real. Grabá cerca, 3–5 tomas de cada cosa. |
| **Kenney, Impact Sounds** | CC0 | golpes, pasos, choques | kenney.nl/assets/impact-sounds |
| **Kenney, RPG Audio** | CC0 | espada, monedas, cuero, libros, puertas, cofres | kenney.nl/assets/rpg-audio |
| **Kenney, Interface Sounds** y **UI Audio** | CC0 | menús, clics, confirmar, error | kenney.nl/assets/interface-sounds |
| **Kenney, Music Jingles** | CC0 | respaldo para stingers | kenney.nl/assets/music-jingles |
| **512 Sound Effects (8-bit style)**, Juhani Junkala, OpenGameArt | CC0 | respaldo de UI | Es chiptune: solo si se procesa (filtro, reverb), el juego no es 8 bit. |
| **Freesound**, filtro de licencia **Creative Commons 0** | CC0 | ambientes, animales, agua, viento | Solo CC0. Anotá la URL y el autor de cada uno igual. |
| **jsfxr** (sfxr.me) o **ChipTone** (sfbgames.itch.io/chiptone) | propio (lo generás vos) | brillos, magia, UI | Exportá WAV; anotá los parámetros (jsfxr tiene "copy" del preset). Pasar por reverb suave para que no suene a 8 bit. |
| **Sonniss GDC Game Audio Bundle** | libre de regalías, **no CC0** | lo que falte de calidad | Solo con una entrada COMERCIAL-VERIFICADA (`docs/licencias/README.md`). |
| **Generador de efectos con IA** | ver README §5 | lo raro (rugido del gusano, invocación) | Entra como PROVISORIA hasta decidir. Prompt + Bloque D de la guía. |

Hoy se usan Kenney y otros CC0 para casi todos los golpes e interacciones. Lo sintetizado por código es lo que más desentona: pasos, silbido, victoria, portal, pergamino, caída y los ambientes.

---

## 1. Interfaz

| # | Archivo | Descripción | Dura | Var. | Fuente sugerida | |
|---|---|---|---|---|---|---|
| S001 | `sfx_ui_clic` | tocar un botón [click] | 0,05 s | 2 | Kenney Interface Sounds (`click_*`), o grabar un toque de uña en madera | ↑ |
| S002 | `sfx_ui_abrir` | abrir un panel (inventario, tienda, mapa) | 0,2 s | 1 | Kenney RPG Audio (`bookOpen`), o grabar una tela que se corre | ★ |
| S003 | `sfx_ui_cerrar` | cerrar un panel | 0,15 s | 1 | Kenney RPG Audio (`bookClose`) | ★ |
| S004 | `sfx_ui_confirmar` | aceptar, elegir | 0,2 s | 1 | Kenney Interface Sounds (`confirmation_*`) | ★ |
| S005 | `sfx_ui_no` | no alcanza el oro, no se puede | 0,25 s | 1 | Kenney Interface Sounds (`error_*`), suave, nada de buzzer | ★ |
| S006 | `sfx_ui_mover` | moverse entre opciones (teclado o mando) | 0,03 s | 2 | Kenney UI Audio (`switch*`) bajado de volumen | ★ |
| S007 | `sfx_ui_pestana` | cambiar de pestaña en la pantalla de personaje | 0,1 s | 1 | grabar una hoja de papel | ★ |
| S008 | `sfx_compra` | compra hecha [buy] | 0,4 s | 1 | monedas que caen en una mano + campanita de tienda (grabar) | ↑ |
| S009 | `sfx_venta` | venta hecha | 0,4 s | 1 | monedas que se recogen | ★ |
| S010 | `sfx_aviso` | un aviso (Toast) | 0,2 s | 1 | jsfxr *Blip/Select*, onda seno, sustain 0,05, decay 0,15, freq 0,45; reverb corta | ★ |
| S011 | `sfx_mision_nueva` | misión aceptada, "!" | 0,5 s | 1 | dos notas de arpa o campanita (ascendente) | ★ |
| S012 | `sfx_diario` | pasar página en el diario | 0,3 s | 2 | grabar una página de libro | ★ |
| S013 | `sfx_escribir` | escribir el nombre (cada letra) | 0,03 s | 3 | grabar pluma o lápiz rozando papel | ★ |
| S014 | `sfx_dialogo` | texto del diálogo que avanza [talk] | 0,04 s | 3 | ver §11, voces por personaje | ↑ |

---

## 2. Pasos ♻

Hoy son sintetizados (`paso_*.wav`, ids `step_piedra/tierra/pasto/madera`). Suenan en los cuadros 2 y 6 del paso. Tienen que ser **cortos y suaves**: suenan todo el tiempo.

| # | Archivo | Descripción | Dura | Var. | Fuente | |
|---|---|---|---|---|---|---|
| S020 | `sfx_paso_piedra` | bota en piedra (mazmorra, plaza) [step_piedra] | 0,12 s | 4 | grabar bota de suela de cuero en baldosa; o Kenney Impact Sounds (`footstep_concrete_*`) | ♻ |
| S021 | `sfx_paso_tierra` | bota en tierra apisonada (caminos) [step_tierra] | 0,12 s | 4 | grabar en tierra seca; o Kenney (`footstep_*`) | ♻ |
| S022 | `sfx_paso_pasto` | bota en pasto (región) [step_pasto] | 0,15 s | 4 | grabar en pasto; Freesound CC0 "grass footstep" | ♻ |
| S023 | `sfx_paso_madera` | bota en tablas (casas, muelle) [step_madera] | 0,12 s | 4 | grabar en piso de madera; Kenney (`footstep_wood_*`) | ♻ |
| S024 | `sfx_paso_agua` | chapoteo en agua baja | 0,2 s | 3 | grabar el pie en un balde | ★ |
| S025 | `sfx_paso_arena` | arena o grava (orilla del lago) | 0,15 s | 3 | grabar en grava | ★ |

Consejo: grabá 10 pasos seguidos caminando, cortá cada uno justo donde empieza el golpe y elegí los 4 más parecidos en volumen.

---

## 3. Combate del jugador

| # | Archivo | Descripción | Dura | Var. | Fuente | |
|---|---|---|---|---|---|---|
| S030 | `sfx_tajo_1` / `_2` / `_3` | silbido de la espada para cada golpe del combo (slash, backslash, halfslash); el 3 más grave y largo [swish] | 0,2 / 0,2 / 0,3 s | 1 c/u | grabar una vara fina cortando el aire cerca del micrófono; Kenney RPG Audio (`knifeSlice*`) de respaldo | ♻ |
| S031 | `sfx_golpe_hueso` | la espada pega en esqueleto [hit, bones] | 0,2 s | 3 | Kenney Impact Sounds (`impactWood_*` mezclado con `impactPlate_light`) | ↑ |
| S032 | `sfx_golpe_baba` | pega en una baba | 0,2 s | 3 | grabar la mano golpeando gelatina o barro | ★ |
| S033 | `sfx_golpe_murcielago` | pega en un murciélago | 0,15 s | 2 | golpe de tela + chillido corto | ★ |
| S034 | `sfx_golpe_escudo` | el escudo del Capitán frena el golpe (sin daño) | 0,3 s | 3 | Kenney Impact Sounds (`impactPlate_heavy_*`), clang metálico | ★ |
| S035 | `sfx_remate` | el tercer golpe que conecta (más peso) | 0,3 s | 2 | S031 + un golpe grave (bombo de mano) mezclados | ★ |
| S036 | `sfx_esquive` | esquive (ráfaga de tela y aire) | 0,25 s | 2 | grabar una campera que se sacude rápido | ★ |
| S037 | `sfx_dano` | el jugador recibe daño [hurt] | 0,25 s | 3 | golpe sordo + respiración corta (sin voz con palabras) | ↑ |
| S038 | `sfx_pocion` | tomar una poción [potion] | 0,6 s | 1 | grabar trago de botella + destello jsfxr *Powerup* | ↑ |
| S039 | `sfx_caer` | el jugador cae [death] | 1,0 s | 1 | cuerpo y equipo al piso + una nota grave; va con M42 | ♻ |
| S040 | `sfx_espada_llamas` | la espada se prende fuego (encender + loop corto) | 0,5 s + loop 2 s | 1 | antorcha que se enciende (Freesound CC0 "torch ignite") | ★ |
| S041 | `sfx_bloqueado` | golpe que no hace nada (pared, objeto) | 0,15 s | 2 | piedra contra piedra corta | ★ |

---

## 4. Enemigos

| # | Archivo | Descripción | Dura | Var. | Fuente | |
|---|---|---|---|---|---|---|
| S050 | `sfx_esqueleto_alerta` | te ve | 0,4 s | 2 | traqueteo de huesos (grabar palitos de madera en una caja) | ★ |
| S051 | `sfx_esqueleto_aviso` | se prepara para pegar (el destello rojo) | 0,3 s | 1 | espada que raspa la vaina | ★ |
| S052 | `sfx_esqueleto_ataque` | tajo del esqueleto | 0,25 s | 2 | como S030 pero más áspero | ★ |
| S053 | `sfx_esqueleto_muere` | se desarma [bones] | 0,8 s | 2 | huesos de madera que caen y rebotan | ↑ |
| S054 | `sfx_murcielago_aleteo` | aleteo en loop mientras vuela | loop 1 s | 1 | tela o abanico (grabar) | ★ |
| S055 | `sfx_murcielago_chillido` | despierta y avisa | 0,3 s | 2 | jsfxr *Laser* en seno, freq 0,8, slide −0,2, muy corto; filtrado | ★ |
| S056 | `sfx_murcielago_picada` | se lanza | 0,3 s | 1 | silbido de aire que sube | ★ |
| S057 | `sfx_murcielago_muere` | cae | 0,4 s | 1 | chillido corto + golpe chico | ★ |
| S058 | `sfx_baba_agacha` | se agacha (aviso) | 0,3 s | 1 | squish lento (grabar gelatina apretada) | ★ |
| S059 | `sfx_baba_salto` | salta | 0,2 s | 2 | boing húmedo | ★ |
| S060 | `sfx_baba_cae` | cae y pega | 0,25 s | 2 | splat (grabar barro en la mano) | ★ |
| S061 | `sfx_baba_muere` | queda el charco | 0,5 s | 1 | splat largo + burbujas | ★ |
| S062 | `sfx_arquero_tensa` | tensa el arco | 0,5 s | 1 | soga que cruje (grabar una cuerda tensándose) | ★ |
| S063 | `sfx_arquero_dispara` | suelta la flecha | 0,3 s | 2 | Kenney RPG Audio (`bowRelease`-like) o cuerda de guitarra apagada | ★ |
| S064 | `sfx_flecha_clava` | flecha en madera o piedra | 0,2 s | 2 | Kenney Impact Sounds | ★ |
| S065 | `sfx_gusano_cava` | el gusano de roca cava (loop) | loop 2 s | 1 | grava revuelta (grabar piedritas en una caja) | ★ |
| S066 | `sfx_gusano_sale` | emerge | 0,8 s | 1 | derrumbe chico + rugido grave | ★ |
| S067 | `sfx_gusano_rugido` | ruge | 1,2 s | 1 | **IA**: `low rumbling roar of a giant rock worm, gravel, cave` | ★ |
| S068 | `sfx_capitan_embestida` | carga con el escudo | 0,6 s | 1 | pasos rápidos de metal + aire | ★ |
| S069 | `sfx_capitan_choque` | choca contra una columna y queda aturdido | 0,8 s | 1 | golpe metálico fuerte + piedra + campanita de aturdido | ★ |
| S070 | `sfx_capitan_escudo_roto` | el escudo se parte | 0,9 s | 1 | madera que se quiebra + metal que cae | ★ |
| S071 | `sfx_capitan_refuerzos` | llama refuerzos | 1,0 s | 1 | cuerno corto (grabar soplando una botella) | ★ |
| S072 | `sfx_rey_paso` | paso pesado del Rey Esqueleto | 0,3 s | 3 | golpe grave de piedra | ★ |
| S073 | `sfx_rey_salto` | salto que sacude la sala | 1,2 s | 1 | golpe muy grave + derrumbe de polvo | ★ |
| S074 | `sfx_rey_invoca` | invoca huesos | 1,0 s | 1 | huesos que suben de la tierra + zumbido grave; **IA** si no sale | ★ |
| S075 | `sfx_rey_fase` | cambio de fase | 0,8 s | 1 | S070 más grande | ★ |
| S076 | `sfx_baba_reina` | la Baba Reina se divide | 0,6 s | 1 | splat grande que se separa | ★ |
| S077 | `sfx_barril_mecha` | mecha del barril explosivo (loop) | loop 1 s | 1 | chisporroteo (Freesound CC0 "fuse burning") | ★ |
| S078 | `sfx_explosion` | el barril explota [boom] | 1,2 s | 2 | Kenney o Freesound CC0, con más cola de polvo | ↑ |

---

## 5. Puzzles

| # | Archivo | Descripción | Dura | Var. | Fuente | |
|---|---|---|---|---|---|---|
| S080 | `sfx_placa_baja` / `_sube` | placa de presión que baja y que sube | 0,3 s | 1 c/u | piedra que se hunde con clic | ★ |
| S081 | `sfx_bloque_empuja` | bloque que se arrastra (loop) [push] | loop 1 s | 1 | grabar una caja pesada arrastrada en baldosa | ↑ |
| S082 | `sfx_bloque_tope` | el bloque llega y frena | 0,3 s | 1 | golpe sordo de piedra | ★ |
| S083 | `sfx_palanca` | palanca [lever] | 0,4 s | 1 | metal oxidado que cruje y traba | ↑ |
| S084 | `sfx_palanca_tictac` | cuenta regresiva de la palanca con tiempo (loop) | loop 1 s | 1 | tic-tac de madera; el último segundo más rápido | ★ |
| S085 | `sfx_reja_abre` / `_cierra` | reja interior | 0,8 s | 1 c/u | cadena + hierro que sube; cierre: golpe | ★ |
| S086 | `sfx_brasero` | brasero que se enciende [ignite] | 0,6 s | 1 | fuego que prende (ver S040) | ↑ |
| S087 | `sfx_antorcha` | antorcha de puzzle que se enciende | 0,4 s | 1 | fuego chico | ★ |
| S088 | `sfx_rayo` | rayo de luz activo (loop) | loop 2 s | 1 | zumbido tonal suave (jsfxr seno sostenido + chorus) | ★ |
| S089 | `sfx_cristal` | el rayo toca un cristal [crystal] | 0,6 s | 1 | copa de vidrio golpeada (grabar) | ↑ |
| S090 | `sfx_ojo_abre` | el ojo de piedra se abre | 0,8 s | 1 | piedra que rueda + brillo | ★ |
| S091 | `sfx_pozo` | caer en un pozo | 0,8 s | 1 | aire que baja + golpe lejano | ★ |
| S092 | `sfx_oleada` | empieza una oleada | 0,6 s | 1 | tambor grave + cuerno corto | ★ |
| S093 | `sfx_sala_limpia` | sala limpia, las puertas se abren | 0,8 s | 1 | campanita + piedras que se destraban | ★ |
| S094 | `sfx_hueco` / `sfx_derrumbe` | pared hueca golpeada y pared que cae [hollow, crumble] | 0,3 / 1,2 s | 2 / 1 | madera hueca; derrumbe de ladrillos | ↑ |

---

## 6. Puertas, llaves, cofres

| # | Archivo | Descripción | Dura | Var. | Fuente | |
|---|---|---|---|---|---|---|
| S100 | `sfx_puerta_madera` | puerta de casa o de sala [door] | 0,6 s | 2 | grabar una puerta de madera que se abre | ↑ |
| S101 | `sfx_puerta_golpe` | golpear la puerta de un vecino | 0,5 s | 2 | tres golpes de nudillos en madera | ★ |
| S102 | `sfx_cerrojo` | abrir un cerrojo con llave | 0,6 s | 1 | llave en cerradura + clac | ★ |
| S103 | `sfx_puerta_jefe` | puerta grande del jefe | 2,0 s | 1 | piedra pesada que se arrastra + eco | ★ |
| S104 | `sfx_puerta_cierra` | las puertas se traban al empezar una pelea | 0,5 s | 1 | golpe de piedra seco | ★ |
| S105 | `sfx_llave` | levantar una llave | 0,4 s | 1 | llavero (grabar) + brillo corto | ★ |
| S106 | `sfx_llave_grande` | llave del jefe | 0,8 s | 1 | S105 más grave + M47 | ★ |
| S107 | `sfx_cofre_comun` | abrir cofre común | 0,7 s | 1 | bisagra + tapa de madera; Kenney RPG Audio (`doorOpen`) | ★ |
| S108 | `sfx_cofre_grande` | cofre de equipo | 1,2 s | 1 | bisagra lenta + brillo + M47 | ★ |
| S109 | `sfx_escalera` | bajar o subir una escalera [stairs] | 0,6 s | 1 | pasos rápidos en piedra con eco | ↑ |

---

## 7. Magia, portal, objetos

| # | Archivo | Descripción | Dura | Var. | Fuente | |
|---|---|---|---|---|---|---|
| S110 | `sfx_portal_abre` | el portal se abre [portal_open] | 1,2 s | 1 | jsfxr *Powerup* lento + campanas con reverb; o **IA**: `magical portal opening, soft shimmer, warm` | ♻ |
| S111 | `sfx_portal_loop` | zumbido del portal abierto | loop 3 s | 1 | coro o zumbido suave con chorus | ★ |
| S112 | `sfx_portal_entra` | atravesar el portal [portal] | 0,8 s | 1 | aire + brillo que baja | ↑ |
| S113 | `sfx_pergamino` | leer el pergamino de regreso [scroll_read] | 1,0 s | 1 | papel que se desenrolla (grabar) + brillo | ♻ |
| S114 | `sfx_altar` | recibir una bendición | 1,5 s | 1 | campana grave + coro corto sin palabras | ★ |
| S115 | `sfx_fuente_cura` | la fuente de descanso cura | 1,0 s | 1 | agua + brillo ascendente | ★ |
| S116 | `sfx_moneda` | levantar una moneda [coin] | 0,15 s | 3 | grabar una moneda cayendo en otras | ↑ |
| S117 | `sfx_moneda_llega` | la moneda llega al contador | 0,08 s | 1 | campanita aguda muy corta (el juego le sube el tono en racha) | ★ |
| S118 | `sfx_monedas_salto` | lluvia de monedas del remate | 0,8 s | 1 | puñado de monedas al piso | ★ |
| S119 | `sfx_material` | levantar un material | 0,2 s | 2 | tela o cuero (grabar) | ★ |
| S120 | `sfx_nivel` | subir de nivel [levelup] | — | — | se cubre con M44 | ↑ |
| S121 | `sfx_yunque` | mejorar el arma [anvil] | 0,8 s | 2 | martillo en hierro (grabar un martillo en una pieza de metal) | ↑ |
| S122 | `sfx_caja_musica_abre` | abrir la caja de música del eco | 0,6 s | 1 | cuerda de caja de música + clic | ★ |

---

## 8. Ambientes de la aldea y la región ♻

Loops de 30–60 s, **estéreo**, OGG, sin eventos fuertes (un pájaro que grita muy fuerte se nota en cada vuelta). Hoy son dos sintetizados: `ambiente_dia.wav` y `ambiente_noche.wav`.

| # | Archivo | Descripción | Dura | Fuente | |
|---|---|---|---|---|---|
| S130 | `amb_dia.ogg` | pájaros, viento suave en hojas, lejos | 60 s | Freesound CC0 "countryside birds ambience" | ♻ |
| S131 | `amb_noche.ogg` | grillos, alguna lechuza lejana, viento | 60 s | Freesound CC0 "crickets night ambience" | ♻ |
| S132 | `amb_amanecer.ogg` | pájaros que despiertan, gallo lejano una vez | 40 s | Freesound CC0 | ★ |
| S133 | `amb_plaza_fuente.ogg` | agua de la fuente (sonido por posición) | 20 s | grabar una canilla o una fuente | ★ |
| S134 | `amb_arroyo.ogg` | arroyo | 30 s | Freesound CC0 "stream" | ★ |
| S135 | `amb_cascada.ogg` | cascada del Bosque Viejo | 30 s | Freesound CC0 "waterfall" | ★ |
| S136 | `amb_lago.ogg` | orilla del lago, agua que lame la madera | 30 s | Freesound CC0 "lake shore lapping" | ★ |
| S137 | `amb_bosque.ogg` | bosque viejo: hojas, crujidos, pájaro raro | 60 s | Freesound CC0 | ★ |
| S138 | `amb_herreria.ogg` | fragua que ruge y martillo cada tanto | 30 s | grabar o Freesound CC0 "forge bellows" | ★ |
| S139 | `amb_posada.ogg` | murmullo de gente, vasos, risa | 40 s | Freesound CC0 "tavern crowd"; sin palabras entendibles | ★ |
| S140 | `amb_casa.ogg` | fuego de hogar que crepita | 30 s | Freesound CC0 "fireplace" | ★ |
| S141 | `amb_molino.ogg` | molino roto que cruje con el viento | 20 s | madera que cruje (grabar) | ★ |
| S142 | `sfx_campana` | campana de la aldea (mediodía, festival) | 4 s | Freesound CC0 "church bell single" | ★ |
| S143 | `amb_festival.ogg` | gente festejando (debajo de M13) | 40 s | Freesound CC0 | ★ |

## 9. Ambientes de la mazmorra

| # | Archivo | Descripción | Dura | Fuente | |
|---|---|---|---|---|---|
| S150 | `amb_mazmorra.ogg` | viento de cueva grave, gotas espaciadas | 60 s | Freesound CC0 "cave ambience" | ★ |
| S151 | `amb_antorcha.ogg` | antorcha que crepita (por posición) | 10 s | Freesound CC0 "torch crackle" | ★ |
| S152 | `sfx_gota` | una gota que cae, suelta | 0,3 s × 4 | grabar gotas en un balde con agua | ★ |
| S153 | `amb_gruta.ogg` | piso 2: burbujeo suave, zumbido de hongos | 40 s | **IA** o jsfxr + reverb | ★ |
| S154 | `amb_minas.ogg` | piso 3: madera que cruje, metal lejano, viento | 40 s | Freesound CC0 | ★ |
| S155 | `amb_osario.ogg` | piso 4: velas, aire quieto, nada de susurros | 40 s | Freesound CC0 "room tone stone" | ★ |
| S156 | `amb_camara.ogg` | piso 5: braseros grandes, eco amplio | 40 s | Freesound CC0 "large fire" con reverb | ★ |

---

## 10. Pesca, animales, secretos y clima

| # | Archivo | Descripción | Dura | Var. | Fuente | |
|---|---|---|---|---|---|---|
| S160 | `sfx_pesca_lanza` | lanzar la caña | 0,5 s | 2 | vara que silba + carrete que suelta | ★ |
| S161 | `sfx_pesca_agua` | la boya cae al agua | 0,3 s | 2 | piedrita en un balde [pebble] | ↑ |
| S162 | `sfx_pesca_pica` | pica un pez (tirón de la boya) | 0,2 s | 2 | plop rápido | ★ |
| S163 | `sfx_pesca_carrete` | recoger (loop) | loop 1 s | 1 | carrete de caña o engranaje chico | ★ |
| S164 | `sfx_pesca_tension` | la línea tensa, a punto de cortarse | loop 1 s | 1 | cuerda que cruje | ★ |
| S165 | `sfx_pesca_salta` | el pez salta fuera del agua | 0,5 s | 2 | chapoteo | ★ |
| S166 | `sfx_pesca_saca` | sacar el pez | 0,6 s | 1 | agua que chorrea + aleteo en la mano | ★ |
| S167 | `sfx_pesca_escapa` | se escapó | 0,5 s | 1 | línea floja + chapoteo que se aleja | ★ |
| S170 | `sfx_gallina` | cacareo | 0,5 s | 3 | Freesound CC0 | ★ |
| S171 | `sfx_pato` | graznido | 0,4 s | 3 | Freesound CC0 | ★ |
| S172 | `sfx_gato` | maullido (secreto del gato) | 0,6 s | 2 | Freesound CC0 o un gato que conozcas | ★ |
| S173 | `sfx_ranas` | ranas del lago de noche (loop) | 20 s | 1 | Freesound CC0 | ★ |
| S174 | `sfx_aleteo_paloma` | palomas que vuelan (Elías las cuida) | 0,8 s | 2 | Freesound CC0 "pigeon flap" | ★ |
| S175 | `sfx_pez_chapoteo` | pez que salta solo en el lago | 0,4 s | 2 | chapoteo chico | ★ |
| S180 | `sfx_secreto_runa` | una runa se enciende | 0,8 s | 1 | piedra + campana suave | ★ |
| S181 | `sfx_secreto_hongos` | círculo de hongos (bendición) | 1,0 s | 1 | jsfxr *Powerup* con eco | ★ |
| S182 | `sfx_estatua` | interacción con la estatua de los Diez | 1,2 s | 1 | campana grave lejana | ★ |
| S183 | `sfx_cama` | acostarse a dormir | 0,8 s | 1 | sábanas y madera (grabar) | ★ |
| S190 | `amb_lluvia.ogg` | lluvia (si se agrega clima) | 60 s | — | Freesound CC0 | ★ futuro |
| S191 | `amb_viento_fuerte.ogg` | viento fuerte | 40 s | — | Freesound CC0 | ★ futuro |
| S192 | `sfx_trueno` | trueno lejano | 3 s | 3 | Freesound CC0 | ★ futuro |

---

## 11. Voces de diálogo (sin palabras)

Hoy hay un solo sonido de "hablar" para todos [talk]. Una voz por personaje hace que se reconozcan sin leer el nombre. Son sílabas sin sentido, muy cortas, que el juego encadena mientras aparece el texto.

- Formato: `sfx_voz_<npc>_1..4.wav`, 0,05–0,1 s cada una, misma persona.
- Fuente: **grabar** a alguien diciendo "ba", "ma", "pa", "da" en su tono (cuenta como propio), o jsfxr *Blip* con distinto tono por NPC.
- NPCs: `elias` (grave, lento, cálido), `simon` (medio, rápido, alegre), `ines` (media aguda, cariñosa), `rosa` (media, clara), `bruno` (grave, seco), `marga` (aguda, risueña), `ramiro` (grave, cansado), `leo` (aguda, rápida), `fermin`, `clara`, `julian`, `tomas`, `parroquiano`, `viajera` (genéricas con tono distinto).
- **Simón suena como un amigo alegre, siempre.** Nada de tonos raros ni sombríos.
