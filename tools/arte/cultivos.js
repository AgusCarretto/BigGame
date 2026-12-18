// Cultivos de la huerta y los campos (R3.12c): assets/propio/cultivos.png y data/art/cultivos.json.
//  - el camellón de tierra (surco_a/b/c y sus puntas surco_izq, surco_der y surco_solo): 32×16, se une con el de al lado;
//  - cada cultivo, en dos plantas distintas (32×48, con el pie a 8 px del borde de abajo, metido en el camellón) y su
//    sombra. Estilo LPC: contorno oscuro, luz desde arriba a la izquierda. Siempre sale igual.
//   node tools/arte/cultivos.js
const fs = require('fs'), path = require('path');
const { encode, canvas, hex, pal, put, get, rect, line, rng, shade, outline, ell, inPoly, any, fill, solid, ball, pack, W } = require('./pincel.js');
const ROOT = path.resolve(__dirname, '../..');
const EARTH = pal('#2f1d1a', '#4a2f24', '#654230', '#835a3e', '#a47852', '#c39a6c');
const G = pal('#1f4026', '#2f5c30', '#457f3c', '#68a34c', '#98c964', '#c8e68c'); // verde huerta
const B = pal('#234238', '#35604c', '#4f8562', '#79ad7c', '#abd19a', '#d8edc0'); // verde azulado (repollo)
const DRY = pal('#6f5220', '#9d7a2c', '#cda23e', '#ecc95e', '#fbe594');
const OUT = hex('#16241a'), FOOT = 40;
const A = {};

// ---------- Camellón ----------
function ridge(seed, end = '') { const c = canvas(32, 16), q = rng(seed); const n = []; for (let i = 0; i < 40; i++) n.push(q());
  for (let x = 0; x < 32; x++) { let k = 1; if (end.includes('izq')) k = Math.min(1, Math.sqrt(Math.max(0, (x + 1) / 11))); if (end.includes('der')) k = Math.min(k, Math.sqrt(Math.max(0, (32 - x) / 11)));
    const top = Math.round(4 + (n[(x >> 2) % 32] > 0.6 ? 1 : 0) + (1 - k) * 8), bot = Math.round(14 - (1 - k) * 4); if (k < 0.3) continue;
    for (let y = top; y <= bot; y++) { const v = (y - top) / (bot - top); let t = v < 0.14 ? 4 : v < 0.4 ? 3 : v < 0.74 ? 2 : 1; const r = q(); if (r < 0.12) t--; else if (r > 0.93) t++; if (y === bot) t = 0; put(c, x, y, EARTH[Math.max(0, Math.min(5, t))]); }
    if (bot + 1 < 16) put(c, x, bot + 1, [20, 10, 12, 90]); }
  // terrones con su luz
  for (let i = 0; i < 4; i++) { const x = 3 + Math.floor(q() * 25), y = 7 + Math.floor(q() * 5); if (!get(c, x, y) || !get(c, x + 2, y + 1)) continue; put(c, x, y, EARTH[5]); put(c, x + 1, y, EARTH[4]); put(c, x, y + 1, EARTH[2]); put(c, x + 1, y + 1, EARTH[1]); put(c, x + 2, y + 1, EARTH[0]); }
  return c; }
A.surco_a = () => ridge(5); A.surco_b = () => ridge(17); A.surco_c = () => ridge(31); A.surco_izq = () => ridge(11, 'izq'); A.surco_der = () => ridge(23, 'der'); A.surco_solo = () => ridge(37, 'izq der');

