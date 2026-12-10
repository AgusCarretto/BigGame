// Arte propio del piso 4, El Osario (M5.3):
// - assets/propio/osario.png: piezas de 32 px. Nicho de pared con huesos y una vela (32×64), vitral roto (32×64),
//   velas en el piso (32×32), montón de huesos (32×32), urna (32×32), lápida (32×32).
// - assets/propio/candelabro.png: candelabro de pared con tres velas (reemplaza a la antorcha). Tres cuadros de 32×32:
//   las llamas cambian de forma.
// - assets/propio/pozo_deseos.png: el pozo de los deseos (secreto del piso), 48×48, con agua y monedas en el fondo.
// - assets/propio/encapuchada.png: la Encapuchada (historia.md §11.8), 32×48, cuatro cuadros: de espaldas (dos, la
//   capa se mueve), se da vuelta y levanta la mano (la luz pálida del sello en la palma).
// - assets/propio/icono_hoja_gemela.png: ícono de 16×16 de la Hoja Gemela (botín de los Capitanes gemelos): hoja de
//   acero viejo con la punta partida en dos y una guarda de hierro con dos escudos chicos.
// Luz arriba a la izquierda, contorno oscuro de 1 px (biblia de arte). Zona 1: nada de violeta.
// Uso: node tools/arte/osario.js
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

// Piedra cálida de las galerías (un poco más pálida: hueso y ceniza).
const STONE = [hex('#2e2620'), hex('#4a3e34'), hex('#66574a'), hex('#857464'), hex('#a69482')];
const STONE_OUT = hex('#16100c');
const BONE = [hex('#7a6c58'), hex('#a8987c'), hex('#cfc2a4'), hex('#eee4cc')];
const BONE_OUT = hex('#2a2018');
const WAX = [hex('#9a8a6a'), hex('#c8b890'), hex('#eadcb6'), hex('#fff6dc')];
const FLAME = [hex('#ff7a24'), hex('#ffb040'), hex('#ffe08a'), hex('#fff8d8')];
const IRON = [hex('#2c2a30'), hex('#4a4650'), hex('#6e6a76'), hex('#9e9aa6')];
const HOLE = [hex('#0c0806'), hex('#17110d'), hex('#221a14')];
// Vidrio del vitral: ámbar, verde agua, rojo y celeste (sin violeta).
const GLASS = [[hex('#8a5a1e'), hex('#d89a3a'), hex('#ffd27a')], [hex('#24605a'), hex('#3e9a8a'), hex('#8ad8c4')],
  [hex('#7a2222'), hex('#b8403a'), hex('#e8806a')], [hex('#2a4e7a'), hex('#4a80b4'), hex('#9cc8ee')]];
const LEAD = hex('#1a1614');

// Una calavera chica de frente (7×6) con su sombra.
function skull(c, x, y, tilt = 0) {
  disc(c, x + 3.5, y + 3, 3.5, 3, BONE, BONE_OUT);
  rect(c, x + 2, y + 5, 4, 2, BONE[1]);
  put(c, x + 2 + tilt, y + 3, HOLE[0]); put(c, x + 5 + tilt, y + 3, HOLE[0]);
  put(c, x + 2 + tilt, y + 4, HOLE[1]); put(c, x + 5 + tilt, y + 4, HOLE[1]);
  put(c, x + 3, y + 6, HOLE[1]); put(c, x + 4, y + 6, BONE[0]);
}
// Hueso largo (horizontal o en diagonal) con sus nudos.
function bone(c, x0, y0, x1, y1) {
  const n = Math.max(Math.abs(x1 - x0), Math.abs(y1 - y0));
  for (let i = 0; i <= n; i++) {
    const x = Math.round(x0 + (x1 - x0) * i / n), y = Math.round(y0 + (y1 - y0) * i / n);
    put(c, x, y, BONE[2]); put(c, x, y + 1, BONE[0]);
  }
  for (const [x, y] of [[x0, y0], [x1, y1]]) { put(c, x, y - 1, BONE[3]); put(c, x + (x1 > x0 ? -1 : 1), y - 1, BONE[2]); put(c, x, y + 2, BONE[0]); }
}
// Una vela de alto h con su llama (forma según el cuadro f) y la cera chorreada.
function candle(c, x, y, h, f = 0) {
  rect(c, x, y - h, 3, h, WAX[1]);
  for (let j = 0; j < h; j++) { put(c, x, y - h + j, WAX[3]); put(c, x + 2, y - h + j, WAX[0]); }
  put(c, x + 1, y - h, WAX[2]);
  if ((x + h) % 2 === 0) put(c, x + 2, y - h + 2, WAX[2]);
  put(c, x + 1, y - h - 1, hex('#2a2018'));
  const flames = [[[1, -2], [1, -3], [0, -3], [1, -4]], [[1, -2], [1, -3], [2, -3], [1, -4], [1, -5]], [[1, -2], [0, -3], [1, -3], [1, -4]]];
  flames[f % 3].forEach(([dx, dy], i) => put(c, x + dx, y - h + dy, i === 0 ? FLAME[3] : i < 3 ? FLAME[2] : FLAME[1]));
}

