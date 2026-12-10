// Vasijas que se rompen (M5.3, todos los pisos): assets/propio/vasijas.png, cuatro piezas de 32×32: tres vasijas de
// barro (redonda, alta y jarrita) y los pedazos que quedan en el piso. Luz arriba a la izquierda, contorno oscuro de
// 1 px (biblia de arte). Uso: node tools/arte/vasijas.js
const path = require('path');
const { encode, canvas } = require('./png.js');
const ROOT = path.resolve(__dirname, '../..');

const hex = (h, a = 255) => [parseInt(h.slice(1, 3), 16), parseInt(h.slice(3, 5), 16), parseInt(h.slice(5, 7), 16), a];
const put = (c, x, y, col) => { x = Math.round(x); y = Math.round(y); if (x >= 0 && y >= 0 && x < c.w && y < c.h) c.px.set(col, (y * c.w + x) * 4); };
const get = (c, x, y) => (x >= 0 && y >= 0 && x < c.w && y < c.h ? c.px[(y * c.w + x) * 4 + 3] : 0);
function outline(c, x0, y0, w, h, col) {
  const pts = [];
  for (let y = y0; y < y0 + h; y++) for (let x = x0; x < x0 + w; x++) {
    if (get(c, x, y)) continue;
    if (get(c, x + 1, y) || get(c, x - 1, y) || get(c, x, y + 1) || get(c, x, y - 1)) pts.push([x, y]);
  }
  pts.forEach(([x, y]) => put(c, x, y, col));
}

// Barro cocido: de oscuro a claro, y la franja pintada.
const CLAY = [hex('#4a2618'), hex('#6e3a22'), hex('#93552e'), hex('#b8763e'), hex('#d49a5c')];
const BAND = hex('#e2c890');
const BAND_D = hex('#a08458');
const OUT = hex('#1c0f0a');

// Perfil de la vasija: para cada fila (de arriba abajo), el medio ancho. Se sombrea por columna (luz a la izquierda).
function vessel(c, ox, profile, top, bands) {
  profile.forEach((hw, j) => {
    const y = top + j;
    for (let x = -hw; x <= hw; x++) {
      const k = (x + hw) / Math.max(1, 2 * hw); // 0 izquierda, 1 derecha
      let t = k < 0.22 ? 3 : k < 0.55 ? 2 : k < 0.85 ? 1 : 0;
      if (j < 2) t = Math.min(4, t + 1);
      put(c, ox + 16 + x, y, CLAY[t]);
    }
  });
  for (const b of bands) {
    const hw = profile[b];
    for (let x = -hw + 1; x <= hw - 1; x++) put(c, ox + 16 + x, top + b, x < hw * 0.3 ? BAND : BAND_D);
  }
  // boca oscura
  const mw = profile[0];
  for (let x = -mw + 1; x <= mw - 1; x++) put(c, ox + 16 + x, top, hex('#24120c'));
  // brillo
  put(c, ox + 16 - Math.round(profile[Math.floor(profile.length / 2)] * 0.55), top + Math.floor(profile.length / 2) - 2, CLAY[4]);
  put(c, ox + 16 - Math.round(profile[Math.floor(profile.length / 2)] * 0.55), top + Math.floor(profile.length / 2) - 1, CLAY[4]);
  outline(c, ox, 0, 32, 32, OUT);
}

const c = canvas(128, 32);
// a: redonda
vessel(c, 0, [4, 5, 4, 5, 7, 8, 9, 9, 10, 10, 10, 9, 9, 8, 7, 5], 12, [5, 11]);
// b: alta (ánfora)
vessel(c, 32, [3, 4, 3, 3, 4, 6, 7, 7, 8, 8, 8, 8, 7, 7, 6, 5, 4, 3], 10, [4, 10]);
// c: jarrita con asa
vessel(c, 64, [3, 3, 4, 5, 6, 7, 7, 7, 7, 6, 5], 17, [6]);
for (const [x, y] of [[23, 19], [24, 19], [25, 20], [25, 21], [25, 22], [24, 23]]) put(c, 64 + x, y, CLAY[1]);
outline(c, 64, 0, 32, 32, OUT);
// pedazos
for (const [x, y, w, h, t] of [[8, 23, 4, 2, 2], [14, 25, 3, 2, 3], [19, 22, 4, 3, 1], [11, 27, 3, 1, 2], [22, 26, 3, 2, 2], [17, 28, 2, 1, 3]]) {
  for (let j = 0; j < h; j++) for (let i = 0; i < w; i++) put(c, 96 + x + i, y + j, CLAY[j === 0 ? t + 1 : t]);
}
put(c, 96 + 20, 22, BAND);
outline(c, 96, 0, 32, 32, OUT);
encode(path.join(ROOT, 'assets/propio/vasijas.png'), c);
console.log('vasijas.png');
