// El altar de los Diez, en el bosque (R3.12c): assets/propio/altar_diez.png y data/art/altar.json.
//  - retablo: un arco de piedra gris con musgo y enredadera en flor; en la banda, los diez sellos (el mismo dibujo del
//    logo: sello.js), y adentro del arco, tallada, la llama de los Diez con diez rayos. Delante, la mesa del altar con su
//    mantel bordado y las ofrendas; la llama del brasero la anima el juego (Secrets).
//  - piso: la ronda de losas con dos escalones; velas, ofrendas, faroles y losas del sendero, sueltos.
// Son diez sellos, diez rayos y diez velas grandes: nada puede sugerir un undécimo (docs/diseno/historia.md §2).
// Uso: node tools/arte/altar.js
const fs = require('fs'), path = require('path');
const { encode, canvas, blit, hex, pal, put, get, col, mix, rect, rng, shade, outline, ell, box, any, inPoly, fill, solid, ball, pack, OUT, W, BR, GOLD } = require('./pincel.js');
const { ORDER, paintSeal } = require('./sello.js');
const ROOT = path.resolve(__dirname, '../..');
const ST = pal('#33323e', '#4b4a58', '#686674', '#878490', '#a9a5ab', '#cfc9c6');
const MOSS = pal('#2c4428', '#42633a', '#5f8548', '#86a85e');
const LEAF = pal('#23442c', '#35633a', '#4f864a', '#7cae62');
const WAX = pal('#b79a78', '#dcc8a2', '#f1e5c8', '#fffaec');
const CLOTH = pal('#a39a94', '#cdc5b8', '#ebe4d6', '#fffdf6');
const A = {};

/** Piedra con motas, grietas finas y musgo donde junta agua. */
function stone(c, inside, q, o = {}) { solid(c, inside, ST, { R: o.R || 3, amb: o.amb || 0.5 }); for (let y = 0; y < c.h; y++) for (let x = 0; x < c.w; x++) if (inside(x + 0.5, y + 0.5)) { const v = q(); if (v < 0.07) shade(c, x, y, -0.16); else if (v > 0.95) shade(c, x, y, 0.14); } }
function moss(c, x, y, w, q) { for (let i = 0; i < w; i++) { const h = 1 + Math.floor(q() * 3); for (let j = 0; j < h; j++) if (get(c, x + i, y + j)) put(c, x + i, y + j, MOSS[j === 0 ? 3 : j === h - 1 ? 1 : 2]); } }
function flower(c, x, y, p) { put(c, x, y - 1, p[2]); put(c, x - 1, y, p[2]); put(c, x + 1, y, p[1]); put(c, x, y + 1, p[0]); put(c, x, y, hex('#f7d050')); }
const PETAL = [pal('#b7aec4', '#ece8f4', '#ffffff'), pal('#a83a50', '#e0647c', '#ffa6b2'), pal('#5f56a8', '#8f86dc', '#c0baf4'), pal('#b87a1c', '#f0bc3c', '#ffe48a'), pal('#b0503a', '#e88054', '#ffb890')];
/** Una mata con flores: hojas en abanico y pétalos arriba. */
function bush(c, cx, by, r, n, kinds, q) { for (let i = 0; i < n * 5; i++) { const a = Math.PI * (1 + q()), d = r * Math.sqrt(q()); const x = cx + Math.cos(a) * d, y = by + Math.sin(a) * d * 0.72; const t = y < by - r * 0.45 ? 2 : y < by - r * 0.2 ? 1 : 0; put(c, x, y, LEAF[Math.min(3, t + (q() < 0.3 ? 1 : 0))]); put(c, x + 1, y, LEAF[t]); put(c, x, y + 1, LEAF[Math.max(0, t - 1)]); } for (let i = 0; i < n; i++) { const a = Math.PI * (1 + (i + 0.5) / n), d = r * (0.45 + q() * 0.5); flower(c, Math.round(cx + Math.cos(a) * d), Math.round(by + Math.sin(a) * d * 0.75) - 1, PETAL[kinds[i % kinds.length]]); } }
/** Vela de h px, con cera chorreada; la llama la anima el juego (CandleFlames) en la mecha, que queda anotada en WICKS. */
let WICKS = null;
function candle(c, x, by, h, w = 4) { const k = [x + (w >> 1), by - h - 1]; if (WICKS && !WICKS.some(p => p[0] === k[0] && p[1] === k[1])) WICKS.push(k); for (let j = 0; j < h; j++) for (let i = 0; i < w; i++) put(c, x + i, by - h + j, WAX[i === 0 ? 3 : i < w - 1 ? 2 : 0]); rect(c, x, by - h, w, 1, WAX[3]); put(c, x + w - 1, by - h + 2, WAX[2]); put(c, x - 1, by - h + 3, WAX[2]); put(c, x - 1, by - h + 4, WAX[1]); put(c, x + w, by - Math.ceil(h * 0.5), WAX[1]); rect(c, x - 1, by - 1, w + 2, 1, WAX[1]); put(c, x + (w >> 1), by - h - 1, hex('#2a1a18')); }