// Hueso grueso (2 px, con luz arriba) y nudos de 3 × 3 en las puntas (pulido M5.3).
function thickBone(c, x0, y0, x1, y1) {
  const n = Math.max(Math.abs(x1 - x0), Math.abs(y1 - y0));
  for (let i = 0; i <= n; i++) {
    const x = Math.round(x0 + (x1 - x0) * i / n), y = Math.round(y0 + (y1 - y0) * i / n);
    put(c, x, y, BONE[3]); put(c, x, y + 1, BONE[1]); put(c, x, y + 2, BONE[0]);
  }
  for (const [x, y] of [[x0, y0], [x1, y1]]) { rect(c, x - 1, y - 1, 3, 4, BONE[2]); put(c, x - 1, y - 1, BONE[3]); put(c, x + 1, y + 2, BONE[0]); }
}
// Calavera grande (10 × 9): cráneo, cuencas hondas, nariz y dientes.
function bigSkull(c, x, y, look = 0) {
  disc(c, x + 5, y + 4, 5, 4.5, BONE, null);
  rect(c, x + 2, y + 7, 6, 2, BONE[1]);
  rect(c, x + 2 + look, y + 4, 2, 2, HOLE[0]); rect(c, x + 6 + look, y + 4, 2, 2, HOLE[0]);
  put(c, x + 5 + look, y + 6, HOLE[1]);
  for (let i = 0; i < 3; i++) put(c, x + 3 + i * 2, y + 8, HOLE[1]);
  put(c, x + 3, y + 1, BONE[3]); put(c, x + 4, y + 1, BONE[3]);
}

