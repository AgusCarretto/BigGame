# v0.1 — Combate en una sala (diseño)

Aprobado el 2026-11-29. Base: [GDD](../../gdd-roguelite.md) §7 y §12, [inventario de arte](../../arte-inventario.md) §7 (paper doll aprobado).

## Para qué
Que pelear se sienta bien en el celu antes de construir pisos, aldea o progresión.

## Etapas
- **Etapa 1:** proyecto base, herramienta de arte, sala, jugador, esqueleto, poción, sensación de golpe, morir y reiniciar, tests, export web. Cierra con commit, push y captura.
- **Etapa 2:** murciélago y baba (LPC Monsters). Se pregunta antes de empezarla.

## Qué entra
- **Proyecto:** Godot 4.7, 640×360, stretch `viewport` + `expand`, filtro Nearest, horizontal. Desde `core/` de Pozo Profundo: Save, Settings ("reducir efectos" incluido), Audio, `web_platform` y `web_storage_mirror`, más `test_base`, el runner de tests y los scripts de export y servidor web.
- **Textos:** todo con `tr()`. `i18n/textos.csv` con columnas `keys,en,es`. Un test exige que cada clave tenga los dos idiomas.
- **Herramienta de arte** (`tools/arte/importar.js`):
  - Lee `data/art/seleccion.json` y copia a `assets/` solo las capas, animaciones y recortes elegidos.
  - Genera `data/art/parts.json` y los créditos (`data/credits.json` para la pantalla y `CREDITS.md`).
  - Falla si una pieza de personaje no es CC0 u OGA-BY.
- **Licencias al exportar:** el export web falla si algún asset del juego tiene licencia sin confirmar en el registro. En la etapa 1 solo entran fuentes confirmadas:
  - generador LPC, verificado archivo por archivo;
  - LPC Tile Atlas (`Attribution.txt`), con las antorchas del atlas y no `fire.png` (Dungeon Elements está sin confirmar);
  - arte propio, como el icono de la poción;
  - las fuentes y sonidos que vienen de Pozo.
  
  El murciélago y la baba bloquean el export hasta confirmar su licencia.
- **Sala:**
  - Mazmorra con tiles del atlas, algo más grande que la pantalla, con la cámara siguiendo al jugador.
  - Paredes con colisión.
  - `CanvasModulate` para el ambiente y 3 antorchas con `PointLight2D` que titila.
- **Jugador:**
  - Paper doll (un Sprite2D por capa, shader de paleta y de destello) con el preset chico, todo CC0 u OGA-BY.
  - Joystick que aparece donde tocás en la mitad izquierda, más teclado.
  - **Ataque:** apunta solo al enemigo más cercano dentro del alcance y, mantenido, encadena `slash`, `backslash` y `halfslash`.
  - **Esquive:** impulso con cuadros de `jump`, estela, invulnerabilidad y recarga.
  - **Objeto:** poción. Hay N por sala, cura X, tiene recarga y no frena al jugador. Se muestran partículas verdes y el número de curación.
  - Barra de vida.
- **Esqueleto** (generador, OGA-BY): lento y resistente. Se acerca, avisa con una pausa y un brillo, y da un tajo con espada.
- **Sensación de golpe:**
  - destello blanco, retroceso, pausa de unos 60 ms, sacudida leve y números de daño;
  - la muerte es destello, fundido y partículas;
  - "reducir efectos" saca la sacudida y el destello.
- **Morir:** animación `hurt`, cartel y "Reintentar", que vuelve a cargar la sala.
- **Datos:**
  - `data/combat.json`: vida, velocidad, daño, alcance y recargas del jugador, todo el esquive (distancia, duración, invulnerabilidad, recarga) y la poción.
  - `data/enemies.json`: los mismos valores de cada enemigo.
  - Se validan al cargar.
- **Tests headless:**
  - datos, vida y daño, elección del blanco, invulnerabilidad del esquive y poción;
  - comportamiento del esqueleto;
  - licencias y créditos, traducciones y una prueba de humo de la escena.

## Qué no entra
Pisos, puertas, oleadas, aldea, nivel, equipo, otras armas, música elegida ni guardado de progreso (Save queda listo pero sin uso de juego).

## Enfoques considerados
- **Recolor del personaje:** pintar los PNG por adelantado al importar o usar un shader de paleta en el juego. Se usa el shader, como dice el paper doll aprobado, y además sirve para el destello.
- **Enemigos:** LimboAI o máquinas de estado propias. Se usan máquinas de estado simples para no sumar dependencias.

## Lo que decide quien construye
Tamaño exacto de la sala, números iniciales de balance, layout de los botones (todo lo que se toca ≥ 48 px de pantalla en un celu de 360 de alto) y teclas.
