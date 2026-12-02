# R1 · Recorrido de jugador nuevo

Partida nueva desde la carga hasta vencer al Capitán Esqueleto y volver a la aldea (v0.11.1, 2026-12-02). Las capturas las sacó un script temporal: carga, título, prólogo, creación y despertar reales; caminata por la aldea con el joystick siguiendo el camino a pie de la grilla; dentro del piso 1, el jugador salta de sala en sala sin resolver los puzzles. Los números medidos están en [datos_medidos.txt](datos_medidos.txt).

**Marcas:** 🟥 alguien nuevo se pierde · 🟧 alguien nuevo se satura · 🟩 funciona.

## Tiempos

| Tramo | A pie (110 px/s) |
|---|---|
| Puerta de tu casa → plaza | 5,9 s (20 tiles) |
| Puerta de tu casa → boca de la mazmorra, directo | **15,7 s** (54 tiles) |
| Puerta de tu casa → casa de Elías (lo que pide Simón) | 22,0 s (76 tiles) |
| Casa de Elías → boca | 25,6 s (88 tiles) |
| Plaza → boca | 15,2 s (el diseño pedía unos 15 s: se cumple) |
| **Medido en el recorrido** (casa → plaza → Elías → boca, con entrar y salir) | **45,6 s de caminata**; de las 8:00 a las 9:05 del reloj del juego |

- **Sabiendo adónde ir,** de "Nueva partida" a la primera sala de la mazmorra hay unos 2 a 3 minutos: prólogo de unos 35 s (se puede saltar), creación de 30 a 90 s, despertar de unos 20 s y 20 s de caminata.
- **Sin saberlo,** que es lo normal hoy, no hay tope. Nada en el juego nombra la mazmorra antes del cartel que está en la boca. Cruzar la región entera lleva unos 45 s, y hay 45 cosas que tocar en el camino.
- El tiempo no es el problema: el camino es corto. El problema es que **no se sabe que hay que ir ni hacia dónde**.

## Paso a paso

