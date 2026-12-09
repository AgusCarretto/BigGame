// Arte propio del piso 2, La Gruta de los Hongos (M5.1):
// - assets/propio/hongos_pared.png: hongos de repisa que crecen en la pared y dan luz (reemplazan a las antorchas
//   del piso 1). Tres cuadros de 32×32: el sombrero late apenas, con puntitos que brillan por turno.
// - assets/propio/icono_hoja_reina.png: ícono de 16×16 de la Hoja de la Reina (botín del élite del piso 2).
// Luz arriba a la izquierda, contorno oscuro de 1 px (biblia de arte). Uso: node tools/arte/gruta.js
const path = require('path');
const { encode, canvas } = require('./png.js');
const ROOT = path.resolve(__dirname, '../..');

const hex = (h, a = 255) => [parseInt(h.slice(1, 3), 16), parseInt(h.slice(3, 5), 16), parseInt(h.slice(5, 7), 16), a];
const put = (c, x, y, col) => { if (x >= 0 && y >= 0 && x < c.w && y < c.h) c.px.set(col, (y * c.w + x) * 4); };

// --- Hongos de pared ---
// Tres sombreros de repisa (medialunas) de distinto tamaño, uno arriba del otro, con el pie metido en la piedra: cuatro
// tonos con luz arriba a la izquierda, borde claro que brilla, laminillas abajo y puntitos que se prenden por turno.
(function hongosPared() {
  const OUT = hex('#1c2a14');
  const CAP = [hex('#4e6a22'), hex('#7fa634'), hex('#b4d84e'), hex('#e2f48a')]; // oscuro → claro
  const RIM = hex('#f6ffc0');
  const GILL = [hex('#3a4a22'), hex('#56682e')];
  const STEM = hex('#8a8a62');
  const SPOT = [hex('#f4ffb8'), hex('#ffffff')];
  const caps = [ // [cx, cy, rx, ry]
    [12, 10, 8, 4],
    [22, 16, 6, 3],
    [9, 22, 5, 3],
    [24, 25, 3, 2],
  ];
  const c = canvas(32 * 3, 32);
  for (let f = 0; f < 3; f++) {
    const ox = f * 32;
    caps.forEach(([cx, cy, rx, ry], i) => {
      // pie corto hacia la pared (izquierda)
      for (let x = cx - rx - 1; x < cx - rx + 2; x++) put(c, ox + x, cy + 1, STEM);
      const pts = new Set();
      for (let y = cy - ry; y <= cy + 1; y++) for (let x = cx - rx; x <= cx + rx; x++) {
        const dx = (x - cx) / rx, dy = (y - cy) / (ry + 0.5);
        if (y <= cy ? dx * dx + dy * dy <= 1.0 : Math.abs(dx) < 0.85) pts.add(x + ',' + y);
      }
      for (const k of pts) {
        const [x, y] = k.split(',').map(Number);
        let col;
        if (y > cy) col = GILL[(x + y) % 2];
        else {
          const l = -(x - cx) / rx * 0.7 - (y - cy) / ry * 1.0 + (f === 1 ? 0.3 : f === 2 ? 0.12 : 0);
          col = CAP[Math.max(0, Math.min(3, Math.round(1.1 + l)))];
        }
        put(c, ox + x, y, col);
      }
      // borde de abajo del sombrero, claro (brilla)
      for (let x = cx - rx + 1; x <= cx + rx - 1; x++) if (pts.has(x + ',' + cy)) put(c, ox + x, cy, (x + f) % 3 === 0 ? RIM : CAP[2]);
      for (const k of pts) {
        const [x, y] = k.split(',').map(Number);
        for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) if (!pts.has(x + dx + ',' + (y + dy))) put(c, ox + x + dx, y + dy, OUT);
      }
      const sp = [[cx - 2, cy - ry + 1], [cx + 2, cy - 1], [cx - rx + 2, cy - 1], [cx + rx - 2, cy - ry + 2]];
      sp.forEach(([x, y], j) => { if (pts.has(x + ',' + y)) put(c, ox + x, y, SPOT[(i + j + f) % 3 === 0 ? 1 : 0]); });
    });
  }
  encode(path.join(ROOT, 'assets/propio/hongos_pared.png'), c);
  console.log('dibujado assets/propio/hongos_pared.png');
})();