// ---------- Hojas ----------
/** Una hoja desde (x, y) hacia el ángulo a, de largo l y ancho w, con nervadura. */
function leaf(c, x, y, a, l, w, p, t = 2) { const dx = Math.cos(a), dy = Math.sin(a); for (let s = 0; s <= l; s += 0.5) { const k = s / l, ww = w * Math.sin(Math.PI * Math.min(1, 0.12 + k * 0.92)); for (let o = -ww; o <= ww; o += 0.5) { const px = x + dx * s - dy * o, py = y + dy * s + dx * o + k * k * 1.2; const up = (-dy * o * -0.5 + dx * o * -0.85); let tt = t + (up > 0.5 ? 1 : up < -0.5 ? -1 : 0) + (k > 0.75 ? 1 : 0); if (Math.abs(o) < 0.4) tt = t + 2; put(c, px, py, p[Math.max(0, Math.min(5, tt))]); } } }
/** Sombra de la planta sobre la tierra, corrida hacia la derecha. */
const ground = (c, w) => { for (let y = -2; y <= 2; y++) for (let x = -w; x <= w + 3; x++) if (((x - 1.5) / (w + 1.5)) ** 2 + (y / 2.4) ** 2 <= 1 && !get(c, 16 + x, FOOT + y)) put(c, 16 + x, FOOT + y, [24, 12, 14, 105]); };
const plant = (f, shadow = 9) => { const c = canvas(32, 48); f(c); outline(c, OUT); ground(c, shadow); return c; };

const cabbage = (seed, r, p, heart) => plant(c => { const q = rng(seed); for (let i = 0; i < 9; i++) { const a = Math.PI + (i / 8) * Math.PI; leaf(c, 16, FOOT - 4, a + (q() - 0.5) * 0.2, r + 2, 3.4, p, 1); } for (let i = 0; i < 6; i++) leaf(c, 16, FOOT - 5, Math.PI * (1.08 + i * 0.168), r - 1, 3, p, 2); ball(c, 16, FOOT - 7, r * 0.62, heart, 0.56); for (const s of [-1, 1]) for (let k = 0; k < r * 0.55; k++) put(c, 16 + s * (1.5 + k * 0.35), FOOT - 7 - r * 0.45 + k * 1.1, heart[1]); put(c, 14, FOOT - 10, heart[heart.length - 1]); put(c, 15, FOOT - 10, heart[heart.length - 1]); }, 11);
A.repollo_a = () => cabbage(4, 11, B, pal('#4f8562', '#79ad7c', '#a9d296', '#d2ecb4', '#f2fbdc')); A.repollo_b = () => cabbage(9, 9, pal('#3a2246', '#573463', '#7a4d86', '#a273aa', '#c9a0cc', '#ecd0ea'), pal('#573463', '#7a4d86', '#a76fae', '#d09cd2', '#f2d4ee'));
const lettuce = (seed, r, p) => plant(c => { const q = rng(seed); for (let ring = 0; ring < 3; ring++) for (let i = 0; i < 8 - ring * 2; i++) { const n = 8 - ring * 2, a = Math.PI * (1.02 + (i + 0.5) / n * 0.96), l = r - ring * 2.4; leaf(c, 16, FOOT - 3 - ring, a, l, 2.8, p, 1 + ring); const ex = 16 + Math.cos(a) * l, ey = FOOT - 3 - ring + Math.sin(a) * l; for (let k = 0; k < 4; k++) put(c, ex + (q() - 0.5) * 5, ey + (q() - 0.5) * 3, p[Math.min(5, 3 + ring)]); } }, 10);
A.lechuga_a = () => lettuce(6, 11, pal('#2f5c22', '#4a842c', '#6fab3c', '#9acc56', '#c4e67c', '#ebf9b6')); A.lechuga_b = () => lettuce(13, 10, pal('#4a1f24', '#74302e', '#9c4a3a', '#8fae4a', '#b8d466', '#e2f29c'));

