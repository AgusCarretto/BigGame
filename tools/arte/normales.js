// R3.4a: mapas de normales de antemano para la luz 2D de la mazmorra (Lighting, game/view/lighting.gd).
// Se calculan del propio dibujo: la altura de cada píxel es su brillo (vetas, juntas, grietas) más su alfa (el borde
// del dibujo queda biselado). Formato de Godot (como OpenGL): rojo a la derecha, verde arriba, azul hacia afuera.
// Cada pieza de un recorte se calcula sola (los vecinos se toman dentro de su rectángulo): así no aparecen costuras
// entre tiles que en el atlas están pegados pero en el juego no.
// Salida: assets/normales/<misma ruta>_n.png, con el mismo crédito que el original (es una obra derivada).
const fs = require('fs'), path = require('path');
const { decode, encode, canvas } = require('./png.js');

const OUT = 'assets/normales';
// Cuánto relieve: más alto, más marcadas las juntas y los bordes.
const STRENGTH = 2.0;

// Ruta del mapa de normales de un archivo de assets/ (relativa a la raíz del proyecto).
function normalPath(archivo) {
  return path.posix.join(OUT, archivo.replace(/^assets\//, '').replace(/\.png$/i, '_n.png'));
}

// Mapa de normales de una imagen decodificada. rects: rectángulos [x, y, w, h] que se calculan por separado
// (vacío: la imagen entera es una sola pieza). fuerza: el relieve de esta imagen (R3.5; por defecto STRENGTH).
function normalMap(img, rects, fuerza) {
  const STR = fuerza == null ? STRENGTH : fuerza;
  const { w, h, px } = img;
  const hgt = new Float32Array(w * h);
  for (let i = 0; i < w * h; i++) {
    const a = px[i * 4 + 3] / 255;
    const lum = (px[i * 4] * 0.299 + px[i * 4 + 1] * 0.587 + px[i * 4 + 2] * 0.114) / 255;
    hgt[i] = (lum * 0.55 + 0.45) * a;
  }
  const out = canvas(w, h);
  // Lo que no es de ninguna pieza: normal plana (128, 128, 255), transparente.
  for (let i = 0; i < w * h; i++) { out.px[i * 4] = 128; out.px[i * 4 + 1] = 128; out.px[i * 4 + 2] = 255; out.px[i * 4 + 3] = 0; }
  for (const [rx, ry, rw, rh] of rects.length ? rects : [[0, 0, w, h]]) {
    const x1 = Math.min(w, rx + rw) - 1, y1 = Math.min(h, ry + rh) - 1;
    for (let y = ry; y <= y1; y++) {
      const ya = Math.max(ry, y - 1), yb = Math.min(y1, y + 1);
      for (let x = rx; x <= x1; x++) {
        const xa = Math.max(rx, x - 1), xb = Math.min(x1, x + 1);
        const dx = (hgt[y * w + xa] - hgt[y * w + xb]) * STR;
        const dy = (hgt[yb * w + x] - hgt[ya * w + x]) * STR;
        const inv = 1 / Math.sqrt(dx * dx + dy * dy + 1);
        const o = (y * w + x) * 4;
        out.px[o] = Math.round((dx * inv * 0.5 + 0.5) * 255);
        out.px[o + 1] = Math.round((dy * inv * 0.5 + 0.5) * 255);
        out.px[o + 2] = Math.round((inv * 0.5 + 0.5) * 255);
        out.px[o + 3] = px[o + 3];
      }
    }
  }
  return out;
}

// Genera los mapas de una lista [{archivo, rects}] y devuelve la lista de [archivo original, archivo de normales].
// Borra los mapas viejos que ya no corresponden a nada.
function build(root, list) {
  const made = [];
  const keep = new Set();
  for (const { archivo, rects, fuerza } of list) {
    const src = path.join(root, archivo);
    if (!fs.existsSync(src)) continue;
    const dst = normalPath(archivo);
    keep.add(dst);
    const abs = path.join(root, dst);
    // Solo si cambió el original (ahorra tiempo en cada importación).
    if (!fs.existsSync(abs) || fs.statSync(abs).mtimeMs < fs.statSync(src).mtimeMs) {
      fs.mkdirSync(path.dirname(abs), { recursive: true });
      encode(abs, normalMap(decode(src), rects || [], fuerza));
    }
    made.push([archivo, dst]);
  }
  (function prune(d) {
    if (!fs.existsSync(d)) return;
    for (const e of fs.readdirSync(d, { withFileTypes: true })) {
      const p = path.join(d, e.name);
      if (e.isDirectory()) { prune(p); if (!fs.readdirSync(p).length) fs.rmdirSync(p); continue; }
      const r = path.relative(root, p).replace(/\\/g, '/');
      if (e.name.endsWith('.png') && !keep.has(r)) { fs.unlinkSync(p); if (fs.existsSync(p + '.import')) fs.unlinkSync(p + '.import'); }
    }
  })(path.join(root, OUT));
  return made;
}

module.exports = { build, normalMap, normalPath, OUT };