// --- osario.png: nicho, vitral, velas, huesera, urna, lápida ---
(function osario() {
  const c = canvas(192, 64);
  // 1. Nicho (0,0, 32×64): un hueco en arco tallado en la pared, con dos calaveras y huesos cruzados, y una vela.
  {
    const ox = 0;
    // marco de piedra
    for (let y = 4; y < 60; y++) for (let x = 3; x < 29; x++) {
      const cx = x - 16, top = 4 + Math.round(13 - Math.sqrt(Math.max(0, 169 - cx * cx)));
      if (y >= top) put(c, ox + x, y, STONE[(x + y) % 7 === 0 ? 1 : 2]);
    }
    // borde iluminado arriba a la izquierda
    for (let x = 3; x < 29; x++) {
      const cx = x - 16, top = 4 + Math.round(13 - Math.sqrt(Math.max(0, 169 - cx * cx)));
      put(c, ox + x, top, x < 16 ? STONE[4] : STONE[3]);
    }
    for (let y = 17; y < 60; y++) { put(c, ox + 3, y, STONE[3]); put(c, ox + 28, y, STONE[1]); }
    // el hueco
    for (let y = 8; y < 54; y++) for (let x = 7; x < 25; x++) {
      const cx = x - 16, top = 8 + Math.round(9 - Math.sqrt(Math.max(0, 81 - cx * cx)));
      if (y >= top) put(c, ox + x, y, HOLE[y < 20 ? 0 : y < 40 ? 1 : 2]);
    }
    // repisa del medio
    rect(c, ox + 6, 32, 20, 2, STONE[3]); rect(c, ox + 6, 34, 20, 1, STONE[1]);
    // arriba: calavera y huesos
    skull(c, ox + 12, 23);
    bone(c, ox + 8, 30, ox + 23, 30);
    // abajo: dos calaveras y un hueso
    skull(c, ox + 8, 45, 0); skull(c, ox + 17, 46, 1);
    bone(c, ox + 9, 52, ox + 22, 50);
    // vela en la repisa
    candle(c, ox + 21, 32, 6, 0);
    // piso del nicho
    rect(c, ox + 5, 54, 22, 3, STONE[3]); rect(c, ox + 5, 54, 22, 1, STONE[4]); rect(c, ox + 5, 57, 22, 1, STONE[1]);
    outline(c, ox, 0, 32, 64, STONE_OUT);
  }
  // 2. Vitral roto (32,0, 32×64): ventana en arco con vidrios de colores emplomados; faltan pedazos (se ve el negro).
  {
    const ox = 32;
    for (let y = 3; y < 60; y++) for (let x = 4; x < 28; x++) {
      const cx = x - 16, top = 3 + Math.round(12 - Math.sqrt(Math.max(0, 144 - cx * cx)));
      if (y >= top) put(c, ox + x, y, STONE[2]);
    }
    for (let x = 4; x < 28; x++) {
      const cx = x - 16, top = 3 + Math.round(12 - Math.sqrt(Math.max(0, 144 - cx * cx)));
      put(c, ox + x, top, x < 16 ? STONE[4] : STONE[3]);
    }
    // vidrio en rombos emplomados (pulido M5.3: en filas parecía una biblioteca); faltan rombos rotos.
    const broken = new Set(['1,0', '-1,3', '2,4', '0,6']);
    for (let y = 7; y < 54; y++) for (let x = 8; x < 24; x++) {
      const cx = x - 16, top = 7 + Math.round(8 - Math.sqrt(Math.max(0, 64 - cx * cx)));
      if (y < top) continue;
      const u = x + y, v = x - y;
      if (u % 6 === 0 || ((v % 6) + 6) % 6 === 0 || x === 8 || x === 23) { put(c, ox + x, y, LEAD); continue; }
      const du = Math.floor(u / 6), dv = Math.floor(v / 6);
      const key = Math.floor((du + dv) / 2) - 2 + ',' + Math.floor((du - dv) / 2 - 2);
      if (broken.has(key)) { put(c, ox + x, y, HOLE[0]); continue; }
      const g = GLASS[((du * 3 + dv * 5) % 4 + 4) % 4];
      const lu = u % 6, lv = ((v % 6) + 6) % 6;
      put(c, ox + x, y, lu === 1 || lv === 5 ? g[2] : lu === 5 ? g[0] : g[1]);
    }
    // grietas en el vidrio sano
    for (const [x, y] of [[10, 18], [11, 19], [12, 19], [19, 40], [20, 41], [20, 42]]) put(c, ox + x, y, LEAD);
    // alféizar con astillas de vidrio
    rect(c, ox + 6, 54, 20, 3, STONE[3]); rect(c, ox + 6, 54, 20, 1, STONE[4]); rect(c, ox + 6, 57, 20, 1, STONE[1]);
    for (const [x, g] of [[9, 0], [14, 2], [21, 1]]) { put(c, ox + x, 53, GLASS[g][2]); put(c, ox + x + 1, 53, GLASS[g][1]); }
    outline(c, ox, 0, 32, 64, STONE_OUT);
  }
  // 3. Velas en el piso (64,0): tres velas de distinto alto sobre un charco de cera.
  {
    const ox = 64;
    disc(c, ox + 16, 26, 9, 3, [WAX[0], WAX[1], WAX[2]], null);
    candle(c, ox + 10, 26, 8, 0); candle(c, ox + 15, 27, 12, 1); candle(c, ox + 20, 26, 6, 2);
    outline(c, ox, 0, 32, 32, hex('#1a140e'));
  }
  // 4. Huesera (96,0): montón de huesos y dos calaveras.
  {
    const ox = 96;
    // Pulido M5.3: los huesos de 1 px se leían como paja; ahora son gruesos, pocos, con calaveras grandes.
    disc(c, ox + 16, 25, 12, 4, [hex('#2a221a', 120), hex('#2a221a', 120)], null);
    thickBone(c, ox + 5, 25, ox + 26, 22); thickBone(c, ox + 7, 20, ox + 24, 27);
    bigSkull(c, ox + 7, 11); bigSkull(c, ox + 17, 14, 1);
    outline(c, ox, 0, 32, 32, BONE_OUT);
  }
  // 5. Urna (128,0): vasija funeraria de piedra con tapa.
  {
    const ox = 128;
    disc(c, ox + 16, 20, 7, 8, STONE, STONE_OUT);
    rect(c, ox + 12, 27, 8, 2, STONE[1]); rect(c, ox + 11, 29, 10, 1, STONE[2]);
    rect(c, ox + 11, 10, 10, 3, STONE[3]); rect(c, ox + 11, 10, 10, 1, STONE[4]);
    rect(c, ox + 15, 7, 2, 3, STONE[3]);
    for (let x = 10; x < 23; x += 3) put(c, ox + x, 18, STONE[4]);
    outline(c, ox, 0, 32, 32, STONE_OUT);
  }
  // 6. Lápida (160,0): piedra redondeada arriba con una cruz de los Diez (el emblema simple: un círculo y una raya).
  {
    const ox = 160;
    for (let y = 8; y < 29; y++) for (let x = 9; x < 23; x++) {
      const cx = x - 16, top = 8 + Math.round(7 - Math.sqrt(Math.max(0, 49 - cx * cx)));
      if (y >= top) put(c, ox + x, y, STONE[x < 12 ? 3 : x > 20 ? 1 : 2]);
    }
    for (let x = 9; x < 23; x++) { const cx = x - 16; put(c, ox + x, 8 + Math.round(7 - Math.sqrt(Math.max(0, 49 - cx * cx))), STONE[4]); }
    disc(c, ox + 16, 16, 2.5, 2.5, [STONE[0], STONE[1]], null);
    rect(c, ox + 15, 19, 2, 5, STONE[0]);
    rect(c, ox + 7, 28, 18, 2, STONE[1]); rect(c, ox + 7, 28, 18, 1, STONE[3]);
    outline(c, ox, 0, 32, 32, STONE_OUT);
  }
  encode(out('osario.png'), c);
})();