// ---------- Zapallo: guía con hojas anchas, flor y frutos ----------
const PUMP = pal('#7a3110', '#b4521a', '#dd7a24', '#f4a23e', '#ffc868', '#ffe6a6');
function pumpkin(c, cx, cy, rx, ry) { for (const [o, w] of [[-0.62, 0.46], [0.62, 0.46], [-0.32, 0.5], [0.32, 0.5], [0, 0.42]]) { const x0 = cx + o * rx, ww = rx * w; for (let y = -ry; y <= ry; y++) for (let x = -ww; x <= ww; x += 0.5) { const e = (x / ww) ** 2 + (y / (ry * (1 - Math.abs(o) * 0.14))) ** 2; if (e > 1) continue; const l = 0.5 - (x / ww) * 0.2 - o * 0.3 - (y / ry) * 0.42; let t = Math.round(l * 5); if (e > 0.84 && x > 0) t--; put(c, x0 + x, cy + y, PUMP[Math.max(0, Math.min(5, t))]); } } rect(c, cx - 1, cy - ry - 3, 3, 4, (i, j) => hex(i === 0 ? '#8fa04a' : i === 2 ? '#3f4f20' : '#647630')); put(c, cx + 2, cy - ry - 3, hex('#647630')); }
const wide = (c, x, y, r, p, t) => { fill(c, any(ell(x, y, r, r * 0.72), ell(x - r * 0.6, y + 1, r * 0.6, r * 0.5), ell(x + r * 0.6, y + 1, r * 0.6, r * 0.5)), (a, b) => p[Math.max(0, Math.min(5, t + (b < y - r * 0.2 ? 1 : b > y + r * 0.3 ? -1 : 0)))]); line(c, [x, y - r * 0.5], [x, y + r * 0.6], p[Math.min(5, t + 2)]); line(c, [x, y + 1], [x - r * 0.8, y - 1], p[Math.min(5, t + 2)]); line(c, [x, y + 1], [x + r * 0.8, y - 1], p[Math.min(5, t + 2)]); };
A.zapallo_a = () => plant(c => { for (let x = 1; x < 31; x++) put(c, x, FOOT - 1 - Math.round(Math.sin(x * 0.5) * 1.5), G[1]); wide(c, 7, FOOT - 8, 6, G, 2); wide(c, 26, FOOT - 7, 5, G, 2); wide(c, 15, FOOT - 14, 5, G, 3); pumpkin(c, 17, FOOT - 5, 9, 6.5); }, 13);
A.zapallo_b = () => plant(c => { for (let x = 1; x < 31; x++) put(c, x, FOOT - 1 - Math.round(Math.sin(x * 0.5 + 1) * 1.5), G[1]); wide(c, 22, FOOT - 11, 6, G, 2); wide(c, 12, FOOT - 12, 5, G, 3); wide(c, 28, FOOT - 5, 3, G, 2); pumpkin(c, 9, FOOT - 4, 6.5, 5); const F = pal('#b8761a', '#f0b02c', '#ffd85c', '#fff2a8'); for (let i = 0; i < 5; i++) { const a = i / 5 * 6.283 - 1.57; for (let r = 0; r < 4; r += 0.5) put(c, 23 + Math.cos(a) * r, FOOT - 6 + Math.sin(a) * r * 0.8, F[r < 1.5 ? 0 : r < 3 ? 2 : 3]); } put(c, 23, FOOT - 6, F[0]); }, 13);

