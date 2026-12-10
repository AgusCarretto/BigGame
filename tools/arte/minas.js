// Arte propio del piso 3, Las Minas (M5.2), y de las bombas:
// - assets/propio/farol_pared.png: farol de minero colgado de un gancho en la pared (reemplaza a la antorcha). Tres
//   cuadros de 32×32: la llama cambia de forma.
// - assets/propio/puntales.png: puntales de madera de la mina (las columnas del piso). Tres de 32×64.
// - assets/propio/minas.png: piezas de 32×32 (vagoneta vacía y cargada, rieles horizontal y vertical, viga de pared de
//   32×64, carretilla de piedras, pico apoyado, montón de mineral).
// - assets/propio/rocas.png: roca que se rompe con bombas (dos de 32×32) y sus escombros (32×32).
// - assets/propio/bomba.png: la bomba, 16×16, dos cuadros (normal y a punto de explotar); icono de la bolsa.
// - assets/propio/gusano.png: el gusano de roca (32×48): salir, quieto, morder, muerte.
// - assets/propio/gusano_grande.png: el Gusano de Roca grande, élite del piso (64×96, cristales en el lomo).
// Luz arriba a la izquierda, contorno oscuro de 1 px (biblia de arte). Uso: node tools/arte/minas.js
const path = require('path');
const { encode, canvas } = require('./png.js');
const ROOT = path.resolve(__dirname, '../..');
const out = f => path.join(ROOT, 'assets/propio', f);

const hex = (h, a = 255) => [parseInt(h.slice(1, 3), 16), parseInt(h.slice(3, 5), 16), parseInt(h.slice(5, 7), 16), a];
const put = (c, x, y, col) => { x = Math.round(x); y = Math.round(y); if (x >= 0 && y >= 0 && x < c.w && y < c.h) c.px.set(col, (y * c.w + x) * 4); };
const get = (c, x, y) => (x >= 0 && y >= 0 && x < c.w && y < c.h ? c.px[(y * c.w + x) * 4 + 3] : 0);
const rect = (c, x, y, w, h, col) => { for (let j = 0; j < h; j++) for (let i = 0; i < w; i++) put(c, x + i, y + j, col); };
// Contorno de 1 px alrededor de lo pintado dentro de una caja (sin tocar lo que ya tiene color).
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

// Pulido M5.2: madera vieja y gris (antes naranja saturado, competía con todo).
const WOOD = [hex('#36261c'), hex('#503a2a'), hex('#6c523a'), hex('#8a6e50'), hex('#a68c6a')];
const WOOD_OUT = hex('#24140c');
const IRON = [hex('#2c2c36'), hex('#4a4a58'), hex('#727284'), hex('#a8a8bc')];
const ROCK = [hex('#3e342e'), hex('#5a4c42'), hex('#7a6858'), hex('#9a8670'), hex('#bca88e')];
const ROCK_OUT = hex('#1e1814');
// Roca que se rompe: gris frío, para que no se confunda con el piso ni con el mineral (pulido M5.2).
const ROCK_G = [hex('#20222c'), hex('#343846'), hex('#4c505f'), hex('#6a6e80'), hex('#8c90a2')];
const FLAME = [hex('#ff7a24'), hex('#ffb040'), hex('#ffe08a'), hex('#fff8d8')];
const GOLD = [hex('#b08a2a'), hex('#e8c45a'), hex('#fff0a8')];
const BLUE = [hex('#2e6a8a'), hex('#5ab4d8'), hex('#c4f2ff')];

// Disco sombreado (luz arriba a la izquierda) con su contorno; tones de oscuro a claro.
function disc(c, cx, cy, rx, ry, tones, line, bias = 0) {
  const pts = [];
  for (let y = Math.floor(cy - ry - 1); y <= Math.ceil(cy + ry + 1); y++) for (let x = Math.floor(cx - rx - 1); x <= Math.ceil(cx + rx + 1); x++) {
    const dx = (x + 0.5 - cx) / rx, dy = (y + 0.5 - cy) / ry, d = dx * dx + dy * dy;
    if (d <= 1.0) pts.push([x, y, dx, dy]);
  }
  const has = new Set(pts.map(p => p[0] + ',' + p[1]));
  if (line) for (const [x, y] of pts) for (const [ex, ey] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) if (!has.has(x + ex + ',' + (y + ey))) put(c, x + ex, y + ey, line);
  for (const [x, y, dx, dy] of pts) {
    const l = -dx * 0.55 - dy * 0.85 + bias;
    put(c, x, y, tones[Math.max(0, Math.min(tones.length - 1, Math.round((tones.length - 1) * (0.45 + l * 0.42))))]);
  }
  return has;
}