// --- candelabro.png: candelabro de pared con tres velas (tres cuadros) ---
(function candelabro() {
  const c = canvas(96, 32);
  for (let f = 0; f < 3; f++) {
    const ox = f * 32;
    // brazo de hierro con tres platillos
    rect(c, ox + 15, 14, 2, 10, IRON[1]); put(c, ox + 15, 14, IRON[3]);
    rect(c, ox + 7, 22, 18, 2, IRON[1]); rect(c, ox + 7, 22, 18, 1, IRON[2]);
    for (const x of [7, 15, 23]) { rect(c, ox + x - 1, 20, 4, 2, IRON[2]); put(c, ox + x - 1, 20, IRON[3]); }
    rect(c, ox + 13, 24, 6, 2, IRON[0]);
    candle(c, ox + 7, 20, 5, f); candle(c, ox + 15, 20, 7, f + 1); candle(c, ox + 23, 20, 4, f + 2);
    // Pulido M5.3: llamas más anchas (de 1 px no se veían y el candelabro parecía un tridente gris).
    for (const [x, h, k] of [[7, 5, f], [15, 7, f + 1], [23, 4, f + 2]]) {
      const top = 20 - h, lean = (k % 3) - 1;
      put(c, ox + x, top - 3, FLAME[1]); put(c, ox + x + 2, top - 3, FLAME[1]);
      put(c, ox + x, top - 4, FLAME[0]); put(c, ox + x + 2, top - 4, FLAME[0]);
      put(c, ox + x + 1, top - 3, FLAME[3]); put(c, ox + x + 1, top - 4, FLAME[2]);
      put(c, ox + x + 1, top - 5, FLAME[2]); put(c, ox + x + 1 + lean, top - 6, FLAME[1]); put(c, ox + x + 1 + lean, top - 7, FLAME[0]);
    }
    // cera chorreada
    put(c, ox + 9, 21, WAX[1]); put(c, ox + 17, 21, WAX[1]);
    outline(c, ox, 0, 32, 32, hex('#100c10'));
    // halo tenue
    for (let y = 4; y < 26; y++) for (let x = 2; x < 30; x++) {
      if (get(c, ox + x, y)) continue;
      const d = Math.hypot(x - 16, (y - 14) * 1.3);
      if (d < 13) put(c, ox + x, y, hex('#ffc060', Math.round(80 * (1 - d / 13)) + 8));
    }
  }
  encode(out('candelabro.png'), c);
})();

