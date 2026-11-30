// Arte propio dibujado por código (estilo LPC: contorno oscuro, rampas de 3-4 tonos, luz arriba a la izquierda).
// uso: node tools/arte/propio.js  → assets/propio/*.png (siempre igual)
const fs = require('fs'), path = require('path');
const { encode, canvas } = require('./png.js');
const ROOT = path.resolve(__dirname, '../..');

// Poción roja de 16×16. Cada letra es un color; '.' es transparente.
const POCION = [
  '................',
  '......oooo......',
  '......owwo......',
  '.......oo.......',
  '......oggo......',
  '.....oggggo.....',
  '....ohrrrrro....',
  '...ohhrrrrrdo...',
  '...ohrrrrrrdo...',
  '...orrrrrrrdo...',
  '...orrrrrrddo...',
  '...odrrrrrddo...',
  '....oddddddo....',
  '.....oooooo.....',
  '................',
  '................',
];
const PAL = {
  o: [52, 28, 39, 255],   // contorno
  w: [196, 160, 112, 255], // corcho
  g: [170, 200, 220, 255], // vidrio del cuello
  h: [255, 196, 180, 255], // brillo
  r: [212, 52, 64, 255],   // líquido
  d: [140, 28, 52, 255],   // sombra del líquido
};

function draw(rows, file) {
  const c = canvas(rows[0].length, rows.length);
  rows.forEach((row, y) => [...row].forEach((ch, x) => { if (PAL[ch]) c.px.set(PAL[ch], (y * c.w + x) * 4); }));
  const out = path.join(ROOT, file);
  fs.mkdirSync(path.dirname(out), { recursive: true });
  encode(out, c);
  console.log('dibujado', file);
}
draw(POCION, 'assets/propio/pocion.png');

// --- Muñeco de práctica (32×48): poste y travesaño de madera, cuerpo y cabeza de arpillera, cara cosida y blanco.
function muneco(file) {
  const W = 32, H = 48;
  const c = canvas(W, H);
  const hex = h => [1, 3, 5].map(i => parseInt(h.slice(i, i + 2), 16)).concat(255);
  const wood = [hex('#4a2f1c'), hex('#6e4627'), hex('#8f5f34'), hex('#b37c46')];
  const sack = [hex('#7a5a35'), hex('#a37f4e'), hex('#c9a46b'), hex('#e2c48c')];
  const outlineC = hex('#2a1a10'), stitch = hex('#3b2616'), red = hex('#b8343a'), white = hex('#efe6d2'), rope = hex('#5e4022');
  const paint = new Map(); // "x,y" -> color (lo último gana)
  const set = (x, y, col) => { if (x >= 0 && y >= 0 && x < W && y < H) paint.set(x + ',' + y, col); };
  const tone = (ramp, nx, ny) => { const v = 0.55 - 0.5 * nx - 0.45 * ny; return ramp[v > 0.85 ? 3 : v > 0.5 ? 2 : v > 0.15 ? 1 : 0]; };
  // poste
  for (let y = 27; y <= 44; y++) for (let x = 14; x <= 17; x++) set(x, y, wood[x === 14 ? 3 : x === 15 ? 2 : x === 16 ? 1 : 0]);
  // travesaño (brazos)
  for (let y = 18; y <= 20; y++) for (let x = 5; x <= 26; x++) set(x, y, wood[y === 18 ? 3 : y === 19 ? 2 : 1]);
  for (const x of [5, 26]) for (let y = 17; y <= 21; y++) set(x, y, wood[1]);
  // cuerpo (bolsa)
  const body = (cx, cy, rx, ry) => { for (let y = Math.floor(cy - ry); y <= cy + ry; y++) for (let x = Math.floor(cx - rx); x <= cx + rx; x++) { const nx = (x + 0.5 - cx) / rx, ny = (y + 0.5 - cy) / ry; if (nx * nx + ny * ny <= 1) set(x, y, tone(sack, nx, ny)); } };
  body(16, 23, 7.5, 8.5);
  body(16, 9, 6, 6);
  // costuras y soga
  for (let x = 10; x <= 22; x += 2) set(x, 27, stitch);
  for (let x = 10; x <= 22; x++) set(x, 30, rope);
  for (let x = 13; x <= 19; x++) set(x, 15, rope);
  // cara cosida: ojos en X y boca
  for (const ex of [13, 18]) { set(ex, 8, stitch); set(ex + 1, 9, stitch); set(ex + 1, 8, stitch); set(ex, 9, stitch); }
  for (let x = 14; x <= 18; x += 2) set(x, 12, stitch);
  // blanco en el pecho
  for (let y = -2; y <= 2; y++) for (let x = -2; x <= 2; x++) { const d = Math.hypot(x, y); set(16 + x, 22 + y, d <= 0.8 ? red : d <= 1.6 ? white : d <= 2.5 ? red : paint.get((16 + x) + ',' + (22 + y))); }
  // brillo
  set(11, 19, sack[3]); set(12, 18, sack[3]); set(13, 5, sack[3]);
  // sombra en el piso
  for (let y = 43; y <= 47; y++) for (let x = 6; x <= 26; x++) { const nx = (x + 0.5 - 16) / 10, ny = (y + 0.5 - 45) / 2.5; if (nx * nx + ny * ny <= 1) c.px.set([8, 6, 16, 140], (y * W + x) * 4); }
  // contorno
  for (const [k] of paint) {
    const [x, y] = k.split(',').map(Number);
    for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) { const n = (x + dx) + ',' + (y + dy); if (!paint.has(n) && x + dx >= 0 && y + dy >= 0 && x + dx < W && y + dy < H) c.px.set(outlineC, ((y + dy) * W + x + dx) * 4); }
  }
  for (const [k, col] of paint) { const [x, y] = k.split(',').map(Number); c.px.set(col, (y * W + x) * 4); }
  const out = path.join(ROOT, file);
  fs.mkdirSync(path.dirname(out), { recursive: true });
  encode(out, c);
  console.log('dibujado', file);
}
muneco('assets/propio/muneco.png');

