# Decisiones del ciclo 1 (v0.2), tomadas sin consultar

Trabajo autónomo de la noche del 2026-11-30. Cada decisión dice qué elegí y por qué; cualquiera se puede cambiar.

1. **Descargas:** bajé más piezas de LPC Revised (mismo commit `f07f7f5`): terreno de verano, árboles, flores, plantas, techo a dos aguas, ventanas, puertas, carteles, escalera de cemento, mostrador, estante, maceteros, farol de exterior y fuente. Todas OGA-BY 3.0 según su `Credits.txt`. El lector `tools/arte/revised.js` ahora busca el `Credits.txt` en carpetas de arriba y compara nombres sin guiones ni "(all seasons)".
2. **Oro:** cada enemigo suelta un rango (`gold` en `data/enemies.json`: esqueleto 6-10, murciélago 2-4, baba 3-6), con un 35% más por cada piso pasando el 1. Se reparte en hasta 6 monedas que saltan y un imán de 72 px las trae. La sala de pruebas no da oro, para que no se pueda juntar infinito con los enemigos que reaparecen.
3. **HUD:** debajo de la vida va el oro guardado en dorado y, si hay, el de la bajada en verde (`+45`), y debajo el lugar (Aldea / Piso N / Sala de pruebas).
4. **Aldea:** escena propia (`Village`) con su plano y receta, no una `Room`: las casas de varios tiles, los árboles y la plaza no encajan en el modelo de sala con pared norte.
   - Las casas tienen techo de tejas planas (3 filas) y fachada de ladrillo de 3 filas: la del protagonista crema, la tienda roja.
   - El techo a dos aguas de LPC Revised viene en piezas diagonales que no se pueden armar bien sin probar a mano.
5. **Puerta, escalera y entrada a la mazmorra:** son arte propio dibujado por código. La puerta del sheet "15 Panel Door" viene en vista lateral de apertura, y no había una escalera hacia abajo ni un arco de entrada libres.
6. **Tienda:** la tendera (generador LPC, CC0/OGA-BY) atiende en la plaza, entre dos cajas, con una poción flotando arriba de la cabeza. Acercarse por delante abre la tienda.
   - Como su delantal solo tiene la animación de caminar, queda quieta en el cuadro "de pie" de caminar.
   - Precio de la poción: 20 de oro; máximo 6 pociones (`data/economia.json`).
7. **Descanso:** acercarse a la puerta de la casa cura toda la vida, si falta, y guarda la partida.
8. **Bajada:**
   - La entrada siempre lleva al piso 1 (el GDD dice "desde el último portal"; eso llega con los portales de zona).
   - La vida se conserva entre pisos y se recupera en la casa.
   - Los planos de los 4 pisos (`data/rooms/piso1..4.txt`) crecen en tamaño y enemigos: 3, 4, 5 y 7. Cada piso tiene su propia semilla de decoración.
9. **Salidas:** al limpiar la sala se abren a la vez la escalera (X) y el portal (O). El portal es un anillo de runas en el piso que se enciende en celeste y gira, con luz; la escalera aparece con un fundido y luz cálida. En el piso 4 solo está el portal (avisa "Último piso").
10. **Muerte:**
    - En la mazmorra se pierde todo el oro de la bajada y el 25% del guardado (`perdida_guardado`), y el botón dice "Volver a la aldea".
    - En la sala de pruebas no se pierde nada y "Reintentar" reinicia la sala.
    - Las pociones usadas no vuelven.
11. **Guardado:** sección `partida` de `Save` con oro guardado, pociones y piso más hondo. Se guarda al bajar, al volver, al morir, al comprar y al descansar.
12. **Transiciones:** se ve negro un instante y se aclara en 0,35 s. El cambio de lugar se aplica al final del cuadro, porque suele dispararse al pisar una zona (detección de física).
13. **La sala de combate de v0.1 ya no existe:** la reemplazan los 4 pisos. El menú tiene Aldea, Piso 1 a 4 y Sala de pruebas. "¡Sala limpia!" ya no aparece en los pisos: en su lugar se abren las salidas.