// --- Bomba (16×16, dos cuadros) ---
(function bomba() {
  const c = canvas(32, 16);
  for (let f = 0; f < 2; f++) {
    const ox = f * 16;
    const body = f === 0 ? [hex('#1a1c2a'), hex('#2c3048'), hex('#464c6e'), hex('#7880a8')] : [hex('#5a1a1a'), hex('#8a2a24'), hex('#c84a34'), hex('#ffa070')];
    disc(c, ox + 8, 10, 5.5, 5.5, body, hex('#0a0a12'));
    put(c, ox + 6, 7, hex('#e8ecff')); // brillo
    rect(c, ox + 7, 3, 3, 2, IRON[2]); rect(c, ox + 7, 3, 3, 1, IRON[3]);
    put(c, ox + 6, 3, IRON[0]); put(c, ox + 10, 3, IRON[0]); put(c, ox + 6, 4, IRON[0]); put(c, ox + 10, 4, IRON[0]);
    // mecha
    put(c, ox + 9, 2, WOOD[3]); put(c, ox + 10, 1, WOOD[3]); put(c, ox + 11, 1, WOOD[2]);
    put(c, ox + 12, 0, f === 0 ? FLAME[2] : FLAME[3]);
  }
  encode(out('bomba.png'), c);
})();

// --- Farol de minero (tres cuadros de 32×32) ---
(function farol() {
  const c = canvas(96, 32);
  for (let f = 0; f < 3; f++) {
    const ox = f * 32;
    // Pulido M5.2: más grande (vidrio de 11 × 12, antes 9 × 9) y con un halo tenue: la llama se perdía.
    // gancho de hierro clavado en la pared
    rect(c, ox + 14, 2, 4, 2, IRON[1]); put(c, ox + 15, 2, IRON[3]);
    put(c, ox + 16, 4, IRON[2]); put(c, ox + 16, 5, IRON[2]);
    // asa
    for (const [x, y] of [[12, 8], [13, 7], [14, 6], [15, 6], [17, 6], [18, 6], [19, 7], [20, 8]]) put(c, ox + x, y, IRON[2]);
    // techo
    rect(c, ox + 9, 8, 15, 3, IRON[1]); rect(c, ox + 10, 8, 13, 1, IRON[2]); put(c, ox + 11, 8, IRON[3]);
    // vidrio con la llama
    rect(c, ox + 10, 11, 13, 12, hex('#d87a28'));
    rect(c, ox + 11, 12, 11, 10, hex('#f8a848'));
    rect(c, ox + 13, 13, 7, 8, hex('#ffd078'));
    const fl = [
      [[16, 13], [16, 14], [15, 15], [16, 15], [17, 15], [15, 16], [16, 16], [17, 16], [14, 17], [15, 17], [16, 17], [17, 17], [18, 17], [15, 18], [16, 18], [17, 18], [16, 19]],
      [[17, 13], [16, 14], [17, 14], [15, 15], [16, 15], [17, 15], [15, 16], [16, 16], [17, 16], [14, 17], [15, 17], [16, 17], [17, 17], [18, 17], [15, 18], [16, 18], [17, 18]],
      [[16, 12], [16, 13], [15, 14], [16, 14], [17, 14], [15, 15], [16, 15], [17, 15], [14, 16], [15, 16], [16, 16], [17, 16], [18, 16], [15, 17], [16, 17], [17, 17], [16, 18]]][f];
    fl.forEach(([x, y], i) => put(c, ox + x, y, i < 3 ? FLAME[3] : i < 8 ? FLAME[2] : FLAME[1]));
    rect(c, ox + 15, 20, 3, 1, FLAME[0]);
    // mecha
    put(c, ox + 16, 21, IRON[0]);
    // barrotes
    for (let y = 11; y < 23; y++) { put(c, ox + 10, y, IRON[1]); put(c, ox + 22, y, IRON[1]); put(c, ox + 16, y, y > 11 && y < 21 ? hex('#c88838') : IRON[1]); }
    // base
    rect(c, ox + 9, 23, 15, 2, IRON[1]); rect(c, ox + 10, 23, 13, 1, IRON[2]);
    rect(c, ox + 13, 25, 7, 1, IRON[0]);
    outline(c, ox, 0, 32, 32, hex('#100c10'));
    // halo: un anillo de ámbar muy transparente alrededor del vidrio
    for (let y = 8; y < 27; y++) for (let x = 6; x < 27; x++) {
      if (get(c, ox + x, y)) continue;
      const d = Math.hypot(x - 16, (y - 16) * 1.1);
      if (d < 11.5) put(c, ox + x, y, hex('#ffb850', Math.round(70 * (1 - d / 11.5)) + 10));
    }
  }
  encode(out('farol_pared.png'), c);
})();