// --- pozo_deseos.png: el pozo de los deseos (48×48) ---
(function pozo() {
  const c = canvas(48, 48);
  // brocal de piedras en anillo (visto desde arriba en 3/4)
  disc(c, 24, 30, 19, 12, STONE, STONE_OUT);
  disc(c, 24, 29, 14, 8, [hex('#14202a'), hex('#1c3442'), hex('#26485a')], null);
  // agua con brillo y monedas
  for (const [x, y] of [[18, 28], [27, 31], [22, 32], [30, 27]]) { put(c, x, y, hex('#e8c45a')); put(c, x + 1, y, hex('#b08a2a')); }
  for (const [x, y] of [[16, 25], [17, 25], [29, 30], [30, 30]]) put(c, x, y, hex('#8ad0e8'));
  // piedras del brocal (juntas)
  for (let a = 0; a < 12; a++) {
    const t = a / 12 * Math.PI * 2, x = 24 + Math.cos(t) * 16.5, y = 30 + Math.sin(t) * 10.2;
    put(c, x, y, STONE[0]);
  }
  // frente del brocal (la pared que se ve)
  for (let x = 6; x < 43; x++) {
    const dx = (x + 0.5 - 24) / 19, y0 = 30 + Math.round(12 * Math.sqrt(Math.max(0, 1 - dx * dx)));
    for (let y = y0 - 1; y < y0 + 5; y++) put(c, x, y, y === y0 + 4 ? STONE[0] : x < 18 ? STONE[3] : STONE[2]);
    if (x % 6 === 0) for (let y = y0; y < y0 + 4; y++) put(c, x, y, STONE[1]);
  }
  // dos postes y el travesaño con la soga y el balde
  for (const x of [7, 39]) { rect(c, x, 6, 3, 26, hex('#503a2a')); rect(c, x, 6, 1, 26, hex('#8a6e50')); }
  rect(c, 6, 5, 37, 3, hex('#6c523a')); rect(c, 6, 5, 37, 1, hex('#a68c6a'));
  rect(c, 24, 8, 1, 10, hex('#8a785a'));
  rect(c, 21, 18, 7, 5, IRON[1]); rect(c, 21, 18, 7, 1, IRON[3]); rect(c, 22, 23, 5, 1, IRON[0]);
  outline(c, 0, 0, 48, 48, STONE_OUT);
  encode(out('pozo_deseos.png'), c);
})();

