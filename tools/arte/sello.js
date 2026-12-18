// El sello del logo y del ícono (R3.11a): disco de piedra cálida con contorno oscuro, canto claro arriba a la
// izquierda, una grieta chica y su marca tallada con oro viejo adentro. Lo usan tools/arte/logo.js (la fila de los
// diez sellos) y tools/arte/icono.js (el sello de la estrella), para que el ícono sea el mismo dibujo que el logo.
// Paleta de la biblia de arte: contorno oscuro, tres tonos por material, luz arriba a la izquierda.

const hex = (h, a = 255) => [parseInt(h.slice(1, 3), 16), parseInt(h.slice(3, 5), 16), parseInt(h.slice(5, 7), 16), a];
function rng(seed) { let s = seed >>> 0; return () => ((s = (s * 1664525 + 1013904223) >>> 0) / 4294967296); }

const INK = hex('#140b0e');
// Piedra cálida (arenisca vieja), de oscuro a claro.
const WARM = [hex('#4a3a2e'), hex('#6e5844'), hex('#947a5f'), hex('#b99f7f'), hex('#dcc7a4')];
const WARM_CRACK = hex('#3b2e25');
const GOLD = [hex('#4a3214'), hex('#7a5622'), hex('#a8803a'), hex('#cfa955'), hex('#ead08a')];
const CARVE = hex('#1d1719');

// Las marcas de los diez (9×9), en el orden de los jefes (docs/diseno/historia.md §5).
const MARKS = {
  escudo: ['.#######.', '.#.....#.', '.#..#..#.', '.#.###.#.', '.#..#..#.', '.#.....#.', '..#...#..', '...#.#...', '....#....'],
  brote: ['....#....', '...###...', '..#.#.#..', '.#..#..#.', '....#....', '.##.#.##.', '...##....', '....#....', '...###...'],
  martillo: ['.#######.', '.#######.', '.##...##.', '....#....', '....#....', '....#....', '....#....', '...###...', '...###...'],
  ola: ['.........', '..##.....', '.#..#....', '#....#..#', '......##.', '..##.....', '.#..#....', '#....#..#', '......##.'],
  pluma: ['.......##', '......#.#', '.....#..#', '....#..#.', '...#..#..', '..#..#...', '..##.....', '.#.......', '#........'],
  gota: ['....#....', '...#.#...', '...#.#...', '..#...#..', '.#.....#.', '.#.....#.', '.#.....#.', '..#...#..', '...###...'],
  prisma: ['....#....', '...#.#...', '..#...#..', '.#.....#.', '#########', '.#.....#.', '..#...#..', '...#.#...', '....#....'],
  espada: ['....#....', '...#.#...', '...#.#...', '...#.#...', '...#.#...', '.#######.', '....#....', '...#.#...', '....#....'],
  llama: ['....#....', '...#.....', '...#..#..', '..#..#.#.', '.#..#..#.', '.#.#...#.', '.#.....#.', '..#...#..', '...###...'],
  estrella: ['....#....', '....#....', '...#.#...', '####.####', '.#.....#.', '..#...#..', '.#..#..#.', '.#.#.#.#.', '##.....##'],
};
const ORDER = ['escudo', 'brote', 'martillo', 'ola', 'pluma', 'gota', 'prisma', 'espada', 'llama', 'estrella'];

// Pinta un sello de radio R con centro en (cx, cy) usando put(x, y, color). `glow` aclara el oro del centro de la
// marca (el ícono). Con R de 11 o más, un surco oscuro separa el canto de la cara.
function paintSeal(put, cx, cy, R, markName, seed, { glow = false } = {}) {
  const r = rng(seed);
  const mark = MARKS[markName];
  const groove = R >= 11;
  for (let y = -R - 1; y <= R + 1; y++) for (let x = -R - 1; x <= R + 1; x++) {
    const d = Math.hypot(x, y);
    const X = cx + x, Y = cy + y;
    if (d > R + 0.6) continue;
    if (d > R - 0.6) { put(X, Y, INK); continue; }
    if (d > R - 2.4) {
      // Canto: claro arriba a la izquierda, oscuro abajo a la derecha; mellado.
      const lit = -x - y;
      put(X, Y, r() < 0.08 ? WARM[1] : WARM[lit > R * 0.5 ? 4 : lit > -R * 0.5 ? 3 : 1]);
      continue;
    }
    if (groove && d > R - 3.3) { put(X, Y, WARM[0]); continue; }
    // Cara abombada con motas.
    const lit = (-x - y) / R;
    let tone = lit > 0.5 ? 2 : lit > -0.3 ? 1 : 0;
    const n = r();
    if (n < 0.06) tone = Math.max(0, tone - 1);
    else if (n > 0.95) tone = Math.min(4, tone + 1);
    put(X, Y, WARM[tone]);
  }
  // Marca tallada: sombra arriba a la izquierda del surco (hundida) y oro viejo adentro.
  const on = (mx, my) => mx >= 0 && my >= 0 && mx < 9 && my < 9 && mark[my][mx] === '#';
  for (let my = 0; my < 9; my++) for (let mx = 0; mx < 9; mx++) {
    if (!on(mx, my)) continue;
    if (!on(mx, my - 1)) put(cx - 4 + mx, cy - 4 + my - 1, CARVE);
    if (!on(mx - 1, my)) put(cx - 4 + mx - 1, cy - 4 + my, CARVE);
  }
  for (let my = 0; my < 9; my++) for (let mx = 0; mx < 9; mx++) {
    if (!on(mx, my)) continue;
    let tone = r() < 0.2 ? 2 : my < 4 ? 4 : 3;
    if (glow && Math.hypot(mx - 4, my - 4) < 2.2) tone = 4;
    put(cx - 4 + mx, cy - 4 + my, GOLD[tone]);
  }
  // Una grieta chica en el canto, abajo a la derecha (la luz no la tapa).
  const a = 0.15 * Math.PI + r() * 0.5 * Math.PI;
  for (let k = 0; k < 3; k++) put(Math.round(cx + Math.cos(a) * (R - 1.5 - k)), Math.round(cy + Math.sin(a) * (R - 1.5 - k)), WARM_CRACK);
}

module.exports = { hex, rng, INK, WARM, WARM_CRACK, GOLD, CARVE, MARKS, ORDER, paintSeal };