// ---------- Tomate en su tutor ----------
const RED = pal('#6a1420', '#a8242a', '#d8403a', '#f06c54', '#ffb094');
function tomato(seed, ripe) {
  return plant(c => {
    const q = rng(seed);
    for (let y = 10; y < FOOT; y++) { const x = 16 + Math.round(Math.sin(y * 0.4) * 1.5); put(c, x, y, G[1]); put(c, x + 1, y, G[2]); }
    for (let y = 11; y < FOOT - 2; y += 4) for (const s of [-1, 1]) { const a = s > 0 ? -0.2 + (q() - 0.5) * 0.6 : Math.PI + 0.2 + (q() - 0.5) * 0.6; const y0 = y + (s > 0 ? 2 : 0); leaf(c, 16, y0, a, 7 + q() * 2, 2.5, G, 2); leaf(c, 16 + s * 4, y0 + 1, a + s * 0.9, 4.5, 1.8, G, 1); }
    // El tutor, por delante: dos cañas en A atadas arriba, con su travesaño y los nudos de hilo.
    for (const s of [-1, 1]) for (let y = 1; y < FOOT; y++) { const x = Math.round(16 + s * (y - 4) * 0.27); put(c, x - 1, y, hex('#3a2a1a')); put(c, x, y, hex(y % 9 === 4 ? '#a8843e' : '#e2c67c')); put(c, x + 1, y, hex('#b08a48')); put(c, x + 2, y, hex('#3a2a1a')); }
    for (let x = 10; x < 24; x++) { put(c, x, 23, hex('#3a2a1a')); put(c, x, 24, hex('#e2c67c')); put(c, x, 25, hex('#a07a3c')); put(c, x, 26, hex('#3a2a1a')); }
    for (const [x, y] of [[16, 4], [11, 24], [21, 24]]) { rect(c, x, y, 2, 2, hex('#f2ead0')); put(c, x + 1, y + 1, hex('#a8936a')); }
    for (const [x, y, t] of ripe) { if (t) ball(c, x, y, 3.2, RED, 0.58); else ball(c, x, y, 2.6, pal('#4a6a24', '#7a9a34', '#b0c450', '#e0e48c'), 0.56); put(c, x, y - 3, G[0]); put(c, x - 1, y - 3, G[2]); put(c, x + 1, y - 3, G[3]); }
  }, 8);
}
A.tomate_a = () => tomato(3, [[8, 19, 1], [24, 20, 1], [16, 30, 1], [23, 32, 1], [9, 33, 0], [21, 13, 0]]); A.tomate_b = () => tomato(8, [[23, 17, 1], [8, 22, 1], [17, 31, 1], [25, 30, 1], [8, 32, 1], [11, 13, 0]]);

// ---------- Maíz, trigo, zanahoria y lino ----------
function corn(seed, two) { return plant(c => { const q = rng(seed); for (let y = 7; y < FOOT; y++) { const x = 15 + Math.round(Math.sin(y * 0.15 + seed) * 0.8); put(c, x, y, G[3]); put(c, x + 1, y, G[2]); put(c, x + 2, y, G[1]); } for (const [y, s] of [[15, -1], [19, 1], [25, -1], [29, 1], [34, -1]]) { for (let k = 0; k < 12; k++) { const px = 16 + s * k, py = y - Math.round(Math.sin(k / 12 * Math.PI) * 5) + Math.round(k * k * 0.05); put(c, px, py, G[k < 8 ? 4 : 3]); put(c, px, py + 1, G[2]); if (k > 1 && k < 9) put(c, px, py + 2, G[1]); } }
  const cob = (x, y, s) => { for (let j = 0; j < 10; j++) { const w = j < 2 || j > 8 ? 1 : 2; for (let i = -w; i <= w; i++) put(c, x + i, y + j, DRY[Math.max(1, 3 + ((i + j) % 2 ? 1 : 0) - (i > 0 ? 1 : 0))]); } for (let j = 3; j < 12; j++) { put(c, x - 3 + (j > 9 ? 1 : 0), y + j, G[3]); put(c, x + 3 - (j > 9 ? 1 : 0), y + j, G[1]); if (j > 6) for (let i = -2; i <= 2; i++) put(c, x + i, y + j, G[i < 0 ? 4 : 2]); } put(c, x, y - 1, hex('#b0683a')); put(c, x + s, y - 2, hex('#d08a50')); put(c, x - s, y - 1, hex('#8a4a2a')); }; cob(21, 18, 1); if (two) cob(11, 23, -1);
  for (let i = -3; i <= 3; i++) for (let k = 0; k < 7 - Math.abs(i); k++) put(c, 16 + i * (0.4 + k * 0.12), 8 - k, DRY[k % 2 ? 3 : 2]); }, 8); }
