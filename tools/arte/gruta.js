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
// Tres sombreros de repisa (medialunas) de distinto tamaño, uno arriba del otro, con el pie metido en la piedra.
(function hongosPared() {
  const OUT = hex('#1a2416');
  const CAP = [hex('#5c7a2a'), hex('#8fb63c'), hex('#c4e05a'), hex('#eef79a')]; // oscuro → claro
  const GILL = hex('#3a4a22');
  const SPOT = [hex('#f4ffb8'), hex('#ffffff')];
  const caps = [ // [cx, cy, rx, ry]
    [12, 9, 7, 4],
    [21, 15, 6, 3],
    [10, 21, 5, 3],
  ];
  const c = canvas(32 * 3, 32);
  for (let f = 0; f < 3; f++) {
    const ox = f * 32;
    caps.forEach(([cx, cy, rx, ry], i) => {
      // sombrero: media elipse de arriba, más una franja de laminillas abajo
      const pts = new Set();
      for (let y = cy - ry; y <= cy + 1; y++) for (let x = cx - rx; x <= cx + rx; x++) {
        const dx = (x - cx) / rx, dy = (y - cy) / (ry + 0.5);
        if (y <= cy ? dx * dx + dy * dy <= 1.0 : Math.abs(dx) < 0.85) pts.add(x + ',' + y);
      }
      for (const k of pts) {
        const [x, y] = k.split(',').map(Number);
        let col;
        if (y > cy) col = GILL;
        else {
          // luz arriba a la izquierda; el cuadro sube o baja un tono la parte clara (late)
          const l = -(x - cx) / rx * 0.6 - (y - cy) / ry * 0.9 + (f === 1 ? 0.25 : f === 2 ? 0.1 : 0);
          col = CAP[Math.max(0, Math.min(3, Math.round(1.2 + l)))];
        }
        put(c, ox + x, y, col);
      }
      // contorno
      for (const k of pts) {
        const [x, y] = k.split(',').map(Number);
        for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) if (!pts.has(x + dx + ',' + (y + dy))) put(c, ox + x + dx, y + dy, OUT);
      }
      // puntitos que brillan por turno (cada sombrero, en otro cuadro)
      const sp = [[cx - 2, cy - ry + 1], [cx + 2, cy - 1], [cx - rx + 2, cy - 1]];
      sp.forEach(([x, y], j) => { if (pts.has(x + ',' + y)) put(c, ox + x, y, SPOT[(i + j + f) % 3 === 0 ? 1 : 0]); });
    });
  }
  encode(path.join(ROOT, 'assets/propio/hongos_pared.png'), c);
  console.log('dibujado assets/propio/hongos_pared.png');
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
