// Arte propio dibujado por código (estilo LPC: contorno oscuro, rampas de 3-4 tonos, luz arriba a la izquierda).
// uso: node tools/arte/propio.js  → assets/propio/*.png (siempre igual)
const fs = require('fs'), path = require('path');
const { encode, canvas } = require('./png.js');
const ROOT = path.resolve(__dirname, '../..');

// Poción roja de 16×16. Cada letra es un color; '.' es transparente.
const POCION = [
  '................',
  '......oooo......',
  '......owwo......',
  '.......oo.......',
  '......oggo......',
  '.....oggggo.....',
  '....ohrrrrro....',
  '...ohhrrrrrdo...',
  '...ohrrrrrrdo...',
  '...orrrrrrrdo...',
  '...orrrrrrddo...',
  '...odrrrrrddo...',
  '....oddddddo....',
  '.....oooooo.....',
  '................',
  '................',
];
const PAL = {
  o: [52, 28, 39, 255],   // contorno
  w: [196, 160, 112, 255], // corcho
  g: [170, 200, 220, 255], // vidrio del cuello
  h: [255, 196, 180, 255], // brillo
  r: [212, 52, 64, 255],   // líquido
  d: [140, 28, 52, 255],   // sombra del líquido
};

function draw(rows, file) {
  const c = canvas(rows[0].length, rows.length);
  rows.forEach((row, y) => [...row].forEach((ch, x) => { if (PAL[ch]) c.px.set(PAL[ch], (y * c.w + x) * 4); }));
  const out = path.join(ROOT, file);
  fs.mkdirSync(path.dirname(out), { recursive: true });
  encode(out, c);
  console.log('dibujado', file);
}
draw(POCION, 'assets/propio/pocion.png');

// --- Muñeco de práctica (32×48): poste y travesaño de madera, cuerpo y cabeza de arpillera, cara cosida y blanco.
function muneco(file) {
  const W = 32, H = 48;
  const c = canvas(W, H);
  const hex = h => [1, 3, 5].map(i => parseInt(h.slice(i, i + 2), 16)).concat(255);
  const wood = [hex('#4a2f1c'), hex('#6e4627'), hex('#8f5f34'), hex('#b37c46')];
  const sack = [hex('#7a5a35'), hex('#a37f4e'), hex('#c9a46b'), hex('#e2c48c')];
  const outlineC = hex('#2a1a10'), stitch = hex('#3b2616'), red = hex('#b8343a'), white = hex('#efe6d2'), rope = hex('#5e4022');
  const paint = new Map(); // "x,y" -> color (lo último gana)
  const set = (x, y, col) => { if (x >= 0 && y >= 0 && x < W && y < H) paint.set(x + ',' + y, col); };
  const tone = (ramp, nx, ny) => { const v = 0.55 - 0.5 * nx - 0.45 * ny; return ramp[v > 0.85 ? 3 : v > 0.5 ? 2 : v > 0.15 ? 1 : 0]; };
  // poste
  for (let y = 27; y <= 44; y++) for (let x = 14; x <= 17; x++) set(x, y, wood[x === 14 ? 3 : x === 15 ? 2 : x === 16 ? 1 : 0]);
  // travesaño (brazos)
  for (let y = 18; y <= 20; y++) for (let x = 5; x <= 26; x++) set(x, y, wood[y === 18 ? 3 : y === 19 ? 2 : 1]);
  for (const x of [5, 26]) for (let y = 17; y <= 21; y++) set(x, y, wood[1]);
  // cuerpo (bolsa)
  const body = (cx, cy, rx, ry) => { for (let y = Math.floor(cy - ry); y <= cy + ry; y++) for (let x = Math.floor(cx - rx); x <= cx + rx; x++) { const nx = (x + 0.5 - cx) / rx, ny = (y + 0.5 - cy) / ry; if (nx * nx + ny * ny <= 1) set(x, y, tone(sack, nx, ny)); } };
  body(16, 23, 7.5, 8.5);
  body(16, 9, 6, 6);
  // costuras y soga
  for (let x = 10; x <= 22; x += 2) set(x, 27, stitch);
  for (let x = 10; x <= 22; x++) set(x, 30, rope);
  for (let x = 13; x <= 19; x++) set(x, 15, rope);
  // cara cosida: ojos en X y boca
  for (const ex of [13, 18]) { set(ex, 8, stitch); set(ex + 1, 9, stitch); set(ex + 1, 8, stitch); set(ex, 9, stitch); }
  for (let x = 14; x <= 18; x += 2) set(x, 12, stitch);
  // blanco en el pecho
  for (let y = -2; y <= 2; y++) for (let x = -2; x <= 2; x++) { const d = Math.hypot(x, y); set(16 + x, 22 + y, d <= 0.8 ? red : d <= 1.6 ? white : d <= 2.5 ? red : paint.get((16 + x) + ',' + (22 + y))); }
  // brillo
  set(11, 19, sack[3]); set(12, 18, sack[3]); set(13, 5, sack[3]);
  // sombra en el piso
  for (let y = 43; y <= 47; y++) for (let x = 6; x <= 26; x++) { const nx = (x + 0.5 - 16) / 10, ny = (y + 0.5 - 45) / 2.5; if (nx * nx + ny * ny <= 1) c.px.set([8, 6, 16, 140], (y * W + x) * 4); }
  // contorno
  for (const [k] of paint) {
    const [x, y] = k.split(',').map(Number);
    for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) { const n = (x + dx) + ',' + (y + dy); if (!paint.has(n) && x + dx >= 0 && y + dy >= 0 && x + dx < W && y + dy < H) c.px.set(outlineC, ((y + dy) * W + x + dx) * 4); }
  }
  for (const [k, col] of paint) { const [x, y] = k.split(',').map(Number); c.px.set(col, (y * W + x) * 4); }
  const out = path.join(ROOT, file);
  fs.mkdirSync(path.dirname(out), { recursive: true });
  encode(out, c);
  console.log('dibujado', file);
}
muneco('assets/propio/muneco.png');