| # | Captura | Qué sabe el jugador | Qué cree que tiene que hacer | Adónde va y por qué |
|---|---|---|---|---|
| 1 | `01_carga` | nada | esperar | — |
| 2 | `02_titulo` | Que hay una aldea, un lago y **una cueva grande junto al lago**. | Jugar. | "Nueva partida". 🟧 La ilustración pone la cueva al lado del lago; en el juego está al norte, en un acantilado del bosque. Es una pista falsa sin querer. |
| 3–5 | `03_prologo_cuadro1`, `04_prologo_cuadro3`, `05_prologo_cuadro5` | Diez viajeros encerraron algo que se come la luz; el mal va a volver; "va a nacer alguien que va a salvar al mundo"; una noche sin luz hace 17 años. | Que la historia viene por ahí. | 🟩 Buen gancho, con ilustraciones muy por encima del resto. No dice que el elegido sea el jugador. |
| 6 | `06_creacion` | — | Elegir cuerpo, nombre y colores. | 🟩 Clara. |
| 7–8 | `07_despertar_simon_1`, `08_despertar_simon_3` | Simón es su amigo; "Don Elías te está buscando"; "Dale, te acompaño". | Ir con Simón a ver a Elías. | Sale de la casa esperando encontrar a Simón. |
| 9 | `09_casa_sola_despues_del_despertar` | — | Salir. | 🟥 **Simón no está.** A esa hora su rutina lo tiene pescando en el muelle, a 928 px. La promesa "te acompaño" se rompe en el primer segundo de control. |
| 10 | `10_diario_dia1` | "Nada por ahora. Buscá un "!" sobre alguien o mirá el tablero de la plaza". | Buscar un "!" o el tablero. | 🟥 El diario no sabe que Elías te busca ni que existe la mazmorra, y manda a buscar misiones secundarias. Además, el mapa de la región queda cortado contra el borde derecho. |
| 11 | `11_aldea_al_salir_de_casa` | Un camino de tierra este-oeste, la herrería, faroles, un granjero y la estatua (tapada por los botones). | ¿Dónde vive Elías? | 🟧 **22 cosas usables a menos de 900 px** de la puerta (6 puertas de vecinos para golpear, 6 puertas para entrar, 4 NPCs, la estatua, el pozo, el tablero, el cofre, una runa y un punto de pesca) y 10 carteles en la región. Ninguna dice "Elías" ni "Mazmorra" desde acá. El único "!" del día 1 es Doña Inés (las gallinas), que manda a recorrer todo el mapa. 🟥 La boca está 54 tiles al norte (5 pantallas), detrás del bosque. Desde acá no se ve ni se intuye. |
| 12–13 | `12_camino_a_la_plaza_1`, `13_plaza` | Plaza grande: fuente, cofre, tablero, bancos, pozo, NPCs. | Leer el tablero. | 🟧 Es lo más brillante y abierto, y queda al **sur** de tu casa: el ojo va para el lado contrario a la mazmorra. No hay un poste con flechas ni un camino distinto hacia el norte. La estatua de los Diez (el objeto central de la historia) queda debajo del HUD y parece "una piedra con símbolos que parece un botón" (ojos nuevos). |
| 14–16 | `14_…_elias_1`, `15_…_elias_2`, `16_puerta_de_elias` | Hay un cartel "Casa de Don Elías" recién en la puerta. | Entrar. | Para llegar hay que saber que vive en la colina del este. Tarda 22 s desde tu casa, para el lado contrario a la boca. 🟩 La puerta, con su cartel, globito y "Entrar", se lee perfecto. |
| 17–18 | `17_casa_de_elias_adentro`, `18_elias_saludo` | Elías: "Cada hueso de allá abajo cuenta una historia. **Contame qué encontraste.**" Opciones: Encargos, Chau. | Que le hable de algo que no hizo. | 🟥 **Es el momento más grave.** El jugador hizo lo que le pidieron y Elías no tiene nada que decirle. No está la escena de la leyenda (historia.md §11.3), así que nadie dice "bajá". Los encargos ("Vencé a tu primer esqueleto"…) suponen que ya sabés dónde están los esqueletos. |
| 19 | `19_camino_a_la_mazmorra_1` | Un camino de tierra hacia el norte, entre árboles. | Seguirlo por inercia. | 🟥 El camino a la mazmorra es tierra, igual que el de cualquier casa. Mundo.md §3.1 decía "empedrado = lugares importantes". No hay humo, luz ni nada que se vea por encima de los árboles. |
| 20 | `20_boca_de_la_mazmorra` | "Mazmorra", con flecha y "Entrar". | Entrar. | 🟩 Se lee. 🟧 Pero es un arco oscuro chico en la roca: no tiene braseros, piedra partida, columnas ni luz (mundo.md §3.4). Se descubre recién en la última pantalla. |
| 21 | `piso1_01_entrada` | Puerta con candado al norte, salidas a los costados. | Ir a un costado. | 🟩 El cerrojo se ve primero, como pide el diseño. 🟧 Falta el cartel de controles, la tiza de Simón y Leo y la piedra de los Diez (mazmorra-zona1.md §11, sala 1): la sala que tendría que enseñar no enseña nada. |
| 22 | `piso1_02_babas_pelea` | Se baja la reja; babas. | Pelear. | 🟩 La pelea se lee. 🟧 Para ser la primera pelea del juego son 2 oleadas (3 babas, y después 2 más y un murciélago) con la reja bajada, sin ningún enemigo solo antes para probar el golpe. |
| 23 | `piso1_04_placas` | Placas y bloque. | Empujar. | 🟩 Se entiende al toque. |
| 24 | `piso1_03_palancas_opcional` | Palancas y gemas de colores. | Probar. | 🟩 Se entiende por color. 🟧 Es **opcional**: quien va al oeste primero puede terminar el piso sin haber aprendido la palanca de tiempo. |
| 25 | `piso1_05_antorchas` | Brasero y antorchas apagadas. | ¿Prenderlas? ¿Con qué? | 🟧 Nada enseña que la espada se prende al tocar el brasero (ojos nuevos: "no hay nada que me lo enseñe"). |
| 26 | `piso1_06_barriles_opcional` | Barriles y una grieta. | — | 🟧 El barril explosivo queda tapado por el botón de la poción. La sala es opcional y es la única que enseña lo de las bombas antes del piso 3. |
| 27 | `piso1_08_encrucijada` | Puerta grande con candado dorado, otra con candado, cofre detrás de reja, 0 llaves. | ¿De dónde salen las llaves? | 🟥 La primera sala que satura (ojos nuevos: "abrumado: mucho"): tres cerraduras distintas a la vista sin saber qué abre qué. |
| 28 | `piso1_07_murcielagos` | Emboscada. | Pelear. | 🟧 Los murciélagos dormidos son "dos garabatos rosados" que casi no se leen. |
| 29 | `piso1_12_eco_secreto` | Charco y hongos que brillan. | Abrir el cofre. | 🟩 Un rincón lindo, con identidad propia. |
| 30 | `piso1_09_llave_grande` | Tres placas, tres bloques, brasero, palanca de reinicio y reja verde. | Adivinar el orden. | 🟧 Bien como examen final si antes se aprendió todo. Si se salteó la sala 3, no. |
| 31–33 | `piso1_10_elite_entrada`, `…_capitan_embestida`, `…_capitan_vencido` | Nombre, barra, aviso rojo de la embestida. | Esquivar de costado. | 🟩 El aviso es clarísimo. 🟥 La victoria no tiene remate: la barra se vacía y no pasa nada que se lea de un vistazo (no hay pausa larga, cámara lenta, columna de luz ni cartel). |
| 34–35 | `piso1_11_descanso`, `piso1_11_altar_bendiciones` | Fuente, altar y escalera. | Elegir bendición. | 🟩 El panel del altar es la mejor pantalla de la mazmorra. 🟧 La fuente del descanso es la de la plaza, que bajo la luz ámbar queda naranja y no parece piedra. |
| 36 | `piso1_mapa` | Mapa del piso. | Ubicarse. | 🟥 No se ve bien dónde estás, hay cofres dibujados fuera de las salas (los nichos), la calavera del élite sigue después de vencerlo y el aviso "Bendición: …" tapa el título. |
| 37 | `vuelta_boca_de_la_mazmorra` | De vuelta en la boca, a las 12:02. | ¿Y ahora? | 🟥 Nadie espera: falta "¡Volviste! Traje dos manzanas" de Simón (§11.5). Los dos carteles ("Mazmorra" y "Agus · Aldea") quedan encimados. |
| 38 | `vuelta_plaza` | Elías está en la plaza (su rutina de la tarde). | Contarle. | 🟧 No tiene nada nuevo que decir (no está §11.6, "las puertas"). Volver no tiene premio narrativo. |
| 39 | `39_extra_menu_abierto` | El Menú es de desarrollo: pisos 1 a 5, sala y mazmorra de prueba, abrir puertas, áreas de golpe, FPS. | — | 🟧 Lo ve cualquier tester, y con él se puede saltar a cualquier piso. |