// Tabla de madera vertical u horizontal con vetas y clavos.
function plank(c, x, y, w, h, vertical, seed = 0) {
  for (let j = 0; j < h; j++) for (let i = 0; i < w; i++) {
    const a = vertical ? i : j, n = vertical ? w : h;
    let t = a === 0 ? 3 : a === n - 1 ? 1 : 2;
    const along = vertical ? j : i;
    if ((along * 7 + a * 13 + seed * 5) % 23 === 0) t = Math.max(0, t - 1);
    if (a > 0 && a < n - 1 && (along + seed) % 11 === 0 && (a + seed) % 2 === 0) t = 1;
    put(c, x + i, y + j, WOOD[t]);
  }
}

// --- Puntales (tres de 32×64) ---
(function puntales() {
  const c = canvas(96, 64);
  // a: poste con cabezal; b: poste con riostra y un farolito apagado; c: dos postes atados (reforzado)
  for (let v = 0; v < 3; v++) {
    const ox = v * 32;
    if (v < 2) {
      plank(c, ox + 12, 10, 8, 52, true, v);
      plank(c, ox + 6, 6, 20, 6, false, v + 3);
      rect(c, ox + 6, 6, 20, 1, WOOD[4]);
      for (const x of [9, 22]) { put(c, ox + x, 8, IRON[3]); put(c, ox + x, 9, IRON[1]); }
      put(c, ox + 15, 20, IRON[3]); put(c, ox + 15, 40, IRON[3]);
      if (v === 1) {
        for (let i = 0; i < 12; i++) { put(c, ox + 20 + Math.floor(i / 2), 14 + i, WOOD[2]); put(c, ox + 21 + Math.floor(i / 2), 14 + i, WOOD[1]); }
        // cuerda
        rect(c, ox + 12, 30, 8, 2, hex('#6e5e44')); rect(c, ox + 12, 30, 8, 1, hex('#8a785a'));
      }
    } else {
      plank(c, ox + 8, 8, 7, 54, true, 5);
      plank(c, ox + 16, 12, 7, 50, true, 8);
      plank(c, ox + 6, 6, 18, 5, false, 2);
      rect(c, ox + 6, 6, 18, 1, WOOD[4]);
      for (const y of [24, 44]) { rect(c, ox + 8, y, 15, 2, hex('#6e5e44')); rect(c, ox + 8, y, 15, 1, hex('#8a785a')); }
    }
    // pie: piedritas y polvo
    for (const [x, y, t] of [[9, 61, 2], [10, 61, 3], [21, 61, 2], [22, 62, 1], [7, 62, 1]]) put(c, ox + x, y, ROCK[t]);
    outline(c, ox, 0, 32, 64, WOOD_OUT);
  }
  encode(out('puntales.png'), c);
})();