// --- Estalagmitas (32 × 64, tres variantes) ---
// Reemplazan a las columnas en la gruta. Cono irregular de piedra tibia con anillos de goteo, luz arriba a la izquierda,
// borde oscuro, musgo al pie y, en una, un hongo que brilla. Ninguna igual a otra (biblia, regla 4).
(function estalagmitas() {
  const OUT = hex('#2a2220');
  const ST = [hex('#4a3f38'), hex('#6e6156'), hex('#94857a'), hex('#bcae9e'), hex('#ddd2c0')];
  const MOSS = [hex('#3e5a26'), hex('#5e8034'), hex('#86a84a')];
  const WET = hex('#e8f0e0');
  const shapes = [
    { tip: 6, base: 13, lean: 1, rings: [16, 27, 40], seed: 3 },
    { tip: 16, base: 12, lean: -1, rings: [24, 38], seed: 7, mush: true },
    { tip: 2, base: 14, lean: 0, rings: [12, 22, 33, 45], seed: 11, twin: true },
  ];
  const c = canvas(32 * shapes.length, 64);
  shapes.forEach((sh, n) => {
    const ox = n * 32;
    let r = sh.seed;
    const rnd = () => { r = (r * 9301 + 49297) % 233280; return r / 233280; };
    const mask = new Set();
    const cone = (cx0, tip, base, lean) => {
      for (let y = tip; y < 62; y++) {
        const k = (y - tip) / (62 - tip);
        const half = 1 + (base - 1) * Math.pow(k, 0.85) + (rnd() < 0.3 ? 1 : 0) * (k > 0.2 ? 1 : 0);
        const cx = cx0 + lean * (1 - k) * 3;
        for (let x = Math.round(cx - half); x <= Math.round(cx + half); x++) mask.add(x + ',' + y);
      }
    };
    cone(16, sh.tip, sh.base, sh.lean);
    if (sh.twin) cone(23, 30, 6, 1);
    for (const k of mask) {
      const [x, y] = k.split(',').map(Number);
      // luz: cuánto se aleja del centro hacia la izquierda; anillos de goteo un tono más claros
      let left = 0;
      while (mask.has((x - left - 1) + ',' + y)) left++;
      let right = 0;
      while (mask.has((x + right + 1) + ',' + y)) right++;
      const t = left / Math.max(1, left + right); // 0 borde izquierdo, 1 borde derecho
      let tone = t < 0.25 ? 3 : t < 0.55 ? 2 : t < 0.8 ? 1 : 0;
      if (sh.rings.some(ry => Math.abs(y - ry) < 1)) tone = Math.min(4, tone + 1);
      if (y > 54) tone = Math.max(0, tone - 1);
      put(c, ox + x, y, ST[tone]);
    }
    for (const k of mask) {
      const [x, y] = k.split(',').map(Number);
      for (const [dx, dy] of [[1, 0], [-1, 0], [0, -1], [0, 1]]) if (!mask.has(x + dx + ',' + (y + dy)) && y + dy < 63) put(c, ox + x + dx, y + dy, OUT);
    }
    // brillo de agua cerca de la punta
    put(c, ox + 15 + (sh.lean > 0 ? 2 : 0), sh.tip + 3, WET);
    put(c, ox + 14, sh.tip + 10, WET);
    // musgo al pie, irregular
    // (solo alrededor de la base, con el borde irregular: nada de franjas rectas)
    const xs = [...mask].filter(k => k.endsWith(',61')).map(k => Number(k.split(',')[0]));
    const x0 = Math.min(...xs), x1 = Math.max(...xs);
    for (let x = x0 - 3; x <= x1 + 3; x++) {
      const edge = x < x0 || x > x1;
      const h = edge ? Math.floor(rnd() * 2) : 1 + Math.floor(rnd() * 3);
      if (edge && rnd() < 0.4) continue;
      for (let y = 62 - h; y < 62; y++) put(c, ox + x, y, MOSS[Math.min(2, 61 - y)]);
    }
    if (sh.mush) {
      // hongo chico que brilla, al costado
      const mx = ox + 26, my = 56;
      for (const [dx, dy, col] of [[-2, 0, '#b4d84e'], [-1, -1, '#e2f48a'], [0, -1, '#e2f48a'], [1, 0, '#7fa634'], [-1, 0, '#b4d84e'], [0, 0, '#b4d84e'], [0, 1, '#8a8a62'], [0, 2, '#8a8a62']]) put(c, mx + dx, my + dy, hex(col));
    }
  });
  encode(path.join(ROOT, 'assets/propio/estalagmitas.png'), c);
  console.log('dibujado assets/propio/estalagmitas.png');
})();

// --- Hoja de la Reina (ícono 16×16): espada corta de hoja verde translúcida (jalea endurecida), guarda de oro con
// la gema roja de la corona y empuñadura oscura. En diagonal, como los demás íconos de arma.
(function hojaReina() {
  const rows = [
    '............ooo.',
    '...........olwo.',
    '..........olgdo.',
    '.........olgdo..',
    '........olgdo...',
    '.......olgdo....',
    '......olgdo.....',
    '..oo.olgdo......',
    '..oyoogdo.......',
    '...oyrdo........',
    '....oyyo........',
    '...ohooyo.......',
    '..ohho.oo.......',
    '.ohho...........',
    '.oco............',
    '..o.............',
  ];
  const pal = { o: hex('#16201c'), l: hex('#c8f4d8'), w: hex('#ffffff'), g: hex('#66c296'), d: hex('#2a6e62'),
    y: hex('#f0c040'), r: hex('#d8405a'), h: hex('#5a3a2a'), c: hex('#b8841e') };
  const c = canvas(16, 16);
  rows.forEach((row, y) => [...row].forEach((ch, x) => { if (pal[ch]) put(c, x, y, pal[ch]); }));
  encode(path.join(ROOT, 'assets/propio/icono_hoja_reina.png'), c);
  console.log('dibujado assets/propio/icono_hoja_reina.png');
})();
