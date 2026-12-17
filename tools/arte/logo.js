// Logo del juego (R3.10a): "LOS DIEZ SELLOS" / "THE TEN SEALS" en letras de piedra gastada con ribete de oro viejo,
// dentro de una ronda de diez sellos de piedra tallados, cada uno con su marca. Nada en el medio de la ronda: los
// sellos son diez y nada sugiere otro. Arte propio, pixel art a 1× (la pantalla es de 640×360).
//  - assets/propio/logo_es.png y logo_en.png: el logo (carga, título y fin del prólogo).
//  - web/logo_es.png y web/logo_en.png: copia del logo para la página de carga (la escala sin suavizar).
//  - assets/propio/titulo_botones.png: piezas de 9 cortes de los botones del título (cuero con ribete de oro viejo
//    y remaches de piedra), normal, apretado y principal.
// Los nombres salen de i18n/textos.csv (GAME_NAME), el único lugar donde está el nombre del juego.
// Uso: node tools/arte/logo.js
const fs = require('fs');
const path = require('path');
const { encode, canvas } = require('./png.js');
const ROOT = path.resolve(__dirname, '../..');

const hex = (h, a = 255) => [parseInt(h.slice(1, 3), 16), parseInt(h.slice(3, 5), 16), parseInt(h.slice(5, 7), 16), a];
const put = (c, x, y, col) => { x = Math.round(x); y = Math.round(y); if (x >= 0 && y >= 0 && x < c.w && y < c.h) c.px.set(col, (y * c.w + x) * 4); };
const alpha = (c, x, y) => (x >= 0 && y >= 0 && x < c.w && y < c.h ? c.px[(y * c.w + x) * 4 + 3] : 0);
function rng(seed) { let s = seed >>> 0; return () => ((s = (s * 1664525 + 1013904223) >>> 0) / 4294967296); }

// --- El nombre, del CSV ---
function csvRows(text) {
  const rows = []; let row = [], cell = '', q = false;
  for (let i = 0; i < text.length; i++) {
    const ch = text[i];
    if (q) { if (ch === '"' && text[i + 1] === '"') { cell += '"'; i++; } else if (ch === '"') q = false; else cell += ch; }
    else if (ch === '"') q = true;
    else if (ch === ',') { row.push(cell); cell = ''; }
    else if (ch === '\n') { row.push(cell.replace(/\r$/, '')); rows.push(row); row = []; cell = ''; }
    else cell += ch;
  }
  if (cell || row.length) { row.push(cell); rows.push(row); }
  return rows;
}
const rows = csvRows(fs.readFileSync(path.join(ROOT, 'i18n/textos.csv'), 'utf8'));
const head = rows[0];
const nameRow = rows.find((r) => r[0] === 'GAME_NAME');
if (!nameRow) { console.error('Falta GAME_NAME en i18n/textos.csv'); process.exit(1); }
const NAMES = { es: nameRow[head.indexOf('es')], en: nameRow[head.indexOf('en')] };

// --- Paleta (biblia de arte: contorno oscuro, tres tonos por material, luz arriba a la izquierda) ---
const INK = hex('#140b0e');
const STONE = [hex('#3e3a40'), hex('#5c5660'), hex('#7d7680'), hex('#a39ba2'), hex('#c9c0c1')];
const CRACK = hex('#2a2529');
const GOLD = [hex('#4a3214'), hex('#7a5622'), hex('#a8803a'), hex('#cfa955'), hex('#ead08a')];

