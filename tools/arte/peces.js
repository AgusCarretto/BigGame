// Los 12 peces de la región (mundo.md, sección 9), dibujados por código al nivel del arte LPC: assets/propio/peces.png,
// una fila de cuadros de 32×16, de perfil mirando a la derecha. Volumen (lomo oscuro, flancos, panza clara, luz arriba),
// escamas, dibujo propio de cada uno (franjas, bandas, pintas), aletas con radios, ojo con brillo, contorno oscuro.
// El mismo dibujo es el ícono del registro y del inventario (el juego lo tiñe de negro para la silueta).
//   node tools/arte/peces.js
const path = require('path');
const { encode, canvas } = require('./png.js');
const ROOT = path.resolve(__dirname, '../..');
const W = 32, H = 16;
const hex = h => [1, 3, 5].map(i => parseInt(h.slice(i, i + 2), 16)).concat(255);
const mix = (a, b, t) => a.map((v, i) => i === 3 ? 255 : Math.round(v + (b[i] - v) * t));
// Orden (el mismo que data/pesca.json).
const FISH = [
  { id: 'mojarra', len: 19, h: 7, back: '#5d6b74', side: '#b9c4c8', belly: '#eef0e8', fin: '#e0c060' },
  { id: 'pejerrey', len: 24, h: 6, back: '#5a7088', side: '#c4d0d8', belly: '#f2f4f0', fin: '#a8b8c4', stripe: '#6f9fd0' },
  { id: 'bagrecito', len: 21, h: 7, back: '#4e4232', side: '#8a7458', belly: '#d8c8a8', fin: '#6e5c44', whiskers: true },
  { id: 'dientudo', len: 22, h: 7, back: '#4f6650', side: '#a8b89c', belly: '#e8ecdc', fin: '#c87850', teeth: true },
  { id: 'carpa', len: 27, h: 10, back: '#6a4c24', side: '#c8963c', belly: '#f0d898', fin: '#b0703a', scales: true },
  { id: 'tararira', len: 29, h: 9, back: '#2e3a26', side: '#6a7448', belly: '#c8c49a', fin: '#4e5a36', spots: '#20281a', mouth: true },
  { id: 'perca', len: 25, h: 9, back: '#4a6a2c', side: '#b8b84a', belly: '#f0e8b8', fin: '#d84a30', bands: '#2e3e1c' },
  { id: 'lucio', len: 31, h: 6, back: '#3c5a70', side: '#9ab8c8', belly: '#e8f0f2', fin: '#7890a0', dots: '#e8f0f0' },
  { id: 'trucha_arcoiris', len: 27, h: 8, back: '#4c5a34', side: '#b8c0a0', belly: '#f2ece0', fin: '#a8a080', stripe: '#d86a7a', spots: '#2a2a22' },
  { id: 'trucha_marron', len: 27, h: 8, back: '#4a3a24', side: '#a88858', belly: '#efe2c4', fin: '#8a6a40', spots: '#7a2a1e', spots2: '#1e1a14' },
  { id: 'pez_luna', len: 21, h: 11, back: '#5aa0b0', side: '#a8e0e8', belly: '#e8fbff', fin: '#d0f4ff', glow: true },
  { id: 'viejo_bigotes', len: 31, h: 11, back: '#22201c', side: '#4a4236', belly: '#8a7e66', fin: '#302a22', whiskers: true, big: true },
];

const c = canvas(W * FISH.length, H);
let ox = 0;
const put = (x, y, col) => { x = Math.round(x); y = Math.round(y); if (x < 0 || y < 0 || x >= W || y >= H) return; c.px.set(col, (y * c.w + ox + x) * 4); };
const get = (x, y) => (x < 0 || y < 0 || x >= W || y >= H) ? 0 : c.px[(y * c.w + ox + x) * 4 + 3];
let seed = 7;
const rand = () => ((seed = (seed * 1664525 + 1013904223) >>> 0) / 4294967296);