// --- Piezas de la mina (hoja de 32×32; la viga ocupa dos alto) ---
// Columnas: 0 vagoneta, 1 vagoneta cargada, 2 riel h, 3 riel v, 4 viga (32×64), 5 carretilla, 6 pico, 7 mineral,
// 8 tope de la vía horizontal, 9 tope de la vía vertical, 10 cruce de vías, 11 curva de norte a este
(function minas() {
  const c = canvas(384, 64);
  // Vagoneta (vista de tres cuartos, de frente): caja de hierro y madera sobre dos ruedas.
  for (let v = 0; v < 2; v++) {
    const ox = v * 32;
    rect(c, ox + 5, 12, 22, 13, IRON[1]);
    rect(c, ox + 6, 13, 20, 4, IRON[2]); rect(c, ox + 6, 13, 20, 1, IRON[3]);
    plank(c, ox + 7, 17, 18, 6, false, v);
    for (const x of [5, 15, 26]) rect(c, ox + x, 12, 1, 13, IRON[0]);
    for (const x of [8, 23]) { put(c, ox + x, 14, IRON[3]); put(c, ox + x, 22, IRON[3]); }
    // borde superior (boca)
    rect(c, ox + 4, 10, 24, 2, IRON[2]); rect(c, ox + 4, 10, 24, 1, IRON[3]);
    // ruedas
    for (const x of [9, 22]) { disc(c, ox + x, 26, 3.2, 3.2, IRON, null); put(c, ox + x, 26, IRON[0]); }
    if (v === 1) {
      // carga de piedras con mineral
      for (const [x, y, r] of [[10, 9, 3.2], [16, 8, 3.8], [22, 9, 3], [13, 7, 2.5], [19, 6, 2.6]]) disc(c, ox + x, y, r, r * 0.8, ROCK.slice(1), null);
      for (const [x, y] of [[12, 7], [18, 6], [21, 8]]) put(c, ox + x, y, GOLD[2]);
      put(c, ox + 15, 8, BLUE[2]);
    } else {
      rect(c, ox + 6, 11, 20, 1, hex('#14100c'));
    }
    outline(c, ox, 0, 32, 32, hex('#100c0a'));
  }
  // Rieles: dos barras de hierro sobre durmientes de madera (se dibujan en el piso, se repiten tile a tile). Pulido M5.2:
  // hierro gastado con un brillo cada tanto (antes una línea blanca entera) y durmientes oscuros. `len` corta la vía
  // (para los topes).
  const rail = (ox, horizontal, len = 32, sleepers = [3, 19]) => {
    for (let i = 0; i < len; i++) for (const a of [11, 20]) {
      const top = i % 9 === 4 ? IRON[3] : IRON[2];
      if (horizontal) { put(c, ox + i, a, top); put(c, ox + i, a + 1, IRON[0]); }
      else { put(c, ox + a, i, top); put(c, ox + a + 1, i, IRON[0]); }
    }
    for (const s of sleepers) for (let j = 8; j < 25; j++) for (let k = 0; k < 5; k++) {
      const [x, y] = horizontal ? [ox + s + k, j] : [ox + j, s + k];
      if (get(c, x, y)) continue;
      put(c, x, y, WOOD[k === 0 ? 2 : k === 4 ? 0 : (j % 5 === 0 ? 0 : 1)]);
    }
  };
  rail(64, true);
  rail(96, false);
  // Topes (fin de la vía en medio del piso): la vía hacia la derecha o hacia abajo y un paragolpes de madera.
  rail(256, true, 22, [3]);
  plank(c, 256 + 21, 6, 6, 21, true, 3);
  rect(c, 256 + 21, 6, 6, 1, WOOD[4]);
  for (const y of [9, 23]) put(c, 256 + 23, y, IRON[3]);
  for (const y of [10, 19]) { rect(c, 256 + 18, y, 3, 3, IRON[1]); put(c, 256 + 18, y, IRON[3]); }
  outline(c, 256 + 16, 4, 14, 25, WOOD_OUT);
  rail(288, false, 20, [3]);
  plank(c, 288 + 6, 20, 21, 6, false, 5);
  rect(c, 288 + 6, 20, 21, 1, WOOD[4]);
  for (const x of [8, 24]) put(c, 288 + x, 22, IRON[3]);
  for (const x of [10, 19]) { rect(c, 288 + x, 17, 3, 3, IRON[1]); put(c, 288 + x, 17, IRON[3]); }
  outline(c, 288 + 4, 15, 25, 14, WOOD_OUT);
  // Pulido M5.2, ronda 2: cruce (las dos vías, durmientes solo en las esquinas) y curva de norte a este (Room la voltea
  // para las otras tres). La curva: dos arcos de elipse con centro en la esquina noreste que llegan a las barras de las
  // piezas rectas (x 11 y 20 arriba, y 11 y 20 a la derecha), y durmientes en diagonal.
  rail(320, true, 32, [1, 26]);
  rail(320, false, 32, []);
  const C = [352 + 32, 0];
  for (const [rx, ry] of [[12, 11], [21, 20]]) for (let k = 0; k <= 128; k++) {
    const th = Math.PI / 2 + (k / 128) * Math.PI / 2;
    const x = C[0] + rx * Math.cos(th), y = C[1] + ry * Math.sin(th);
    if (x >= 384 || y < 0) continue;
    put(c, x, y, k % 28 === 14 ? IRON[3] : IRON[2]);
    if (th > 3 * Math.PI / 4) put(c, x + 1, y, IRON[0]); else put(c, x, y + 1, IRON[0]);
  }
  for (const f of [0.2, 0.75]) {
    const th = Math.PI / 2 + f * Math.PI / 2, t = [-Math.sin(th), Math.cos(th)];
    for (let r = 9; r <= 24; r += 0.5) for (let w = -1.5; w <= 1.5; w += 0.5) {
      const x = C[0] + r * Math.cos(th) + w * t[0], y = C[1] + r * Math.sin(th) + w * t[1];
      if (x < 352 || x >= 384 || y < 0 || y >= 32 || get(c, x, y)) continue;
      put(c, x, y, WOOD[w <= -1 ? 2 : w >= 1 ? 0 : 1]);
    }
  }
  // Viga de pared (32×64). Pulido M5.2: un poste al medio con cabezal y dos riostras en diagonal (las dos patas con el
  // cabezal parecían el marco de una puerta).
  plank(c, 128 + 12, 6, 8, 58, true, 2);
  for (let i = 0; i < 14; i++) {
    const y = 20 - i;
    for (const [x0, dir] of [[12, -1], [19, 1]]) {
      put(c, 128 + x0 + dir * i, y, WOOD[2]); put(c, 128 + x0 + dir * i, y + 1, WOOD[1]); put(c, 128 + x0 + dir * (i + 1), y + 1, WOOD[1]);
    }
  }
  plank(c, 128 + 0, 2, 32, 6, false, 1);
  rect(c, 128, 2, 32, 1, WOOD[3]);
  for (const x of [3, 28]) { put(c, 128 + x, 4, IRON[3]); put(c, 128 + x, 5, IRON[0]); }
  for (const y of [9, 30, 50]) { put(c, 128 + 15, y, IRON[3]); put(c, 128 + 16, y + 1, IRON[0]); }
  outline(c, 128, 0, 32, 64, WOOD_OUT);
  // Carretilla de piedras
  plank(c, 160 + 6, 14, 18, 8, false, 6);
  rect(c, 160 + 6, 13, 18, 1, WOOD[4]);
  for (const [x, y, r] of [[11, 12, 3], [17, 11, 3.5], [21, 13, 2.4]]) disc(c, 160 + x, y, r, r * 0.8, ROCK.slice(1), null);
  disc(c, 160 + 9, 24, 3, 3, IRON, null);
  for (let i = 0; i < 6; i++) put(c, 160 + 24 + i, 18 + Math.floor(i / 2), WOOD[2]);
  rect(c, 160 + 19, 22, 2, 5, WOOD[1]);
  outline(c, 160, 0, 32, 32, hex('#100c0a'));
  // Pico apoyado
  for (let i = 0; i < 18; i++) { put(c, 192 + 8 + i * 0.6, 26 - i, WOOD[2]); put(c, 192 + 9 + i * 0.6, 26 - i, WOOD[3]); }
  for (let i = -7; i <= 7; i++) { const y = 8 + Math.abs(i) * 0.35; put(c, 192 + 18 + i, y, IRON[2]); put(c, 192 + 18 + i, y + 1, IRON[1]); }
  put(c, 192 + 11, 8, IRON[3]);
  outline(c, 192, 0, 32, 32, hex('#100c0a'));
  // Montón de mineral (piedras con vetas doradas y azules)
  for (const [x, y, r] of [[10, 22, 5], [20, 23, 5.5], [15, 18, 5], [24, 19, 3], [8, 18, 3]]) disc(c, 224 + x, y, r, r * 0.75, ROCK.slice(0, 4), null);
  for (const [x, y, k] of [[13, 17, 0], [19, 21, 1], [9, 21, 0], [22, 18, 1], [16, 22, 0]]) { const t = k ? BLUE : GOLD; put(c, 224 + x, y, t[1]); put(c, 224 + x + 1, y, t[2]); }
  outline(c, 224, 0, 32, 32, ROCK_OUT);
  encode(out('minas.png'), c);
})();