// --- Letras: esqueleto de 5×7 (la I, de 3), cada celda de 4×4 px ---
const GLYPHS = {
  A: ['.###.', '#...#', '#...#', '#####', '#...#', '#...#', '#...#'],
  D: ['####.', '#...#', '#...#', '#...#', '#...#', '#...#', '####.'],
  E: ['#####', '#....', '#....', '####.', '#....', '#....', '#####'],
  H: ['#...#', '#...#', '#...#', '#####', '#...#', '#...#', '#...#'],
  I: ['###', '.#.', '.#.', '.#.', '.#.', '.#.', '###'],
  L: ['#....', '#....', '#....', '#....', '#....', '#....', '#####'],
  N: ['#...#', '##..#', '##..#', '#.#.#', '#..##', '#..##', '#...#'],
  O: ['.###.', '#...#', '#...#', '#...#', '#...#', '#...#', '.###.'],
  S: ['.####', '#....', '#....', '.###.', '....#', '....#', '####.'],
  T: ['#####', '..#..', '..#..', '..#..', '..#..', '..#..', '..#..'],
  Z: ['#####', '....#', '...#.', '..#..', '.#...', '#....', '#####'],
};
const CELL = 4;
const GAP = 10; // entre letras (las letras llevan 3 px de ribete por lado)
const SPACE = 14;
const RIM = 3;

// Máscara de una línea de texto (1 = piedra). Las esquinas de afuera de cada celda se gastan (redondeadas).
function textMask(text) {
  const chars = [...text.toUpperCase()];
  let w = 0;
  for (const ch of chars) w += ch === ' ' ? SPACE : GLYPHS[ch][0].length * CELL + GAP;
  w -= GAP;
  const h = 7 * CELL;
  const m = { w, h, v: new Uint8Array(w * h) };
  let x0 = 0;
  for (const ch of chars) {
    if (ch === ' ') { x0 += SPACE; continue; }
    const g = GLYPHS[ch];
    if (!g) throw new Error('Letra sin dibujo: ' + ch);
    const gw = g[0].length;
    const on = (cx, cy) => cx >= 0 && cy >= 0 && cx < gw && cy < 7 && g[cy][cx] === '#';
    for (let cy = 0; cy < 7; cy++) for (let cx = 0; cx < gw; cx++) {
      if (!on(cx, cy)) continue;
      for (let py = 0; py < CELL; py++) for (let px = 0; px < CELL; px++) {
        // Esquina de afuera: la celda no tiene vecina ni arriba/abajo ni al costado de ese lado.
        const top = py === 0 && !on(cx, cy - 1), bottom = py === CELL - 1 && !on(cx, cy + 1);
        const left = px === 0 && !on(cx - 1, cy), right = px === CELL - 1 && !on(cx + 1, cy);
        if ((top || bottom) && (left || right)) continue;
        m.v[(cy * CELL + py) * w + x0 + cx * CELL + px] = 1;
      }
    }
    x0 += gw * CELL + GAP;
  }
  return m;
}

