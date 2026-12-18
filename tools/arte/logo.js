// Logo del juego (R3.10a; rehecho en R3.11a): "LOS DIEZ SELLOS" / "THE TEN SEALS" en letras de piedra cálida con
// contorno oscuro, canto y sombra (se leen sobre el cielo claro del título). Tres variantes:
//  A (la del juego): debajo, una fila chica de los diez sellos tallados en un dintel de piedra. Sin óvalo.
//  B: lo mismo, sobre una placa de piedra rota.
//  C: solo las letras, con un sello grande y tenue detrás (el sol de los Diez: diez rayos y diez muescas).
// Nada sugiere un undécimo: diez sellos en fila, sin huecos, sin otro disco ni marca suelta.
// El sello es el de tools/arte/sello.js, el mismo dibujo del ícono (tools/arte/icono.js).
// Arte propio, pixel art a 1× (la pantalla es de 640×360).
//  - assets/propio/logo_es.png y logo_en.png: la variante del juego (carga, título y fin del prólogo).
//  - web/logo_es.png y web/logo_en.png: copia del logo para la página de carga (la escala sin suavizar).
//  - assets/propio/titulo_botones.png: piezas de 9 cortes de los botones del título (cuero con ribete de oro viejo
//    y remaches de piedra), normal, apretado y principal.
//  - con --variantes: las tres en docs/capturas-r3/r3-11/a/logos/logo_<a|b|c>_<idioma>.png, para compararlas
//    sobre el fondo del título (tools/capturas_r3_11.gd -- a).
// Los nombres salen de i18n/textos.csv (GAME_NAME), el único lugar donde está el nombre del juego.
// Uso: node tools/arte/logo.js [--variantes]
const fs = require('fs');
const path = require('path');
const { encode, canvas } = require('./png.js');
const { hex, rng, INK, WARM, WARM_CRACK, GOLD, CARVE, ORDER, paintSeal } = require('./sello.js');
const ROOT = path.resolve(__dirname, '../..');
// La variante que va en el juego.
const VARIANT = 'a';

const put = (c, x, y, col) => { x = Math.round(x); y = Math.round(y); if (x >= 0 && y >= 0 && x < c.w && y < c.h) c.px.set(col, (y * c.w + x) * 4); };
const alpha = (c, x, y) => (x >= 0 && y >= 0 && x < c.w && y < c.h ? c.px[(y * c.w + x) * 4 + 3] : 0);
const opaque = (c, x, y) => alpha(c, x, y) >= 128;
// Piedra gris de los remaches de los botones.
const STONE = [hex('#3e3a40'), hex('#5c5660'), hex('#7d7680'), hex('#a39ba2'), hex('#c9c0c1')];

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

// --- Capas: pegar con transparencia, contorno y sombra ---
function blit(dst, src, ox, oy, k = 1) {
  for (let y = 0; y < src.h; y++) for (let x = 0; x < src.w; x++) {
    const i = (y * src.w + x) * 4;
    const a = (src.px[i + 3] / 255) * k;
    const X = ox + x, Y = oy + y;
    if (a <= 0 || X < 0 || Y < 0 || X >= dst.w || Y >= dst.h) continue;
    const j = (Y * dst.w + X) * 4;
    const da = dst.px[j + 3] / 255, oa = a + da * (1 - a);
    for (let ch = 0; ch < 3; ch++) dst.px[j + ch] = Math.round((src.px[i + ch] * a + dst.px[j + ch] * da * (1 - a)) / oa);
    dst.px[j + 3] = Math.round(oa * 255);
  }
}

// Contorno oscuro de k px alrededor de lo opaco (esquinas apenas redondeadas).
function outlined(src, k) {
  const out = canvas(src.w + 2 * k, src.h + 2 * k);
  for (let y = 0; y < out.h; y++) for (let x = 0; x < out.w; x++) {
    const sx = x - k, sy = y - k;
    if (opaque(src, sx, sy)) { const i = (sy * src.w + sx) * 4; out.px.set(src.px.subarray(i, i + 4), (y * out.w + x) * 4); continue; }
    let near = false;
    for (let dy = -k; dy <= k && !near; dy++) for (let dx = -k; dx <= k; dx++) {
      if (Math.abs(dx) + Math.abs(dy) <= k + (k > 1 ? 1 : 0) && opaque(src, sx + dx, sy + dy)) { near = true; break; }
    }
    if (near) put(out, x, y, INK);
  }
  return out;
}

