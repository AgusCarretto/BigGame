// Baba dibujada por código, en estilo LPC: cuadros de 32×32, contorno selectivo (oscuro abajo, más claro del
// lado de la luz), rampa de tonos con luz desde arriba a la izquierda, panza translúcida, burbujas, brillo, ojos
// con reflejo, sin suavizado, y sombra en el piso que se achica al saltar. Siempre sale igual.
//   node tools/arte/baba.js [salida.png] [comparacion.png]
// Hoja (filas):
//   0-3  quieta (respira y parpadea en el último cuadro), 4 cuadros, mirando arriba / izquierda / abajo / derecha
//   4-7  salto, 7 cuadros: se agacha, despega estirada, sube, arriba, cae, aplaste al caer, se recupera
//   8    muerte, 6 cuadros (solo de frente): aplaste, se desparrama, salpica, charco, charco que se seca
// Con un segundo argumento arma además una lámina para comparar con el esqueleto y el murciélago (x3).
// Con --reina dibuja la Baba Reina (élite del piso 2): la misma hoja dibujada al doble (cuadros de 64×64, no
// escalada), verde azulado, con corona de oro en la punta.
//   node tools/arte/baba.js assets/propio/baba_reina.png --reina
const fs = require('fs'), path = require('path');
const { decode, encode, canvas, blit } = require('./png.js');
const ROOT = path.resolve(__dirname, '../..');
const REINA = process.argv.includes('--reina');
const K = REINA ? 2 : 1; // escala del dibujo (no del píxel)
const S = 32 * K;

const hex = h => [1, 3, 5].map(i => parseInt(h.slice(i, i + 2), 16)).concat(255);
const C = {
  outlineDark: hex('#16301f'),
  outlineLight: hex('#2f5f3b'),
  tones: REINA ? [hex('#1d4a4a'), hex('#2a6e62'), hex('#3f9a7c'), hex('#66c296'), hex('#a6e8bf')]
    : [hex('#24583a'), hex('#357a45'), hex('#4fa052'), hex('#74c45e'), hex('#a8e27f')], // oscuro → claro
  gold: [hex('#6a4a12'), hex('#b8841e'), hex('#f0c040'), hex('#fff0a0')],
  gem: hex('#d8405a'),
  shine: hex('#effff0'),
  eye: hex('#0f1d16'),
  eyeShine: hex('#ffffff'),
  mouth: hex('#173523'),
  shadow: [8, 6, 16, 150],
};
const UP = 0, LEFT = 1, DOWN = 2, RIGHT = 3;

// Recorte del cuadro actual: nada se sale de su celda de 32×32.
let clip = null;
function put(c, x, y, col, alpha = 1) {
  if (x < 0 || y < 0 || x >= c.w || y >= c.h) return;
  if (clip && (x < clip[0] || y < clip[1] || x >= clip[0] + S || y >= clip[1] + S)) return;
  const i = (y * c.w + x) * 4, a = (col[3] / 255) * alpha;
  if (a <= 0) return;
  const da = c.px[i + 3] / 255, oa = a + da * (1 - a);
  for (let k = 0; k < 3; k++) c.px[i + k] = Math.round((col[k] * a + c.px[i + k] * da * (1 - a)) / Math.max(oa, 1e-6));
  c.px[i + 3] = Math.round(oa * 255);
}

function shadow(c, ox, oy, cx, baseY, w) {
  const rx = w / 2, ry = Math.max(2, w / 6);
  for (let y = Math.floor(baseY - ry); y <= baseY + ry; y++)
    for (let x = Math.floor(cx - rx); x <= cx + rx; x++)
      if (((x + 0.5 - cx) / rx) ** 2 + ((y + 0.5 - baseY) / ry) ** 2 <= 1) put(c, ox + x, oy + y, C.shadow);
}

// Contorno selectivo: más claro arriba a la izquierda (donde pega la luz), oscuro en el resto.
function outline(c, ox, oy, mask, alpha, cx, cy) {
  const done = new Set();
  for (const k of mask) {
    const [x, y] = k.split(',').map(Number);
    for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) {
      const nx = x + dx, ny = y + dy, n = nx + ',' + ny;
      if (mask.has(n) || done.has(n)) continue;
      done.add(n);
      const lit = (nx - cx) < 0 && (ny - cy) < -1;
      put(c, ox + nx, oy + ny, lit ? C.outlineLight : C.outlineDark, alpha);
    }
  }
}