// Pinta una máscara de piedra con ribete de oro en `c`, en (ox, oy).
function paintStoneText(c, m, ox, oy, seed) {
  const r = rng(seed);
  const at = (x, y) => (x >= 0 && y >= 0 && x < m.w && y < m.h ? m.v[y * m.w + x] : 0);
  // Desgaste: algunos píxeles del borde se pierden.
  const v = m.v.slice();
  for (let y = 0; y < m.h; y++) for (let x = 0; x < m.w; x++) {
    if (!at(x, y)) continue;
    const edge = !at(x - 1, y) || !at(x + 1, y) || !at(x, y - 1) || !at(x, y + 1);
    if (edge && r() < 0.07) v[y * m.w + x] = 0;
  }
  const on = (x, y) => (x >= 0 && y >= 0 && x < m.w && y < m.h ? v[y * m.w + x] : 0);
  // Distancia (en anillos) a la piedra, para el ribete.
  const dist = (x, y, k) => { for (let dy = -k; dy <= k; dy++) for (let dx = -k; dx <= k; dx++) if (Math.abs(dx) + Math.abs(dy) <= k + (k > 1 ? 1 : 0) && on(x + dx, y + dy)) return true; return false; };
  for (let y = -RIM - 1; y < m.h + RIM + 2; y++) for (let x = -RIM - 1; x < m.w + RIM + 2; x++) {
    const X = ox + x, Y = oy + y;
    if (on(x, y)) continue;
    if (dist(x, y, 1)) put(c, X, Y, INK);
    else if (dist(x, y, 2)) {
      // Oro viejo: claro arriba, oscuro abajo; gastado a manchas.
      const tone = y < m.h * 0.35 ? 3 : y < m.h * 0.7 ? 2 : 1;
      const worn = r() < 0.05;
      put(c, X, Y, worn ? GOLD[Math.max(0, tone - 2)] : GOLD[tone + (r() < 0.15 && tone < 4 ? 1 : 0)]);
    } else if (dist(x, y, 3)) put(c, X, Y, INK);
  }
  // Piedra: degradé de arriba abajo, bisel (luz arriba a la izquierda), motas y grietas.
  for (let y = 0; y < m.h; y++) for (let x = 0; x < m.w; x++) {
    if (!on(x, y)) continue;
    let tone = y < m.h * 0.3 ? 3 : y < m.h * 0.75 ? 2 : 1;
    if (!on(x, y - 1) || !on(x - 1, y)) tone = Math.min(4, tone + 1);
    else if (!on(x, y + 1) || !on(x + 1, y)) tone = Math.max(0, tone - 1);
    const n = r();
    if (n < 0.04) tone = Math.max(0, tone - 1);
    else if (n > 0.96) tone = Math.min(4, tone + 1);
    put(c, ox + x, oy + y, STONE[tone]);
  }
  // Grietas: trazos cortos que bajan en diagonal.
  for (let k = 0; k < Math.floor(m.w / 40); k++) {
    let x = Math.floor(r() * m.w), y = Math.floor(r() * m.h);
    for (let s = 0; s < 4 + Math.floor(r() * 4); s++) {
      if (on(x, y) && on(x + 1, y) && on(x - 1, y)) put(c, ox + x, oy + y, CRACK);
      y += 1; x += r() < 0.5 ? 0 : (r() < 0.5 ? -1 : 1);
    }
  }
}

// --- Sellos: disco de piedra con ribete de oro viejo y una marca tallada (9×9) ---
const MARKS = [
  // escudo
  ['.#######.', '.#.....#.', '.#..#..#.', '.#.###.#.', '.#..#..#.', '.#.....#.', '..#...#..', '...#.#...', '....#....'],
  // brote
  ['....#....', '...###...', '..#.#.#..', '.#..#..#.', '....#....', '.##.#.##.', '...##....', '....#....', '...###...'],
  // martillo
  ['.#######.', '.#######.', '.##...##.', '....#....', '....#....', '....#....', '....#....', '...###...', '...###...'],
  // ola
  ['.........', '..##.....', '.#..#....', '#....#..#', '......##.', '..##.....', '.#..#....', '#....#..#', '......##.'],
  // pluma
  ['.......##', '......#.#', '.....#..#', '....#..#.', '...#..#..', '..#..#...', '..##.....', '.#.......', '#........'],
  // gota
  ['....#....', '...#.#...', '...#.#...', '..#...#..', '.#.....#.', '.#.....#.', '.#.....#.', '..#...#..', '...###...'],
  // prisma
  ['....#....', '...#.#...', '..#...#..', '.#.....#.', '#########', '.#.....#.', '..#...#..', '...#.#...', '....#....'],
  // espada
  ['....#....', '...#.#...', '...#.#...', '...#.#...', '...#.#...', '.#######.', '....#....', '...#.#...', '....#....'],
  // llama
  ['....#....', '...#.....', '...#..#..', '..#..#.#.', '.#..#..#.', '.#.#...#.', '.#.....#.', '..#...#..', '...###...'],
  // estrella
  ['....#....', '....#....', '...#.#...', '####.####', '.#.....#.', '..#...#..', '.#..#..#.', '.#.#.#.#.', '##.....##'],
];
const SEAL_R = 12;