// --- Moneda de oro: 4 cuadros de 10×10 girando (llena, angosta, de canto, angosta).
function moneda(file) {
  const S = 10, c = canvas(S * 4, S);
  const hex = h => [1, 3, 5].map(i => parseInt(h.slice(i, i + 2), 16)).concat(255);
  const ramp = [hex('#7a4a12'), hex('#c4861c'), hex('#f2c037'), hex('#fff0a0')], outlineC = hex('#3d220a');
  [4.5, 3.2, 1.2, 3.2].forEach((rx, f) => {
    const cx = f * S + 5, cy = 5, ry = 4.5, m = new Set();
    for (let y = 0; y < S; y++) for (let x = f * S; x < f * S + S; x++) {
      const nx = (x + 0.5 - cx) / rx, ny = (y + 0.5 - cy) / ry;
      if (nx * nx + ny * ny <= 1) m.add(x + ',' + y);
    }
    for (const k of m) {
      const [x, y] = k.split(',').map(Number), nx = (x + 0.5 - cx) / rx, ny = (y + 0.5 - cy) / ry;
      const edge = nx * nx + ny * ny > 0.55 && rx > 2;
      const v = 0.5 - 0.45 * nx - 0.5 * ny;
      const t = edge ? (v > 0.5 ? 2 : 1) : v > 0.8 ? 3 : v > 0.35 ? 2 : 1;
      c.px.set(ramp[rx < 2 ? (v > 0.5 ? 2 : 1) : t], (y * c.w + x) * 4);
    }
    if (rx > 2) { const sx = Math.round(cx - rx * 0.35), sy = 3; if (m.has(sx + ',' + sy)) c.px.set(ramp[3], (sy * c.w + sx) * 4); }
    for (const k of m) {
      const [x, y] = k.split(',').map(Number);
      for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) { const n = (x + dx) + ',' + (y + dy); if (!m.has(n) && x + dx >= f * S && x + dx < f * S + S && y + dy >= 0 && y + dy < S) c.px.set(outlineC, ((y + dy) * c.w + x + dx) * 4); }
    }
  });
  const out = path.join(ROOT, file);
  encode(out, c);
  console.log('dibujado', file);
}
moneda('assets/propio/moneda.png');