// Cuerpo: cúpula con punta de gota arriba y base más plana.
function body(c, ox, oy, { cx, baseY, w, h, dir, alpha = 1, eyes = true, blink = false, tip = true }) {
  const rx = w / 2, ry = h / 2, cy = baseY - ry;
  const mask = new Set();
  const tipX = Math.round(cx - 1), tipTop = Math.round(cy - ry - 2);
  for (let y = Math.floor(cy - ry) - 3; y <= baseY + 1; y++)
    for (let x = Math.floor(cx - rx) - 1; x <= cx + rx + 1; x++) {
      const nx = (x + 0.5 - cx) / rx, ny = (y + 0.5 - cy) / ry;
      const p = ny < 0 ? 2.1 : 3.4;
      let ins = Math.abs(nx) ** p + Math.abs(ny) ** p <= 1;
      if (tip && h >= 12 && !ins && y >= tipTop && y < cy - ry + 1 && (x >= tipX && x < tipX + K || (x === tipX + K && y > tipTop))) ins = true;
      if (ins) mask.add(x + ',' + y);
    }
  for (const k of mask) {
    const [x, y] = k.split(',').map(Number);
    const nx = (x + 0.5 - cx) / rx, ny = (y + 0.5 - cy) / ry;
    let v = 0.55 - 0.45 * nx - 0.55 * ny - 0.3 * (Math.abs(nx) ** 2.2 + Math.abs(ny) ** 2.2);
    v += 0.28 * Math.max(0, 1 - Math.hypot(nx * 1.3, (ny - 0.35) * 1.8)); // panza translúcida, más clara
    if (ny > 0.7) v -= 0.55; // apoyo en el piso
    const t = v > 0.95 ? 4 : v > 0.62 ? 3 : v > 0.3 ? 2 : v > 0.0 ? 1 : 0;
    put(c, ox + x, oy + y, C.tones[t], alpha);
  }
  // Burbujas sueltas dentro (posiciones fijas respecto del cuerpo).
  for (const [bx, by] of [[0.45, 0.15], [0.25, 0.4], [0.55, -0.15]]) {
    const x = Math.round(cx + bx * rx), y = Math.round(cy + by * ry);
    if (mask.has(x + ',' + y) && h >= 10) put(c, ox + x, oy + y, C.tones[4], alpha * 0.9);
  }
  // Brillo grande arriba a la izquierda.
  const hx = Math.round(cx - rx * 0.5), hy = Math.round(cy - ry * 0.45);
  for (const [dx, dy] of [[0, 0], [1, 0], [0, 1], [1, -1]]) for (let a = 0; a < K; a++) for (let b = 0; b < K; b++) {
    const X = hx + dx * K + a, Y = hy + dy * K + b;
    if (mask.has(X + ',' + Y)) put(c, ox + X, oy + Y, C.shine, alpha);
  }
  if (mask.has(hx + 4 + ',' + (hy - 1))) put(c, ox + hx + 4, oy + hy - 1, C.shine, alpha * 0.7);
  // Cara: ojos de 2×3 con reflejo, y boquita de frente. De espaldas no se ve.
  if (eyes && dir !== UP && h >= 9) {
    const ey = Math.round(cy - ry * 0.05) - 1;
    const shift = (dir === LEFT ? -4 : dir === RIGHT ? 4 : 0) * K;
    const gap = (dir === DOWN ? 3 : 2) * K;
    const xs = [Math.round(cx + shift - gap - K), Math.round(cx + shift + gap - K)];
    for (const ex of xs) {
      if (blink) { for (let xx = 0; xx < 2 * K; xx++) for (let yy = 0; yy < K; yy++) put(c, ox + ex + xx, oy + ey + 2 * K + yy, C.eye, alpha); continue; }
      for (let yy = 0; yy < 3 * K; yy++) for (let xx = 0; xx < 2 * K; xx++) put(c, ox + ex + xx, oy + ey + yy, C.eye, alpha);
      for (let a = 0; a < K; a++) for (let b = 0; b < K; b++) put(c, ox + ex + a, oy + ey + b, C.eyeShine, alpha);
    }
    if (dir === DOWN) for (let xx = -K; xx < K; xx++) for (let yy = 0; yy < K; yy++) put(c, ox + Math.round(cx + xx), oy + ey + 4 * K + yy, C.mouth, alpha);
  }
  outline(c, ox, oy, mask, alpha, cx, cy);
  if (REINA && eyes) crown(c, ox, oy, Math.round(cx), Math.round(cy - ry) - 1, alpha);
  return mask;
}

