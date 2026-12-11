// Arte propio del piso 5, La Cámara del Juramento (M5.4a):
// - assets/propio/camara.png: piezas de 32 px. Estandarte con el emblema de los Diez colgado de la pared (32×64),
//   emblema tallado en una placa de piedra (32×32), emblema chico (16×16, en 32,32), mochila de Simón con la nota
//   (32×32), la piedra de la firma (32×32), brasero de pie con brasas (32×32); abajo (y 64): alfombra roja con bordes
//   de oro (64×32, se repite) y su punta con flecos (64×32), poste del gancho (32×64) y la clave de piedra de las
//   puertas con el emblema (24×24, en 160,64); más abajo (y 128): el mosaico del piso (96×96), dos grabados de oro
//   para el centro de las losas (32×32) y la piedra de la firma alta (32×48, en 160,128).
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
  const c = canvas(192, 224);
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
  // Mochila de Simón (64,0): cuero gastado con solapa, hebilla de bronce y un papel blanco doblado que asoma bien a la
  // vista (pulido: era una mancha marrón chica). Al lado, una manzana.
  disc(c, 80, 20, 12, 10, LEATHER, LEATHER[0]);
  rect(c, 69, 18, 23, 11, LEATHER[1]);
  for (let x = 69; x < 92; x++) { put(c, x, 18, LEATHER[3]); put(c, x, 28, LEATHER[0]); }
  disc(c, 80, 15, 11, 6, LEATHER.slice(1), LEATHER[0]);
  for (let x = 72; x < 89; x++) put(c, x, 20, LEATHER[0]);
  rect(c, 78, 12, 4, 15, LEATHER[0]); rect(c, 79, 12, 2, 15, LEATHER[2]);
  rect(c, 78, 19, 4, 3, GOLD[3]); put(c, 79, 20, GOLD[1]); put(c, 80, 20, GOLD[4]);
  // El papel: más grande y claro, con renglones.
  rect(c, 84, 3, 10, 9, PAPER[1]); rect(c, 84, 3, 10, 1, PAPER[2]); rect(c, 84, 3, 1, 9, PAPER[2]); rect(c, 93, 4, 1, 8, PAPER[0]);
  for (const [x0, y, w] of [[86, 5, 6], [86, 7, 5], [86, 9, 4]]) for (let i = 0; i < w; i++) put(c, x0 + i, y, PAPER[0]);
  outline(c, 83, 2, 12, 11, LEATHER[0]);
  disc(c, 68, 26, 3.5, 3.5, [hex('#6a1a14'), hex('#a8281e'), hex('#d8483a'), hex('#f08a6a')], hex('#2a0c08'));
  put(c, 68, 21, LEATHER[1]); put(c, 69, 21, hex('#5a8a2a'));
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
  // Alfombra (0,64, 64×32, se repite hacia abajo): roja, con dos bordes de oro y rombos dorados en el medio.
  const carpet = (x0, y0, end) => {
    for (let y = 0; y < 32; y++) for (let x = 4; x < 60; x++) {
      if (end && y < 6 && (x % 3 === 0 || y < 2)) { if (y >= 2 && x % 3 === 0) put(c, x0 + x, y0 + y, GOLD[y < 4 ? 3 : 2]); continue; }
      let col = RED[2];
      if (x < 6 || x > 57) col = RED[0];
      else if (x < 9 || x > 54) col = GOLD[x < 9 ? 3 : 1];
      else if (x === 9 || x === 54) col = RED[0];
      else if ((x + y * 3) % 17 === 0) col = RED[1];
      else if (x < 20 || x > 43) col = RED[3 - (x > 43 ? 1 : 0)];
      put(c, x0 + x, y0 + y, col);
    }
    // Rombo dorado del centro.
    for (let k = -6; k <= 6; k++) { const w = 6 - Math.abs(k); for (let i = -w; i <= w; i++) put(c, x0 + 32 + i, y0 + 16 + k, Math.abs(i) === w ? GOLD[1] : (k < 0 ? GOLD[3] : GOLD[2])); }
    put(c, x0 + 32, y0 + 16, RED[1]);
    if (end) for (let x = 6; x < 58; x++) put(c, x0 + x, y0 + 6, GOLD[1]);
  };
  carpet(0, 64, false);
  carpet(64, 64, true);
  // Poste del gancho (128,64, 32×64): madera vieja clavada en una base de piedra, con una argolla de hierro arriba.
  const WOOD = [hex('#3a2616'), hex('#5a3c22'), hex('#7a5632'), hex('#9a7246')];
  rect(c, 141, 74, 7, 44, WOOD[1]); rect(c, 141, 74, 2, 44, WOOD[3]); rect(c, 146, 74, 2, 44, WOOD[0]);
  for (let y = 78; y < 116; y += 7) put(c, 144, y, WOOD[0]);
  disc(c, 144.5, 72, 4, 2, WOOD, WOOD[0]);
  for (let a = 0; a < 40; a++) { const t = a / 40 * Math.PI * 2; put(c, 144 + Math.cos(t) * 5, 84 + Math.sin(t) * 5, a < 20 ? IRON[3] : IRON[1]); }
  disc(c, 144.5, 119, 10, 4, STONE, STONE_OUT, 0.2);
  outline(c, 128, 64, 32, 64, STONE_OUT);
  // Clave de la puerta (160,64, 24×24): piedra tallada en trapecio con el sol de oro.
  for (let y = 0; y < 22; y++) { const half = 11.8 - y * 0.18; for (let x = Math.ceil(12 - half); x <= Math.floor(11 + half); x++) put(c, 160 + x, 65 + y, STONE[y === 0 || x <= 12 - half + 1 ? 4 : (y > 18 ? 1 : 2 + (rnd() < 0.15 ? 1 : 0))]); }
  emblem(c, 172, 76, 7.5);
  outline(c, 160, 64, 24, 24, STONE_OUT);
  // Pulido, ronda 2. Mosaico del piso (0,128, 96×96): el sol de los Diez embutido en oro en la piedra, para el centro
  // de las salas grandes. Solo líneas de oro y piedra oscura entre ellas (el piso se ve a través).
  const MC = [48, 176], ring = (r0, r1, col) => {
    for (let y = 128; y < 224; y++) for (let x = 0; x < 96; x++) {
      const d = Math.hypot(x + 0.5 - MC[0], y + 0.5 - MC[1]);
      if (d >= r0 && d < r1) put(c, x, y, typeof col === 'function' ? col(x, y) : col);
    }
  };
  const lit = (x, y) => (x + y < MC[0] + MC[1] - 6 ? GOLD[3] : GOLD[2]);
  ring(44, 47, hex('#1e1610', 150));
  ring(45, 46.6, lit);
  ring(38, 39.6, lit);
  // Diez marcas entre los dos anillos, una por cada uno del juramento.
  for (let k = 0; k < 10; k++) {
    const a = -Math.PI / 2 + k * Math.PI / 5;
    for (let d = 39.5; d < 45; d += 0.5) put(c, MC[0] + Math.cos(a) * d, MC[1] + Math.sin(a) * d, GOLD[1]);
    disc(c, MC[0] + Math.cos(a) * 42.2, MC[1] + Math.sin(a) * 42.2, 1.6, 1.6, GOLD, null);
  }
  // Diez rayos finos que salen del sol y se afinan.
  for (let k = 0; k < 10; k++) {
    const a = -Math.PI / 2 + k * Math.PI / 5 + Math.PI / 10;
    for (let d = 16; d < 36; d += 0.4) {
      const w = (36 - d) / 20 * 2.2;
      for (let s = -w; s <= w; s += 0.5) put(c, MC[0] + Math.cos(a) * d - Math.sin(a) * s, MC[1] + Math.sin(a) * d + Math.cos(a) * s, Math.abs(s) > w - 0.6 ? GOLD[1] : lit(MC[0] + Math.cos(a) * d, MC[1] + Math.sin(a) * d));
    }
  }
  ring(12, 15, hex('#1e1610', 150));
  emblem(c, MC[0], MC[1], 13);
  // Grabados (96,128 y 128,128): un rombo y un anillo de oro embutidos en el centro de la losa.
  for (let k = -5; k <= 5; k++) { const w = 5 - Math.abs(k); put(c, 112 - w, 144 + k, GOLD[k < 0 ? 3 : 2]); put(c, 112 + w, 144 + k, GOLD[k < 0 ? 2 : 1]); }
  put(c, 112, 144, GOLD[3]); put(c, 111, 144, GOLD[1]); put(c, 113, 144, GOLD[1]); put(c, 112, 143, GOLD[1]); put(c, 112, 145, GOLD[1]);
  for (let a = 0; a < 48; a++) { const t = a / 48 * Math.PI * 2; put(c, 144 + Math.cos(t) * 5.5, 144 + Math.sin(t) * 5.5, Math.cos(t) + Math.sin(t) < 0 ? GOLD[3] : GOLD[1]); }
  for (let k = 0; k < 4; k++) { const t = k * Math.PI / 2; put(c, 144 + Math.cos(t) * 8, 144 + Math.sin(t) * 8, GOLD[2]); }
  // Piedra de la firma alta (160,128, 32×48): estela de punta redonda, renglones con oro en el surco, el sol arriba y
  // la baba dibujada abajo.
  for (let y = 132; y < 174; y++) for (let x = 165; x < 187; x++) {
    if (y < 142 && Math.hypot(x + 0.5 - 176, (y + 0.5 - 142) * 1.1) > 11) continue;
    const e = (x === 165 || Math.hypot(x + 0.5 - 176, y + 0.5 - 142) > 10 && y < 142) ? 4 : x === 186 ? 1 : y > 170 ? 1 : 2 + (rnd() < 0.18 ? 1 : 0);
    put(c, x, y, STONE[e]);
  }
  emblem(c, 176, 140, 5.5);
  for (const [x0, y, w] of [[169, 150, 14], [169, 154, 10], [169, 158, 13]]) for (let i = 0; i < w; i++) if (rnd() > 0.12) { put(c, x0 + i, y, GOLD[1]); put(c, x0 + i, y - 1, STONE[1]); }
  for (const [x, y] of [[178, 163], [179, 162], [180, 162], [181, 163], [182, 164], [177, 164], [177, 165], [182, 165], [178, 166], [179, 166], [180, 166], [181, 166]]) put(c, x, y, GOLD[2]);
  put(c, 179, 164, GOLD[1]); put(c, 181, 164, GOLD[1]);
  rect(c, 163, 172, 26, 4, STONE[1]); rect(c, 163, 172, 26, 1, STONE[3]);
  outline(c, 160, 128, 32, 48, STONE_OUT);
  encode(out('camara.png'), c);
})();

// --- brasero_pared.png: tres cuadros de 32×32 ---
(function braseroPared() {
  const c = canvas(96, 32);
  const shapes = [[9, 14, 4], [10, 16, 5], [8, 15, 3]];
  for (let f = 0; f < 3; f++) {
    const x0 = f * 32;
    // Ménsula de hierro contra la pared.
    rect(c, x0 + 13, 25, 6, 7, IRON[1]); rect(c, x0 + 13, 25, 2, 7, IRON[3]); rect(c, x0 + 11, 30, 10, 2, IRON[0]);
    // Cuenco de bronce, ancho, con un aro de oro.
    disc(c, x0 + 16, 23, 12, 4.5, GOLD, GOLD_OUT, 0.25);
    for (let x = -11; x <= 11; x++) put(c, x0 + 16 + x, 21, GOLD[4 - (x > 4 ? 2 : 0)]);
    disc(c, x0 + 16, 20.5, 9, 1.8, [hex('#5a1a08'), hex('#b4401a'), hex('#ff8a30')], null, -0.5);
    // La llama: tres capas que cambian de forma.
    const [w, h, lean] = shapes[f];
    for (let layer = 0; layer < 4; layer++) {
      const lw = w - layer * 2.0, lh = h - layer * 3.0;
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