// --- Rocas que se rompen (dos) y escombros ---
(function rocas() {
  const c = canvas(96, 32);
  // Pulido M5.2: más grandes y en gris frío (ROCK_G): eran del color del piso y del mineral.
  const shapes = [
    [[16, 19, 13, 10], [9, 14, 7, 6], [22, 12, 7, 6.5]],
    [[16, 20, 12.5, 9.5], [23, 15, 7, 7], [11, 12, 7, 6]],
  ];
  shapes.forEach((parts, v) => {
    const ox = v * 32;
    for (const [x, y, rx, ry] of parts) disc(c, ox + x, y, rx, ry, ROCK_G, null, 0.15);
    // grietas claras: se rompe con bombas
    const cr = v === 0 ? [[12, 14], [13, 15], [14, 15], [15, 16], [15, 17], [16, 18], [18, 17], [19, 16]] : [[18, 13], [17, 14], [17, 15], [16, 16], [15, 17], [14, 18], [16, 19], [17, 20]];
    cr.forEach(([x, y]) => put(c, ox + x, y, ROCK_OUT));
    cr.forEach(([x, y]) => put(c, ox + x + 1, y + 1, ROCK_G[4]));
    outline(c, ox, 0, 32, 32, ROCK_OUT);
  });
  // escombros
  for (const [x, y, r] of [[8, 22, 3], [14, 24, 2.5], [21, 21, 3.5], [25, 25, 2], [11, 27, 2], [18, 27, 2.4]]) disc(c, 64 + x, y, r, r * 0.75, ROCK_G.slice(0, 4), null);
  outline(c, 64, 0, 32, 32, ROCK_OUT);
  encode(out('rocas.png'), c);
})();