// Corona de la Reina: aro de oro con tres puntas y una gema roja, apoyada en la punta de la gota.
function crown(c, ox, oy, cx, top, alpha) {
  const rows = [
    '.y.....y.....y.',
    'oyo...oyo...oyo',
    'oyyo.oyyyo.oyyo',
    'oyyyoyyyyyoyyyo',
    'ohhhhhhrhhhhhho',
    'ommmmmmrmmmmmmo',
    '.ooooooooooooo.',
  ];
  const pal = { o: C.gold[0], m: C.gold[1], h: C.gold[2], y: C.gold[2], r: C.gem };
  rows.forEach((row, y) => [...row].forEach((ch, x) => { if (pal[ch]) put(c, ox + cx - 7 + x, oy + top - rows.length + 3 + y, ch === 'y' && y === 0 ? C.gold[3] : pal[ch], alpha); }));
}

// Charco: gelatina aplastada con volumen (superficie clara arriba, borde oscuro abajo) y gotas con contorno.
function puddle(c, ox, oy, { cx, baseY, w, h, alpha = 1, drops = [] }) {
  const rx = w / 2, ry = h / 2, cy = baseY - ry + 1;
  const mask = new Set();
  for (let y = Math.floor(cy - ry) - 1; y <= cy + ry + 1; y++)
    for (let x = Math.floor(cx - rx) - 1; x <= cx + rx + 1; x++) {
      const nx = (x + 0.5 - cx) / rx, ny = (y + 0.5 - cy) / ry;
      const wob = 1 + 0.14 * Math.sin((x - cx) * 0.9 + 1.0) * (ny < 0 ? 1 : 0.4);
      if (nx * nx + ny * ny <= wob) mask.add(x + ',' + y);
    }
  for (const k of mask) {
    const [x, y] = k.split(',').map(Number);
    const nx = (x + 0.5 - cx) / rx, ny = (y + 0.5 - cy) / ry;
    const v = 0.5 - 0.3 * nx - 0.75 * ny;
    const t = v > 0.95 ? 4 : v > 0.65 ? 3 : v > 0.3 ? 2 : v > 0.0 ? 1 : 0;
    put(c, ox + x, oy + y, C.tones[t], alpha);
  }
  const hx = Math.round(cx - rx * 0.45), hy = Math.round(cy - ry * 0.35);
  for (const [dx, dy] of [[0, 0], [1, 0]]) if (mask.has(hx + dx + ',' + (hy + dy))) put(c, ox + hx + dx, oy + hy + dy, C.shine, alpha);
  outline(c, ox, oy, mask, alpha, cx, cy);
  for (const [dx, dy] of drops) {
    const m = new Set([[0, 0], [1, 0], [0, 1], [1, 1]].map(([a, b]) => (Math.round(cx + dx) + a) + ',' + (Math.round(cy + dy) + b)));
    for (const k of m) { const [x, y] = k.split(',').map(Number); put(c, ox + x, oy + y, y === Math.round(cy + dy) ? C.tones[4] : C.tones[2], alpha); }
    outline(c, ox, oy, m, alpha, cx + dx, cy + dy + 2);
  }
}

const CX = 16 * K, BASE = 28 * K;
// [ancho, alto] quieta: respira; el último cuadro parpadea.
const IDLE = [[24, 17], [25, 16], [24, 17], [23, 18]].map(([w, h]) => [w * K, h * K]);
// [ancho, alto, altura en el aire]
// La altura del salto en el arte es corta (el motor suma el arco); así nada se sale del cuadro.
const HOP = [[28, 12, 0], [19, 21, 2], [20, 19, 6], [22, 17, 8], [20, 19, 4], [30, 10, 0], [25, 16, 0]].map(([w, h, a]) => [w * K, h * K, a * K]);

