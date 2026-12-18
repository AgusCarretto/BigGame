// Pincel (R3.12b): lo común para dibujar pixel art por código con la biblia de arte: contorno oscuro de 1 px, tonos
// contados por material y luz arriba a la izquierda. Lo usan casa.js, botones.js y altar.js.
const { encode, canvas, blit } = require('./png.js');

const hex = (h, a = 255) => [parseInt(h.slice(1, 3), 16), parseInt(h.slice(3, 5), 16), parseInt(h.slice(5, 7), 16), a];
const pal = (...h) => h.map(x => hex(x));
const put = (c, x, y, k) => { x = Math.floor(x + 1e-6); y = Math.floor(y + 1e-6); if (k && x >= 0 && y >= 0 && x < c.w && y < c.h) c.px.set(k, (y * c.w + x) * 4); };
const get = (c, x, y) => (x >= 0 && y >= 0 && x < c.w && y < c.h ? c.px[(y * c.w + x) * 4 + 3] : 0);
const col = (c, x, y) => c.px.subarray((y * c.w + x) * 4, (y * c.w + x) * 4 + 4);
const mix = (a, b, k) => [0, 1, 2].map(i => Math.round(a[i] + (b[i] - a[i]) * k)).concat(255);
const rect = (c, x, y, w, h, f) => { for (let j = 0; j < h; j++) for (let i = 0; i < w; i++) put(c, x + i, y + j, typeof f === 'function' ? f(i, j) : f); };
const line = (c, a, b, k) => { const n = Math.max(Math.abs(b[0] - a[0]), Math.abs(b[1] - a[1]), 1); for (let i = 0; i <= n; i++) put(c, a[0] + (b[0] - a[0]) * i / n, a[1] + (b[1] - a[1]) * i / n, k); };
function rng(seed) { let s = seed >>> 0; return () => ((s = (s * 1664525 + 1013904223) >>> 0) / 4294967296); }

// Materiales, de oscuro a claro.
const OUT = hex('#22121a');
const W = pal('#3a1f22', '#5c3327', '#7d4a2e', '#a0653a', '#c4864c', '#e6b070'); // madera miel
const FE = pal('#20222e', '#363b4c', '#565e74', '#848fa6', '#bcc6d6'); // hierro
const BR = pal('#5a3a14', '#94651f', '#cf9a35', '#f0cb68', '#fff0b4'); // bronce
const STEEL = pal('#3d4660', '#5d6a8c', '#8793b2', '#b4c0d8', '#dfe8f4', '#ffffff');
const GOLD = pal('#5d3a12', '#8f5f1d', '#c8922f', '#eec358', '#ffe9a0');
const STONE = pal('#3c3a4c', '#58566c', '#7c7a92', '#a3a2b8', '#cbcbdc');

// Luz arriba a la izquierda.
const LX = -0.55, LY = -0.835;

/** Oscurece (k < 0, hacia ciruela) o aclara (k > 0, hacia crema) un píxel ya pintado. */
function shade(c, x, y, k) { if (get(c, x, y)) put(c, x, y, mix([...col(c, x, y)], k < 0 ? hex('#1c0f1e') : hex('#fff0c8'), Math.abs(k))); }

/** Contorno de 1 px alrededor de lo pintado. */
function outline(c, k = OUT) {
  const pts = [];
  for (let y = 0; y < c.h; y++) for (let x = 0; x < c.w; x++) if (!get(c, x, y) && (get(c, x + 1, y) || get(c, x - 1, y) || get(c, x, y + 1) || get(c, x, y - 1))) pts.push([x, y]);
  pts.forEach(([x, y]) => put(c, x, y, k));
}

// --- Formas: funciones (x, y) => si el punto cae adentro ---
const circle = (cx, cy, r) => (x, y) => Math.hypot(x - cx, y - cy) <= r;
const ell = (cx, cy, rx, ry) => (x, y) => ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 <= 1;
const box = (x0, y0, w, h, r = 0) => (x, y) => x >= x0 && y >= y0 && x <= x0 + w && y <= y0 + h && Math.hypot(Math.max(x0 + r - x, x - (x0 + w - r), 0), Math.max(y0 + r - y, y - (y0 + h - r), 0)) <= r + (r ? 0 : 0.01);
const seg = (a, b, w0, w1 = w0) => (x, y) => { const dx = b[0] - a[0], dy = b[1] - a[1]; let t = ((x - a[0]) * dx + (y - a[1]) * dy) / (dx * dx + dy * dy); t = Math.max(0, Math.min(1, t)); return Math.hypot(x - a[0] - dx * t, y - a[1] - dy * t) <= w0 + (w1 - w0) * t; };
const any = (...f) => (x, y) => f.some(g => g(x, y));
const inPoly = pts => (x, y) => { let s = false; for (let i = 0, j = pts.length - 1; i < pts.length; j = i++) { const [a, b] = pts[i], [d, e] = pts[j]; if ((b > y) !== (e > y) && x < (d - a) * (y - b) / (e - b) + a) s = !s; } return s; };

/** Pinta una forma de un color o con g(x, y). */
const fill = (c, f, g) => { for (let y = 0; y < c.h; y++) for (let x = 0; x < c.w; x++) if (f(x + 0.5, y + 0.5)) { const k = typeof g === 'function' ? g(x, y) : g; if (k) put(c, x, y, k); } };

