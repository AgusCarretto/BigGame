// Arte propio del piso 5, La Cámara del Juramento (M5.4a):
// - assets/propio/camara.png: piezas de 32 px. Estandarte con el emblema de los Diez colgado de la pared (32×64),
//   emblema tallado en una placa de piedra (32×32), emblema chico para el arco de las puertas (16×16, en 32,32),
//   mochila de Simón con la nota (32×32), la piedra de la firma (32×32) y brasero de pie con brasas (32×32).
// - assets/propio/brasero_pared.png: brasero de pared, cuenco de bronce con llama grande. Tres cuadros de 32×32.
// - assets/propio/escudo_juramento.png: escudo del Caballero del Juramento (18×22), bronce y rojo con el emblema.
// - assets/propio/icono_coraza_juramento.png: ícono de 16×16 de la Coraza del Juramento (botín del Caballero).
// El emblema de los Diez: un sol de diez puntas (historia.md: los Diez del juramento). Oro y piedra tallada.
// Luz arriba a la izquierda, contorno oscuro de 1 px (biblia de arte). Zona 1: nada de violeta.
// Uso: node tools/arte/camara.js
const path = require('path');
const { encode, canvas } = require('./png.js');
const ROOT = path.resolve(__dirname, '../..');
const out = f => path.join(ROOT, 'assets/propio', f);

const hex = (h, a = 255) => [parseInt(h.slice(1, 3), 16), parseInt(h.slice(3, 5), 16), parseInt(h.slice(5, 7), 16), a];
const put = (c, x, y, col) => { x = Math.round(x); y = Math.round(y); if (x >= 0 && y >= 0 && x < c.w && y < c.h) c.px.set(col, (y * c.w + x) * 4); };
const get = (c, x, y) => (x >= 0 && y >= 0 && x < c.w && y < c.h ? c.px[(y * c.w + x) * 4 + 3] : 0);
const rect = (c, x, y, w, h, col) => { for (let j = 0; j < h; j++) for (let i = 0; i < w; i++) put(c, x + i, y + j, col); };
function outline(c, x0, y0, w, h, col) {
  const add = [];
  for (let y = y0; y < y0 + h; y++) for (let x = x0; x < x0 + w; x++) {
    if (get(c, x, y)) continue;
    for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) {
      const nx = x + dx, ny = y + dy;
      if (nx >= x0 && ny >= y0 && nx < x0 + w && ny < y0 + h && get(c, nx, ny)) { add.push([x, y]); break; }
    }
  }
  add.forEach(([x, y]) => put(c, x, y, col));
}
function disc(c, cx, cy, rx, ry, tones, line, bias = 0) {
  const pts = [];
  for (let y = Math.floor(cy - ry - 1); y <= Math.ceil(cy + ry + 1); y++) for (let x = Math.floor(cx - rx - 1); x <= Math.ceil(cx + rx + 1); x++) {
    const dx = (x + 0.5 - cx) / rx, dy = (y + 0.5 - cy) / ry;
    if (dx * dx + dy * dy <= 1.0) pts.push([x, y, dx, dy]);
  }
  const has = new Set(pts.map(p => p[0] + ',' + p[1]));
  if (line) for (const [x, y] of pts) for (const [ex, ey] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) if (!has.has(x + ex + ',' + (y + ey))) put(c, x + ex, y + ey, line);
  for (const [x, y, dx, dy] of pts) {
    const l = -dx * 0.55 - dy * 0.85 + bias;
    put(c, x, y, tones[Math.max(0, Math.min(tones.length - 1, Math.round((tones.length - 1) * (0.45 + l * 0.42))))]);
  }
}
// Un poco de ruido fijo (siempre el mismo dibujo).
let seed = 7;
const rnd = () => { seed = (seed * 1103515245 + 12345) & 0x7fffffff; return seed / 0x7fffffff; };

const STONE = [hex('#2a221c'), hex('#463a30'), hex('#625244'), hex('#806c5a'), hex('#a08a74')];
const STONE_OUT = hex('#140e0a');
const GOLD = [hex('#5a3a12'), hex('#8a5e1e'), hex('#c08a2e'), hex('#e8b84a'), hex('#fff0a0')];
const GOLD_OUT = hex('#2a1a08');
const RED = [hex('#3a1210'), hex('#5e1c18'), hex('#842a22'), hex('#a8402e')];
const FLAME = [hex('#ff6a1c'), hex('#ffa236'), hex('#ffd878'), hex('#fff6d0')];
const LEATHER = [hex('#3a2416'), hex('#5a3a22'), hex('#7a5432'), hex('#9a7046')];
const PAPER = [hex('#b8a888'), hex('#e0d4b4'), hex('#f6eedc')];
const IRON = [hex('#26242a'), hex('#46424c'), hex('#6a6672'), hex('#96929e')];