// --- Moneda de oro: 4 cuadros de 10×10 girando (llena, angosta, de canto, angosta).
function moneda(file) {
  const S = 10, c = canvas(S * 4, S);
  const hex = h => [1, 3, 5].map(i => parseInt(h.slice(i, i + 2), 16)).concat(255);
  const ramp = [hex('#7a4a12'), hex('#c4861c'), hex('#f2c037'), hex('#fff0a0')], outlineC = hex('#3d220a');
  [4.5, 3.2, 1.2, 3.2].forEach((rx, f) => {
    const cx = f * S + 5, cy = 5, ry = 4.5, m = new Set();
    for (let y = 0; y < S; y++) for (let x = f * S; x < f * S + S; x++) {
      const nx = (x + 0.5 - cx) / rx, ny = (y + 0.5 - cy) / ry;
      if (nx * nx + ny * ny <= 1) m.add(x + ',' + y);
    }
    for (const k of m) {
      const [x, y] = k.split(',').map(Number), nx = (x + 0.5 - cx) / rx, ny = (y + 0.5 - cy) / ry;
      const edge = nx * nx + ny * ny > 0.55 && rx > 2;
      const v = 0.5 - 0.45 * nx - 0.5 * ny;
      const t = edge ? (v > 0.5 ? 2 : 1) : v > 0.8 ? 3 : v > 0.35 ? 2 : 1;
      c.px.set(ramp[rx < 2 ? (v > 0.5 ? 2 : 1) : t], (y * c.w + x) * 4);
    }
    if (rx > 2) { const sx = Math.round(cx - rx * 0.35), sy = 3; if (m.has(sx + ',' + sy)) c.px.set(ramp[3], (sy * c.w + sx) * 4); }
    for (const k of m) {
      const [x, y] = k.split(',').map(Number);
      for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) { const n = (x + dx) + ',' + (y + dy); if (!m.has(n) && x + dx >= f * S && x + dx < f * S + S && y + dy >= 0 && y + dy < S) c.px.set(outlineC, ((y + dy) * c.w + x + dx) * 4); }
    }
  });
  const out = path.join(ROOT, file);
  encode(out, c);
  console.log('dibujado', file);
}
moneda('assets/propio/moneda.png');