// --- encapuchada.png: cuatro cuadros de 32×48 ---
(function encapuchada() {
  // Pulido M5.3: era un cono gris que se leía como piedra. Ahora tiene capucha separada de los hombros, borde con luz a
  // la izquierda, un cordón pálido en la cintura y el ruedo deshilachado; la capa, verde oscuro casi negro.
  const CLOAK = [hex('#0e1412'), hex('#18221e'), hex('#24322c'), hex('#34463e'), hex('#4c6056')];
  const OUT = hex('#060808');
  const CORD = [hex('#7a6c52'), hex('#b4a27c')];
  const SEAL = [hex('#c8b478'), hex('#efe2b0'), hex('#fffbe8')];
  const c = canvas(128, 48);
  // Medio ancho de la silueta por fila: capucha (filas 2 a 13), hombros (14 a 17) y la capa que se abre hasta el piso.
  const half = y => y < 2 ? 0 : y < 5 ? 2 + (y - 2) : y < 13 ? 5 : y < 15 ? 6 : y < 18 ? 7 + (y - 15) : Math.min(11, 9 + Math.floor((y - 18) / 9));
  for (let f = 0; f < 4; f++) {
    const ox = f * 32;
    const sway = f === 1 ? 1 : 0;
    const front = f >= 2;
    for (let y = 2; y < 46; y++) {
      const h = half(y);
      const shift = y > 30 ? sway * Math.round((y - 30) / 8) : 0;
      // la punta de la capucha cae un poco hacia atrás (a la derecha)
      const lean = y < 6 ? 1 : 0;
      for (let x = 16 - h + shift + lean; x <= 15 + h + shift + lean; x++) {
        const t = x - (16 + shift + lean);
        let tone = t <= -h + 1 ? 4 : t < -h * 0.3 ? 3 : t > h * 0.45 ? 1 : 2;
        if ((t === -3 || t === 2) && y > 20) tone = Math.max(1, tone - 1); // pliegues
        if (y >= 13 && y <= 14 && Math.abs(t) <= 5) tone = 0; // sombra de la capucha sobre los hombros
        put(c, ox + x, y, CLOAK[tone]);
      }
    }
    // ruedo deshilachado
    for (let x = 5; x < 27; x += 2) if ((x * 7 + f) % 3) put(c, ox + x + sway, 46, CLOAK[1]);
    // cordón
    for (let x = 10; x < 22; x++) put(c, ox + x, 26, CORD[x < 14 ? 1 : 0]);
    put(c, ox + 13, 27, CORD[0]); put(c, ox + 13, 28, CORD[0]); put(c, ox + 12, 29, CORD[1]);
    if (front) {
      // de frente: el hueco negro de la capucha, sin cara, y dos puntos apenas claros
      disc(c, ox + 16, 9, 3.2, 3.6, [hex('#020304'), hex('#060808')], null);
      put(c, ox + 15, 9, hex('#4a4232')); put(c, ox + 17, 9, hex('#4a4232'));
    } else {
      // de espaldas: la costura de la capucha
      for (let y = 4; y < 13; y++) put(c, ox + 17, y, CLOAK[1]);
    }
    if (f === 3) {
      for (let i = 0; i < 10; i++) { put(c, ox + 22 + Math.floor(i / 3), 23 - i, CLOAK[3]); put(c, ox + 23 + Math.floor(i / 3), 23 - i, CLOAK[2]); put(c, ox + 21 + Math.floor(i / 3), 24 - i, CLOAK[1]); }
      rect(c, ox + 25, 10, 2, 3, hex('#b8a88c')); put(c, ox + 25, 9, hex('#d8c8aa'));
      disc(c, ox + 26, 8, 2, 2, SEAL, null);
    } else if (f === 2) {
      for (let i = 0; i < 5; i++) { put(c, ox + 22, 26 - i, CLOAK[3]); put(c, ox + 23, 26 - i, CLOAK[2]); }
      rect(c, ox + 22, 20, 2, 2, hex('#b8a88c'));
    }
    outline(c, ox, 0, 32, 48, OUT);
  }
  encode(out('encapuchada.png'), c);
})();
// --- Hoja Gemela (ícono 16×16), en diagonal como los demás íconos de arma ---
(function hojaGemela() {
  const rows = [
    '..........oo.oo.',
    '.........olo.olo',
    '.........olwolwo',
    '.........olsdsdo',
    '........olsddo..',
    '.......olsdo....',
    '......olsdo.....',
    '..oo.olsdo......',
    '..oiooxdo.......',
    '...oirdo........',
    '....oiio........',
    '...ohooio.......',
    '..ohho.oo.......',
    '.ohho...........',
    '.oco............',
    '..o.............',
  ];
  const pal = { o: hex('#141216'), l: hex('#e8e4dc'), w: hex('#ffffff'), s: hex('#b4b0aa'), d: hex('#6c6872'),
    x: hex('#8a8690'), i: hex('#7a7684'), r: hex('#c8a24a'), h: hex('#4a3428'), c: hex('#9a7a3a') };
  const c = canvas(16, 16);
  rows.forEach((row, y) => [...row].forEach((ch, x) => { if (pal[ch]) put(c, x, y, pal[ch]); }));
  encode(out('icono_hoja_gemela.png'), c);
})();
console.log('osario: osario.png, candelabro.png, pozo_deseos.png, encapuchada.png, icono_hoja_gemela.png');
