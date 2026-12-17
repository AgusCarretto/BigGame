# Pantalla de personaje y HUD, ronda 1 (R3.9a)

Capturas de `tools/capturas_r3_9.gd -- a antes|despues 1` (1280 × 720). "Antes" es el HUD de la 0.20.0 (corazones chicos, el "+N" en el botón Menú) y la pestaña Equipo del menú (puntos con Confirmar y Cancelar); "después", el retrato en el HUD, los corazones al doble y la pantalla de personaje aparte. Ordenados por cuánto se notan.

| # | Defecto | Dónde | Regla | Estado |
|---|---|---|---|---|
| 1 | Los corazones (12 × 10) se pierden en el celular; con 20, la fila de abajo y la de arriba se leen como una mancha roja. | antes 01, 02 | 9 (lectura) | Arreglado: al doble, en escala entera, 10 por fila. |
| 2 | Los puntos sin repartir se avisan en el botón Menú, lejos de quién los usa. | antes 03 | 9 | Arreglado: retrato del personaje en el HUD con "+N" que late; abre Personaje. |
| 3 | Atributos no abría desde la captura: con la pantalla ya abierta (juego en pausa), `open_character` salía sin cambiar de vista. | después 07, 08 | — | Arreglado: si ya está abierta, cambia de vista. |
| 4 | El botón Mapa quedaba encima de la pantalla de personaje (misma capa). | después 05-12 | 6 (nada encimado) | Arreglado: la pantalla va en la capa 9. |
| 5 | La fila de nivel, oro y hora casi no se lee sobre pisos claros (apagada y, encima, con la transparencia del HUD). | después 02, 04 | 9 | Arreglado: va en el lienzo de la vida (nunca baja de 80 %), opaca y con contorno; sigue apagada por el color. |
| 6 | La barra de experiencia de la pantalla vieja mezclaba Confirmar, Cancelar y Listo: tres botones para un punto. | antes 08, 09 | 9 | Arreglado: mantener el "+" 0,5 s; soltar antes no gasta. |
| 7 | El anillo del "+" no se veía: se dibujaba por fuera del botón y la fila lo recortaba. | después 09 | 9 | Arreglado: el anillo va adentro del botón, alrededor del "+". |
| 8 | En la vista previa, las otras filas se achicaban y su "+" se salía de la tarjeta. | después 08 | 6 | Arreglado: las otras filas no cambian; la abierta crece un renglón por efecto y todo entra sobre los totales. |
| 9 | Después de gastar, la fila seguía en vista previa ("Fuerza 4 → 5") y el tope que sube contando quedaba escondido. | después 10-12 | 8 (que se vea el cambio) | Arreglado: la fila sale de la vista previa, el tope salta en dorado y el efecto cuenta hasta el valor nuevo. |
| 10 | La leyenda de la Bolsa ("Naranja: se pierde si caés") se cortaba contra el detalle. | después 13 | 6 | Arreglado: muestra naranja y "Se pierde si caés". |
| 11 | "Tier 1" en el texto en castellano. | después 06 | 9 | Arreglado: "Rango 1". |
| 12 | "Por tajo: Espada corta +2 18" (nombre y número pegados). | después 06 | 9 | Arreglado: "Espada corta +2 da 18, más…". |
| 13 | La barra del jefe, arriba al centro, se encimaba con el HUD desde 6 corazones al doble. | hud_layout_test | 6 | Arreglado: arriba a la derecha, debajo de Menú y Mapa (lo tuyo a la izquierda, lo del jefe a la derecha). |
| 14 | El aviso (y = 70) se encimaba con el HUD de 20 corazones. | hud_layout_test | 6 | Arreglado: baja a y = 78. |
| 15 | El "+N" del retrato salía del marco y casi tocaba el "Nv". | después 03, 04 | 6 | Arreglado: adentro, sobre una placa oscura. |
| 16 | Faltaba la nota que sube con cada punto. | — | 8 | Arreglado: `nota.wav` propia (`musica.js`), con el tono de la escala según el nivel del atributo. |