A.retablo = () => { const c = canvas(230, 176), q = rng(33), cx = 115, cy = 106, RO = 98, RI = 65, FOOT = 150;
  const d = (x, y) => Math.hypot(x - cx, y - cy);
  const outer = (x, y) => y < FOOT && (y < cy ? d(x, y) < RO : Math.abs(x - cx) < RO), inner = (x, y) => y < FOOT && (y < cy ? d(x, y) < RI : Math.abs(x - cx) < RI);
  // zócalo del arco
  stone(c, box(6, 142, 218, 14, 2), q, { amb: 0.46 });
  // banda de dovelas
  stone(c, (x, y) => outer(x, y) && !inner(x, y), q, { R: 5, amb: 0.52 });
  // juntas entre los sellos (once cortes dejan diez paños) y las de las piernas
  for (let i = 0; i <= 10; i++) { const a = Math.PI + (i / 10) * Math.PI; for (let r = RI + 1; r < RO - 1; r += 0.5) { const x = cx + Math.cos(a) * r, y = cy + Math.sin(a) * r; put(c, x, y, ST[0]); if (i > 0 && i < 10) put(c, x + 1, y, ST[4]); } }
  for (const s of [-1, 1]) for (const y of [118, 130]) for (let x = RI + 1; x < RO - 1; x++) { put(c, cx + s * x - (s < 0 ? 1 : 0), y, ST[0]); put(c, cx + s * x - (s < 0 ? 1 : 0), y + 1, ST[4]); }
  // filetes en los dos bordes de la banda
  for (let k = 0; k < 720; k++) { const a = Math.PI + k / 720 * Math.PI; for (const [r, t] of [[RO - 5, 1], [RO - 6, 4], [RI + 5, 1], [RI + 4, 4]]) { const x = cx + Math.cos(a) * r, y = cy + Math.sin(a) * r; put(c, x, y, ST[t]); } }
  // paño de adentro: piedra más oscura, con la llama tallada y sus diez rayos
  fill(c, inner, (x, y) => { const e = y < cy ? RI - d(x, y) : RI - Math.abs(x + 0.5 - cx); let t = 1; if (e < 4) t = 0; const v = q(); if (v < 0.08) t = 0; else if (v > 0.93) t = 2; if ((y + 3) % 22 === 0 || ((x + Math.floor((y + 3) / 22) * 17) % 34 === 0)) t = 0; return ST[t]; });
  for (let i = 0; i < 10; i++) { const a = Math.PI + (i + 0.5) / 10 * Math.PI; for (let r = 34; r < 55; r += 0.5) { const w = 1.6 - (r - 34) * 0.04; for (let k = -w; k <= w; k += 0.5) { const x = cx + Math.cos(a) * r - Math.sin(a) * k, y = cy - 8 + Math.sin(a) * r + Math.cos(a) * k; put(c, x, y, k < -0.4 ? GOLD[3] : k < 0.7 ? GOLD[2] : GOLD[0]); } } }
  const flame = inPoly([[115, 44], [121, 54], [128, 63], [131, 74], [128, 85], [121, 92], [109, 92], [102, 85], [99, 75], [102, 66], [107, 70], [108, 60], [111, 52]]); solid(c, flame, GOLD, { R: 4, amb: 0.56 }); solid(c, inPoly([[116, 64], [122, 74], [122, 83], [117, 89], [112, 88], [109, 81], [112, 73]]), pal('#8f5f1d', '#c8922f', '#eec358', '#ffe9a0', '#fffbe0'), { R: 3, amb: 0.62 });
  // los diez sellos
  ORDER.forEach((m, i) => { const a = Math.PI + (i + 0.5) / 10 * Math.PI, r = (RO + RI) / 2; const x = Math.round(cx + Math.cos(a) * r), y = Math.round(cy + Math.sin(a) * r); fill(c, ell(x + 1.5, y + 2, 12.6, 12.6), () => ST[0]); paintSeal((X, Y, k) => put(c, X, Y, k), x, y, 11, m, 40 + i); });
  // musgo en los lomos y enredadera florida que sube por la pierna derecha y cae por la izquierda
  for (let x = 24; x < 206; x++) { const y = cy - Math.sqrt(Math.max(0, RO * RO - (x - cx) ** 2)); if (q() < 0.55 && Math.abs(x - cx) < 88) { const h = 1 + Math.floor(q() * 3); for (let j = 0; j < h; j++) put(c, x, y + 1 + j, MOSS[j === 0 ? 3 : 2 - Math.min(1, j - 1)]); } }
  moss(c, 8, 142, 34, q); moss(c, 186, 142, 30, q);
  const vine = (pts, n) => { for (let i = 0; i < pts.length - 1; i++) { const [a, b] = [pts[i], pts[i + 1]], L = Math.hypot(b[0] - a[0], b[1] - a[1]); for (let k = 0; k < L; k++) { const x = a[0] + (b[0] - a[0]) * k / L + Math.sin(k * 0.5) * 1.6, y = a[1] + (b[1] - a[1]) * k / L; put(c, x, y, LEAF[0]); if (k % 2 === 0) { const s = q() < 0.5 ? -1 : 1, t = 1 + Math.floor(q() * 3); put(c, x + s, y, LEAF[t]); put(c, x + s * 2, y, LEAF[t]); put(c, x + s * 2, y - 1, LEAF[Math.min(3, t + 1)]); put(c, x + s, y + 1, LEAF[Math.max(0, t - 1)]); put(c, x + s * 3, y, LEAF[Math.max(0, t - 1)]); } if (q() < n) flower(c, Math.round(x + (q() - 0.5) * 8), Math.round(y), PETAL[q() < 0.7 ? 0 : 1]); } } };
  vine([[217, 150], [213, 120], [214, 100], [208, 78], [200, 60]], 0.16); vine([[213, 120], [204, 132], [200, 148]], 0.12); vine([[14, 150], [15, 126], [19, 104], [20, 88]], 0.14); vine([[15, 126], [26, 138], [30, 150]], 0.1);
  // mesa del altar
  const tx = 57, ty = 118, tw = 116;
  stone(c, box(tx + 8, ty + 8, tw - 16, 42, 1), q, { amb: 0.42 }); stone(c, box(tx, ty + 46, tw, 9, 2), q, { amb: 0.5 }); stone(c, box(tx - 2, ty, tw + 4, 10, 2), q, { amb: 0.66 });
  for (const x of [tx + 14, tx + tw - 25]) { rect(c, x, ty + 14, 11, 28, (i, j) => ST[i === 0 || j === 0 ? 1 : i === 10 || j === 27 ? 4 : 2]); for (const [a, b] of [[5, 6], [4, 8], [6, 8], [5, 9], [3, 11], [7, 11], [5, 12], [5, 15], [4, 18], [6, 18], [5, 20]]) put(c, x + a, ty + 14 + b, GOLD[b < 10 ? 3 : 2]); }
  // mantel: cae adelante en punta, con cenefa bordada y flecos
  rect(c, 83, ty, 64, 4, (i, j) => CLOTH[j === 0 ? 3 : 2]);
  for (let x = 83; x < 147; x++) { const u = Math.abs(x + 0.5 - 115) / 32, L = 24 + Math.round((1 - u) * 14), fold = Math.sin(x * 0.75); for (let j = 4; j < L; j++) { let k = CLOTH[fold > 0.55 ? 3 : fold > -0.5 ? 2 : 1]; if (j === 4) k = CLOTH[1]; if (j > L - 6 && j < L - 3) k = GOLD[fold > 0 ? 3 : 2]; if (j === L - 8) k = hex('#a83a38'); put(c, x, ty + j, k); } if (x % 2) { put(c, x, ty + L, GOLD[3]); put(c, x, ty + L + 1, GOLD[1]); } }
  for (const [x, y, t] of [[115, 14, 4], [114, 15, 3], [116, 15, 3], [113, 16, 3], [117, 16, 3], [113, 17, 2], [117, 17, 2], [112, 18, 2], [118, 18, 2], [113, 19, 2], [117, 19, 2], [114, 20, 2], [115, 20, 3], [116, 20, 2], [115, 17, 4], [115, 18, 4]]) put(c, x, ty + y, GOLD[t]);
  // brasero de bronce al centro
  solid(c, (x, y) => y > ty - 12 && y < ty + 1 && ell(115, ty - 12, 13, 12)(x, y), BR, { R: 5, amb: 0.46 }); rect(c, 101, ty - 14, 28, 3, (i, j) => BR[j === 0 ? 4 : j === 1 ? 3 : 1]); rect(c, 109, ty - 1, 12, 3, (i, j) => BR[j ? 1 : 3]); fill(c, ell(115, ty - 13, 11, 1.4), hex('#3a1a14')); for (const x of [106, 111, 116, 121]) put(c, x, ty - 6, BR[4]);
  // sobre la mesa: dos floreros, pan y frutas (las velas van aparte: son diez, ni una más)
  for (const x of [65, 163]) { solid(c, (X, Y) => Y > ty - 9 && Y < ty + 3 && Math.abs(X - x) < (Y < ty - 6 ? 3 : 4.6 - Math.abs(Y - ty + 2) * 0.3), pal('#3c5f86', '#5f88ac', '#a9c4d4', '#e6eef0', '#ffffff'), { R: 3, amb: 0.58 }); bush(c, x, ty - 8, 8, 6, x < 100 ? [0, 1, 3] : [0, 2, 4], q); }
  solid(c, ell(84, ty - 2, 8, 4.6), pal('#7a4420', '#a8662c', '#d1904a', '#eab76e', '#fbdc9c'), { R: 4 }); for (const x of [80, 84, 88]) { put(c, x, ty - 5, hex('#fbe6b4')); put(c, x - 1, ty - 4, hex('#fbe6b4')); put(c, x, ty - 4, hex('#8a5424')); }
  for (const [x, y, p] of [[137, -1, pal('#6a1a24', '#b03038', '#dc5a50', '#f8a08c')], [145, -1, pal('#8a5a1c', '#d09030', '#f2c256', '#ffe8a0')], [141, -6, pal('#3f6a2c', '#62923e', '#92bc5c', '#cbe08c')]]) { ball(c, x, ty + y, 4, p, 0.56); put(c, x, ty + y - 4, W[1]); put(c, x + 1, ty + y - 5, LEAF[2]); }
  outline(c); return c; };

