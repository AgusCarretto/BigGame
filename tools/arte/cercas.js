// Cercas de la aldea (R3.12c): una pieza por celda según sus vecinas (l, r, u, d), para que los rieles sigan de una a
// otra sin huecos y haya un poste en cada celda. Madera de campo con vetas, luz arriba a la izquierda, sombra en el
// pasto y matitas al pie. Más los postes altos y la hoja abierta de la tranquera (la entrada de cada cercado).
// Sale assets/propio/cercas.png y data/art/cercas.json: "pie" es la fila del suelo dentro de la pieza.
//   node tools/arte/cercas.js
const fs = require('fs'), path = require('path');
const { encode, canvas, hex, pal, put, get, rect, rng, shade, outline, pack } = require('./pincel.js');

const ROOT = path.join(__dirname, '..', '..');
const OUT = hex('#24161a');
// Roble al sol: menos naranja que los muebles, para que se separe de las casas.
const K = pal('#41291f', '#5e3d28', '#7c5535', '#9b7146', '#b98e5c', '#d9b582');
const MOSS = pal('#2f4f2c', '#3f6a35', '#5c8a43');
const SH = [16, 22, 18, 92];

const PIE = 46, W = 32, H = 52;          // la celda: el suelo en y = 46; el poste, en x = 16
const ALTOS = [21, 11];                  // a qué altura va el centro de cada riel
const TALL = 28;                         // alto del poste

/** Mezcla un color translúcido sobre el suelo (sombras). */
const soft = (c, x, y, k) => { if (!get(c, x, y)) put(c, x, y, k); };

/** Riel horizontal de x0 a x1 (5 px de alto con su contorno), con vetas y un nudo. */
function railH(c, x0, x1, y, q) {
  for (let x = x0; x < x1; x++) {
    const v = q();
    put(c, x, y - 2, OUT); put(c, x, y - 1, v < 0.16 ? K[4] : K[5]); put(c, x, y, v < 0.2 ? K[2] : K[4]); put(c, x, y + 1, v > 0.8 ? K[3] : K[2]); put(c, x, y + 2, K[1]); put(c, x, y + 3, OUT);
  }
}

/** Riel que se aleja (norte a sur), visto de arriba: la cara de arriba clara y el costado derecho en sombra. */
function railV(c, y0, y1, x, q) {
  for (let y = y0; y < y1; y++) {
    const v = q();
    put(c, x - 2, y, OUT); put(c, x - 1, y, v < 0.2 ? K[4] : K[5]); put(c, x, y, v < 0.18 ? K[3] : K[4]); put(c, x + 1, y, K[2]); put(c, x + 2, y, OUT);
  }
}

/** Poste parado en (x, pie): tronco partido, con la cabeza biselada, vetas y el pie húmedo. */
function post(c, x, pie, tall, w, q, o = {}) {
  const x0 = x - Math.floor(w / 2), y0 = pie - tall;
  for (let j = 0; j < tall; j++) for (let i = 0; i < w; i++) {
    const t = i / (w - 1); let k = t < 0.2 ? 4 : t < 0.55 ? 3 : t < 0.8 ? 2 : 1;
    if (j > 3 && (i * 7 + Math.floor(j / 5) * 3 + (o.seed || 0)) % 5 === 0) k--;
    if (j > tall - 5) k = Math.max(0, k - 1);
    put(c, x0 + i, y0 + j, K[k]);
  }
  // cabeza: cara de arriba, en bisel
  for (let i = 0; i < w; i++) { put(c, x0 + i, y0, K[5]); put(c, x0 + i, y0 + 1, i < w - 2 ? K[5] : K[4]); put(c, x0 + i, y0 + 2, i < w - 1 ? K[4] : K[3]); put(c, x0 + i, y0 + 3, K[1]); }
  put(c, x0 + Math.floor(w / 2) - 1, y0 + 1, K[3]); put(c, x0 + Math.floor(w / 2), y0 + 1, K[3]);
  // contorno propio (los rieles llegan por atrás)
  for (let j = -1; j <= tall; j++) { put(c, x0 - 1, y0 + j, OUT); put(c, x0 + w, y0 + j, OUT); }
  for (let i = 0; i < w; i++) { put(c, x0 + i, y0 - 1, OUT); put(c, x0 + i, pie, OUT); }
  for (const [a, b] of [[x0 - 1, y0 - 1], [x0 + w, y0 - 1]]) c.px.set([0, 0, 0, 0], (b * c.w + a) * 4);
}

