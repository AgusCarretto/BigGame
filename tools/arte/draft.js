// BORRADOR: objetos dibujados por código en estilo LPC y lanza derivada del bastón CC0.
const path = require('path');
const { decode, encode, canvas, blit } = require('./png.js');
const L = process.argv[2], SS = path.join(L, 'generator/spritesheets'), OUT = path.join(L, '_previews');
const BG = [54, 62, 74, 255];
// Rampas estilo LPC: contorno oscuro y luz arriba a la izquierda
const P = { k: [30, 22, 34], d: [52, 52, 68], m: [88, 92, 110], l: [140, 148, 164], w: [232, 238, 240],
  b: [92, 52, 34], n: [140, 88, 48], t: [192, 138, 76], o: [224, 110, 40], y: [255, 214, 88], r: [190, 52, 52] };
const put = (c, x, y, col) => { if (x >= 0 && y >= 0 && x < c.w && y < c.h) c.px.set([...P[col], 255], (y * c.w + x) * 4); };
// Rellena los píxeles dentro de "inside" y les pone contorno
function shape(c, inside, color) {
  for (let y = 0; y < c.h; y++) for (let x = 0; x < c.w; x++) {
    if (inside(x, y)) put(c, x, y, color(x, y));
    else if ([[1, 0], [-1, 0], [0, 1], [0, -1]].some(([a, b]) => inside(x + a, y + b))) put(c, x, y, 'k');
  }
}
const segment = (ax, ay, bx, by, r) => (x, y) => { const dx = bx - ax, dy = by - ay, t = Math.max(0, Math.min(1, ((x - ax) * dx + (y - ay) * dy) / (dx * dx + dy * dy))); return Math.hypot(x - ax - t * dx, y - ay - t * dy) <= r; };
const any = (...f) => (x, y) => f.some(g => g(x, y));

function bomb() {
  const c = canvas(32, 32);
  const light = (x, y) => { const v = Math.hypot(x - 11, y - 15); return v < 2 ? 'w' : v < 5 ? 'l' : v < 10 ? 'm' : 'd'; };
  shape(c, (x, y) => Math.hypot(x - 14.5, y - 19) <= 9.2, light);
  shape(c, segment(19, 11, 21, 9, 2.4), () => 'm');
  for (const [x, y] of [[22, 8], [23, 7], [24, 6], [25, 6]]) put(c, x, y, 't');
  for (const [x, y, col] of [[26, 5, 'w'], [27, 5, 'y'], [25, 4, 'y'], [26, 3, 'o'], [28, 4, 'o'], [27, 6, 'o'], [24, 3, 'r'], [29, 6, 'r']]) put(c, x, y, col);
  return c;
}
function hook() {
  const c = canvas(32, 32);
  const metal = (x, y) => x < 12 || (x >= 15 && x <= 16) ? "l" : "m";
  // soga que cuelga, argolla, vástago y tres uñas
  shape(c, any(segment(16, 24, 13, 27, 0.8), segment(13, 27, 17, 30, 0.8)), (x, y) => (x + y) % 3 ? "t" : "n");
  shape(c, (x, y) => { const v = Math.hypot(x - 15.5, y - 21.5); return v <= 3.2 && v >= 1.3; }, metal);
  shape(c, any(segment(15.5, 19, 15.5, 5, 1.6), segment(15.5, 5, 15.5, 2, 0.6),
    segment(15, 14, 9, 13, 1.4), segment(9, 13, 6, 9, 1.2), segment(6, 9, 6.5, 5, 0.6),
    segment(16, 14, 22, 13, 1.4), segment(22, 13, 25, 9, 1.2), segment(25, 9, 24.5, 5, 0.6)), metal);
  return c;
}
function shuriken() {
  const c = canvas(32, 32);
  const star = (x, y) => { const dx = x - 15.5, dy = y - 15.5, a = Math.abs(dx), b = Math.abs(dy); return (a * b <= 9 && a <= 11 && b <= 11 && Math.hypot(dx, dy) >= 2) ; };
  shape(c, star, (x, y) => x + y < 28 ? 'w' : x + y < 33 ? 'l' : 'm');
  return c;
}

// Lanza: toma el bastón CC0 y le agrega la punta en el extremo del asta
const ROW = { n: 0, w: 1, s: 2, e: 3 }, DIR = { n: [0, -1], w: [-1, 0], s: [0, 1], e: [1, 0] };
function layer(file, f, row) { const c = canvas(64, 64), img = decode(path.join(SS, file)); blit(c, img, f * 64, row * 64, 64, 64, 0, 0); return c; }
function spearFrame(anim, f, dir) {
  const body = ['body/bodies/male', 'head/heads/human/male', 'legs/pants/male'].map(p => layer(`${p}/${anim}.png`, f, ROW[dir]));
  const bg = layer(`weapon/magic/simple/background/${anim}/simple.png`, f, ROW[dir]);
  const fg = layer(`weapon/magic/simple/foreground/${anim}/simple.png`, f, ROW[dir]);
  const pts = [];
  for (const s of [bg, fg]) for (let y = 0; y < 64; y++) for (let x = 0; x < 64; x++) if (s.px[(y * 64 + x) * 4 + 3] > 128) pts.push([x, y]);
  const out = canvas(64, 64);
  for (const s of [bg, ...body, fg]) blit(out, s, 0, 0, 64, 64, 0, 0);
  if (pts.length) {
    const [ux, uy] = anim === 'walk' ? [0, -1] : DIR[dir];
    const max = Math.max(...pts.map(([x, y]) => x * ux + y * uy));
    const end = pts.filter(([x, y]) => x * ux + y * uy >= max - 1);
    const ex = end.reduce((s, p) => s + p[0], 0) / end.length, ey = end.reduce((s, p) => s + p[1], 0) / end.length;
    const tip = canvas(64, 64);
    shape(tip, (x, y) => { const t = (x - ex) * ux + (y - ey) * uy, q = Math.abs((x - ex) * -uy + (y - ey) * ux); return t >= -1 && t <= 7 && q <= (t < 2 ? 2 : (7 - t) * 0.45); }, (x, y) => (x - ex) * -uy + (y - ey) * ux < 0 ? 'w' : 'l');
    blit(out, tip, 0, 0, 64, 64, 0, 0);
  }
  return out;
}

const icons = canvas(3 * 32 * 6, 32 * 6, BG);
[bomb(), hook(), shuriken()].forEach((s, i) => blit(icons, s, 0, 0, 32, 32, i * 192, 0, 6));
encode(path.join(OUT, 'borrador-objetos.png'), icons);
const sp = canvas(8 * 192, 4 * 192, BG);
[['walk', 's'], ['thrust', 's'], ['thrust', 'e'], ['thrust', 'n']].forEach(([a, d], r) => { for (let f = 0; f < 8; f++) blit(sp, spearFrame(a, f, d), 0, 0, 64, 64, f * 192, r * 192, 3); });
encode(path.join(OUT, 'borrador-lanza.png'), sp);