// El emblema de los Diez: un sol de diez puntas sobre un disco, centrado en (cx, cy), de radio r.
function emblem(c, cx, cy, r, tones = GOLD, line = GOLD_OUT) {
  for (let k = 0; k < 10; k++) {
    const a = -Math.PI / 2 + k * Math.PI / 5;
    for (let d = r * 0.55; d <= r; d += 0.5) {
      const x = cx + Math.cos(a) * d, y = cy + Math.sin(a) * d;
      const lit = Math.cos(a) < 0.2 && Math.sin(a) < 0.3;
      put(c, x, y, d > r - 1 ? tones[1] : (lit ? tones[3] : tones[2]));
    }
  }
  disc(c, cx, cy, r * 0.5, r * 0.5, tones.slice(1), line);
  put(c, cx - 1, cy - 1, tones[4]);
  // Diez puntos, uno por cada uno del juramento, en un anillo dentro del disco.
  if (r >= 9) for (let k = 0; k < 10; k++) {
    const a = -Math.PI / 2 + k * Math.PI / 5;
    put(c, cx + Math.cos(a) * r * 0.32, cy + Math.sin(a) * r * 0.32, tones[0]);
  }
}

// --- camara.png ---
(function atlas() {
  const c = canvas(192, 64);
  // Estandarte (0,0, 32×64): varilla de hierro, tela roja con borde de oro, el emblema y la punta de golondrina.
  rect(c, 3, 5, 26, 2, IRON[2]); rect(c, 3, 7, 26, 1, IRON[0]);
  disc(c, 3, 6, 2, 2, IRON, IRON[0]); disc(c, 28, 6, 2, 2, IRON, IRON[0]);
  for (let y = 8; y < 58; y++) {
    const tail = y >= 50 ? (y - 50) : 0;
    for (let x = 7; x < 25; x++) {
      if (tail && x > 16 - tail && x < 15 + tail) continue;
      const fold = Math.sin((x - 7) * 0.9) * 0.5 + 0.5;
      let col = RED[1 + Math.round(fold * 1.6)];
      if (x <= 8 || x >= 23) col = GOLD[x <= 8 ? 3 : 1];
      if (y === 8 || y === 9) col = GOLD[y === 8 ? 3 : 2];
      if (y > 10 && y < 50 && rnd() < 0.04) col = RED[0];
      put(c, x, y, col);
    }
  }
  emblem(c, 16, 26, 7);
  rect(c, 11, 38, 10, 1, GOLD[2]); rect(c, 12, 40, 8, 1, GOLD[1]);
  outline(c, 0, 0, 32, 64, RED[0]);
  // Emblema tallado (32,0): placa redonda de piedra con el sol de oro en relieve.
  disc(c, 48, 16, 13, 13, STONE, STONE_OUT, 0.1);
  disc(c, 48, 16, 10.5, 10.5, [STONE[1], STONE[1], STONE[2]], null, -0.3);
  emblem(c, 48, 16, 9);
  for (let k = 0; k < 6; k++) put(c, 38 + rnd() * 20, 6 + rnd() * 20, STONE[0]);
  // Emblema chico (32,32, 16×16) para el arco de las puertas.
  disc(c, 40, 40, 7, 7, [STONE[1], STONE[2], STONE[3]], STONE_OUT, 0.1);
  emblem(c, 40, 40, 5.5);
  // Mochila de Simón (64,0): cuero gastado, solapa, correa y un papelito doblado que asoma.
  disc(c, 80, 21, 10, 8, LEATHER, LEATHER[0]);
  rect(c, 71, 19, 18, 9, LEATHER[1]);
  for (let x = 71; x < 89; x++) put(c, x, 19, LEATHER[3]);
  disc(c, 80, 17, 9, 5, LEATHER.slice(1), LEATHER[0]);
  rect(c, 79, 14, 2, 12, LEATHER[0]); put(c, 79, 21, GOLD[3]); put(c, 80, 21, GOLD[2]);
  // El papel.
  rect(c, 84, 9, 7, 6, PAPER[1]); rect(c, 84, 9, 7, 1, PAPER[2]); rect(c, 90, 10, 1, 5, PAPER[0]);
  put(c, 85, 11, PAPER[0]); put(c, 86, 11, PAPER[0]); put(c, 85, 13, PAPER[0]);
  outline(c, 83, 8, 9, 8, LEATHER[0]);
  // Una manzana al lado (Simón siempre trae).
  disc(c, 70, 27, 3, 3, [hex('#6a1a14'), hex('#a8281e'), hex('#d8483a'), hex('#f08a6a')], hex('#2a0c08'));
  put(c, 70, 23, LEATHER[1]);
  outline(c, 64, 0, 32, 32, LEATHER[0]);
  // Piedra de la firma (96,0): bloque tallado con renglones grabados y una baba dibujada.
  for (let y = 8; y < 29; y++) for (let x = 100; x < 124; x++) {
    const edge = (y === 8 || x === 100) ? 4 : (y === 28 || x === 123) ? 1 : 2 + (rnd() < 0.2 ? 1 : 0);
    put(c, x, y, STONE[edge]);
  }
  for (const [x0, y, w] of [[103, 12, 15], [103, 15, 11], [103, 18, 13]]) for (let i = 0; i < w; i++) if (rnd() > 0.15) put(c, x0 + i, y, STONE[0]);
  // La baba: una gota con dos ojos.
  for (const [x, y] of [[114, 22], [115, 21], [116, 21], [117, 22], [118, 23], [113, 23], [113, 24], [118, 24], [114, 25], [115, 25], [116, 25], [117, 25]]) put(c, x, y, STONE[0]);
  put(c, 115, 23, STONE[0]); put(c, 117, 23, STONE[0]);
  outline(c, 96, 0, 32, 32, STONE_OUT);
  // Brasero de pie (128,0): trípode de bronce y un cuenco con brasas.
  for (const [x0, x1] of [[133, 138], [150, 145], [142, 142]]) for (let y = 20; y < 30; y++) put(c, x0 + (x1 - x0) * (y - 20) / 9, y, GOLD[y < 24 ? 2 : 1]);
  disc(c, 144, 18, 11, 5, GOLD, GOLD_OUT, 0.2);
  disc(c, 144, 16, 8.5, 2.5, [hex('#3a1208'), hex('#7a2a10'), hex('#c4501a'), hex('#ff9a3a')], null, -0.6);
  for (let k = 0; k < 7; k++) put(c, 137 + rnd() * 14, 15 + rnd() * 2, rnd() < 0.5 ? FLAME[2] : FLAME[1]);
  outline(c, 128, 0, 32, 32, GOLD_OUT);
  encode(out('camara.png'), c);
})();

