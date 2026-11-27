# Underlight

Roguelite de aldea y mazmorra, Godot 4, celular en horizontal, resolución base 640×360.

- Diseño: [docs/gdd-roguelite.md](docs/gdd-roguelite.md)
- Arte, qué se usa y qué falta: [docs/arte-inventario.md](docs/arte-inventario.md)
- Licencia de cada pieza: [docs/arte-licencias.csv](docs/arte-licencias.csv)
- Reconstruir `assets_src/` en otra máquina: [docs/arte-fuentes.md](docs/arte-fuentes.md)

Se responde en español.

## Reglas

- `assets_src/` nunca se sube a GitHub.
- Protagonistas, NPCs y cosméticos: solo CC0 u OGA-BY.
- Monstruos y tiles: pueden ser CC-BY-SA si no hay alternativa.
- Nada que sea solo GPL ni sin atribución. Cada pieza que se use va al registro de licencias.

## Estado (2026-11-27)

Hecho: inventario de arte, registro de licencias y propuesta de paper doll (aprobada). El juego todavía no está programado: no empezar a programarlo hasta que se pida.

Lo siguiente en la hoja de ruta es v0.1 (GDD §12): combate en una sala, jugador por capas, 3 enemigos, ataque con botón y esquivar.

## Pendiente de decidir

Son propuestas, todavía sin aprobar:

1. Iconos de objetos y efectos: parecen CC-BY-SA y no son monstruos ni tiles. ¿Se aceptan o se dibujan?
2. Lanza: derivarla del bastón CC0 (todas las armas de asta del generador son CC-BY-SA).
3. Esquivar: impulso corto con estela en vez de rodada (LPC no tiene esa animación).
4. Bomba, gancho y otras piezas chicas dibujadas por código (inventario §6).

Pendiente de verificar: la licencia exacta de LPC Monsters, Items and game effects y Dungeon Elements (recuadro "License(s)" de cada página), que los tiles encajen en un mapa y las hojas de 192 px.