A.piso = () => { const c = canvas(330, 168), q = rng(51), cx = 165, cy = 78; const PV = pal('#4a4750', '#63606a', '#7d7983', '#97929a', '#b3adb0');
  // ronda de losas: anillos con juntas, gastados y con pasto entre medio
  const rings = [[0, 24, 8], [24, 52, 14], [52, 84, 20], [84, 112, 28], [112, 138, 34]]; const tone = {};
  fill(c, ell(cx, cy, 140, 76), (x, y) => { const dx = x + 0.5 - cx, dy = (y + 0.5 - cy) * 140 / 76, r = Math.hypot(dx, dy), a = (Math.atan2(dy, dx) + Math.PI * 2) % (Math.PI * 2); const k = rings.findIndex(([a0, b0]) => r >= a0 && r < b0); if (k < 0) return null; const [r0, r1, n] = rings[k], s = a / (2 * Math.PI) * n + k * 0.37, i = Math.floor(s), f = s - i, w = 2 * Math.PI * r / n; const id = k + ':' + (i % n); if (!(id in tone)) tone[id] = [q(), q()]; if (tone[id][0] < (k === 4 ? 0.2 : 0.03)) return null; const e = Math.min(f * w, (1 - f) * w, r - r0, r1 - r); if (e < 1.2) return q() < 0.5 ? MOSS[1] : MOSS[0]; let t = 2 + (tone[id][1] > 0.72 ? 1 : tone[id][1] < 0.25 ? -1 : 0); if (e < 2.6) t += (f * w < 2.6 || r - r0 < 2.6) && dy < r * 0.2 ? 1 : -1; const v = q(); if (v < 0.07) t--; else if (v > 0.96) t++; return PV[Math.max(0, Math.min(4, t))]; });
  // dos escalones anchos al pie del retablo
  for (const [x, y, w] of [[28, 34, 274], [46, 18, 238]]) { for (let j = 0; j < 22; j++) for (let i = 0; i < w; i++) { if ((i < 2 || i > w - 3) && (j < 2 || j > 19)) continue; let t = j < 1 ? 4 : j < 13 ? 3 : j === 13 ? 4 : j < 21 ? 1 : 0; const b = (i + (j > 12 ? 13 : 0)) % 34; if (b === 0) t = j > 12 ? 0 : 1; if (q() < 0.06) t = Math.max(0, t - 1); put(c, x + i, y + j, PV[t]); } moss(c, x + 6, y + 13, 22, q); moss(c, x + w - 40, y + 13, 30, q); }
  // pétalos caídos
  for (let i = 0; i < 46; i++) { const a = q() * 6.283, r = 30 + q() * 100; put(c, cx + Math.cos(a) * r, cy + 22 + Math.sin(a) * r * 0.4, PETAL[[0, 0, 1, 4][Math.floor(q() * 4)]][1 + Math.floor(q() * 2)]); }
  return c; };
