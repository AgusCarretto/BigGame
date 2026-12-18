// Ícono del juego (R3.10a; R3.11a): el sello de la estrella del logo, el mismo dibujo (tools/arte/sello.js, radio 9,
// la misma semilla que en la fila del logo), con el oro del centro más claro, sobre la noche y con un halo. Pixel art
// de 25×25 escalado sin suavizar; se tiene que leer a 60 px. Arte propio. Un solo sello: no hay otro disco ni marca.
//  - assets/propio/icono.png (512×512): el ícono del proyecto (config/icon; el export web saca de ahí index.icon.png).
//  - web/icono-180.png (Apple, pantalla de inicio), web/icono-192.png y web/icono-512.png (manifest de la versión
//    instalable). El fondo es opaco: iOS redondea las esquinas solo y pinta de negro lo transparente.
// Uso: node tools/arte/icono.js [--muestra]
const fs = require('fs');
const path = require('path');
const { encode, canvas } = require('./png.js');
const { hex, ORDER, paintSeal } = require('./sello.js');
const ROOT = path.resolve(__dirname, '../..');

const N = 25;
const art = canvas(N, N);
const put = (x, y, col) => { x = Math.round(x); y = Math.round(y); if (x >= 0 && y >= 0 && x < N && y < N) art.px.set(col, (y * N + x) * 4); };

// Fondo: noche ciruela, con un halo dorado alrededor del sello en anillos tramados (sin degradé suave).
const SKY = hex('#16121b');
const HALO = [hex('#211a22'), hex('#33261f'), hex('#4d3820'), hex('#6e5124')];
const C = 12;
for (let y = 0; y < N; y++) for (let x = 0; x < N; x++) {
  const d = Math.hypot(x - C, y - C);
  const band = d < 10.6 ? 3 : d < 11.4 ? 2 : d < 12.2 ? 1 : d < 13.2 ? 0 : -1;
  const dither = (x + y) % 2 === 0;
  const b = band >= 0 && dither && d % 1.3 > 0.65 ? band - 1 : band;
  put(x, y, b >= 0 ? HALO[b] : SKY);
}
// Rayos cortos en cruz, saliendo del halo.
const RAY = hex('#8a6a2c');
for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) put(C + dx * 12, C + dy * 12, RAY);

// El sello: el de la estrella del logo (la décima marca, semilla 100 + 9).
const STAR = ORDER.indexOf('estrella');
paintSeal(put, C, C, 9, 'estrella', 100 + STAR, { glow: true });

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