// --- Utilidades para piezas propias: pintar con contorno automático ---
function pieza(W, H) {
  const paint = new Map();
  const hex = h => [1, 3, 5].map(i => parseInt(h.slice(i, i + 2), 16)).concat(255);
  return {
    hex,
    set: (x, y, col) => { if (x >= 0 && y >= 0 && x < W && y < H) paint.set(x + ',' + y, typeof col === 'string' ? hex(col) : col); },
    has: (x, y) => paint.has(x + ',' + y),
    save(file, outline = '#1e140c') {
      const c = canvas(W, H), o = hex(outline);
      for (const [k] of paint) {
        const [x, y] = k.split(',').map(Number);
        for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) {
          const nx = x + dx, ny = y + dy;
          if (!paint.has(nx + ',' + ny) && nx >= 0 && ny >= 0 && nx < W && ny < H) c.px.set(o, (ny * W + nx) * 4);
        }
      }
      for (const [k, col] of paint) { const [x, y] = k.split(',').map(Number); c.px.set(col, (y * W + x) * 4); }
      encode(path.join(ROOT, file), c);
      console.log('dibujado', file);
    },
  };
}

// --- Puerta de madera (32×48) con marco de piedra, tablas, herrajes y manija.
(function puerta() {
  const p = pieza(32, 48);
  const stone = ['#5d5866', '#8a8494', '#b4aebd', '#d6d1dc'], wood = ['#4a2a16', '#6e4024', '#8f5a32', '#b07642'];
  for (let y = 4; y < 48; y++) for (let x = 2; x < 30; x++) {
    const frame = x < 5 || x > 26 || y < 7;
    if (frame) p.set(x, y, stone[x < 5 ? 3 : x > 26 ? 1 : (y < 5 ? 3 : 2)]);
  }
  for (let x = 4; x < 28; x++) for (let y = 1; y < 7; y++) { const d = Math.abs(x - 15.5); if (y >= 1 + d * d / 40) p.set(x, y, stone[y < 3 ? 3 : 2]); }
  for (let y = 7; y < 48; y++) for (let x = 5; x < 27; x++) {
    const plank = (x - 5) % 6, top = y < 9;
    p.set(x, y, wood[top ? 0 : plank === 0 ? 0 : plank === 1 ? 3 : plank < 4 ? 2 : 1]);
  }
  for (const hy of [14, 36]) for (let x = 6; x < 15; x++) p.set(x, hy, '#2b2b33'), p.set(x, hy + 1, '#55555f');
  p.set(23, 26, '#e0c060'); p.set(23, 27, '#9a7a30'); p.set(22, 26, '#9a7a30');
  p.save('assets/propio/puerta.png');
})();

// --- Bajada (32×32): marco de bloques de piedra con junta, paredes laterales en sombra y 5 escalones que se
// angostan y oscurecen hacia abajo, cada uno con su borde iluminado (luz arriba a la izquierda). Piedra tibia, la
// misma de la escalera de subida (pulido M4.5: antes era gris violácea, fuera de la paleta ámbar de la mazmorra).
(function escalera() {
  const p = pieza(32, 32);
  const stone = ['#3d342d', '#5c4f44', '#7f6f60', '#a3917c', '#c4b29a'];
  // marco: bloques de 7×4 con junta, más claros arriba y a la izquierda
  for (let y = 1; y < 31; y++) for (let x = 1; x < 31; x++) {
    const rim = x < 5 || x > 26 || y < 5 || y > 26;
    if (!rim) continue;
    const row = Math.floor((y - 1) / 4), joint = (y - 1) % 4 === 3 || ((x - 1 + (row % 2) * 3) % 7 === 6);
    let v = 2 + (y < 5 ? 1 : 0) + (x < 5 ? 1 : 0) - (y > 26 ? 1 : 0) - (x > 26 ? 1 : 0);
    if ((y - 1) % 4 === 0 && !joint) v += 1; // canto superior de cada bloque
    p.set(x, y, joint ? stone[0] : stone[Math.max(1, Math.min(4, v))]);
  }
  // hueco: escalones de 4 px; el ancho se cierra 1 px por lado en cada escalón
  const steps = ['#4f443b', '#3c332c', '#2b241f', '#1c1714', '#0f0c0a'];
  const lips = ['#8d7c6a', '#6e6052', '#52473d', '#3a322b', '#241e19'];
  for (let y = 5; y < 27; y++) {
    const i = Math.min(4, Math.floor((y - 5) / 4.4)), inset = i;
    for (let x = 5; x < 27; x++) {
      const side = x < 5 + inset || x > 26 - inset;
      if (side) { p.set(x, y, x < 16 ? '#2a231e' : '#1c1714'); continue; }
      const lip = Math.floor((y - 5) % 4.4) === 0;
      p.set(x, y, lip ? lips[i] : steps[i]);
    }
  }
  // sombra que tira el borde de arriba sobre el primer escalón
  for (let x = 5; x < 27; x++) p.set(x, 5, '#1f1a16');
  p.save('assets/propio/escalera.png', '#140f0c');
})();
// --- Entrada a la mazmorra (64×48): arco de piedra con escalones hacia la oscuridad.
(function entrada() {
  const p = pieza(64, 48);
  const stone = ['#4a4552', '#6f6979', '#9a94a3', '#c2bcca'];
  for (let y = 0; y < 48; y++) for (let x = 2; x < 62; x++) {
    const cx = 32, inner = Math.abs(x - cx) < 18 && y > 10 - 0 && (y > 18 || (x - cx) ** 2 + ((y - 18) * 1.6) ** 2 < 18 * 18);
    const outer = Math.abs(x - cx) < 29 && (y > 14 || (x - cx) ** 2 + ((y - 14) * 1.5) ** 2 < 29 * 29);
    if (!outer) continue;
    if (inner) {
      const depth = y < 26 ? 0 : Math.min(4, Math.floor((y - 26) / 5));
      const cols = ['#07060a', '#141119', '#221e29', '#36313e', '#4e4858'];
      p.set(x, y, (y - 26) % 5 === 0 && y >= 26 ? cols[Math.min(4, depth + 1)] : cols[depth]);
    } else {
      const brick = ((Math.floor(y / 5) % 2) * 4 + x) % 8 === 0 || y % 5 === 0;
      const v = (x < cx ? 1 : 0) + (y < 20 ? 1 : 0);
      p.set(x, y, brick ? stone[0] : stone[1 + v]);
    }
  }
  p.save('assets/propio/entrada.png', '#1a1620');
})();

