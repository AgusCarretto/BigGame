// Cultivos de la huerta y los campos: assets/propio/cultivos.png, una fila de cuadros de 32×32 (la planta apoyada en
// el borde de abajo). Estilo LPC: contorno oscuro, luz desde arriba a la izquierda, sin suavizado. Siempre sale igual.
//   node tools/arte/cultivos.js
// Orden: repollo, zapallo, maiz, trigo, zanahoria, lino, lechuga, tomate.
const path = require('path');
const { encode, canvas } = require('./png.js');
const ROOT = path.resolve(__dirname, '../..');
const S = 32;
const NAMES = ['repollo', 'zapallo', 'maiz', 'trigo', 'zanahoria', 'lino', 'lechuga', 'tomate'];
let seed = 909;
const rand = () => ((seed = (seed * 1664525 + 1013904223) >>> 0) / 4294967296);
const hex = h => [1, 3, 5].map(i => parseInt(h.slice(i, i + 2), 16)).concat(255);
const c = canvas(S * NAMES.length, S);
let ox = 0;
const put = (x, y, col) => { x = Math.round(x); y = Math.round(y); if (x < 0 || y < 0 || x >= S || y >= S) return; c.px.set(col, (y * c.w + ox + x) * 4); };
const get = (x, y) => (x < 0 || y < 0 || x >= S || y >= S) ? 0 : c.px[(y * c.w + ox + x) * 4 + 3];
const disc = (cx, cy, r, col) => { for (let y = -r; y <= r; y++) for (let x = -r; x <= r; x++) if (x * x + y * y <= r * r + 0.5) put(cx + x, cy + y, col); };
// Contorno de 1 px alrededor de lo dibujado (oscuro, como en LPC).
const outline = col => {
  const pts = [];
  for (let y = 0; y < S; y++) for (let x = 0; x < S; x++) if (!get(x, y) && (get(x - 1, y) || get(x + 1, y) || get(x, y - 1) || get(x, y + 1))) pts.push([x, y]);
  pts.forEach(([x, y]) => put(x, y, col));
};
const DARK = hex('#1f2a18');
const G = [hex('#2f5a2a'), hex('#3f7a34'), hex('#5a9a40'), hex('#82bf58')];

const draw = {
  repollo() {
    disc(16, 25, 6, G[1]); disc(13, 23, 4, G[2]); disc(19, 24, 4, G[1]); disc(16, 22, 3, hex('#a6d07c')); disc(15, 21, 1, hex('#cfe9a8'));
    for (const [x, y] of [[10, 27], [22, 27], [9, 25]]) put(x, y, G[0]);
  },
  zapallo() {
    for (let x = 6; x < 26; x++) put(x, 29 - Math.round(Math.sin(x * 0.6)), G[1]);
    disc(9, 25, 3, G[2]); disc(23, 26, 3, G[2]);
    const O = [hex('#b8561e'), hex('#dd7a2a'), hex('#f2a050')];
    for (let y = -4; y <= 4; y++) for (let x = -6; x <= 6; x++) if ((x * x) / 36 + (y * y) / 16 <= 1) put(16 + x, 25 + y, x < -2 ? O[2] : (Math.abs(x) % 4 === 0 ? O[0] : O[1]));
    put(16, 20, hex('#5a3a1a')); put(16, 19, hex('#5a3a1a')); put(17, 19, G[2]);
  },
  maiz() {
    for (let y = 6; y < 31; y++) { put(15, y, G[1]); put(16, y, G[2]); }
    for (const [y, d] of [[12, -1], [17, 1], [22, -1], [26, 1]]) for (let k = 1; k < 7; k++) put(16 + d * k, y + Math.floor(k / 2), k < 4 ? G[2] : G[1]);
    for (let y = 14; y < 21; y++) { put(18, y, hex('#e8c85a')); put(19, y, hex('#f2dc7a')); }
    for (let k = 0; k < 4; k++) put(16 + (k % 2 ? 1 : -1), 5 - k, hex('#c9a646'));
  },
  trigo() {
    for (let i = 0; i < 7; i++) {
      const x = 7 + i * 3 + Math.round(rand() * 2), top = 10 + Math.round(rand() * 6);
      for (let y = top; y < 31; y++) put(x, y, y < top + 6 ? hex('#e0b84a') : hex('#b79a3a'));
      for (let y = top; y < top + 6; y += 2) { put(x - 1, y, hex('#f0d070')); put(x + 1, y + 1, hex('#c79a30')); }
    }
  },
  zanahoria() {
    for (let i = 0; i < 3; i++) {
      const x = 9 + i * 7;
      put(x, 29, hex('#e07a2a')); put(x + 1, 29, hex('#e07a2a')); put(x, 30, hex('#c9621e'));
      for (let k = 0; k < 9; k++) { put(x + Math.round(Math.sin(k) * 2), 28 - k, G[k % 2 + 1]); put(x + 2 - (k % 3), 27 - k, G[2]); }
    }
  },
  lino() {
    for (let i = 0; i < 6; i++) {
      const x = 7 + i * 3.5, top = 14 + Math.round(rand() * 7);
      for (let y = top; y < 31; y++) put(x, y, G[1]);
      const f = [hex('#6a8fe0'), hex('#9ab6ff')];
      put(x, top - 1, f[0]); put(x - 1, top, f[1]); put(x + 1, top, f[0]); put(x, top + 1, f[0]); put(x, top, hex('#f4f0c0'));
    }
  },
  lechuga() {
    disc(16, 26, 6, G[2]); disc(16, 25, 4, G[3]); disc(16, 24, 2, hex('#c8eaa0'));
    for (const [x, y] of [[10, 25], [22, 25], [16, 19], [12, 21], [20, 21]]) disc(x, y, 1, G[3]);
  },
  tomate() {
    for (let y = 4; y < 31; y++) put(16, y, hex('#8a6a42'));
    for (let y = 8; y < 29; y += 3) { disc(14, y, 2, G[1]); disc(18, y + 1, 2, G[2]); }
    for (const [x, y] of [[13, 12], [19, 17], [12, 21], [19, 24], [15, 26]]) { put(x, y, hex('#d8342a')); put(x + 1, y, hex('#d8342a')); put(x, y - 1, hex('#ff7a60')); }
  },
};
NAMES.forEach((n, i) => { ox = i * S; draw[n](); outline(DARK); });
const out = path.join(ROOT, 'assets/propio/cultivos.png');
encode(out, c);
console.log('cultivos:', path.relative(ROOT, out), NAMES.join(', '));
