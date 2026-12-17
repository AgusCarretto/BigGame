// Ícono del juego (R3.10a): un solo sello de piedra con su marca tallada que brilla en oro viejo, sobre la noche,
// con un halo. Pixel art de 32×32 escalado sin suavizar; se tiene que leer a 60 px. Arte propio.
//  - assets/propio/icono.png (512×512): el ícono del proyecto (config/icon; el export web saca de ahí index.icon.png).
//  - web/icono-180.png (Apple, pantalla de inicio), web/icono-192.png y web/icono-512.png (manifest de la versión
//    instalable). El fondo es opaco: iOS redondea las esquinas solo y pinta de negro lo transparente.
// Uso: node tools/arte/icono.js
const fs = require('fs');
const path = require('path');
const { encode, canvas } = require('./png.js');
const ROOT = path.resolve(__dirname, '../..');

const hex = (h) => [parseInt(h.slice(1, 3), 16), parseInt(h.slice(3, 5), 16), parseInt(h.slice(5, 7), 16), 255];
const N = 32;
const art = canvas(N, N);
const put = (x, y, col) => { if (x >= 0 && y >= 0 && x < N && y < N) art.px.set(col, (y * N + x) * 4); };

// Fondo: noche ciruela, con un halo dorado alrededor del sello en anillos tramados (sin degradé suave).
const SKY = hex('#16121b');
const HALO = [hex('#211a22'), hex('#33261f'), hex('#4d3820'), hex('#6e5124')];
const cx = 15.5, cy = 15.5;
for (let y = 0; y < N; y++) for (let x = 0; x < N; x++) {
  const d = Math.hypot(x - cx, y - cy);
  const band = d < 13.5 ? 3 : d < 14.8 ? 2 : d < 16 ? 1 : d < 17.5 ? 0 : -1;
  const dither = (x + y) % 2 === 0;
  const b = band >= 0 && dither && d % 1.3 > 0.65 ? band - 1 : band;
  put(x, y, b >= 0 ? HALO[b] : SKY);
}
// Rayos cortos en cruz y en diagonal, saliendo del halo.
const RAY = hex('#8a6a2c');
for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) for (let k = 15; k <= 16; k++) put(Math.round(cx + dx * k), Math.round(cy + dy * k), RAY);
for (const [dx, dy] of [[1, 1], [-1, 1], [1, -1], [-1, -1]]) put(Math.round(cx + dx * 11.5), Math.round(cy + dy * 11.5), RAY);

// El sello: disco de piedra con canto claro arriba a la izquierda, contorno oscuro y una grieta.
const INK = hex('#140b0e');
const STONE = [hex('#3e3a40'), hex('#5c5660'), hex('#7d7680'), hex('#a39ba2'), hex('#c9c0c1')];
const R = 11.5;
for (let y = 0; y < N; y++) for (let x = 0; x < N; x++) {
  const dx = x - cx, dy = y - cy, d = Math.hypot(dx, dy);
  if (d > R + 0.5) continue;
  if (d > R - 0.5) { put(x, y, INK); continue; }
  const lit = (-dx - dy) / R;
  if (d > R - 2.2) { put(x, y, STONE[lit > 0.4 ? 4 : lit > -0.2 ? 3 : 1]); continue; }
  if (d > R - 3) { put(x, y, STONE[0]); continue; }
  put(x, y, STONE[lit > 0.5 ? 3 : lit > -0.3 ? 2 : 1]);
}
for (const [x, y] of [[22, 7], [21, 8], [21, 9], [20, 10]]) put(x, y, STONE[0]);

// La marca: una estrella de ocho puntas tallada, con oro viejo que brilla (centro claro).
const GOLD = [hex('#7a5622'), hex('#a8803a'), hex('#cfa955'), hex('#ead08a'), hex('#fff1bf')];
const MARK = [
  '......#......',
  '......#......',
  '.#...###...#.',
  '..#..###..#..',
  '...#######...',
  '...#######...',
  '#############',
  '...#######...',
  '...#######...',
  '..#..###..#..',
  '.#...###...#.',
  '......#......',
  '......#......',
];
const on = (mx, my) => mx >= 0 && my >= 0 && mx < 13 && my < 13 && MARK[my][mx] === '#';
const mx0 = 10, my0 = 10;
// Sombra del tallado arriba a la izquierda.
for (let my = 0; my < 13; my++) for (let mx = 0; mx < 13; mx++) {
  if (!on(mx, my)) continue;
  if (!on(mx - 1, my)) put(mx0 + mx - 1, my0 + my, INK);
  if (!on(mx, my - 1)) put(mx0 + mx, my0 + my - 1, INK);
}
for (let my = 0; my < 13; my++) for (let mx = 0; mx < 13; mx++) {
  if (!on(mx, my)) continue;
  const d = Math.hypot(mx - 6, my - 6);
  put(mx0 + mx, my0 + my, GOLD[d < 1.5 ? 4 : d < 3 ? 3 : d < 4.5 ? 2 : 1]);
}

function scaled(size, pad) {
  const inner = size - pad * 2;
  const k = Math.floor(inner / N);
  const off = Math.floor((size - N * k) / 2);
  const out = canvas(size, size, SKY);
  for (let y = 0; y < N * k; y++) for (let x = 0; x < N * k; x++) {
    const i = (Math.floor(y / k) * N + Math.floor(x / k)) * 4;
    out.px.set(art.px.subarray(i, i + 4), ((y + off) * size + x + off) * 4);
  }
  return out;
}

const write = (rel, img) => { const f = path.join(ROOT, rel); fs.mkdirSync(path.dirname(f), { recursive: true }); encode(f, img); console.log(rel, img.w + '×' + img.h); };
write('assets/propio/icono.png', scaled(512, 0));
write('web/icono-512.png', scaled(512, 0));
write('web/icono-192.png', scaled(192, 0));
write('web/icono-180.png', scaled(180, 10));
// Para mirar cómo se lee a 60 px (no se usa en el juego).
if (process.argv.includes('--muestra')) write('build/icono-60.png', scaled(64, 2));