// --- Globitos de interacción (3 de 20×20): blanco con sombra abajo y cola; adentro, puntos (hablar), flecha hacia
// arriba (entrar o usar) o flecha hacia abajo (bajar). Aparecen sobre la cabeza del NPC o sobre la puerta.
(function globos() {
  const p = pieza(66, 20);
  const white = '#f6f2ea', shade = '#d2cabe', ink = '#2a2230';
  for (let i = 0; i < 3; i++) {
    const ox = i * 22 + 1;
    for (let y = 1; y <= 13; y++) for (let x = 1; x <= 18; x++) {
      const corner = (x === 1 || x === 18) && (y === 1 || y === 13);
      if (!corner) p.set(ox + x - 1, y, y >= 11 ? shade : white);
    }
    for (const [x, y] of [[8, 14], [9, 14], [10, 14], [9, 15], [10, 15], [10, 16]]) p.set(ox + x - 1, y, shade);
    const ic = (x, y) => p.set(ox + x - 1, y, ink);
    if (i === 0) for (const dx of [5, 9, 13]) { ic(dx, 6); ic(dx + 1, 6); ic(dx, 7); ic(dx + 1, 7); }
    // Flechas con punta llena: hacia arriba (entrar) y hacia abajo (bajar).
    const tri = (rows) => rows.forEach(([y, x0, x1]) => { for (let x = x0; x <= x1; x++) ic(x, y); });
    if (i === 1) { tri([[3, 9, 10], [4, 8, 11], [5, 7, 12], [6, 6, 13]]); for (let y = 7; y <= 11; y++) { ic(9, y); ic(10, y); } }
    if (i === 2) { for (let y = 3; y <= 6; y++) { ic(9, y); ic(10, y); } tri([[7, 6, 13], [8, 7, 12], [9, 8, 11], [10, 9, 10]]); }
  }
  p.save('assets/propio/globos.png');
})();

