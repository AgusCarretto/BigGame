# Pesca, ronda 1 (R3.2): defectos

Capturas `antes_*.png` y `despues_*.png` en esta carpeta, a 1280 × 720 (`tools/capturas_pesca.gd -- <carpeta> antes_|despues_`).
Ordenados por cuánto se notan. Regla de la biblia entre paréntesis.

1. **El jugador pesca con la espada en la mano** (`antes_1` a `antes_8`): la hoja blanca se ve como una medialuna al costado y tapa la caña (§3.9, lectura). **Arreglado:** mientras se pesca, las capas del arma se esconden (`CharacterVisual.set_hidden`).
2. **Simón parado delante del jugador, entre él y el agua** (`antes_1` a `antes_5`): tapa la línea y el corcho (§3.9). **Arreglado:** se para detrás, del lado de tierra y un poco abajo, lejos de las barras.
3. **El corcho es un punto de 2 × 2** (`antes_2`, `antes_3`, `antes_8`): no se ve en el celular (§3.2, §3.9). **Arreglado:** corcho de 5 × 7 con contorno, rojo con brillo arriba, blanco abajo, línea de agua y onditas que salen mientras se espera.
4. **La barra de tensión se encima con el texto de ayuda y el farol** (`antes_4`, `antes_4b`: la barra roja tacha "se corta"). **Arreglado:** las barras van al costado del cuerpo, del lado de tierra, a la altura del pecho.
5. **Barras planas, rectángulos de un color** (`antes_1`, `antes_4`) (§3.1). **Arreglado:** marco con brillo arriba y sombra abajo, zonas de fondo (tranquila, cuidado, peligro rayado), relleno con borde claro y oscuro, marcas de distancia en la carga y borde rojo mientras el pez tira.
6. **La barra de distancia no dice qué es** (`antes_4`): una rayita celeste. **Arreglado:** lleva un pez chiquito que avanza a medida que lo acercás.
7. **La caña casi no se ve** (1 px marrón claro sobre el agua) (§3.2). **Mejorado:** más larga, con contorno oscuro, veta clara, mango de corcho, carrete y punta clara.
8. **El ícono de "Recoger" parece una señal de prohibido** (`antes_*`, botón de acción). **Arreglado:** carrete con eje, manivela con perilla y la línea saliendo.
9. **El botón dice "Recoger" antes de que pique** (`antes_1`, `antes_2`): engaña (tocar antes de tiempo espanta al pez). **Arreglado:** "Pescar" con el anzuelo hasta la picada; "Recoger" con el carrete en la pelea.
10. **La línea tensa se ve punteada y débil** (`antes_4b`) (§3.9). **Mejorado:** sombra de 1 px debajo de la línea, que la despega del agua.
11. **La lluvia no toca el agua** (`antes_8`): cae sobre el lago sin dejar marcas (§3.8, todo lo que puede moverse). **Arreglado:** las gotas hacen onditas chicas en el agua que se ve (`WaterLife.rain`, `data/clima.json` → `onditas_s`), y las gotas son un poco más visibles (`alfa`).
12. **El farol del muelle queda pegado al jugador en la punta** (todas). **Pendiente:** es el lugar de la captura (la punta del muelle); mover el farol es tocar el mapa de la región, fuera de esta ronda.
13. **El texto de ayuda ocupa tres renglones sobre el agua** (`antes_4`). **Pendiente:** se lee bien gracias al contorno; acortarlo es un cambio de texto del tutorial que conviene probar con jugadores.
