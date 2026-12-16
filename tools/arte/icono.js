// Ícono del juego (hito iPhone): una espada clavada delante de la boca de la cueva, en pixel art de 32×32 escalado
// sin suavizar. Arte propio.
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

// Fondo: noche ciruela que oscurece hacia abajo, con un tramado de 2 tonos en el cambio (sin degradé suave).
const SKY = [hex('#2b2036'), hex('#221a2b'), hex('#1a1421'), hex('#140f19')];
for (let y = 0; y < N; y++) for (let x = 0; x < N; x++) {
  const band = Math.min(SKY.length - 1, Math.floor(y / 8));
  const dither = y % 8 === 7 && (x + y) % 2 === 0 && band < SKY.length - 1;
  put(x, y, SKY[dither ? band + 1 : band]);
}
// Boca de la cueva: arco de piedra (tres tonos, luz arriba a la izquierda) con el interior negro.
const STONE = [hex('#3a3242'), hex('#4d4457'), hex('#655a70')];
const DARK = hex('#0a070c');
const cx = 15.5, cy = 31, rOut = 13.5, rIn = 9.5;
for (let y = 0; y < N; y++) for (let x = 0; x < N; x++) {
  const d = Math.hypot(x + 0.5 - cx - 0.5, (y + 0.5 - cy) * 1.05);
  if (d <= rIn) put(x, y, DARK);
  else if (d <= rOut) {
    const lit = (x < cx ? 1 : 0) + (y < 22 ? 1 : 0);
    const edge = d > rOut - 1 || d < rIn + 1;
    put(x, y, edge ? STONE[0] : STONE[Math.min(2, lit)]);
  }
}
// Piso delante de la cueva.
for (let x = 0; x < N; x++) { put(x, 30, hex('#2a2230')); put(x, 31, hex('#1d1722')); }

// Espada, punta arriba. Contorno oscuro de 1 px; hoja de acero con filo claro a la izquierda; guarda y pomo de oro.
const OUT = hex('#120a10');
const STEEL = [hex('#8e97a8'), hex('#c3cad6'), hex('#eef1f6')];
const GOLD = [hex('#9a6424'), hex('#d89a3a'), hex('#f6d27a')];
const GRIP = [hex('#4a2a1e'), hex('#6e4030')];
const sx = 15; // columna izquierda de la hoja (la hoja tiene 2 px)
for (let y = 4; y <= 21; y++) { put(sx - 1, y, OUT); put(sx + 2, y, OUT); put(sx, y, STEEL[2]); put(sx + 1, y, STEEL[1]); }
put(sx, 3, OUT); put(sx + 1, 3, OUT); put(sx, 4, STEEL[2]); put(sx + 1, 4, STEEL[0]); // punta
for (let y = 6; y <= 20; y += 1) if (y % 5 === 0) put(sx + 1, y, STEEL[0]); // canal de la hoja, apenas
for (let x = sx - 5; x <= sx + 6; x++) { put(x, 22, OUT); put(x, 25, OUT); }
for (let x = sx - 4; x <= sx + 5; x++) { put(x, 23, x < sx + 1 ? GOLD[2] : GOLD[1]); put(x, 24, GOLD[0]); }
put(sx - 5, 23, OUT); put(sx - 5, 24, OUT); put(sx + 6, 23, OUT); put(sx + 6, 24, OUT);
for (let y = 25; y <= 27; y++) { put(sx - 1, y, OUT); put(sx + 2, y, OUT); put(sx, y, GRIP[1]); put(sx + 1, y, GRIP[0]); }
for (let x = sx - 1; x <= sx + 2; x++) put(x, 28, GOLD[1]);
put(sx - 2, 28, OUT); put(sx + 3, 28, OUT); put(sx - 1, 29, OUT); put(sx, 29, OUT); put(sx + 1, 29, OUT); put(sx + 2, 29, OUT);
put(sx, 28, GOLD[2]);
// Un brillo en la punta.
put(sx - 2, 5, GOLD[2]); put(sx + 3, 7, GOLD[1]);

function scaled(size, pad) {
  const inner = size - pad * 2;
  const k = Math.floor(inner / N);
  const off = Math.floor((size - N * k) / 2);
  const out = canvas(size, size, SKY[3]);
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
