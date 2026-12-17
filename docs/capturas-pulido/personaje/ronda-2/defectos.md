# Pantalla de personaje y HUD, ronda 2 (R3.9a)

Capturas de `tools/capturas_r3_9.gd -- a antes|despues 2 [en]` en tamaño de celular (2340 × 1080, la base 640 × 360 al triple), en castellano y en inglés. Se suman el foco del mando, Atributos sin puntos y el aviso de puntos. "Antes" es el final de la ronda 1.

| # | Defecto | Dónde | Regla | Estado |
|---|---|---|---|---|
| 1 | Con el mando, mantener A no gastaba el punto: `ui_accept` de Godot 4.7 trae Enter y Espacio, no el A (tampoco apretaba los botones del menú). | test con mando | — | Arreglado: `Controls` suma A a `ui_accept`. |
| 2 | Tocar Menú justo después de cerrar Personaje no hacía nada: durante el desliz de salida, el fondo oscuro seguía atajando el toque. | test con toques | — | Arreglado: al cerrar, la pantalla deja de recibir toques enseguida. |
| 3 | Mientras volaba el punto, la fila quedaba con un renglón vacío (sin qué hace y sin el valor). | antes 10 | 6 | Arreglado: muestra el valor de antes y, al llegar la estrella, cuenta hasta el nuevo. |
| 4 | La estrella cruzaba el texto "1 punto para repartir". | antes 10 | 6 | Arreglado: salta de la estrella de la cabecera al ícono del atributo, justo debajo. |
| 5 | La cuenta pasaba por "+11,1 %" entre +9 % y +12 %. | ronda 1, después 11 | 9 | Arreglado: si los dos valores son enteros, la cuenta también. |
| 6 | La rayita azul de experiencia al pie del retrato se leía como un error (y repetía la barra de al lado). | antes 01-04 | 6 | Arreglado: fuera del retrato. |
| 7 | Con el mando, al gastar el último punto el foco quedaba en un "+" apagado. | antes 14 | 9 | Arreglado: vuelve a la pestaña. |
| 8 | "0/4" al lado del pedazo no decía qué contaba. | antes 05 | 9 | Arreglado: "Pedazos" arriba, el pedazo y la cuenta abajo. |
| 9 | El detalle del arma decía el daño dos veces ("Rango 1 · Daño 18" y "Espada corta +2 da 18…"). | antes 06 | 9 | Arreglado: el arma y la coraza muestran el rango y, abajo, de dónde sale el total. |
| 10 | El "+1" de la pestaña Atributos tocaba el borde de arriba. | antes 07-13 | 6 | Arreglado: dos píxeles más adentro. |
| 11 | Probado en inglés: "Gear", "Stats", "2 points to spend", "Tap + to see; hold it to raise.", "See in the Bag", "Pieces" y la Bolsa entran sin cortarse. | antes_en, despues_en | 6 | Sin cambios. |

Quedan para después (anotados, no tapan nada): la hora queda lejos del resto con 20 corazones (va alineada al borde derecho del marco, como desde R3.8a) y los totales muestran ícono y valor sin nombre (el nombre está en el desglose al tocarlos).
