# v0.2 — Ciclo completo mínimo (diseño)

Pedido del 2026-11-30, trabajo autónomo de noche. Base: [GDD](../../gdd-roguelite.md) §4-§6 y §9, CLAUDE.md. Prioridad 1: gráficos y fluidez al nivel de la mazmorra.

## Para qué
Jugar el bucle entero: aldea → bajar → pelear y juntar oro → volver o morir → gastar → bajar de nuevo.

## Qué entra
- **Oro y botín:**
  - los enemigos sueltan oro (cantidad por tipo en `data/enemies.json`, más un extra por piso);
  - las monedas saltan al caer y un imán suave las trae cuando el jugador se acerca;
  - el HUD muestra el oro (guardado + el de la bajada) y el piso actual.
- **Aldea** (tiles OGA-BY de LPC Revised: pasto, caminos, casa con techo, puerta, ventanas, árboles, flores, fuente):
  - **plaza** con fuente;
  - **casa del protagonista:** entrar o tocar la puerta descansa y cura toda la vida;
  - **tienda:** mostrador con una tendera hecha con el generador (piezas CC0/OGA-BY) que vende pociones por oro;
  - **escalera** a la mazmorra;
  - luz de día cálida, sin antorchas, con sombras suaves de árboles y casas.
- **Bajada:**
  - piso 1 a 4; cada uno es una sala con la receta de mazmorra y una semilla distinta;
  - los planos y los enemigos están en `data/rooms/pisos.json` y aumentan de a poco (esqueletos, murciélagos y babas);
  - al limpiar la sala se abre una **escalera** para bajar y un **portal** para volver a la aldea;
  - en el piso 4, la escalera no aparece: solo el portal.
- **Muerte:** se pierde todo el oro de la bajada y un porcentaje del guardado (`data/economia.json`); se vuelve a la aldea con la vida llena. **Volver por el portal** suma el oro de la bajada al guardado.
- **Guardado** (`Save`, sección `partida`): oro guardado, pociones y piso más profundo alcanzado.
- **Menú de debug:** aldea, piso 1 a 4, sala de pruebas, áreas de golpe y contador.

## Qué no entra
Nivel y estadísticas, equipo, baúl, revivir pagando, bendiciones, élites, jefes, encargos, NPCs con diálogo largo, música, pantalla de inicio, intro, tutorial.

## Enfoques
- **Aldea:** la `Room` actual reusada con otra receta (pasto en vez de baldosas), o una escena aparte armada desde un plano propio. Se elige una escena aparte (`Village`) con su plano y su receta en `data/rooms/aldea*`: la aldea tiene casas de varios tiles, árboles y caminos que no encajan en el modelo de "sala con pared norte".
- **Transiciones:** un fundido a negro corto (0,25 s) entre escenas, con el mismo `Main`, para no recargar el HUD ni el audio.

## Lo que decide quien construye
Coordenadas de los tiles, cantidades de oro y precios (en `data/`), forma de la aldea. Las decisiones van a `docs/decisiones-ciclo1.md`.