// --- Pergamino de regreso (16×16): rollo de pergamino con runas celestes que brillan y una cinta roja.
(function pergamino() {
  const rows = [
    '................',
    '..oooooooooooo..',
    '.owwwwwwwwwwwmo.',
    '.ommmmmmmmmmmdo.',
    '..oppppppppqqo..',
    '..opccpcppcqqo..',
    '..oppppppppqqo..',
    '..opcpccpcpqqo..',
    '..oppppppppqqo..',
    '..opccppccpqqo..',
    '..oppppppppqqo..',
    '.owwwwwrrwwwwmo.',
    '.ommmmmrsmmmmdo.',
    '..ooooorsooooo..',
    '......rs.rs.....',
    '.....rs...rs....',
  ];
  const pal = {
    o: [70, 44, 28, 255], w: [246, 232, 196, 255], m: [214, 190, 140, 255], d: [158, 124, 80, 255],
    p: [236, 220, 178, 255], q: [206, 182, 132, 255], c: [96, 196, 236, 255], r: [200, 56, 56, 255], s: [128, 30, 40, 255],
  };
  const c = canvas(16, 16);
  rows.forEach((row, y) => [...row].forEach((ch, x) => { if (pal[ch]) c.px.set(pal[ch], (y * 16 + x) * 4); }));
  encode(path.join(ROOT, 'assets/propio/pergamino.png'), c);
  console.log('dibujado assets/propio/pergamino.png');
})();

// --- Escalera de subida (32×72): un hueco con arco en la pared norte por donde suben los escalones hacia la luz de
// afuera. Jambas y arco de bloques de piedra tibia, el pasaje con sus paredes en sombra y ocho escalones: cada uno
// con la huella iluminada (más clara cuanto más cerca de la luz) y la contrahuella oscura. Los dos de abajo salen al
// piso, un poco más anchos. Abajo de todo queda apoyado en el piso; arriba se mete en la cara de la pared.
(function escaleraSubida() {
  const W = 32, H = 72, p = pieza(W, H);
  const stone = ['#4a4038', '#6b5d50', '#8c7c6a', '#ad9c86', '#c9b9a0'];
  const cx = 15.5, archY = 15, archR = 12;
  const inOpening = (x, y) => x >= 4 && x <= 27 && (y >= archY || ((x - cx) / archR) ** 2 + ((y - archY) / 11) ** 2 <= 1);
  // jambas y arco: bloques de 6×5 con junta (luz arriba a la izquierda)
  for (let y = 2; y < 60; y++) for (let x = 0; x < W; x++) {
    if (inOpening(x, y)) continue;
    const row = Math.floor(y / 5), joint = y % 5 === 4 || ((x + (row % 2) * 3) % 6 === 5);
    let v = 2 + (x < 4 ? 1 : 0) - (x > 27 ? 1 : 0) + (y < 6 ? 1 : 0);
    if (y % 5 === 0 && !joint) v += 1;
    p.set(x, y, joint ? stone[0] : stone[Math.max(1, Math.min(4, v))]);
  }
  // dovelas del arco: un borde más claro que lo recorta
  for (let y = 2; y < archY + 1; y++) for (let x = 3; x <= 28; x++) {
    if (inOpening(x, y)) continue;
    if (inOpening(x, y + 1) || inOpening(x + 1, y) || inOpening(x - 1, y)) p.set(x, y, stone[4]);
  }
  // la luz de afuera, arriba del pasaje (cálida, nunca blanca pura)
  const sky = ['#f4e2b4', '#ecd39c', '#ddbd82', '#c9a46c', '#a98a5c'];
  for (let y = 3; y < 24; y++) for (let x = 4; x <= 27; x++) if (inOpening(x, y)) p.set(x, y, sky[Math.min(4, Math.floor((y - 3) / 4.5))]);
  // escalones: i = 0 abajo (cerca, en sombra) … 7 arriba (lejos, con luz)
  const tread = ['#6e6054', '#7d6e60', '#8d7d6c', '#9d8c78', '#ad9b84', '#bdaa90', '#ccb99c', '#d9c7a8'];
  const riser = ['#2e2621', '#352c26', '#3d332b', '#463a31', '#4f4237', '#594a3e', '#635345', '#6d5c4c'];
  for (let i = 0; i < 8; i++) {
    const bottom = H - 1 - i * 6.2, top = bottom - 6;
    const wide = i < 2; // los dos de abajo salen al piso
    const x0 = wide ? 2 : 4 + Math.floor((i - 2) / 3), x1 = wide ? 29 : 27 - Math.floor((i - 2) / 3);
    for (let y = Math.round(top); y <= Math.round(bottom); y++) {
      if (y < 22 || y >= H) continue;
      const isTread = y <= Math.round(top) + 1;
      for (let x = x0; x <= x1; x++) p.set(x, y, isTread ? (x < 12 ? tread[Math.min(7, i + 1)] : tread[i]) : riser[i]);
      // paredes del pasaje, en sombra
      if (!wide) { for (let x = 4; x < x0; x++) p.set(x, y, '#2a221d'); for (let x = x1 + 1; x <= 27; x++) p.set(x, y, '#1f1915'); }
    }
  }
  // motas de luz que caen por el hueco
  for (const [x, y] of [[9, 20], [16, 17], [22, 21], [12, 25], [19, 28]]) p.set(x, y, '#f8ecc8');
  p.save('assets/propio/escalera_subida.png', '#140f0c');
})();