const nail = (c, x, y) => { put(c, x, y, hex('#2a2a34')); put(c, x - 1, y - 1, hex('#aab2c4')); };

/** Matitas al pie del poste. */
function tuft(c, x, pie, q) {
  for (let i = -6; i <= 6; i++) { if (q() < 0.45) continue; const h = 1 + Math.floor(q() * 4); for (let j = 0; j < h; j++) put(c, x + i, pie + 1 - j, MOSS[j === h - 1 ? 2 : j ? 1 : 0]); }
}

function shadowFor(c, m) {
  const y = PIE;
  if (m.l) for (let x = 0; x < 16; x++) for (let j = 0; j < 4; j++) soft(c, x, y + j, SH);
  if (m.r) for (let x = 16; x < W; x++) for (let j = 0; j < 4; j++) soft(c, x, y + j, SH);
  for (let j = -3; j < 5; j++) for (let x = 12; x < 25; x++) if (((x - 18) / 7) ** 2 + ((j - 1) / 3.4) ** 2 <= 1) soft(c, x, y + j, SH);
}

/** La pieza de una celda con vecinas `m` ({l, r, u, d}). */
function cell(m, seed) {
  const c = canvas(W, H), q = rng(seed * 97 + (m.l ? 1 : 0) + (m.r ? 2 : 0) + (m.u ? 4 : 0) + (m.d ? 8 : 0));
  for (const a of [ALTOS[1], ALTOS[0]]) { if (m.l) railH(c, 0, 16, PIE - a, q); if (m.r) railH(c, 16, W, PIE - a, q); }
  post(c, 16, PIE, TALL, 7, q, { seed });
  for (const a of ALTOS) if (m.l || m.r) nail(c, 16, PIE - a);
  // El tramo que se aleja va clavado al costado derecho de los postes: así se ven el poste y el riel, sin cortes.
  const x = 19;
  if (m.u) railV(c, 0, PIE - ALTOS[0] + 2, x, q);
  if (m.d) railV(c, PIE - ALTOS[0] - 2, H, x, q);
  if ((m.u || m.d) && !(m.u && m.d)) for (let i = -2; i <= 2; i++) put(c, x + i, m.d ? PIE - ALTOS[0] - 3 : PIE - ALTOS[0] + 2, OUT);
  if (m.u || m.d) nail(c, x, PIE - ALTOS[0]);
  if (seed % 2) tuft(c, 15, PIE, q);
  shadowFor(c, m);
  if (m.u) for (let y = 14; y < PIE; y++) for (let i = 0; i < 3; i++) soft(c, x + 3 + i, y, SH);
  if (m.d) for (let y = PIE; y < H; y++) for (let i = 0; i < 3; i++) soft(c, x + 3 + i, y, SH);
  return c;
}

