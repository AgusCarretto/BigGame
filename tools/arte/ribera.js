// La orilla de Ramiro (R3.12c): assets/propio/ribera.png y data/art/ribera.json.
//  - secadero: dos caballetes, un palo, los pescados colgados de la cola y una red con sus boyas. Reemplaza a los pilotes
//    que quedaban sueltos en el pasto delante de la cabaña (no se entendía qué eran).
//   node tools/arte/ribera.js
const fs = require('fs'), path = require('path');
const { encode, canvas, hex, pal, put, get, rect, line, rng, shade, outline, ell, inPoly, any, box, seg, fill, solid, ball, pack } = require('./pincel.js');
const ROOT = path.resolve(__dirname, '../..');
const K = pal('#3c2a24', '#5a4032', '#7a5a44', '#9a7758', '#bd9a74', '#dfc39a'); // madera gris de la costa
const ROPE = pal('#6f5636', '#a88a58', '#d8bd86', '#f2e2b8');
const FISH = [pal('#33445c', '#54708e', '#86a6bc', '#bcd4dc', '#f0f8f4'), pal('#5c3a2c', '#96603a', '#c88c54', '#e8bc84', '#fdeccb'), pal('#3a4a3c', '#5e7656', '#8ea47a', '#c2d0a4', '#f4f6dc')];
const A = {};

/** Un pescado colgado de la cola, con la cabeza para abajo. */
function fish(c, x, y, len, p, q) {
  line(c, [x, y - 5], [x, y], ROPE[2]); put(c, x + 1, y - 2, ROPE[1]);
  fill(c, inPoly([[x - 4, y - 1], [x + 5, y - 1], [x + 2, y + 6], [x - 1, y + 6]]), (i, j) => p[i < x ? 3 : i < x + 2 ? 2 : 1]); put(c, x, y - 1, p[1]); put(c, x, y, p[1]);
  const body = ell(x + 0.5, y + 5 + len / 2, 4.6, len / 2 + 1);
  fill(c, body, (i, j) => { const u = (i + 0.5 - x) / 4.6; let t = u < -0.45 ? 4 : u < 0 ? 3 : u < 0.5 ? 2 : 1; if ((i + j) % 3 === 0 && t > 1 && t < 4 && j > y + 8 && j < y + len) t--; return p[t]; });
  fill(c, inPoly([[x + 4, y + 8], [x + 8, y + 12], [x + 4, y + 14]]), p[1]); fill(c, inPoly([[x - 3, y + 9], [x - 6, y + 13], [x - 3, y + 14]]), p[2]);
  const ey = y + len + 1; put(c, x - 1, ey, hex('#fdfdf4')); put(c, x - 2, ey, hex('#141820')); for (let i = -3; i <= 3; i++) if (get(c, x + i, ey - 4)) put(c, x + i, ey - 4 + Math.abs(i) % 2, p[0]);
}

A.secadero = () => {
  const w = 108, h = 70, foot = 64, c = canvas(w, h), q = rng(23);
  // red colgada a la derecha, con sus boyas
  const N = canvas(w, h); const x0 = 62, x1 = 98, sag = u => 34 + Math.sin(u * Math.PI) * 9;
  for (let i = 0; i <= 7; i++) { const u = i / 7; for (let y = 15; y < 15 + sag(u); y++) put(N, x0 + (x1 - x0) * u + Math.sin(y * 0.16 + i) * 1.2, y, ROPE[(y + i) % 4 < 2 ? 2 : 1]); }
  for (let k = 1; k <= 6; k++) for (let x = x0; x <= x1; x++) { const u = (x - x0) / (x1 - x0), y = 15 + sag(u) * k / 6 + Math.sin(x * 0.7) * 0.8; put(N, x, y, ROPE[x % 4 < 2 ? 2 : 1]); }
  const net = [];
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) if (get(N, x, y)) net.push([x, y, [...N.px.subarray((y * w + x) * 4, (y * w + x) * 4 + 4)]]);
  for (const [x, y] of [[64, 47], [73, 55], [83, 57], [93, 51]]) { ball(c, x, y, 3.4, pal('#7a2018', '#c03a2a', '#ee6a48', '#ffb48c'), 0.56); rect(c, x - 3, y, 7, 1, hex('#f6ecd8')); }
  // pescados
  [[23, 18, 0], [33, 22, 1], [43, 17, 0], [53, 20, 2]].forEach(([x, len, k]) => fish(c, x, 18, len, FISH[k], q));
  outline(c, hex('#1c1820'));
  // la red, sin contorno: se ve el pasto entre los hilos
  for (const [x, y, k] of net) if (!get(c, x, y)) put(c, x, y, k);
  // caballetes y palo, por delante
  const t = canvas(w, h);
  for (const x of [10, 98]) { solid(t, any(seg([x, 8], [x - 7, foot - 1], 2.3), seg([x, 8], [x + 7, foot - 1], 2.3)), K, { R: 2.4, amb: 0.54 }); solid(t, seg([x - 4, 42], [x + 4, 42], 1.5), K, { R: 2, amb: 0.5 }); }
  solid(t, seg([3, 12], [w - 4, 12], 2.6), K, { R: 2.6, amb: 0.6 });
  for (let x = 6; x < w - 6; x++) if (q() < 0.16) { put(t, x, 12, K[2]); put(t, x + 1, 12, K[2]); }
  for (const x of [10, 98]) for (let j = -3; j <= 4; j++) { put(t, x - 3 + ((j + 3) % 2), 12 + j, ROPE[3]); put(t, x - 1, 12 + j, ROPE[2]); put(t, x + 1, 12 + j, ROPE[2]); put(t, x + 3 - ((j + 3) % 2), 12 + j, ROPE[1]); }
  outline(t);
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) if (get(t, x, y)) put(c, x, y, [...t.px.subarray((y * w + x) * 4, (y * w + x) * 4 + 4)]);
  return c;
};

if (require.main === module) {
  const items = {}; for (const k of Object.keys(A)) items[k] = A[k]();
  const { hoja, piezas } = pack(items, 128);
  encode(path.join(ROOT, 'assets/propio/ribera.png'), hoja);
  fs.writeFileSync(path.join(ROOT, 'data/art/ribera.json'), JSON.stringify({ _comentario: 'Lo genera tools/arte/ribera.js (no editar a mano): [x, y, ancho, alto] de cada pieza; pie: filas por debajo del suelo.', ribera: { png: 'res://assets/propio/ribera.png', pie: { secadero: 6 }, piezas } }, null, '\t') + '\n');
  console.log('ribera.png', hoja.w + '×' + hoja.h);
}
module.exports = { A };