// Velas en grupo: las altas son cinco por grupo y hay dos grupos (diez en total).
A.velas_a = () => { const c = canvas(64, 40); for (const [x, y, h, w] of [[8, 32, 20, 5], [18, 30, 27, 5], [29, 32, 17, 5], [40, 30, 23, 5], [51, 33, 14, 5]]) candle(c, x, y, h, w); fill(c, (x, y) => y > 30 && ell(32, 33, 28, 4)(x, y), (x, y) => WAX[y < 33 ? 2 : y < 35 ? 1 : 0]); for (const [x, y, h, w] of [[8, 32, 20, 5], [29, 32, 17, 5], [51, 33, 14, 5]]) candle(c, x, y, h, w); outline(c); return c; };
A.velas_b = () => { const c = canvas(64, 40); for (const [x, y, h, w] of [[8, 33, 15, 5], [19, 30, 22, 5], [30, 32, 28, 5], [41, 30, 18, 5], [51, 32, 24, 5]]) candle(c, x, y, h, w); fill(c, (x, y) => y > 30 && ell(32, 33, 28, 4)(x, y), (x, y) => WAX[y < 33 ? 2 : y < 35 ? 1 : 0]); for (const [x, y, h, w] of [[8, 33, 15, 5], [30, 32, 28, 5], [51, 32, 24, 5]]) candle(c, x, y, h, w); outline(c); return c; };
// Ofrendas: canasto con frutas y espigas; cuencos con granos, una muñequita de trapo y un barquito de madera.
A.ofrenda_canasto = () => { const c = canvas(46, 40), q = rng(9); const M = pal('#5c3a1e', '#8c5f30', '#b98a4a', '#deb672');
  for (let i = 0; i < 6; i++) { const x = 31 + i * 1.6, lean = (i - 1.5) * 0.14, top = 4 + Math.abs(i - 2); for (let y = 20; y > top; y--) put(c, x + (20 - y) * lean * 0.5, y, GOLD[y % 2 ? 2 : 3]); for (let j = 0; j < 7; j++) { const X = x + (20 - top - j) * lean * 0.5; put(c, X + (j % 2 ? 1 : -1), top + j, GOLD[2]); put(c, X, top + j, GOLD[4]); } }
  for (const [x, y, p] of [[10, 16, pal('#6a1a24', '#b03038', '#dc5a50', '#f8a08c')], [26, 16, pal('#8a5a1c', '#d09030', '#f2c256', '#ffe8a0')], [18, 12, pal('#6a1a24', '#b03038', '#dc5a50', '#f8a08c')], [17, 18, pal('#3f6a2c', '#62923e', '#92bc5c', '#cbe08c')]]) { ball(c, x, y, 5, p, 0.56); put(c, x, y - 5, W[1]); } for (const [x, y] of [[30, 15], [33, 14], [31, 18], [34, 17], [36, 15], [33, 19]]) ball(c, x, y, 2.2, pal('#33204a', '#5a3a7c', '#8a66ac', '#c4a4dc'), 0.56);
  for (let y = 0; y < 17; y++) { const w = 17 - Math.round(y * 0.16); for (let i = -w; i <= w; i++) { let t = (Math.floor((i + 40) / 4) + Math.floor(y / 3)) % 2 ? 2 : 1; if (y % 3 === 0) t++; if ((i + 40) % 4 === 0) t = 0; if (i > w - 3) t = Math.max(0, t - 1); put(c, 21 + i, 20 + y, M[Math.min(3, t)]); } } rect(c, 3, 19, 37, 3, (i, j) => M[j === 0 ? 3 : i % 4 < 2 ? 2 : 1]); outline(c); return c; };