// --- brasero_pared.png: tres cuadros de 32×32 ---
(function braseroPared() {
  const c = canvas(96, 32);
  const shapes = [[6, 9, 4], [7, 11, 5], [5, 10, 3]];
  for (let f = 0; f < 3; f++) {
    const x0 = f * 32;
    // Ménsula de hierro contra la pared.
    rect(c, x0 + 14, 24, 4, 7, IRON[1]); rect(c, x0 + 14, 24, 1, 7, IRON[3]);
    // Cuenco de bronce.
    disc(c, x0 + 16, 22, 8, 3.5, GOLD, GOLD_OUT, 0.25);
    disc(c, x0 + 16, 20, 6, 1.6, [hex('#5a1a08'), hex('#b4401a'), hex('#ff8a30')], null, -0.5);
    // La llama: tres capas que cambian de forma.
    const [w, h, lean] = shapes[f];
    for (let layer = 0; layer < 4; layer++) {
      const lw = w - layer * 1.4, lh = h - layer * 2.2;
      for (let y = 0; y < lh; y++) {
        const t = y / lh, half = Math.max(0.5, lw * (1 - t) * (0.6 + 0.4 * Math.sin(t * 3.1)));
        const cx = x0 + 16 + (lean - 4) * t * 0.8;
        for (let x = Math.floor(cx - half); x <= Math.ceil(cx + half); x++) put(c, x, 19 - y, FLAME[layer]);
      }
    }
    put(c, x0 + 15, 13 - f, FLAME[1]);
  }
  outline(c, 0, 0, 96, 32, hex('#3a1408'));
  encode(out('brasero_pared.png'), c);
})();

// --- escudo_juramento.png (18×22) ---
(function escudo() {
  const c = canvas(18, 22);
  for (let y = 1; y < 21; y++) {
    const half = y < 12 ? 8 : Math.max(0, 8 - (y - 12) * 0.95);
    for (let x = Math.ceil(9 - half); x <= Math.floor(8 + half); x++) {
      const rim = x <= 9 - half + 1 || x >= 8 + half - 1 || y <= 2;
      put(c, x, y, rim ? GOLD[(x < 9 || y <= 2) ? 3 : 1] : RED[(x < 8 ? 3 : 2) - (y > 14 ? 1 : 0)]);
    }
  }
  emblem(c, 9, 9, 5);
  outline(c, 0, 0, 18, 22, GOLD_OUT);
  encode(out('escudo_juramento.png'), c);
})();

// --- icono_coraza_juramento.png (16×16): peto de bronce con el sol en el pecho ---
(function icono() {
  const rows = [
    '...oo......oo...',
    '..oggo....oggo..',
    '..ogyooooooyyo..',
    '.ogyybbbbbbyygo.',
    '.ogybbbbbbbbygo.',
    '.ogbbbbsbbbbbgo.',
    '..obbbsyssbbbo..',
    '..obbbbsbbbbbo..',
    '..obbbbbbbbbdo..',
    '..ogbbbbbbbbdo..',
    '..oggbbbbbbddo..',
    '...ogggggdddo...',
    '...orrrrrrrro...',
    '...orRrrrRrro...',
    '....oooooooo....',
    '................',
  ];
  const pal = { o: GOLD_OUT, g: GOLD[2], y: GOLD[4], b: GOLD[3], d: GOLD[1], s: hex('#fff6c0'), r: RED[2], R: RED[3] };
  const c = canvas(16, 16);
  rows.forEach((row, y) => [...row].forEach((ch, x) => { if (pal[ch]) put(c, x, y, pal[ch]); }));
  encode(out('icono_coraza_juramento.png'), c);
})();
console.log('camara: camara.png, brasero_pared.png, escudo_juramento.png, icono_coraza_juramento.png');