## Lo que hay en los primeros 5 minutos en la aldea

| Tipo | Qué hay | ¿Hace falta ahora? |
|---|---|---|
| **Interfaz fija** | vida, barra de experiencia y nivel, oro, reloj, botones Bolsa y Menú, poción, esquive, ataque (con verbo) y joystick | vida, joystick, ataque y esquive. El resto puede esperar. |
| **NPCs afuera a las 8:00** | 8 (Simón, granjero, mozo, vecina, aldeana, aldeano, Ramiro y Marga), más los que están adentro | **Simón y Elías.** Hoy Simón está lejos y Elías encerrado en su casa. |
| **Cosas usables en la región** | 45: 8 hablar, 11 entrar, 12 golpear puertas de vecinos, 5 runas (tocar), 5 mirar (estatua, pozo y promesas), 1 tablero, 1 cofre, 1 pesca | **1: la boca.** Después, la casa (dormir). |
| **Carteles** | 10: Ramiro, Carpintería, "Casa: descansar", Herrería, Pociones, Posada, Casa de Don Elías, Doña Inés, Fermín y Simón, Mazmorra | 2 o 3 (casa, Elías, mazmorra) |
| **Misiones** | "!" de Doña Inés (5 gallinas por todo el mapa), tablero con 2 pedidos, 10 encargos de Elías | 0 antes de la primera bajada |
| **Sistemas** | tienda y herrería (con horario de atención y carteles de "Cerrado"), cofre de guardado, pesca, registro de pesca, diario, puntos, día y noche, secretos (runas, baldosa y gato, árbol hueco, hongos), promesas (cascada, bodega, isla, pozo) | 0 antes de la primera bajada |

**De unos 25 elementos, el jugador necesita 3 o 4 en los primeros minutos:** moverse, saber que tiene que bajar, saber hacia dónde, y pelear al llegar. Todo lo demás compite con eso y no tiene una jerarquía visual que lo ordene.