// --- Cofre de la aldea (48×40): el cofre de guardado de la plaza. Más grande que un cofre de botín, con tapa
// abombada, tablas con vetas, zunchos de hierro remachados, cantoneras de bronce, la cerradura con el ojo de la
// llave y un sol chico (la llama de los Diez) grabado en la tapa. Luz arriba a la izquierda.
(function cofreAldea() {
  const W = 48, H = 40, p = pieza(W, H);
  const wood = ['#3e2414', '#5c3720', '#7a4b2a', '#9a6236', '#b97c48'];
  const iron = ['#2b2a30', '#45444d', '#63626d', '#8c8b96'];
  const brass = ['#6b4a12', '#a07322', '#d3a23c', '#f2d27a'];
  const x0 = 3, x1 = 44, lidTop = 5, lidBot = 17, bodyBot = 36;
  // tapa abombada: elipse recortada, más clara arriba
  for (let y = lidTop; y <= lidBot; y++) for (let x = x0; x <= x1; x++) {
    const nx = (x - (x0 + x1) / 2) / ((x1 - x0) / 2), ny = (lidBot - y) / (lidBot - lidTop + 3);
    if (nx * nx * 0.35 + ny * ny > 1) continue;
    const k = 4 - Math.min(3, Math.floor((y - lidTop) / 3.2)) - (x > 36 ? 1 : 0) + (x < 10 ? 0 : 0);
    const vein = (x * 7 + y * 3) % 11 === 0;
    p.set(x, y, wood[Math.max(1, Math.min(4, k - (vein ? 1 : 0)))]);
  }
  for (let x = x0; x <= x1; x++) p.set(x, lidBot, wood[0]); // junta de la tapa
  // cuerpo: tres tablas con vetas
  for (let y = lidBot + 1; y <= bodyBot; y++) for (let x = x0; x <= x1; x++) {
    const plank = Math.floor((y - lidBot - 1) / 6.4), seam = (y - lidBot - 1) % 6.4 < 1;
    let k = 3 - (x > 38 ? 1 : 0) - (y > 32 ? 1 : 0);
    if ((x * 5 + plank * 13 + y) % 13 === 0) k -= 1;
    p.set(x, y, seam ? wood[0] : wood[Math.max(1, k)]);
  }
  // zunchos de hierro con remaches
  for (const bx of [9, 37]) for (let y = lidTop + 2; y <= bodyBot; y++) {
    if (!p.has(bx, y)) continue;
    p.set(bx, y, iron[2]); p.set(bx + 1, y, iron[1]); p.set(bx - 1, y, iron[3]);
    if (y % 5 === 0) p.set(bx, y, iron[3]);
  }
  // cantoneras de bronce
  for (const [cx, cy, sx, sy] of [[x0, lidBot + 1, 1, 1], [x1, lidBot + 1, -1, 1], [x0, bodyBot, 1, -1], [x1, bodyBot, -1, -1]])
    for (let i = 0; i < 4; i++) { p.set(cx + sx * i, cy, brass[i < 2 ? 2 : 1]); p.set(cx, cy + sy * i, brass[i < 2 ? 2 : 1]); }
  // cerradura con el ojo de la llave
  for (let y = 15; y <= 25; y++) for (let x = 20; x <= 27; x++) {
    const edge = x === 20 || x === 27 || y === 15 || y === 25;
    p.set(x, y, edge ? brass[1] : (x < 23 && y < 19 ? brass[3] : brass[2]));
  }
  p.set(23, 19, '#1a1008'); p.set(24, 19, '#1a1008'); p.set(23, 20, '#1a1008'); p.set(24, 20, '#1a1008'); p.set(23, 21, '#1a1008');
  // sol grabado en la tapa (la llama de los Diez)
  for (const [x, y, c] of [[23, 8, 3], [24, 8, 3], [22, 9, 2], [25, 9, 2], [23, 9, 3], [24, 9, 2], [23, 10, 2], [24, 10, 1], [21, 9, 1], [26, 9, 1], [23, 7, 1], [24, 11, 1]])
    p.set(x, y, brass[c]);
  // patas
  for (const fx of [5, 6, 41, 42]) { p.set(fx, bodyBot + 1, wood[0]); p.set(fx, bodyBot + 2, wood[1]); }
  p.save('assets/propio/cofre_aldea.png', '#1e140c');
})();