A.maiz_a = () => corn(2, true); A.maiz_b = () => corn(5, false);
function wheat(seed) { return plant(c => { const q = rng(seed); for (let i = 0; i < 11; i++) { const x0 = 5 + i * 2.2, top = 14 + Math.round(q() * 8), lean = (q() - 0.35) * 5; for (let y = top; y < FOOT; y++) { const k = (FOOT - y) / (FOOT - top), x = x0 + lean * k * k; put(c, x, y, DRY[k > 0.55 ? 2 : k > 0.2 ? 1 : 0]); } for (let j = 0; j < 8; j++) { const x = x0 + lean * (1 - j * 0.03); put(c, x, top + j - 2, DRY[3]); put(c, x + (j % 2 ? 1 : -1), top + j - 2, DRY[j % 2 ? 2 : 4]); } put(c, x0 + lean - 1, top - 4, DRY[3]); put(c, x0 + lean + 1, top - 5, DRY[3]); } if (seed > 5) { for (const [x, y] of [[9, 26], [22, 24]]) { ball(c, x, y, 2.4, pal('#8a1c20', '#d03a34', '#f27058', '#ffb094'), 0.6); put(c, x, y, hex('#2a1018')); } } }, 12); }
A.trigo_a = () => wheat(3); A.trigo_b = () => wheat(8);
function carrot(seed, xs) { return plant(c => { const q = rng(seed); for (const x of xs) { for (let y = 0; y < 5; y++) { const w = 2 - (y > 3 ? 1 : 0); for (let i = -w; i <= w; i++) put(c, x + i, FOOT - 3 + y, PUMP[Math.max(1, (i < 0 ? 4 : i === 0 ? 3 : 2) - (y === 2 && i > 0 ? 1 : 0))]); } for (let i = 0; i < 7; i++) { const a = -Math.PI / 2 + (i - 3) * 0.3 + (q() - 0.5) * 0.1, l = 11 + q() * 4; for (let k = 0; k < l; k++) { const px = x + Math.cos(a) * k * (0.5 + k * 0.05), py = FOOT - 3 + Math.sin(a) * k; put(c, px, py, G[k > l * 0.6 ? 4 : 2]); if (k > 3 && k % 2) { put(c, px - 1, py, G[3]); put(c, px + 1, py, G[k % 4 === 1 ? 3 : 1]); } } } } }, 11); }
A.zanahoria_a = () => carrot(4, [9, 22]); A.zanahoria_b = () => carrot(7, [8, 16, 24]);
function flax(seed) { return plant(c => { const q = rng(seed); const F = pal('#33509c', '#5a7fd8', '#8fb0f6', '#cfe0ff'); for (let i = 0; i < 9; i++) { const x0 = 5 + i * 2.7, top = 14 + Math.round(q() * 11), lean = (q() - 0.5) * 4; for (let y = top; y < FOOT; y++) { const k = (FOOT - y) / (FOOT - top), x = x0 + lean * k; put(c, x, y, G[k > 0.6 ? 3 : 2]); if (y % 4 === i % 4) { put(c, x + 1, y - 1, G[4]); put(c, x - 1, y, G[2]); } } const x = x0 + lean; for (const [a, b, t] of [[0, -2, 3], [-2, 0, 2], [2, 0, 1], [-1, 2, 1], [1, 2, 0], [-1, -1, 3], [1, -1, 2], [-1, 1, 1], [1, 1, 1], [0, -1, 2], [0, 1, 1], [-1, 0, 2], [1, 0, 1]]) put(c, x + a, top + b, F[t]); put(c, x, top, hex('#ffeeb0')); } }, 11); }
A.lino_a = () => flax(2); A.lino_b = () => flax(6);

if (require.main === module) {
  const items = {}; for (const k of Object.keys(A)) items[k] = A[k]();
  const { hoja, piezas } = pack(items, 256);
  encode(path.join(ROOT, 'assets/propio/cultivos.png'), hoja);
  fs.writeFileSync(path.join(ROOT, 'data/art/cultivos.json'), JSON.stringify({ _comentario: 'Lo genera tools/arte/cultivos.js (no editar a mano): [x, y, ancho, alto] de cada pieza de assets/propio/cultivos.png; pie: filas de la planta por debajo del suelo.', cultivos: { png: 'res://assets/propio/cultivos.png', pie: Object.fromEntries(Object.keys(piezas).filter(n => !n.startsWith('surco')).map(n => [n, items[n].h - FOOT])), piezas } }, null, '\t') + '\n');
  console.log('cultivos.png', hoja.w + '×' + hoja.h, Object.keys(piezas).length, 'piezas');
}
module.exports = { A, FOOT };