A.ofrenda_recuerdos = () => { const c = canvas(58, 34);
  // cuenco con granos
  solid(c, (x, y) => y > 19 && ell(13, 19, 11, 11)(x, y), pal('#6a3420', '#9a5230', '#c87a48', '#eaa874'), { R: 4 }); fill(c, ell(13, 19, 11, 3), hex('#eaa874')); fill(c, ell(13, 19, 9.4, 2.2), (x, y) => GOLD[(x * 3 + y * 5) % 4 === 0 ? 4 : (x + y) % 2 ? 3 : 2]); fill(c, (x, y) => y < 18 && ell(13, 19, 7, 5)(x, y), (x, y) => GOLD[(x * 3 + y * 5) % 4 === 0 ? 4 : (x + y) % 2 ? 3 : 2]);
  // barquito con la vela remendada
  solid(c, inPoly([[26, 22], [50, 22], [46, 30], [30, 30]]), W, { R: 3 }); rect(c, 37, 4, 2, 18, W[2]); fill(c, inPoly([[40, 5], [51, 19], [40, 19]]), (x) => CLOTH[x < 43 ? 3 : 2]); rect(c, 42, 13, 4, 4, hex('#a83a38')); fill(c, inPoly([[36, 8], [36, 19], [29, 19]]), CLOTH[1]);
  outline(c); return c; };