// Sombra dura abajo a la derecha, oscura y medio transparente (separa el logo de la ilustración de atrás).
function withShadow(c, dx = 2, dy = 3) {
  const out = canvas(c.w + dx, c.h + dy);
  for (let y = 0; y < c.h; y++) for (let x = 0; x < c.w; x++) if (opaque(c, x, y)) put(out, x + dx, y + dy, [10, 6, 10, 160]);
  blit(out, c, 0, 0);
  return out;
}

// --- Letras de piedra cálida: cara con bisel (luz arriba a la izquierda), canto de DEPTH px abajo y grietas ---
const DEEP = [hex('#2e1f17'), hex('#4a3122')];
const DEPTH = 3;
function paintWarmText(c, m, ox, oy, seed) {
  const r = rng(seed);
  const at = (x, y) => (x >= 0 && y >= 0 && x < m.w && y < m.h ? m.v[y * m.w + x] : 0);
  const v = m.v.slice();
  for (let y = 0; y < m.h; y++) for (let x = 0; x < m.w; x++) {
    if (!at(x, y)) continue;
    const edge = !at(x - 1, y) || !at(x + 1, y) || !at(x, y - 1) || !at(x, y + 1);
    if (edge && r() < 0.05) v[y * m.w + x] = 0;
  }
  const on = (x, y) => (x >= 0 && y >= 0 && x < m.w && y < m.h ? v[y * m.w + x] : 0);
  for (let y = 0; y < m.h; y++) for (let x = 0; x < m.w; x++) {
    if (!on(x, y)) continue;
    for (let d = 1; d <= DEPTH; d++) if (!on(x, y + d)) put(c, ox + x, oy + y + d, DEEP[d === 1 ? 1 : 0]);
  }
  for (let y = 0; y < m.h; y++) for (let x = 0; x < m.w; x++) {
    if (!on(x, y)) continue;
    let tone = y < m.h * 0.45 ? 3 : y < m.h * 0.8 ? 2 : 1;
    if (!on(x, y - 1) || !on(x - 1, y)) tone = Math.min(4, tone + 1);
    else if (!on(x, y + 1) || !on(x + 1, y)) tone = Math.max(0, tone - 1);
    const n = r();
    if (n < 0.05) tone = Math.max(0, tone - 1);
    else if (n > 0.96) tone = Math.min(4, tone + 1);
    put(c, ox + x, oy + y, WARM[tone]);
  }
  for (let k = 0; k < Math.floor(m.w / 40); k++) {
    let x = Math.floor(r() * m.w), y = Math.floor(r() * m.h);
    for (let s = 0; s < 4 + Math.floor(r() * 4); s++) {
      if (on(x, y) && on(x + 1, y) && on(x - 1, y)) put(c, ox + x, oy + y, WARM_CRACK);
      y += 1; x += r() < 0.5 ? 0 : (r() < 0.5 ? -1 : 1);
    }
  }
}

// El nombre en dos renglones (el primero, todo menos la última palabra), con contorno oscuro de 2 px.
function lettersLayer(lang) {
  const words = NAMES[lang].toUpperCase().split(' ');
  const masks = [words.slice(0, -1).join(' '), words[words.length - 1]].map(textMask);
  const gap = 10;
  const w = Math.max(...masks.map((m) => m.w));
  const c = canvas(w, masks[0].h + gap + masks[1].h + DEPTH);
  let y = 0;
  masks.forEach((m, i) => {
    paintWarmText(c, m, Math.floor((w - m.w) / 2), y, 7 + i * 31 + (lang === 'en' ? 5 : 0));
    y += m.h + gap;
  });
  return outlined(c, 2);
}

// --- La fila de los diez sellos (el de sello.js, radio 9), en el orden de los jefes ---
const SEAL_R = 9;
const SEAL_STEP = 23;
const ROW_W = 9 * SEAL_STEP + 2 * SEAL_R + 1;
function sealRow(c, x0, cy) {
  ORDER.forEach((mark, k) => paintSeal((x, y, col) => put(c, x, y, col), x0 + SEAL_R + k * SEAL_STEP, cy, SEAL_R, mark, 100 + k));
}

