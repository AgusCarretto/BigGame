// Arte propio de la Sala del Rey (M5.4b):
// - assets/propio/rey.png: el trono (0,0, 48×64): piedra tallada con respaldo alto, el sol de los Diez en oro y
//   almohadón rojo; la tumba cerrada (48,0, 32×48): losa con una espada en relieve; la tumba abierta (80,0, 32×48): el
//   pozo oscuro con la losa partida al costado; la corona del Rey (112,0, 16×12) y un pedazo de corona (112,16, 12×8).
// - assets/propio/escudo_rey.png: escudo del Rey (20×24): hierro negro con borde de oro y el sol de los Diez.
// - assets/propio/icono_espada_rey.png y icono_corona_rey.png: íconos de 16×16 del botín (Espada del Rey y la corona rota).
// Mismas paletas que la Cámara (camara.js): piedra tibia, oro, rojo. Luz arriba a la izquierda, contorno de 1 px.
// Uso: node tools/arte/rey.js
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
let seed = 19;
const rnd = () => { seed = (seed * 1103515245 + 12345) & 0x7fffffff; return seed / 0x7fffffff; };

const STONE = [hex('#2a221c'), hex('#463a30'), hex('#625244'), hex('#806c5a'), hex('#a08a74')];
const STONE_OUT = hex('#140e0a');
const GOLD = [hex('#5a3a12'), hex('#8a5e1e'), hex('#c08a2e'), hex('#e8b84a'), hex('#fff0a0')];
const GOLD_OUT = hex('#2a1a08');
const RED = [hex('#3a1210'), hex('#5e1c18'), hex('#842a22'), hex('#a8402e')];
const IRON = [hex('#1c1a20'), hex('#2e2b34'), hex('#46424c'), hex('#6a6672'), hex('#96929e')];
const HOLE = [hex('#07050a'), hex('#120d12'), hex('#1e1618')];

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
}
// Piedra con biselado: luz arriba/izquierda, sombra abajo/derecha, y algo de grano.
function block(c, x, y, w, h, tones = STONE, grain = 0.05) {
  for (let j = 0; j < h; j++) for (let i = 0; i < w; i++) {
    let t = 2;
    if (j === 0 || i === 0) t = 4; else if (j === 1 || i === 1) t = 3;
    else if (j === h - 1 || i === w - 1) t = 0; else if (j === h - 2 || i === w - 2) t = 1;
    if (t === 2 && rnd() < grain) t = rnd() < 0.5 ? 1 : 3;
    put(c, x + i, y + j, tones[t]);
  }
}

// --- rey.png ---
(function atlas() {
  const c = canvas(128, 64);
  // Trono (0,0, 48×64). Respaldo alto con remate en punta, brazos, asiento con almohadón y escalón.
  block(c, 8, 4, 32, 38);                        // respaldo
  for (let k = 0; k < 6; k++) rect(c, 18 + k, 0 + k, 12 - 2 * k, 1, STONE[3 - (k > 3 ? 1 : 0)]); // remate
  rect(c, 11, 8, 26, 30, STONE[1]);               // panel hundido
  rect(c, 11, 8, 26, 1, STONE[0]); rect(c, 11, 8, 1, 30, STONE[0]);
  rect(c, 12, 9, 24, 28, RED[1]);                 // tapiz rojo del respaldo
  for (let y = 9; y < 37; y++) { put(c, 12, y, RED[3]); put(c, 35, y, RED[0]); }
  emblem(c, 24, 20, 8);
  rect(c, 16, 32, 16, 1, GOLD[2]); rect(c, 18, 34, 12, 1, GOLD[1]);
  block(c, 2, 30, 10, 18); block(c, 36, 30, 10, 18); // brazos
  disc(c, 7, 30, 4, 3, GOLD.slice(1), GOLD_OUT); disc(c, 41, 30, 4, 3, GOLD.slice(1), GOLD_OUT); // remates de oro
  block(c, 10, 40, 28, 12);                       // asiento
  rect(c, 12, 40, 24, 6, RED[2]); rect(c, 12, 40, 24, 1, RED[3]); rect(c, 12, 45, 24, 1, RED[0]); // almohadón
  for (let i = 0; i < 4; i++) put(c, 15 + i * 6, 42, GOLD[3]);
  block(c, 0, 52, 48, 10);                        // escalón
  for (let i = 0; i < 48; i += 8) put(c, i + 3, 56, STONE[1]);
  for (let k = 0; k < 10; k++) { const x = 2 + rnd() * 44, y = 4 + rnd() * 56; if (get(c, x, y)) put(c, x, y, STONE[0]); } // desgaste
  outline(c, 0, 0, 48, 64, STONE_OUT);

  // Tumba cerrada (48,0, 32×48): losa en el piso con borde y una espada en relieve.
  block(c, 50, 2, 28, 44);
  rect(c, 53, 5, 22, 38, STONE[2]);
  rect(c, 53, 5, 22, 1, STONE[1]); rect(c, 53, 5, 1, 38, STONE[1]); rect(c, 74, 5, 1, 38, STONE[3]); rect(c, 53, 42, 22, 1, STONE[3]);
  rect(c, 63, 9, 2, 24, STONE[4]); rect(c, 65, 9, 1, 24, STONE[1]);     // hoja
  rect(c, 59, 31, 10, 2, STONE[4]); rect(c, 59, 33, 10, 1, STONE[1]);   // guarda
  rect(c, 63, 34, 2, 5, STONE[3]); disc(c, 64, 40, 1.6, 1.6, [STONE[2], STONE[4]], STONE[1]);
  for (let k = 0; k < 6; k++) put(c, 52 + rnd() * 24, 4 + rnd() * 40, STONE[0]);
  outline(c, 48, 0, 32, 48, STONE_OUT);

  // Tumba abierta (80,0, 32×48): el borde, el pozo negro con niebla verde apenas y la losa partida corrida al costado.
  block(c, 82, 2, 28, 44);
  rect(c, 85, 5, 22, 38, HOLE[0]);
  for (let y = 5; y < 43; y++) { put(c, 85, y, HOLE[2]); if (y < 9) rect(c, 86, y, 20, 1, HOLE[1]); }
  for (let k = 0; k < 14; k++) put(c, 87 + rnd() * 18, 22 + rnd() * 18, hex('#24402a'));
  // Losa partida: dos pedazos inclinados que tapan la mitad de abajo, con la grieta en zigzag.
  const crack = [0, 1, 0, -1, 0, 1, 1, 0, -1, 0, 1, 0, 0, -1, 0, 1, 0, 0, 1, -1, 0, 0];
  for (let i = 0; i < 22; i++) {
    const top = 30 + crack.slice(0, i + 1).reduce((a, b) => a + b, 0) + (i > 11 ? 2 : 0);
    for (let y = top; y < 46; y++) put(c, 85 + i, y, y === top ? STONE[4] : (y === 45 ? STONE[0] : STONE[2 + (rnd() < 0.08 ? 1 : 0)]));
  }
  rect(c, 96, 31, 1, 15, STONE_OUT);
  for (let k = 0; k < 5; k++) put(c, 84 + rnd() * 24, 1 + rnd() * 3, STONE[3]); // cascotes
  outline(c, 80, 0, 32, 48, STONE_OUT);

  // Corona (112,0, 16×12): aro de oro con cinco puntas y piedras rojas.
  const crown = [
    '..y...y...y...y.',
    '.yy..yy..yy..yy.',
    '.gyo.gyo.gyo.gyo',
    '.gyygyyggyyggyyo',
    '.ggggggggggggggo',
    '.gyryygryyrgyygo',
    '.ggggggggggggggo',
    '.dddddddddddddd.',
  ];
  const pal = { y: GOLD[4], g: GOLD[3], d: GOLD[1], o: GOLD[2], r: RED[3] };
  crown.forEach((row, y) => [...row].forEach((ch, x) => { if (pal[ch]) put(c, 112 + x, 2 + y, pal[ch]); }));
  outline(c, 112, 0, 16, 12, GOLD_OUT);
  // Pedazo de corona (112,16, 12×8).
  const piece = ['..y...y.', '.yy..yyo', '.gyoggyo', 'ggggrggo', 'dddddd..'];
  piece.forEach((row, y) => [...row].forEach((ch, x) => { if (pal[ch]) put(c, 114 + x, 17 + y, pal[ch]); }));
  outline(c, 112, 16, 12, 8, GOLD_OUT);
  encode(out('rey.png'), c);
})();