function fish(f, i) {
  ox = i * W;
  const back = hex(f.back), side = hex(f.side), belly = hex(f.belly), fin = hex(f.fin);
  const x0 = Math.round((W - f.len) / 2) + 2, x1 = x0 + f.len - 6; // cuerpo (sin la cola)
  const cy = 8;
  // Perfil del cuerpo: más alto adelante, se afina hacia la cola.
  // Elipse con la panza más llena adelante: cabeza redonda, se afina hacia la cola.
  const half = x => { const t = (x - x0) / (x1 + 3 - x0); const e = Math.sqrt(Math.max(0, 1 - Math.pow((t - 0.55) / 0.55, 2))); return Math.max(1, (f.h / 2) * e * (0.75 + 0.25 * t)); };
  // Cola
  // Cola en abanico con horquilla.
  for (let k = 0; k < 6; k++) { const spread = 1 + (5 - k) * 0.8; for (let y = -spread; y <= spread; y++) if (!(k < 2 && Math.abs(y) < 1)) put(x0 - 5 + k, cy + y, mix(fin, back, 0.15 + (Math.abs(y) / 6) * 0.3)); }
  // Aleta dorsal y ventral con radios
  const dx = Math.round(x0 + (x1 - x0) * 0.4);
  for (let k = 0; k < 6; k++) { const hh = half(dx + k); for (let y = 1; y <= 2 + (k < 3 ? 1 : 0); y++) put(dx + k, cy - hh - y + 0.5, k % 2 ? fin : mix(fin, back, 0.35)); }
  for (let k = 0; k < 4; k++) { const hh = half(dx + 2 + k); put(dx + 2 + k, cy + hh + 1, fin); }
  // Cuerpo con volumen y escamas
  for (let x = x0; x <= x1 + 3; x++) {
    const hh = half(x);
    for (let y = Math.floor(cy - hh); y <= cy + hh; y++) {
      const v = (y - (cy - hh)) / (2 * hh); // 0 lomo, 1 panza
      let col = v < 0.3 ? mix(back, side, v / 0.3) : v < 0.7 ? side : mix(side, belly, (v - 0.7) / 0.3);
      if (v < 0.16) col = mix(col, [255, 255, 255, 255], 0.0);
      if ((f.scales || true) && (x + y * 2) % 4 === 0 && v > 0.2 && v < 0.85) col = mix(col, back, 0.18);
      if (f.stripe && Math.abs(v - 0.5) < 0.09) col = hex(f.stripe);
      if (f.bands && (x - x0) % 5 === 1 && v < 0.75) col = hex(f.bands);
      put(x, y, col);
    }
    put(x, Math.floor(cy - hh), mix(back, [255, 255, 255, 255], 0.18)); // brillo del lomo
  }
  // Pintas
  for (const [key, n] of [['spots', 7], ['spots2', 4], ['dots', 6]]) if (f[key]) for (let k = 0; k < n; k++) {
    const x = x0 + 2 + Math.floor(rand() * (x1 - x0 - 4)), hh = half(x), y = cy - hh * 0.6 + rand() * hh * 1.1;
    put(x, y, hex(f[key]));
  }
  // Aleta pectoral, ojo, boca
  put(x1 - 6, cy + 1, fin); put(x1 - 7, cy + 2, fin); put(x1 - 5, cy + 1, mix(fin, side, 0.5));
  const ex = x1, ey = cy - 1;
  put(ex, ey, hex('#101010')); put(ex + 1, ey, hex('#101010')); put(ex, ey - 1, [255, 255, 255, 255]);
  // Cabeza: hocico que termina en punta, boca
  put(x1 + 3, cy + 1, mix(back, [0, 0, 0, 255], 0.5));
  if (f.mouth) { put(x1 + 2, cy + 1, hex('#1a1a14')); put(x1 + 1, cy + 1, hex('#1a1a14')); }
  if (f.teeth) put(x1 + 2, cy + 2, [240, 240, 230, 255]);
  if (f.whiskers) for (let k = 0; k < (f.big ? 7 : 4); k++) { put(x1 + 3 + k, cy + 1 + k * 0.5, hex('#2a241c')); put(x1 + 3 + k, cy - 1 + k * 0.2, hex('#2a241c')); }
  // Contorno oscuro (en el pez luna, contorno claro que brilla)
  const outCol = f.glow ? hex('#2a6070') : hex('#1c1612');
  const pts = [];
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) if (!get(x, y) && (get(x - 1, y) || get(x + 1, y) || get(x, y - 1) || get(x, y + 1))) pts.push([x, y]);
  pts.forEach(([x, y]) => put(x, y, outCol));
}
FISH.forEach(fish);
const out = path.join(ROOT, 'assets/propio/peces.png');
encode(out, c);
console.log('peces:', path.relative(ROOT, out), FISH.map(f => f.id).join(', '));