function sheet() {
  const c = canvas(7 * S, 9 * S);
  for (const dir of [UP, LEFT, DOWN, RIGHT]) {
    IDLE.forEach(([w, h], f) => {
      const ox = f * S, oy = dir * S;
      clip = [ox, oy]; shadow(c, ox, oy, CX, BASE, 22 * K);
      body(c, ox, oy, { cx: CX, baseY: BASE, w, h, dir, blink: f === 3 });
    });
    HOP.forEach(([w, h, air], f) => {
      const ox = f * S, oy = (4 + dir) * S;
      clip = [ox, oy]; shadow(c, ox, oy, CX, BASE, Math.max(10 * K, 22 * K - air * 0.9));
      body(c, ox, oy, { cx: CX, baseY: BASE - air, w, h, dir });
    });
  }
  const oy = 8 * S;
  const cell = f => { clip = [f * S, oy]; };
  const d = (v) => v.map(([x, y]) => [x * K, y * K]);
  cell(0); shadow(c, 0, oy, CX, BASE, 24 * K); body(c, 0, oy, { cx: CX, baseY: BASE, w: 28 * K, h: 12 * K, dir: DOWN, blink: true });
  cell(1); shadow(c, S, oy, CX, BASE, 26 * K); body(c, S, oy, { cx: CX, baseY: BASE, w: 30 * K, h: 9 * K, dir: DOWN, eyes: false, tip: false });
  cell(2); puddle(c, 2 * S, oy, { cx: CX, baseY: BASE, w: 28 * K, h: 8 * K, drops: d([[-13, -9], [11, -11], [2, -13]]) });
  cell(3); puddle(c, 3 * S, oy, { cx: CX, baseY: BASE, w: 29 * K, h: 7 * K, drops: d([[-14, -2], [13, -3]]) });
  cell(4); puddle(c, 4 * S, oy, { cx: CX, baseY: BASE, w: 29 * K, h: 6 * K, alpha: 0.7 });
  cell(5); puddle(c, 5 * S, oy, { cx: CX, baseY: BASE, w: 29 * K, h: 6 * K, alpha: 0.35 });
  clip = null;
  return c;
}

const ARGS = process.argv.slice(2).filter((a) => !a.startsWith('--'));
const out = ARGS[0] || path.join(ROOT, 'assets_src/lpc/_previews/baba.png');
const hoja = sheet();
fs.mkdirSync(path.dirname(out), { recursive: true });
encode(out, hoja);
console.log('baba:', path.relative(ROOT, out));

// --- Lámina de comparación con el esqueleto (generador) y el murciélago (Evert), sobre el piso del juego ---
const cmp = ARGS[1];
if (cmp) {
  const Z = 3, BG = decode(path.join(ROOT, 'assets/lpc/tiles/piso.png'));
  const parts = JSON.parse(fs.readFileSync(path.join(ROOT, 'data/art/parts.json'), 'utf8'));
  const bat = decode(path.join(ROOT, 'assets_src/lpc/bat-evert/bat.png'));
  const cols = 9, rows = 6, W = cols * 64, H = rows * 64; // celdas de 64 (lo que mide un personaje del generador)
  const base = canvas(W, H);
  for (let y = 0; y < H; y += 32) for (let x = 0; x < W; x += 32) blit(base, BG, 32, 0, 32, 32, x, y);
  const skel = (anim, frame, row, x, y) => {
    for (const l of parts.esqueleto.capas) {
      const a = l.anims[anim]; if (!a || a.frame !== 64) continue;
      blit(base, decode(path.join(ROOT, a.png.replace('res://', ''))), frame * 64, row * 64, 64, 64, x, y);
    }
  };
  // Fila 0: esqueleto caminando de frente (4 cuadros) y murciélago volando de frente (4 cuadros)
  for (let f = 0; f < 4; f++) { skel('walk', f + 1, 2, f * 64, 0); blit(base, bat, f * 32, 2 * 32, 32, 32, (5 + f) * 64 + 16, 24); }
  // Fila 1: baba quieta en 4 direcciones, y respirando/parpadeando de frente
  for (let d = 0; d < 4; d++) blit(base, hoja, 0, d * S, S, S, d * 64 + 16, 64 + 28);
  for (let f = 0; f < 4; f++) blit(base, hoja, f * S, DOWN * S, S, S, (5 + f) * 64 + 16, 64 + 28);
  // Fila 2: salto de frente; fila 3: muerte; fila 4: salto de costado
  for (let f = 0; f < 7; f++) blit(base, hoja, f * S, (4 + DOWN) * S, S, S, f * 64 + 16, 2 * 64 + 28);
  for (let f = 0; f < 6; f++) blit(base, hoja, f * S, 8 * S, S, S, f * 64 + 16, 3 * 64 + 28);
  for (let f = 0; f < 7; f++) blit(base, hoja, f * S, (4 + RIGHT) * S, S, S, f * 64 + 16, 4 * 64 + 28);
  // Fila 5: los tres juntos, como en la sala
  skel('idle', 0, 3, 64, 5 * 64 - 6);
  blit(base, hoja, 0, LEFT * S, S, S, 64 + 62, 5 * 64 + 24);
  blit(base, bat, 0, 2 * 32, 32, 32, 64 + 112, 5 * 64 + 4);
  blit(base, hoja, 3 * S, (4 + DOWN) * S, S, S, 64 + 170, 5 * 64 + 24);
  const big = canvas(W * Z, H * Z);
  blit(big, base, 0, 0, W, H, 0, 0, Z);
  encode(cmp, big);
  console.log('comparación:', path.relative(ROOT, cmp));
}
