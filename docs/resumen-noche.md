# Resumen de la noche (v0.2, ciclo completo mínimo)

Publicado en https://aguscarretto.itch.io/biggame (canal `html5`, versión 0.2.0). Spec en [superpowers/specs/2026-11-30-v02-ciclo-design.md](superpowers/specs/2026-11-30-v02-ciclo-design.md). Las decisiones que tomé están en [decisiones-ciclo1.md](decisiones-ciclo1.md). Capturas en [capturas-v02/](capturas-v02/).

## Qué quedó hecho

- **Oro y botín:**
  - los enemigos sueltan monedas que saltan, giran y un imán suave las trae al acercarte;
  - hay más oro en pisos hondos;
  - el HUD muestra el oro guardado (dorado), el de la bajada (`+N` en verde) y el lugar.
- **Aldea** con arte OGA-BY de LPC Revised y luz de día cálida:
  - pasto con matas, plaza empedrada con cordón y fuente;
  - faroles, árboles con sombra y polen en el aire;
  - casa del protagonista y tienda, con techo de tejas, fachada de ladrillo, ventanas iluminadas y sombra.
- **Casa:** acercarse a la puerta cura toda la vida.
- **Tienda:** la tendera de la plaza vende pociones a 20 de oro (máximo 6).
- **Bajada:**
  - la entrada de piedra de la plaza lleva al piso 1;
  - hay 4 pisos con la receta de la mazmorra, cada uno con su semilla, y cada vez más enemigos (3, 4, 5 y 7, mezclando esqueletos, murciélagos y babas);
  - al limpiar un piso se abren la escalera para bajar y el portal de runas para volver (en el piso 4, solo el portal);
  - la vida se conserva entre pisos.
- **Volver vivo:** se guarda todo el oro de la bajada.
- **Morir:** se pierde el oro de la bajada y el 25% del guardado; el cartel dice cuánto, y se vuelve a la aldea con la vida llena.
- **Guardado:** oro, pociones y piso más hondo, entre partidas.
- **Menú de debug:** Aldea, Piso 1 a 4, Sala de pruebas, áreas de golpe y contador del muñeco.
- **Tests:** 17, todos verdes. Entre ellos, `tests/cycle_test.gd` es la **prueba de humo del recorrido completo:** aldea → 4 pisos limpiando y juntando oro → portal → tienda → casa → morir → guardado (40 checks).

## Qué no quedó o quedó a medias

- **Probado en un celular real:** no. Solo con los tests headless y las capturas en la PC.
- **Interacción:** se activa al pisar la zona (puerta, tendera, entrada). No hay botón "hablar" ni carteles de "tocá para…".
- **Escalera de los pisos:** es un hueco con escalones dibujado por código. Funciona, pero es lo más flojo de lo visual.
- **Música:** todavía no hay. Los sonidos nuevos (monedas, portal, tienda, compra, escalera) son Kenney CC0.
- **Tienda:** el texto "No te alcanza el oro" aparece aunque no hayas juntado nada todavía.
- **Fuera de este ciclo, como dice el spec:** el GDD dice que se baja "desde el último portal"; por ahora la entrada siempre lleva al piso 1.

## Qué probar primero en el celu

1. **El ciclo entero:** bajá por la entrada de la plaza, limpiá el piso 1, juntá las monedas (¿se siente bien el imán?) y fijate que se abran la escalera y el portal.
2. **Volver por el portal:** el oro tiene que pasar de verde a dorado y aparecer el aviso "+N de oro guardado".
3. **Comprar una poción** a la tendera y **descansar** en la casa después de un piso.
4. **Morir en el piso 3 o 4:** fijate si la pérdida de oro se siente justa o demasiado dura.
5. **La aldea en pantalla chica:** que la casa, la tienda y la entrada se lean, y que el aviso de arriba no tape nada.
6. **Fluidez al cambiar de lugar:** el negro corto al entrar a cada piso o a la aldea.