// --- Gusano de roca ---
// Cuerpo de segmentos acorazados que sale de un agujero; panza ocre, ojos ámbar y mandíbulas de hueso. K escala el
// dibujo (no los píxeles): el élite se dibuja al doble, con cristales en el lomo.
function worm(K, crystals) {
  const CW = 32 * K, CH = 48 * K, GY = 44 * K;
  const PLATE = [hex('#3e3430'), hex('#5c4c44'), hex('#7e6a5c'), hex('#a28a74'), hex('#c4ac90')];
  const BELLY = [hex('#8a5a3a'), hex('#b07a4e'), hex('#d0a070'), hex('#ecc898')];
  const OUTC = hex('#16100e');
  const EYE = hex('#ffd040'), BONE = hex('#f0e6d0'), BONE2 = hex('#b8a888'), MOUTH = hex('#2a0e0e');
  const rows = [5, 4, 4, 5];
  const c = canvas(CW * 5, CH * rows.length);
  // hole: agujero oscuro con borde de piedras
  function hole(ox, oy, s = 1) {
    for (let y = -4 * K; y <= 4 * K; y++) for (let x = -11 * K; x <= 11 * K; x++) {
      const d = (x / (10 * K * s)) ** 2 + (y / (3.2 * K * s)) ** 2;
      if (d <= 1) put(c, ox + CW / 2 + x, oy + GY + y, d < 0.55 ? hex('#0e0a08') : hex('#241a14'));
    }
    for (let i = 0; i < 9; i++) {
      const a = Math.PI * (0.1 + 0.8 * i / 8) + (i % 2) * 0.1;
      disc(c, ox + CW / 2 + Math.cos(a) * 10 * K * s, oy + GY + Math.sin(a) * 3.4 * K * s + 1, 1.6 * K, 1.2 * K, ROCK.slice(1), null);
    }
  }
  function body(ox, oy, h, sway, lean, mouth, open) {
    const n = 5, segH = 6 * K;
    const pts = [];
    for (let i = 0; i < n; i++) {
      const t = i / (n - 1);
      const y = GY - 2 * K - i * segH * h;
      const x = CW / 2 + Math.sin(sway + i * 0.8) * 2.8 * K * t + lean * t * t * 6 * K;
      if (GY - y < 1 && i > 0) continue;
      pts.push([x, y, (7.6 - i * 0.65) * K]);
    }
    pts.forEach(([x, y, r], i) => {
      const has = disc(c, ox + x, oy + y, r, r * 0.82, PLATE, OUTC);
      // panza al frente
      for (const k of has) {
        const [px, py] = k.split(',').map(Number);
        const dx = (px + 0.5 - (ox + x)) / r, dy = (py + 0.5 - (oy + y)) / (r * 0.82);
        if (Math.abs(dx) < 0.34 && dy > -0.1 && dy < 0.75) put(c, px, py, BELLY[Math.max(0, Math.min(3, Math.round(2 - dy * 1.4 - dx)))]);
      }
      // borde claro de la placa
      for (let xx = -r * 0.6; xx <= r * 0.6; xx++) put(c, ox + x + xx, oy + y - r * 0.82 + 1, PLATE[4]);
      if (crystals && i > 0 && i < pts.length - 1) {
        const cx = ox + x + (i % 2 ? 1 : -1) * r * 0.75, cy = oy + y - r * 0.5;
        const L = 5 * K;
        for (let j = 0; j < L; j++) for (let w = -1.5; w <= 1.5; w += 0.5) {
          const ww = Math.round(w * (1 - j / L) * K);
          put(c, cx + ww + (i % 2 ? j * 0.45 : -j * 0.45), cy - j, j > L - 2 ? BLUE[2] : w < 0 ? BLUE[2] : BLUE[1]);
        }
        for (let j = 0; j < L; j++) put(c, cx + 2 * K * (i % 2 ? 1 : -1) * (1 - j / L) + (i % 2 ? j * 0.45 : -j * 0.45) + (i % 2 ? 1 : -1), cy - j, BLUE[0]);
        put(c, cx, cy + 1, BLUE[0]);
      }
    });
    if (!pts.length) return;
    const [hx, hy, hr] = pts[pts.length - 1];
    const head = (mouth ? 1.3 : 1.22) * hr;
    disc(c, ox + hx, oy + hy, head, head * 0.86, PLATE, OUTC, 0.1);
    for (let xx = -head * 0.5; xx <= head * 0.5; xx++) put(c, ox + hx + xx, oy + hy - head * 0.86 + 1, PLATE[4]);
    for (let xx = -head * 0.75; xx <= head * 0.75; xx++) put(c, ox + hx + xx, oy + hy - head * 0.42 - Math.abs(xx) * 0.25, OUTC);
    // ojos
    for (const s of [-1, 1]) {
      const ex = ox + hx + s * head * 0.42, ey = oy + hy - head * 0.18;
      put(c, ex, ey, EYE);
      if (K > 1) { put(c, ex + 1, ey, EYE); put(c, ex, ey + 1, hex('#ff9a20')); put(c, ex + 1, ey + 1, hex('#ff9a20')); put(c, ex - s, ey - 1, OUTC); put(c, ex - s + 1, ey - 1, OUTC); }
    }
    // boca y mandíbulas
    const my = oy + hy + head * 0.35;
    const mw = (open ? 0.42 : 0.22) * head, mh = (open ? 0.42 : 0.12) * head;
    for (let y = -mh; y <= mh; y++) for (let x = -mw; x <= mw; x++) if ((x / mw) ** 2 + (y / Math.max(mh, 0.6)) ** 2 <= 1) put(c, ox + hx + x, my + y, MOUTH);
    for (const s of [-1, 1]) {
      const spread = open ? 1.0 : 0.55;
      for (let j = 0; j < 4 * K; j++) {
        const x = ox + hx + s * (mw + 1 + Math.sin(j / (4 * K) * 2.2) * 2 * K * spread);
        const y = my - 1 * K + j;
        put(c, x, y, j > 2 * K ? BONE : BONE2);
        if (K > 1) put(c, x - s, y, BONE);
      }
    }
    if (open) for (let x = -mw + 1; x <= mw - 1; x += 2 * K) put(c, ox + hx + x, my - mh + 1, BONE);
  }
  // fila 0: salir (5)
  [0, 0.25, 0.5, 0.78, 1].forEach((h, f) => {
    const ox = f * CW, oy = 0;
    hole(ox, oy, 0.6 + h * 0.4);
    if (h > 0) body(ox, oy, h, 0.3 * f, 0, false, false);
    else for (const [dx, dy] of [[-3, -1], [0, -2], [3, -1], [-1, 0], [2, 0]]) disc(c, ox + CW / 2 + dx * K, oy + GY + dy * K - K, 1.5 * K, 1.1 * K, ROCK.slice(1), null);
  });
  // fila 1: quieto (4)
  for (let f = 0; f < 4; f++) { hole(f * CW, CH); body(f * CW, CH, 1, f * Math.PI / 2, 0, false, f === 2); }
  // fila 2: morder (4): se echa atrás, abre, se lanza, cierra
  [[1.05, -0.15, true, true], [1.12, -0.25, true, true], [0.82, 0.0, true, false], [0.95, 0.0, false, false]].forEach(([h, lean, m, o], f) => {
    hole(f * CW, 2 * CH); body(f * CW, 2 * CH, h, 0.5, lean, m, o);
  });
  // fila 3: muerte (5): se hunde y se parte en piedras
  for (let f = 0; f < 5; f++) {
    const ox = f * CW, oy = 3 * CH;
    hole(ox, oy, 1 - f * 0.12);
    if (f < 2) body(ox, oy, 0.9 - f * 0.25, 0, 0.08 * f, true, f === 0);
    const n = 2 + f * 2;
    for (let i = 0; i < n; i++) {
      const a = (i / n) * Math.PI * 2 + f;
      const r = (3 + f * 2.2) * K;
      disc(c, ox + CW / 2 + Math.cos(a) * r, oy + GY - 6 * K + Math.sin(a) * r * 0.5 + f * 1.5 * K, (2.2 - f * 0.25) * K, (1.8 - f * 0.2) * K, PLATE.slice(0, 4), OUTC);
    }
  }
  return c;
}
encode(out('gusano.png'), worm(1, false));
encode(out('gusano_grande.png'), worm(2, true));