// --- Escudo del Capitán Esqueleto (18×22): escudo de tablas en forma de blasón, con borde de hierro remachado,
// campo rojo gastado y una calavera de hueso con dos huesos cruzados. Luz arriba a la izquierda, desgaste en el
// borde (muescas) y un tajo viejo en la madera.
(function escudoCapitan() {
  const W = 18, H = 22, p = pieza(W, H);
  const iron = ['#2c2b31', '#4a4953', '#6d6c78', '#9a99a6'];
  const red = ['#4a1212', '#6e1d1a', '#8f2a22', '#b03a2c'];
  const bone = ['#8f8574', '#c2b8a2', '#e8e0cc'];
  const inside = (x, y) => {
    const cx = 8.5, half = y < 12 ? 8.5 : 8.5 * Math.sqrt(Math.max(0, 1 - ((y - 12) / 10) ** 2)) ;
    return y >= 0 && y < H && Math.abs(x - cx) <= half;
  };
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
    if (!inside(x, y)) continue;
    const rim = !inside(x - 1, y) || !inside(x + 1, y) || !inside(x, y - 1) || !inside(x, y + 1) || !inside(x - 2, y) || !inside(x + 2, y) || y < 2;
    if (rim) {
      const lit = x < 9 && y < 12;
      p.set(x, y, iron[lit ? 3 : (x > 12 || y > 15 ? 1 : 2)]);
      continue;
    }
    const plank = (x - 2) % 5 === 0; // juntas de las tablas
    let k = 2 - (x > 10 ? 1 : 0) - (y > 14 ? 1 : 0) + (x < 6 && y < 8 ? 1 : 0);
    p.set(x, y, plank ? red[0] : red[Math.max(0, Math.min(3, k))]);
  }
  // remaches del borde
  for (const [x, y] of [[3, 1], [8, 1], [14, 1], [1, 6], [16, 6], [2, 12], [15, 12], [8, 20]]) p.set(x, y, iron[3]);
  // muescas del borde (desgaste)
  for (const [x, y] of [[13, 0], [16, 9], [4, 17]]) p.set(x, y, red[0]);
  // calavera
  for (const [x, y, c] of [[7, 6, 2], [8, 6, 2], [9, 6, 2], [10, 6, 1], [6, 7, 2], [7, 7, 2], [8, 7, 2], [9, 7, 2], [10, 7, 1], [11, 7, 1],
    [6, 8, 2], [7, 8, 0], [8, 8, 2], [9, 8, 0], [10, 8, 1], [11, 8, 1], [7, 9, 2], [8, 9, 1], [9, 9, 2], [10, 9, 1], [7, 10, 1], [9, 10, 1]])
    p.set(x, y, bone[c]);
  // huesos cruzados
  for (let i = 0; i < 6; i++) { p.set(5 + i, 12 + i, bone[i < 3 ? 2 : 1]); p.set(12 - i, 12 + i, bone[i < 3 ? 1 : 0]); }
  for (const [x, y] of [[4, 11], [5, 11], [12, 11], [13, 11], [4, 18], [11, 18], [13, 18], [6, 18]]) p.set(x, y, bone[1]);
  // tajo viejo en la madera
  for (const [x, y] of [[12, 4], [13, 5], [13, 6], [14, 7]]) p.set(x, y, red[0]);
  p.save('assets/propio/escudo_capitan.png', '#1a0f0c');
})();