function paintSeal(c, cx, cy, mark, seed) {
  const r = rng(seed);
  const R = SEAL_R;
  for (let y = -R - 1; y <= R + 1; y++) for (let x = -R - 1; x <= R + 1; x++) {
    const d = Math.hypot(x, y * 1.0);
    const X = cx + x, Y = cy + y;
    if (d > R + 0.5) continue;
    if (d > R - 0.5) { put(c, X, Y, INK); continue; }
    if (d > R - 2.3) {
      // Canto de la piedra: claro arriba a la izquierda, oscuro abajo a la derecha; mellado.
      const lit = -x - y;
      put(c, X, Y, r() < 0.1 ? STONE[0] : STONE[lit > 6 ? 3 : lit > -6 ? 2 : 1]);
      continue;
    }
    if (d > R - 3.2) { put(c, X, Y, STONE[0]); continue; }
    // Cara de piedra: abombada (luz arriba a la izquierda) con motas.
    const lit = (-x - y) / R;
    let tone = lit > 0.55 ? 4 : lit > 0.1 ? 3 : lit > -0.45 ? 2 : 1;
    const n = r();
    if (n < 0.1) tone = Math.max(0, tone - 1);
    else if (n > 0.94) tone = Math.min(4, tone + 1);
    put(c, X, Y, STONE[tone]);
  }
  // Marca tallada con oro viejo adentro: sombra arriba a la izquierda del surco (hundida en la piedra).
  const on = (mx, my) => mx >= 0 && my >= 0 && mx < 9 && my < 9 && mark[my][mx] === '#';
  for (let my = 0; my < 9; my++) for (let mx = 0; mx < 9; mx++) {
    if (!on(mx, my)) continue;
    const X = cx - 4 + mx, Y = cy - 4 + my;
    if (!on(mx, my - 1)) put(c, X, Y - 1, hex('#1d1719'));
    if (!on(mx - 1, my)) put(c, X - 1, Y, hex('#1d1719'));
  }
  for (let my = 0; my < 9; my++) for (let mx = 0; mx < 9; mx++) {
    if (!on(mx, my)) continue;
    put(c, cx - 4 + mx, cy - 4 + my, GOLD[r() < 0.2 ? 2 : my < 4 ? 4 : 3]);
  }
  // Una grieta chica en el borde.
  const a = r() * Math.PI * 2;
  for (let k = 0; k < 3; k++) put(c, cx + Math.cos(a) * (R - 3.5 - k), cy + Math.sin(a) * (R - 3.5 - k), CRACK);
}

// --- La ronda: surco en elipse que une los sellos ---
// Punto de la ronda en el ángulo `deg`: una superelipse (exponente 3), más cuadrada que una elipse.
function ringPoint(deg, rx, ry) {
  const t = (deg * Math.PI) / 180, e = 2 / 3;
  const cs = Math.cos(t), sn = Math.sin(t);
  return [Math.sign(cs) * Math.pow(Math.abs(cs), e) * rx, Math.sign(sn) * Math.pow(Math.abs(sn), e) * ry];
}

function paintRing(c, cx, cy, rx, ry) {
  const steps = Math.ceil(2 * Math.PI * Math.max(rx, ry) * 3);
  for (let i = 0; i < steps; i++) {
    const [dx, dy] = ringPoint((i / steps) * 360, rx, ry);
    const x = cx + dx, y = cy + dy;
    put(c, x, y, GOLD[y < cy ? 2 : 1]);
    put(c, x, y + 1, INK);
  }
}