A.ramo = () => { const c = canvas(40, 30), q = rng(4); solid(c, (x, y) => y > 16 && Math.abs(x - 20) < 7 - (y - 17) * 0.1 + (y > 25 ? -1 : 0) && y < 28, pal('#3c5f86', '#5f88ac', '#a9c4d4', '#e6eef0', '#ffffff'), { R: 4, amb: 0.6 }); rect(c, 14, 21, 13, 1, hex('#3c5f86')); bush(c, 20, 17, 14, 11, [0, 1, 3, 2, 4], q); outline(c); return c; };
A.mata_a = () => { const c = canvas(48, 26), q = rng(14); bush(c, 24, 23, 20, 13, [0, 1, 0, 4], q); outline(c, hex('#1a2c20')); return c; };
A.mata_b = () => { const c = canvas(40, 24), q = rng(27); bush(c, 20, 21, 16, 10, [2, 0, 3], q); outline(c, hex('#1a2c20')); return c; };
// Farol de piedra del sendero (la luz la pone el juego).
A.farol = () => { const c = canvas(26, 44), q = rng(6); stone(c, box(4, 38, 18, 5, 1), q); stone(c, box(9, 24, 8, 15), q, { R: 2 }); stone(c, box(5, 20, 16, 5, 1), q); rect(c, 7, 11, 12, 10, (i, j) => i < 2 || i > 9 ? ST[i < 2 ? 4 : 1] : hex(j < 3 ? '#e8923a' : '#ffd070')); rect(c, 12, 14, 2, 5, hex('#fff6cc')); stone(c, inPoly([[2, 12], [8, 5], [18, 5], [24, 12]]), q, { R: 3, amb: 0.6 }); stone(c, box(11, 2, 4, 4, 1), q, { R: 2 }); moss(c, 4, 10, 7, q); moss(c, 15, 38, 6, q); outline(c); return c; };
// Losas del sendero: cuatro, gastadas, con musgo en el borde.
const slab = (seed, w, h) => () => { const c = canvas(w + 4, h + 4), q = rng(seed); const pts = []; for (let i = 0; i < 9; i++) { const a = i / 9 * 6.283, k = 0.86 + q() * 0.16; pts.push([2 + w / 2 + Math.cos(a) * w / 2 * k, 2 + h / 2 + Math.sin(a) * h / 2 * k]); } const f = inPoly(pts); const PV = pal('#55525c', '#716d78', '#8c8791', '#a6a0a6', '#c0bab9'); solid(c, f, PV, { R: 2.4, amb: 0.52 }); fill(c, f, () => { const v = q(); return v < 0.06 ? PV[1] : v > 0.95 ? PV[4] : null; }); for (let i = 0; i < 7; i++) { const a = q() * 6.283; put(c, 2 + w / 2 + Math.cos(a) * w * 0.42, 2 + h / 2 + Math.sin(a) * h * 0.42, MOSS[2]); } outline(c, hex('#2f3a2a')); return c; };
A.losa_a = slab(3, 30, 18); A.losa_b = slab(8, 24, 16); A.losa_c = slab(12, 27, 20); A.losa_d = slab(19, 20, 14);