// --- Coraza del Capitán (ícono 16×16): peto de hierro oscuro con hombreras, el borde rojo del escudo del Capitán y
// un remache de hueso en el centro. Luz arriba a la izquierda.
(function corazaCapitan() {
  const rows = [
    '................',
    '..oo........oo..',
    '.ohho......ohdo.',
    '.ohhmooooooomdo.',
    '..ommrhhhmmrmo..',
    '..ohrhhmmmmrdo..',
    '..ohrhmmmmmrdo..',
    '..omrhmwbmmrdo..',
    '..omrmmbbmdrdo..',
    '..omrmmmmmdrdo..',
    '...orrmmmdrro...',
    '...ommrrrrmdo...',
    '....ommmmddo....',
    '.....oddddo.....',
    '......oooo......',
    '................',
  ];
  const pal = { o: [30, 28, 34, 255], h: [150, 150, 164, 255], m: [98, 97, 110, 255], d: [64, 63, 74, 255],
    r: [150, 40, 32, 255], w: [232, 224, 204, 255], b: [194, 184, 162, 255] };
  const c = canvas(16, 16);
  rows.forEach((row, y) => [...row].forEach((ch, x) => { if (pal[ch]) c.px.set(pal[ch], (y * 16 + x) * 4); }));
  encode(path.join(ROOT, 'assets/propio/icono_coraza_capitan.png'), c);
  console.log('dibujado assets/propio/icono_coraza_capitan.png');
})();

// --- Altar de bendiciones (40×44): estrado de dos escalones, pedestal de piedra tallada con la ronda de diez
// puntos de los Fundadores y un cuenco arriba (la luz que flota en el cuenco se dibuja en el juego). Piedra tibia,
// bloques con junta, luz arriba a la izquierda, musgo y desgaste en el escalón de abajo.
(function altar() {
  const W = 40, H = 44, p = pieza(W, H);
  const st = ['#4a4038', '#6b5d50', '#8c7c6a', '#ad9c86', '#cdbda4'];
  const moss = ['#4f6a3a', '#6b8a4a'];
  const block = (x0, y0, x1, y1, topRows) => {
    for (let y = y0; y <= y1; y++) for (let x = x0; x <= x1; x++) {
      const top = y < y0 + topRows;
      const joint = !top && ((x - x0 + (y % 2) * 3) % 8 === 7);
      let k = top ? 4 - (x > (x0 + x1) * 0.6 ? 1 : 0) : 2 - (x > (x0 + x1) * 0.6 ? 1 : 0) - (y === y1 ? 1 : 0);
      if (!top && x === x0) k += 1;
      p.set(x, y, joint ? st[0] : st[Math.max(0, Math.min(4, k))]);
    }
  };
  block(1, 35, 38, 43, 3);   // escalón de abajo
  block(5, 29, 34, 35, 3);   // escalón de arriba
  // pedestal: columna con la ronda de diez puntos
  for (let y = 13; y <= 29; y++) for (let x = 14; x <= 25; x++) {
    let k = x < 17 ? 3 : x > 22 ? 1 : 2;
    if (y === 13 || y === 29) k = 0;
    p.set(x, y, st[k]);
  }
  for (let i = 0; i < 10; i++) {
    const a = i / 10 * Math.PI * 2 - Math.PI / 2;
    p.set(Math.round(19.5 + Math.cos(a) * 3.6), Math.round(21 + Math.sin(a) * 3.6), st[0]);
  }
  p.set(19, 21, st[4]); p.set(20, 21, st[4]);
  // cuenco
  for (let y = 6; y <= 12; y++) for (let x = 9; x <= 30; x++) {
    const nx = (x - 19.5) / 11, ny = (y - 6) / 7;
    if (nx * nx + ny * ny > 1.05) continue;
    const inside = y <= 8 && Math.abs(x - 19.5) < 9;
    p.set(x, y, inside ? (y === 6 ? st[3] : '#2a221d') : st[x < 15 ? 4 : x > 25 ? 1 : 3 - (y > 10 ? 1 : 0)]);
  }
  for (let x = 10; x <= 29; x++) p.set(x, 6, st[x < 16 ? 4 : 3]);
  // musgo y desgaste
  for (const [x, y, m] of [[2, 42, 0], [3, 42, 1], [4, 43, 0], [36, 41, 0], [37, 42, 1], [6, 34, 0], [33, 33, 1]]) p.set(x, y, moss[m]);
  for (const [x, y] of [[12, 37], [27, 39], [22, 31], [9, 41]]) p.set(x, y, st[0]);
  p.save('assets/propio/altar.png', '#1a130e');
})();