function logo(lang) {
  const words = NAMES[lang].toUpperCase().split(' ');
  // Dos renglones: el primero con todo menos la última palabra.
  const lines = [words.slice(0, -1).join(' '), words[words.length - 1]];
  const masks = lines.map(textMask);
  const textW = Math.max(...masks.map((m) => m.w)) + RIM * 2;
  const lineGap = 8;
  const textH = masks[0].h + masks[1].h + lineGap + RIM * 2;
  const rx = Math.round(textW / 2 + SEAL_R + 12);
  const ry = Math.round(textH / 2 + SEAL_R + 8);
  const W = rx * 2 + SEAL_R * 2 + 6, H = ry * 2 + SEAL_R * 2 + 6;
  const c = canvas(W, H);
  const cx = Math.floor(W / 2), cy = Math.floor(H / 2);
  paintRing(c, cx, cy, rx, ry);
  for (let k = 0; k < 10; k++) {
    // Arriba al medio el primero y de ahí en ronda; ninguno en el horizontal (ahí van las letras).
    const [x, y] = ringPoint(-90 + k * 36, rx, ry);
    paintSeal(c, Math.round(cx + x), Math.round(cy + y), MARKS[k], 100 + k);
  }
  let y = cy - Math.floor(textH / 2) + RIM;
  masks.forEach((m, i) => {
    paintStoneText(c, m, cx - Math.floor(m.w / 2), y, 7 + i * 31 + (lang === 'en' ? 5 : 0));
    y += m.h + lineGap;
  });
  return withShadow(c);
}

// Sombra de 2 px abajo a la derecha, oscura y medio transparente (separa el logo de la ilustración de atrás).
function withShadow(c) {
  const out = canvas(c.w + 2, c.h + 2);
  for (let y = 0; y < c.h; y++) for (let x = 0; x < c.w; x++) if (alpha(c, x, y)) put(out, x + 2, y + 2, [10, 6, 10, 150]);
  for (let y = 0; y < c.h; y++) for (let x = 0; x < c.w; x++) if (alpha(c, x, y)) out.px.set(c.px.subarray((y * c.w + x) * 4, (y * c.w + x) * 4 + 4), (y * out.w + x) * 4);
  return out;
}

// --- Botones del título: 9 cortes de 24×24 (borde 8): cuero ciruela, ribete de oro viejo y un remache de piedra en
// cada esquina. Normal, apretado (más oscuro, sin el brillo de arriba) y principal (ribete más claro). ---
function buttons() {
  const c = canvas(72, 24);
  const L = [hex('#1b1320'), hex('#241a2a'), hex('#2d2134'), hex('#382a40')];
  const draw = (ox, kind) => {
    const r = rng(11 + ox);
    for (let y = 0; y < 24; y++) for (let x = 0; x < 24; x++) {
      const dx = Math.min(x, 23 - x), dy = Math.min(y, 23 - y), d = Math.min(dx, dy);
      if ((dx === 0 && dy <= 1) || (dy === 0 && dx <= 1)) continue;
      const lit = d === dy ? y < 12 : x < 12;
      let col;
      if (d === 0) col = INK;
      else if (d <= 2) {
        const g = kind === 'oro' ? (lit ? 4 : 2) : kind === 'abajo' ? (lit ? 1 : 2) : (lit ? 3 : 1);
        col = GOLD[d === 2 ? Math.max(0, g - 1) : g];
      } else if (d === 3) col = INK;
      else {
        const top = kind !== 'abajo' && y === 4;
        const v = r();
        col = top ? L[3] : kind === 'abajo' ? L[v < 0.15 ? 0 : 1] : L[v < 0.1 ? 1 : v > 0.94 ? 3 : 2];
      }
      put(c, ox + x, y, col);
    }
    // Remaches de piedra en las esquinas (dentro del borde de 8: no se repiten al estirar).
    for (const [rx, ry] of [[5, 5], [18, 5], [5, 18], [18, 18]]) {
      put(c, ox + rx, ry, STONE[3]); put(c, ox + rx + 1, ry, STONE[2]);
      put(c, ox + rx, ry + 1, STONE[2]); put(c, ox + rx + 1, ry + 1, STONE[1]);
    }
  };
  draw(0, 'normal');
  draw(24, 'abajo');
  draw(48, 'oro');
  return c;
}

const write = (rel, img) => { const f = path.join(ROOT, rel); fs.mkdirSync(path.dirname(f), { recursive: true }); encode(f, img); console.log(rel, img.w + '×' + img.h); };
for (const lang of ['es', 'en']) {
  const big = logo(lang);
  write(`assets/propio/logo_${lang}.png`, big);
  write(`web/logo_${lang}.png`, big);
}
write('assets/propio/titulo_botones.png', buttons());