// A: dintel de piedra (más oscura que las letras, para que los sellos resalten) con un surco arriba y abajo.
const LINTEL = [hex('#2f2420'), hex('#46362e'), hex('#5f4b3e'), hex('#7a6250'), hex('#957a64')];
function lintelLayer(seed) {
  const r = rng(seed);
  const W = ROW_W + 18, H = 2 * SEAL_R + 1 + 8;
  const c = canvas(W, H);
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
    if (Math.min(x, W - 1 - x) + Math.min(y, H - 1 - y) < 2) continue; // esquinas gastadas
    let tone = y < 2 ? 4 : y >= H - 2 ? 0 : y < H * 0.5 ? 2 : 1;
    if (x === 0 && tone > 0) tone = 3;
    if (x === W - 1) tone = 0;
    if (y === 2 || y === H - 3) tone = 0; // surcos tallados
    if (y === 3 && x > 2 && x < W - 3) tone = 3; // luz del borde del surco de arriba
    const n = r();
    if (tone > 0 && tone < 4 && n < 0.07) tone -= 1;
    else if (tone > 0 && tone < 4 && n > 0.95) tone += 1;
    put(c, x, y, LINTEL[tone]);
  }
  // Muescas en las puntas y alguna grieta corta entre sellos.
  for (const x of [4, W - 5]) for (let y = 5; y < H - 5; y++) put(c, x, y, LINTEL[0]);
  for (let k = 0; k < 3; k++) {
    let x = Math.floor(W * (0.2 + 0.3 * k + r() * 0.1)), y = 3;
    for (let s = 0; s < 5; s++) { put(c, x, y, LINTEL[0]); y += 1; x += r() < 0.6 ? 0 : 1; }
  }
  sealRow(c, Math.floor((W - ROW_W) / 2), Math.floor(H / 2));
  return outlined(c, 1);
}

function variantA(lang) {
  const L = lettersLayer(lang), B = lintelLayer(41);
  const gap = 3;
  const W = Math.max(L.w, B.w);
  const c = canvas(W, L.h + gap + B.h);
  blit(c, B, Math.floor((W - B.w) / 2), L.h + gap);
  blit(c, L, Math.floor((W - L.w) / 2), 0);
  return withShadow(c);
}

// B: placa de piedra rota (bordes mellados, la esquina de arriba a la derecha partida y una rajadura que baja).
const PLAQUE = [hex('#211a1d'), hex('#302628'), hex('#413534'), hex('#554744'), hex('#6c5a55'), hex('#8a7469')];
function plaqueLayer(W, H, seed) {
  const r = rng(seed);
  const walk = (n) => { const a = []; let t = 1; for (let i = 0; i < n; i++) { if (r() < 0.3) t = Math.max(0, Math.min(3, t + (r() < 0.5 ? -1 : 1))); a.push(t); } return a; };
  const top = walk(W), bot = walk(W), left = walk(H), right = walk(H);
  // La rotura de arriba a la derecha: una línea quebrada en escalones (de la punta de arriba al canto derecho).
  const BREAK_H = 36;
  const cutX = [];
  let jig = 0;
  for (let y = 0; y < BREAK_H; y++) {
    if (r() < 0.35) jig = Math.max(-2, Math.min(2, jig + (r() < 0.5 ? -1 : 1)));
    cutX.push(W - 46 + Math.round(y * 1.3) + jig);
  }
  const cut = (x, y) => (y < BREAK_H && x > cutX[y]) || x + (H - 1 - y) < 10;
  const mask = new Uint8Array(W * H);
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
    mask[y * W + x] = x >= left[y] && x < W - right[y] && y >= top[x] && y < H - bot[x] && !cut(x, y) ? 1 : 0;
  }
  const on = (x, y) => x >= 0 && y >= 0 && x < W && y < H && mask[y * W + x] === 1;
  const c = canvas(W, H);
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
    if (!on(x, y)) continue;
    // Degradé de arriba abajo, tramado en los cambios (sin bandas).
    const f = y / H + ((x + y) & 1 ? 0.035 : -0.035);
    let tone = f < 0.35 ? 3 : f < 0.75 ? 2 : 1;
    // La cara partida es piedra fresca, más clara; los bordes, con bisel.
    const broken = y < BREAK_H && x > cutX[y] - 3;
    if (broken) tone = x > cutX[y] - 1 ? 5 : 4;
    else if (!on(x, y - 1) || !on(x - 1, y)) tone = 4;
    else if (!on(x, y + 1) || !on(x + 1, y)) tone = 0;
    const n = r();
    if (tone > 0 && tone < 4 && n < 0.08) tone -= 1;
    else if (tone > 0 && tone < 4 && n > 0.95) tone += 1;
    put(c, x, y, PLAQUE[tone]);
  }
  // La rajadura: sale de la rotura y baja hacia la izquierda, con su labio claro abajo.
  let x = cutX[14] - 3, y = 14;
  for (let s = 0; s < 40; s++) {
    if (on(x, y) && on(x, y + 1)) { put(c, x, y, PLAQUE[0]); put(c, x, y + 1, PLAQUE[3]); }
    x -= 1; if (r() < 0.4) y += 1;
  }
  return outlined(c, 1);
}