// --- Coraza de cristal (ícono 16×16, botín del Gusano de Roca grande): peto de placas de piedra del gusano con
// cristales azules en los hombros y uno en el pecho. Luz arriba a la izquierda.
(function corazaCristal() {
  const rows = [
    '................',
    '..c..........c..',
    '.cCo........oCc.',
    '.oCCooooooooCco.',
    '..ohhmmmmmmmdo..',
    '..ohmmmmmmmmdo..',
    '..ohmmmcCmmmdo..',
    '..ommmcCWcmmdo..',
    '..ommmmcCmmddo..',
    '..oddddddddddo..',
    '...ohmmmmmmdo...',
    '...ommmmmmddo...',
    '....ommmmddo....',
    '.....oddddo.....',
    '......oooo......',
    '................',
  ];
  const pal = { o: hex('#16100e'), h: hex('#a28a74'), m: hex('#7e6a5c'), d: hex('#5c4c44'), c: BLUE[0], C: BLUE[1], W: BLUE[2] };
  const c = canvas(16, 16);
  rows.forEach((row, y) => [...row].forEach((ch, x) => { if (pal[ch]) put(c, x, y, pal[ch]); }));
  encode(out('icono_coraza_cristal.png'), c);
})();

// --- Suelo de la mina (cuatro tiles de 32×32 que se repiten sin costura): tierra apisonada en tres tonos, piedritas con
// sombra abajo y motas de carbón. Valor medio-oscuro y poco contraste: el piso no compite con lo que está encima.
(function suelo() {
  const T = [hex('#3a302a'), hex('#43382f'), hex('#4c4036'), hex('#574a3e')];
  const PEB = [hex('#2a221d'), hex('#6a5a4a'), hex('#7e6c5a')];
  const COAL = hex('#221c1a');
  const c = canvas(128, 32);
  let seed = 7;
  const rnd = () => { seed = (seed * 1103515245 + 12345) & 0x7fffffff; return seed / 0x7fffffff; };
  for (let v = 0; v < 4; v++) {
    const ox = v * 32;
    // manchas suaves: ruido de valor sobre una grilla de 4×4 que se repite; los puntos del borde son iguales en los cuatro
    // tiles (no hay costura al mezclarlos) y los de adentro cambian con cada uno
    const G = [];
    for (let j = 0; j < 4; j++) { G.push([]); for (let i = 0; i < 4; i++) G[j].push(i === 0 || j === 0 ? ((i * 7 + j * 11) % 5) / 4 - 0.5 : rnd() - 0.5); }
    const g = (i, j) => G[j & 3][i & 3];
    for (let y = 0; y < 32; y++) for (let x = 0; x < 32; x++) {
      const fx = x / 8, fy = y / 8, i = Math.floor(fx), j = Math.floor(fy), tx = fx - i, ty = fy - j;
      const sx = tx * tx * (3 - 2 * tx), sy = ty * ty * (3 - 2 * ty);
      const v0 = g(i, j) * (1 - sx) + g(i + 1, j) * sx, v1 = g(i, j + 1) * (1 - sx) + g(i + 1, j + 1) * sx;
      const n = (v0 * (1 - sy) + v1 * sy) * 1.6 + (((x * 13 + y * 7 + v * 31) % 17) / 17 - 0.5) * 0.9;
      put(c, ox + x, y, T[Math.max(0, Math.min(3, Math.round(1.4 + n)))]);
    }
    // piedritas (lejos del borde para no cortarse)
    const n = 4 + v;
    for (let i = 0; i < n; i++) {
      const x = 3 + Math.floor(rnd() * 26), y = 3 + Math.floor(rnd() * 26), big = rnd() < 0.35;
      put(c, ox + x, y, PEB[2]); if (big) { put(c, ox + x + 1, y, PEB[1]); put(c, ox + x, y + 1, PEB[1]); put(c, ox + x + 1, y + 1, PEB[0]); } else put(c, ox + x, y + 1, PEB[0]);
    }
    for (let i = 0; i < 6; i++) put(c, ox + 2 + Math.floor(rnd() * 28), 2 + Math.floor(rnd() * 28), COAL);
  }
  encode(out('suelo_mina.png'), c);
})();

console.log('minas: bomba, farol_pared, puntales, minas, rocas, gusano, gusano_grande');