/** Poste de tranquera: más alto y más ancho, con una tapa. */
function gatePost() {
  const c = canvas(20, 56), q = rng(5); const pie = 50, x = 10;
  post(c, x, pie, 37, 9, q, { seed: 2 });
  rect(c, x - 6, pie - 41, 13, 4, (i, j) => (j === 0 ? K[5] : j === 1 ? (i < 10 ? K[4] : K[3]) : j === 2 ? K[2] : K[1]));
  for (let i = -6; i <= 6; i++) { put(c, x + i, pie - 42, OUT); put(c, x + i, pie - 37, OUT); }
  for (let j = -41; j <= -38; j++) { put(c, x - 7, pie + j, OUT); put(c, x + 7, pie + j, OUT); }
  // bisagras
  for (const a of [26, 11]) { rect(c, x - 4, pie - a, 9, 3, (i, j) => (j === 0 ? hex('#8b93a8') : j === 1 ? hex('#4f566a') : hex('#2a2c38'))); }
  for (let j = -2; j < 4; j++) for (let i = 5; i < 20; i++) if (((i - 12) / 8) ** 2 + ((j - 1) / 3) ** 2 <= 1) soft(c, i, pie + j, SH);
  return { c, pie };
}

/** La hoja de la tranquera, abierta contra la cerca: cinco tablas, parantes y la diagonal. */
function leaf() {
  const w = 33, h = 34, pie = 30, c = canvas(w, h), q = rng(11);
  const x0 = 2, x1 = w - 3;
  // diagonal
  for (let i = x0 + 3; i < x1 - 2; i++) { const y = pie - 5 - Math.round((i - x0) * 17 / (x1 - x0)); put(c, i, y - 2, OUT); put(c, i, y - 1, K[4]); put(c, i, y, K[3]); put(c, i, y + 1, K[1]); put(c, i, y + 2, OUT); }
  for (const y of [pie - 23, pie - 14, pie - 5]) for (let x = x0; x <= x1; x++) { const v = q(); put(c, x, y - 2, OUT); put(c, x, y - 1, K[5]); put(c, x, y, v < 0.2 ? K[3] : K[4]); put(c, x, y + 1, K[2]); put(c, x, y + 2, OUT); }
  for (const x of [x0, x1 - 4]) { rect(c, x, pie - 26, 5, 25, (i, j) => (j === 0 ? K[5] : i === 0 ? K[5] : i < 3 ? K[3] : K[1])); for (let j = -27; j < 0; j++) { put(c, x - 1, pie + j, OUT); put(c, x + 5, pie + j, OUT); } for (let i = 0; i < 5; i++) { put(c, x + i, pie - 27, OUT); put(c, x + i, pie - 1, OUT); } }
  for (const x of [x0 + 2, x1 - 2]) for (const y of [pie - 23, pie - 14, pie - 5]) nail(c, x, y);
  for (let x = x0; x <= x1 + 2 && x < w; x++) for (let j = 0; j < 3; j++) soft(c, x, pie + j, SH);
  return { c, pie };
}

const items = {}, pies = {};
for (let k = 0; k < 16; k++) for (const v of [0, 1]) {
  const m = { l: k & 1, r: k & 2, u: k & 4, d: k & 8 }, n = 'cerca_' + (['l', 'r', 'u', 'd'].filter(a => m[a]).join('') || 'sola') + (v ? '_b' : '');
  items[n] = cell(m, v * 2 + 2 + v); pies[n] = PIE;
}
{ const g = gatePost(); items.poste_tranquera = g.c; pies.poste_tranquera = g.pie; }
{ const l = leaf(); items.hoja = l.c; pies.hoja = l.pie; }

if (require.main === module) {
  const { hoja, piezas } = pack(items, 340);
  encode(path.join(ROOT, 'assets/propio/cercas.png'), hoja);
  fs.writeFileSync(path.join(ROOT, 'data/art/cercas.json'), JSON.stringify({ _comentario: 'Lo genera tools/arte/cercas.js (no editar a mano): [x, y, ancho, alto] de cada pieza y pie: cuántas filas quedan por debajo del suelo.', cercas: { png: 'res://assets/propio/cercas.png', pie: Object.fromEntries(Object.entries(pies).map(([n, p]) => [n, items[n].h - p])), piezas } }, null, '\t') + '\n');
  console.log(`cercas.png ${hoja.w}x${hoja.h}, ${Object.keys(piezas).length} piezas`);
}
module.exports = { items, pies };
