# Pulido del menú del jugador (R3.6b)

- **Rondas:** 2. Ronda 1: 14 defectos del menú viejo, todos resueltos por el menú nuevo (más 4 de su primera pasada). Ronda 2: 14 defectos nuevos, 12 arreglados y 2 pendientes a propósito.
- **Capturas:** `tools/capturas_menu.gd -- <ronda> antes|despues` (partida de muestra con equipo de tier, accesorio, peces, misiones y la Corona; después baja al piso 1 para el mapa).
- **Arte:** todo propio, de `tools/arte/menu.js` (`assets/propio/menu.png`): marco de cuero ciruela con ribete dorado, costura y remaches; huecos, tarjetas, pestañas y botones de 9 cortes que se estiran por mosaico (nunca se agrandan); pedestal de piedra; 14 íconos de 16 × 16 con contorno y luz arriba a la izquierda. Sonidos propios de `tools/arte/musica.js` (abrir, cerrar, pestaña).
- **FPS:** no se midieron de nuevo: el menú pausa el juego y no cambió nada de lo que se dibuja en el mundo.
- **Decisiones:**
  - Riel de pestañas a la izquierda (el ancho sobra y el alto falta en horizontal), con ícono al doble y nombre; la página a la derecha con su encabezado.
  - Abrir con un desliz de 8 px y un rebote chico, sin escalar (escalar el pixel art lo haría temblar).
  - Lo que falta va en silueta ciruela, no negra; los peces que faltan siguen en negro, sobre una tarjeta clara.
  - Las Opciones del título usan el mismo marco.