function variantB(lang) {
  const L = lettersLayer(lang);
  const pad = 9;
  const W = Math.max(L.w, ROW_W + 10) + pad * 2;
  const rowTop = pad + L.h + 4;
  const H = rowTop + 2 * SEAL_R + 1 + pad;
  const P = plaqueLayer(W, H, 77);
  const c = canvas(P.w, P.h);
  blit(c, P, 0, 0);
  // Surco que separa las letras de la fila de sellos (con su luz abajo).
  for (let x = pad; x < c.w - pad; x++) { put(c, x, rowTop - 2, PLAQUE[0]); put(c, x, rowTop - 1, PLAQUE[3]); }
  blit(c, L, Math.floor((c.w - L.w) / 2), pad);
  sealRow(c, Math.floor((c.w - ROW_W) / 2), rowTop + SEAL_R + 1);
  return withShadow(c);
}

// C: solo las letras, con el sol de los Diez detrás: un sello grande y tenue con diez rayos y diez muescas.
function bigSealLayer(R) {
  const c = canvas(2 * R + 3, 2 * R + 3);
  const cx = R + 1, cy = R + 1;
  for (let y = -R - 1; y <= R + 1; y++) for (let x = -R - 1; x <= R + 1; x++) {
    const d = Math.hypot(x, y);
    if (d > R + 0.6) continue;
    const lit = (-x - y) / R;
    let col;
    if (d > R - 0.6) col = INK;
    else if (d > R - 5) col = WARM[lit > 0.3 ? 4 : lit > -0.3 ? 3 : 1];
    else if (d > R - 6.2) col = WARM[0];
    else if (Math.abs(d - 15) < 0.7) col = GOLD[2];
    else if (Math.abs(d - 16.3) < 0.7) col = CARVE;
    else col = WARM[lit > 0.4 ? 3 : lit > -0.4 ? 2 : 1];
    put(c, cx + x, cy + y, col);
  }
  for (let k = 0; k < 10; k++) {
    const a = -Math.PI / 2 + (k * Math.PI * 2) / 10;
    const ux = Math.cos(a), uy = Math.sin(a);
    for (let t = 18; t < R - 8; t += 0.5) {
      put(c, cx + ux * t + 1, cy + uy * t, CARVE);
      put(c, cx + ux * t, cy + uy * t, GOLD[t < R * 0.5 ? 3 : 2]);
    }
    // Muesca en el canto, en la punta del rayo.
    for (let t = R - 4.5; t < R - 1; t += 0.5) put(c, cx + ux * t, cy + uy * t, GOLD[1]);
  }
  return c;
}

function variantC(lang) {
  const L = lettersLayer(lang);
  const R = 62;
  const S = bigSealLayer(R);
  const W = Math.max(L.w, S.w), H = Math.max(L.h, S.h);
  const c = canvas(W, H);
  blit(c, S, Math.floor((W - S.w) / 2), Math.floor((H - S.h) / 2), 0.5);
  blit(c, L, Math.floor((W - L.w) / 2), Math.floor((H - L.h) / 2));
  return withShadow(c);
}

const VARIANTS = { a: variantA, b: variantB, c: variantC };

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
  const big = VARIANTS[VARIANT](lang);
  write(`assets/propio/logo_${lang}.png`, big);
  write(`web/logo_${lang}.png`, big);
}
if (process.argv.includes('--variantes')) {
  for (const v of Object.keys(VARIANTS)) for (const lang of ['es', 'en']) write(`docs/capturas-r3/r3-11/a/logos/logo_${v}_${lang}.png`, VARIANTS[v](lang));
}
write('assets/propio/titulo_botones.png', buttons());