// --- escudo_rey.png (20×24): hierro negro, borde de oro, el sol en el centro ---
(function escudo() {
  const c = canvas(20, 24);
  for (let y = 1; y < 23; y++) {
    const half = y < 15 ? 9 : Math.max(1, Math.round(9 - (y - 15) * 1.15));
    for (let x = 10 - half; x < 10 + half; x++) {
      const rim = x <= 10 - half + 1 || x >= 10 + half - 2 || y <= 2;
      put(c, x, y, rim ? GOLD[(x < 10 || y <= 2) ? 3 : 1] : IRON[(x < 9 ? 3 : 2) - (y > 16 ? 1 : 0)]);
    }
  }
  emblem(c, 10, 10, 5.5);
  outline(c, 0, 0, 20, 24, GOLD_OUT);
  encode(out('escudo_rey.png'), c);
})();

// --- icono_espada_rey.png (16×16): espada larga de hoja clara con guarda de oro y el pomo rojo ---
(function iconoEspada() {
  const rows = [
    '.............oo.',
    '............owwo',
    '...........owwbo',
    '..........owwbo.',
    '.........owwbo..',
    '........owwbo...',
    '.......owwbo....',
    '..oo..owwbo.....',
    '..ogooowbo......',
    '...oggybo.......',
    '....oyggo.......',
    '...olgoggo......',
    '..olo..ogo......',
    '.oRo....oo......',
    '.oo.............',
    '................',
  ];
  const pal = { o: GOLD_OUT, w: hex('#e8eef4'), b: hex('#8a96a6'), g: GOLD[3], y: GOLD[4], l: hex('#5a3a22'), R: RED[3] };
  const c = canvas(16, 16);
  rows.forEach((row, y) => [...row].forEach((ch, x) => { if (pal[ch]) put(c, x, y, pal[ch]); }));
  encode(out('icono_espada_rey.png'), c);
})();

// --- icono_corona_rey.png (16×16): la corona partida ---
(function iconoCorona() {
  const rows = [
    '................',
    '................',
    '..o...o...o.....',
    '.oyo.oyo.oyo....',
    '.oyyoyyooyyo.o..',
    '.ogyygyyggyoogo.',
    '.oggggggggggggo.',
    '.ogyrgygr.yggyo.',
    '.oggggggg..gggo.',
    '.oddddddo..dddo.',
    '..oooooo....ooo.',
    '................',
    '................',
    '................',
    '................',
    '................',
  ];
  const pal = { o: GOLD_OUT, y: GOLD[4], g: GOLD[3], d: GOLD[1], r: RED[3] };
  const c = canvas(16, 16);
  rows.forEach((row, y) => [...row].forEach((ch, x) => { if (pal[ch]) put(c, x, y, pal[ch]); }));
  encode(out('icono_corona_rey.png'), c);
})();
console.log('rey: rey.png, escudo_rey.png, icono_espada_rey.png, icono_corona_rey.png');