// Losa de las marcas, al pie del altar: las cinco (el orden de las piedras rúnicas) las graba el juego (AltarOfTen).
A.losa_marcas = () => { const c = canvas(104, 32), q = rng(61); stone(c, box(2, 3, 100, 26, 3), q, { R: 3, amb: 0.6 }); rect(c, 7, 7, 90, 18, (i, j) => (j === 0 || i === 0 ? ST[1] : j === 17 || i === 89 ? ST[5] : q() < 0.08 ? ST[2] : ST[3])); moss(c, 3, 26, 24, q); moss(c, 76, 26, 22, q); outline(c, hex('#23262a')); return c; };
// Letrero del sendero: un poste con su flecha de madera y la llama grabada.
A.letrero = () => { const c = canvas(48, 50), q = rng(71); solid(c, box(21, 8, 6, 38, 1), W, { R: 2.5 }); const sign = inPoly([[2, 18], [9, 10], [44, 10], [44, 26], [9, 26]]); solid(c, sign, W, { R: 3, amb: 0.58 }); fill(c, sign, (x, y) => (y === 15 || y === 21) && q() < 0.5 ? W[2] : null); for (const x of [23, 24]) for (const y of [13, 23]) put(c, x, y, BR[4]); const fl = [[15, 22], [14, 21], [16, 21], [13, 20], [15, 20], [17, 20], [13, 19], [17, 19], [14, 18], [16, 18], [15, 17], [15, 16], [16, 15], [15, 14]]; for (const [x, y] of fl) { put(c, x, y, GOLD[3]); } put(c, 15, 19, GOLD[4]); put(c, 15, 20, GOLD[4]); for (const x of [30, 33, 36, 39]) { rect(c, x, 17, 2, 2, W[1]); put(c, x, 17, W[0]); } bush(c, 18, 47, 9, 4, [0, 3], q); bush(c, 31, 47, 8, 3, [1, 0], q); outline(c); return c; };

if (require.main === module) {
  const items = {}; const mechas = {}; for (const k of Object.keys(A)) { WICKS = []; items[k] = A[k](); if (WICKS.length) mechas[k] = WICKS; }
  const { hoja, piezas } = pack(items, 512);
  encode(path.join(ROOT, 'assets/propio/altar_diez.png'), hoja);
  fs.writeFileSync(path.join(ROOT, 'data/art/altar.json'), JSON.stringify({ _comentario: 'Lo genera tools/arte/altar.js (no editar a mano): [x, y, ancho, alto] de cada pieza.', altar_diez: { png: 'res://assets/propio/altar_diez.png', mechas, piezas } }, null, '\t') + '\n');
  console.log('altar_diez.png', hoja.w + '×' + hoja.h, Object.keys(piezas).length, 'piezas');
}
module.exports = { A };