/** Una forma con volumen: el bisel (R px) sale de la distancia al borde y el tono, de cuánto mira a la luz.
 *  o: R, amb (tono del plano, 0 a 1), k (fuerza), alto. */
function solid(c, inside, p, o = {}) {
  const R = o.R || 4, amb = o.amb === undefined ? 0.5 : o.amb, k = o.k || 0.62, w = c.w, h = c.h, rr = Math.ceil(R) + 1;
  const D = new Float32Array(w * h), m = (x, y) => inside(x + 0.5, y + 0.5);
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) { if (!m(x, y)) continue; let d = R + 0.5; for (let j = -rr; j <= rr; j++) for (let i = -rr; i <= rr; i++) if (!m(x + i, y + j)) d = Math.min(d, Math.hypot(i, j) - 0.5); D[y * w + x] = d; }
  const H = (x, y) => { if (x < 0 || y < 0 || x >= w || y >= h) return 0; const d = Math.min(D[y * w + x], R) / R; return Math.sqrt(Math.max(0, 1 - (1 - d) * (1 - d))) * R * (o.alto || 0.9); };
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) { if (!D[y * w + x]) continue;
    const gx = (H(x + 1, y) - H(x - 1, y)) / 2, gy = (H(x, y + 1) - H(x, y - 1)) / 2, l = amb - k * (gx * LX + gy * LY);
    put(c, x, y, p[Math.max(0, Math.min(p.length - 1, Math.round(l * (p.length - 1))))]); }
}

/** Una esfera: el tono sale de su normal. */
function ball(c, cx, cy, r, p, amb = 0.5) { for (let y = 0; y < c.h; y++) for (let x = 0; x < c.w; x++) { const a = (x + 0.5 - cx) / r, b = (y + 0.5 - cy) / r, q = a * a + b * b; if (q > 1) continue; const l = a * -0.5 + b * -0.68 + Math.sqrt(1 - q) * 0.54; put(c, x, y, p[Math.max(0, Math.min(p.length - 1, Math.round((amb + (l - 0.5) * 0.62) * (p.length - 1))))]); } }

/** Madera con vetas. o: base (tono), v (tablas verticales de ese ancho) o h (horizontales), luz (canto claro), seed. */
function wood(c, x, y, w, h, o = {}) {
  const base = o.base === undefined ? 3 : o.base, q = rng((o.seed || 1) * 131 + x * 7 + y * 3), n = o.v ? w : h, gr = [];
  for (let k = 0; k < n; k++) gr.push([q(), q(), q()]);
  for (let j = 0; j < h; j++) for (let i = 0; i < w; i++) {
    let t = base; const a = o.v ? i : j, b = o.v ? j : i, L = o.v ? h : w, [p, s, l] = gr[a], st = s * L * 0.8, en = st + 4 + l * L * 0.6;
    if (p < 0.4 && b >= st && b < en) t--; else if (p > 0.86 && b >= st && b < en) t++;
    const m = o.v || o.h; if (m) { const e = a % m; if (e === 0) t = base - 2; else if (e === 1) t = base + 1; }
    if (o.luz) { if (j === 0) t = base + 2; if (i === 0) t = Math.max(t, base + 1); if (j === h - 1) t = base - 2; if (i === w - 1) t = Math.min(t, base - 1); }
    put(c, x + i, y + j, W[Math.max(0, Math.min(5, t))]);
  }
}
const frame = (c, x, y, w, h, hi, lo) => { for (let i = 0; i < w; i++) { put(c, x + i, y, hi); put(c, x + i, y + h - 1, lo); } for (let j = 0; j < h; j++) { put(c, x, y + j, hi); put(c, x + w - 1, y + j, lo); } };
const knob = (c, x, y) => { rect(c, x, y, 3, 3, BR[2]); put(c, x, y, BR[4]); put(c, x + 1, y, BR[3]); put(c, x + 2, y + 2, BR[0]); put(c, x + 2, y + 1, BR[1]); put(c, x + 1, y + 2, BR[1]); rect(c, x, y + 3, 3, 1, W[0]); };

/** Acomoda las piezas ({nombre: lienzo}) en una hoja de `width` px, en filas, con 2 px de aire. Devuelve {hoja, piezas}. */
function pack(items, width) {
  const names = Object.keys(items).sort((a, b) => items[b].h - items[a].h || (a < b ? -1 : 1)); let x = 0, y = 0, row = 0; const at = {};
  for (const n of names) { const i = items[n]; if (x + i.w > width) { x = 0; y += row + 2; row = 0; } at[n] = [x, y, i.w, i.h]; x += i.w + 2; row = Math.max(row, i.h); }
  const sheet = canvas(width, y + row); const piezas = {};
  for (const n of Object.keys(items)) { const [a, b, w, h] = at[n]; blit(sheet, items[n], 0, 0, w, h, a, b); piezas[n] = at[n]; }
  return { hoja: sheet, piezas };
}

module.exports = { encode, canvas, blit, hex, pal, put, get, col, mix, rect, line, rng, shade, outline, circle, ell, box, seg, any, inPoly, fill, solid, ball, wood, frame, knob, pack, OUT, W, FE, BR, STEEL, GOLD, STONE, LX, LY };
