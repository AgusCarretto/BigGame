// Menú del jugador (R3.6b): assets/propio/menu.png, las piezas de la pantalla de pausa.
//  - Fila de arriba (piezas de 9 cortes): marco de cuero ciruela con ribete dorado, costura y remaches (48×48, borde
//    12); hueco hundido y hueco elegido (24×24, borde 6); tarjeta en relieve y tarjeta elegida (24×24); pestaña y
//    pestaña elegida (32×32, borde 8); botón, botón apretado y botón dorado (24×24); pedestal de piedra (64×20).
//  - Fila de íconos (16×16, desde y = 48): equipo, bolsa, diario, mapa, colección, opciones, caña, brújula,
//    accesorio vacío, arma vacía, armadura vacía, corazón, cerrar y estrella; en la segunda fila (y = 64, R3.9a):
//    fuerza, agilidad y suerte (la cuenta sigue: 14, 15 y 16).
// Contorno oscuro de 1 px, tres tonos por material y luz arriba a la izquierda (biblia de arte). El centro de cada
// pieza es ruido parejo, así se puede repetir (la pieza se estira por mosaico, no se agranda).
// Uso: node tools/arte/menu.js
const path = require('path');
const { encode, canvas, blit } = require('./png.js');
const ROOT = path.resolve(__dirname, '../..');

const hex = (h, a = 255) => [parseInt(h.slice(1, 3), 16), parseInt(h.slice(3, 5), 16), parseInt(h.slice(5, 7), 16), a];
const put = (c, x, y, col) => { x = Math.round(x); y = Math.round(y); if (x >= 0 && y >= 0 && x < c.w && y < c.h) c.px.set(col, (y * c.w + x) * 4); };
const get = (c, x, y) => (x >= 0 && y >= 0 && x < c.w && y < c.h ? c.px[(y * c.w + x) * 4 + 3] : 0);
function rng(seed) { let s = seed >>> 0; return () => ((s = (s * 1664525 + 1013904223) >>> 0) / 4294967296); }
function outline(c, x0, y0, w, h, col) {
  const pts = [];
  for (let y = y0; y < y0 + h; y++) for (let x = x0; x < x0 + w; x++) {
    if (get(c, x, y)) continue;
    if (get(c, x + 1, y) || get(c, x - 1, y) || get(c, x, y + 1) || get(c, x, y - 1)) pts.push([x, y]);
  }
  pts.forEach(([x, y]) => put(c, x, y, col));
}

const OUT = hex('#140b10');
// Cuero ciruela, de oscuro a claro.
const L = [hex('#1b1320'), hex('#221828'), hex('#291e30'), hex('#312438'), hex('#3c2d44')];
// Oro del ribete.
const G = [hex('#4e3618'), hex('#86622c'), hex('#c49c54'), hex('#ecd088')];
const STITCH = hex('#55424f');
const SUNK = hex('#0f080d');

// Recorre una pieza de w×h: para cada píxel da la distancia al borde (d), si el borde más cercano es de luz (arriba o
// a la izquierda) y la distancia al otro eje (para saber si está en una esquina). Las esquinas van redondeadas.
function piece(c, ox, oy, w, h, fn) {
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
    const dx = Math.min(x, w - 1 - x), dy = Math.min(y, h - 1 - y);
    if ((dx === 0 && dy <= 1) || (dy === 0 && dx <= 1)) continue;
    const d = Math.min(dx, dy);
    const lit = d === dy ? y < h / 2 : x < w / 2;
    const col = fn(x, y, d, lit, dx, dy);
    if (col) put(c, ox + x, oy + y, col);
  }
}

function leather(r, base) {
  const v = r();
  return v < 0.1 ? base[0] : v < 0.16 ? base[2] : v < 0.2 ? base[0] : base[1];
}

const c = canvas(256, 80);

// --- Marco (48×48, borde 12) ---
{
  const r = rng(7);
  piece(c, 0, 0, 48, 48, (x, y, d, lit, dx, dy) => {
    if (d === 0) return OUT;
    if (d === 1) return lit ? G[3] : G[1];
    if (d === 2) return lit ? G[2] : G[1];
    if (d === 3) return lit ? G[1] : G[0];
    if (d === 4) return SUNK;
    // remaches en las esquinas (dentro del corte de 12)
    const cx = dx, cy = dy;
    if (cx >= 7 && cx <= 9 && cy >= 7 && cy <= 9 && Math.abs(cx - 8) + Math.abs(cy - 8) <= 1) {
      if (cx === 8 && cy === 8) return G[2];
      const up = (y < 24 ? cy === 7 : cy === 9) || (x < 24 ? cx === 7 : cx === 9);
      return up ? G[3] : G[1];
    }
    if (cx >= 6 && cx <= 10 && cy >= 6 && cy <= 10 && Math.abs(cx - 8) + Math.abs(cy - 8) === 2) return SUNK;
    // costura, fuera de las esquinas
    if (d === 7 && (d === dx ? dy > 11 : dx > 11)) {
      const along = d === dy ? x : y;
      if (along % 4 < 2) return STITCH;
    }
    if (d === 5) return lit ? L[0] : L[2];
    return leather(r, [L[1], L[2], L[3]]);
  });
}

// --- Hueco hundido y elegido (24×24, borde 6) ---
{
  const r = rng(11);
  piece(c, 48, 0, 24, 24, (x, y, d, lit) => {
    if (d === 0) return lit ? SUNK : hex('#4a3850');
    if (d === 1) return lit ? hex('#120b14') : hex('#1d1520');
    return leather(r, [hex('#150e18'), hex('#19121c'), hex('#1e1622')]);
  });
  const r2 = rng(12);
  piece(c, 72, 0, 24, 24, (x, y, d, lit) => {
    if (d === 0) return OUT;
    if (d === 1) return lit ? G[3] : G[1];
    if (d === 2) return lit ? G[2] : G[0];
    if (d === 3) return lit ? SUNK : hex('#2e2026');
    return leather(r2, [hex('#2a1c22'), hex('#2f2027'), hex('#36262c')]);
  });
}

// --- Tarjeta en relieve y elegida (24×24, borde 6) ---
{
  const r = rng(13);
  piece(c, 48, 24, 24, 24, (x, y, d, lit) => {
    if (d === 0) return OUT;
    if (d === 1) return lit ? hex('#4d3c55') : hex('#1a1220');
    if (d === 2 && !lit) return hex('#231a2a');
    return leather(r, [L[2], L[3], L[4]]);
  });
  const r2 = rng(14);
  piece(c, 72, 24, 24, 24, (x, y, d, lit) => {
    if (d === 0) return OUT;
    if (d === 1) return lit ? G[3] : G[1];
    if (d === 2) return lit ? G[2] : G[0];
    return leather(r2, [hex('#3a2a2e'), hex('#433136'), hex('#4c383c')]);
  });
}

// --- Pestaña y pestaña elegida (32×32, borde 8) ---
{
  const r = rng(15);
  piece(c, 96, 0, 32, 32, (x, y, d, lit) => {
    if (d === 0) return OUT;
    if (d === 1) return lit ? hex('#4a3a52') : hex('#181020');
    if (d === 2 && !lit) return hex('#20172a');
    return leather(r, [L[1], L[2], L[3]]);
  });
  const r2 = rng(16);
  piece(c, 128, 0, 32, 32, (x, y, d, lit) => {
    if (d === 0) return OUT;
    if (d === 1) return lit ? G[3] : G[1];
    if (d === 2) return lit ? G[2] : G[0];
    if (d === 3 && lit) return hex('#6a4c2c');
    return leather(r2, [hex('#3f2c1e'), hex('#4a3524'), hex('#56402c')]);
  });
}

// --- Botones (24×24, borde 6): normal, apretado y dorado ---
{
  const r = rng(17);
  piece(c, 160, 0, 24, 24, (x, y, d, lit) => {
    if (d === 0) return OUT;
    if (d === 1) return lit ? hex('#5d4a66') : hex('#1c1422');
    if (d === 2 && !lit) return hex('#261c2e');
    return leather(r, [hex('#33273b'), hex('#3a2d43'), hex('#43344c')]);
  });
  const r2 = rng(18);
  piece(c, 184, 0, 24, 24, (x, y, d, lit) => {
    if (d === 0) return OUT;
    if (d === 1) return lit ? hex('#140c18') : hex('#3a2d43');
    return leather(r2, [hex('#241a2a'), hex('#2a1f30'), hex('#302436')]);
  });
  const r3 = rng(19);
  piece(c, 208, 0, 24, 24, (x, y, d, lit) => {
    if (d === 0) return OUT;
    if (d === 1) return lit ? G[3] : G[0];
    if (d === 2 && !lit) return hex('#4a3216');
    return leather(r3, [hex('#5c4020'), hex('#684a26'), hex('#74542c')]);
  });
}

// --- Pedestal de piedra (64×20) ---
{
  const r = rng(21);
  const S = [hex('#3e3530'), hex('#5e554e'), hex('#7d7268'), hex('#9a8e82'), hex('#b4a898')];
  const cx = 31.5, cy = 7, rx = 29, ry = 6.5;
  for (let y = 0; y < 20; y++) for (let x = 0; x < 64; x++) {
    const top = ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2;
    const side = Math.abs(x - cx) <= rx * Math.sqrt(Math.max(0, 1 - ((y - 5 - cy) / ry) ** 2)) && y > cy && y <= cy + 5 + ry * Math.sqrt(Math.max(0, 1 - ((x - cx) / rx) ** 2));
    if (top <= 1) {
      const k = (x - cx) / rx - (y - cy) / ry * 0.4;
      let t = k < -0.45 ? 4 : k < 0.1 ? 3 : 2;
      if (top > 0.8 && y > cy) t = 1;
      if (r() < 0.08) t = Math.max(1, t - 1);
      put(c, 192 + x, 24 + y, S[t]);
    } else if (side) {
      const k = (x - cx) / rx;
      put(c, 192 + x, 24 + y, k < -0.5 ? S[2] : k < 0.3 ? S[1] : S[0]);
    }
  }
  // musgo y grietas
  for (const [x, y] of [[8, 9], [9, 9], [10, 8], [50, 11], [51, 11], [13, 12], [44, 13]]) put(c, 192 + x, 24 + y, hex('#4f6a3a'));
  for (const [x, y] of [[30, 4], [31, 5], [32, 5], [33, 6], [40, 8], [41, 9]]) put(c, 192 + x, 24 + y, S[1]);
  outline(c, 192, 24, 64, 20, hex('#1c1614'));
}

// --- Íconos (16×16) ---
const P = {
  o: OUT, w: hex('#f4f6fa'), l: hex('#c7ccd6'), m: hex('#8a909c'), d: hex('#555b68'),
  Y: G[3], G: G[2], g: G[1], b: G[0],
  L: hex('#d08e4e'), B: hex('#a86a38'), k: hex('#7a4a28'), K: hex('#4e2e1a'),
  R: hex('#ec6a5e'), r: hex('#c23c36'), q: hex('#7a1e22'),
  P: hex('#f2e6c6'), p: hex('#d6c296'), n: hex('#a48c64'),
  C: hex('#8ad0f0'), c: hex('#3a7ac0'), z: hex('#23427a'),
  e: hex('#4c3c52'), E: hex('#3a2c40'),
  V: hex('#a6e070'), v: hex('#5aa83e'), u: hex('#2e6a2e'),
};
// R3.9a: los íconos van de a 16 por fila (la segunda, desde y = 64).
const ix = i => (i % 16) * 16, iy = i => 48 + Math.floor(i / 16) * 16;
function icon(i, rows) {
  rows.forEach((row, y) => [...row].forEach((ch, x) => { if (ch !== '.') put(c, ix(i) + x, iy(i) + y, P[ch]); }));
}
function iconFn(i, fn, out = true) {
  for (let y = 0; y < 16; y++) for (let x = 0; x < 16; x++) { const col = fn(x, y); if (col) put(c, ix(i) + x, iy(i) + y, col); }
  if (out) outline(c, ix(i), iy(i), 16, 16, OUT);
}
// 0 equipo: escudo con ribete de oro y un tachón
icon(0, [
  '................',
  '..oooooooooooo..',
  '.oYGGGGGGGGGGgo.',
  '.oGRRRRRrrrrqgo.',
  '.oGRRRRYGrrrqgo.',
  '.oGRRRYGGgrrqgo.',
  '.oGRRRGGggrrqgo.',
  '.oGRRRRggrrrqgo.',
  '.oGRRRRrrrrrqgo.',
  '..oGRRRrrrrqgo..',
  '..oGRRRrrrrqgo..',
  '...oGRRrrrqgo...',
  '....oGRrrqgo....',
  '.....oGrqgo.....',
  '......oggo......',
  '.......oo.......',
]);
// 1 bolsa: de cuero, atada con cordón dorado
icon(1, [
  '................',
  '......oooo......',
  '.....oLBBko.....',
  '......oYgo......',
  '.....oGoogo.....',
  '....oLLBBBko....',
  '...oLLBBBBBko...',
  '..oLLBBBBBBkko..',
  '..oLBBBBBBBkko..',
  '.oLLBBBBBBBBkKo.',
  '.oLBBBBBBBBkkKo.',
  '.oLBBBBBBBBkkKo.',
  '.oBBBBBBBBkkKKo.',
  '..okBBBBBkkKKo..',
  '...ooKKKKKKoo...',
  '.....oooooo.....',
]);
// 2 diario: libro de tapa roja con broche y cinta
icon(2, [
  '................',
  '..ooooooooooo...',
  '.oqRRRRRRRRrPo..',
  '.oqRRrrrrrrrPo..',
  '.oqRrrYYYGrrPo..',
  '.oqRrrYggGrrPo..',
  '.oqRrrGGGgrrPo..',
  '.oqRrrrrrrrrPo..',
  '.oqRrrrrrrrrpo..',
  '.oqRrrrrrrrrpo..',
  '.oqRrrrrrrrrpo..',
  '.oqRrrrrrrrrpo..',
  '.oqqqqqqqqqqno..',
  '.oooooocooooo...',
  '......occo......',
  '.......oo.......',
]);
// 3 mapa: pergamino plegado con un camino y la cruz
icon(3, [
  '................',
  '................',
  '.oooooooooooooo.',
  '.oPPPPpPPPPpPno.',
  '.oPrPPpPPPPpPno.',
  '.oPPrPpPPPPpPno.',
  '.oPPPrpPPPPpPno.',
  '.oPPPPrPPPPpPno.',
  '.oPPPPpPrPPpPno.',
  '.oPPPPpPPrPrPqo.',
  '.oPPPPpPPPPpqPo.',
  '.oPPPPpPPPPqPqo.',
  '.oppppnppppnnno.',
  '.oooooooooooooo.',
  '................',
  '................',
]);
// 4 colección: copa de oro
icon(4, [
  '................',
  '..oooooooooooo..',
  '.ooYYGGGGGGGgoo.',
  'oGoYGGGGGGGgbogo',
  'oGoYGGGGGGGgbogo',
  'oGooYGGGGGGgbogo',
  '.oGoYGGGGGGgboo.',
  '..ooYGGGGGggbo..',
  '....oYGGGGgbo...',
  '.....ooGGgoo....',
  '......oGgo......',
  '......oGgo......',
  '....ooGGggoo....',
  '...oKkkkkkkKo...',
  '...oKKKKKKKKo...',
  '....oooooooo....',
]);
// 5 opciones: engranaje
iconFn(5, (x, y) => {
  const dx = x - 7.5, dy = y - 7.5, rr = Math.hypot(dx, dy), a = Math.atan2(dy, dx);
  const tooth = Math.cos(a * 8) > 0.25;
  if (rr < 2.2 || rr > (tooth ? 7.4 : 5.6)) return null;
  const t = -(dx + dy) / (rr * 1.414);
  return t > 0.45 ? P.w : t > 0 ? P.l : t > -0.5 ? P.m : P.d;
});
// 6 caña: vara de madera, reel y la boya colgando
iconFn(6, (x, y) => {
  if (x + y === 15 && x >= 2 && x <= 13) return x < 7 ? P.L : P.B;
  if (x + y === 16 && x >= 3 && x <= 12) return P.k;
  if (x >= 3 && x <= 5 && y >= 9 && y <= 11) return x === 3 || y === 9 ? P.l : P.m;
  if (x === 14 && y >= 2 && y <= 10) return P.l;
  if (x >= 13 && x <= 15 && y >= 11 && y <= 13) return y === 11 ? P.w : y === 12 ? P.R : P.r;
  return null;
});
// 7 brújula: caja de bronce, esfera clara y aguja roja
iconFn(7, (x, y) => {
  const dx = x - 7.5, dy = y - 7.5, rr = Math.hypot(dx, dy);
  if (rr > 7) return null;
  if (rr > 5.2) return -(dx + dy) > 2 ? P.Y : (dx + dy) > 3 ? P.b : P.G;
  // aguja: hacia arriba a la derecha roja, abajo a la izquierda de acero
  const along = (dx - dy) / 1.414, across = (dx + dy) / 1.414;
  if (Math.abs(across) <= 1.0 - Math.abs(along) / 5 && Math.abs(along) <= 4.4) return along > 0 ? (across < 0 ? P.R : P.r) : (across < 0 ? P.l : P.d);
  return rr > 4.4 ? P.p : P.P;
});
// 8 accesorio vacío: collar con dije (silueta)
iconFn(8, (x, y) => {
  const dx = x - 7.5, dy = y - 1;
  const ring = Math.abs(Math.hypot(dx / 1.0, dy / 1.25) - 6.5) < 0.7 && y > 1;
  const gem = Math.abs(x - 7.5) + Math.abs(y - 11) <= 2.5;
  return ring ? P.e : gem ? P.E : null;
}, false);
// 9 arma vacía: espada (silueta)
iconFn(9, (x, y) => {
  if (x - y === 0 && x >= 5 && x <= 13) return P.e;
  if (x - y === 1 && x >= 6 && x <= 13) return P.E;
  if (x + y === 8 && x >= 2 && x <= 6) return P.e;
  if (x - y === 0 && x >= 1 && x <= 3) return P.E;
  return null;
}, false);
// 10 armadura vacía: peto (silueta)
icon(10, [
  '................',
  '................',
  '...ee......ee...',
  '..eeEe....eEee..',
  '..eEEEeeeeEEEe..',
  '...eEEEEEEEEe...',
  '...eEEEeEEEEe...',
  '...eEEEeEEEEe...',
  '...eEEEeEEEEe...',
  '....eEEeEEEe....',
  '....eEEeEEEe....',
  '....eeeeeeee....',
  '................',
  '................',
  '................',
  '................',
]);
// 11 corazón
iconFn(11, (x, y) => {
  const fx = x - 7.5, fy = y - 6.5;
  const inside = Math.hypot(fx + 3, fy) < 3.6 || Math.hypot(fx - 3, fy) < 3.6 || (fy >= 0 && Math.abs(fx) <= 6.6 - fy * 1.05);
  if (!inside || y > 13 || y < 2) return null;
  if ((x === 4 || x === 5) && (y === 4 || y === 5) && !(x === 5 && y === 5)) return P.w;
  return fx + fy < -1 ? P.R : fx + fy < 5 ? P.r : P.q;
});
// 12 cerrar: una cruz clara
iconFn(12, (x, y) => {
  const a = Math.abs(x - y), b = Math.abs(x + y - 15);
  if (x < 3 || x > 12 || y < 3 || y > 12) return null;
  return a <= 1 || b <= 1 ? (x + y < 15 ? P.P : P.p) : null;
});
// 13 estrella (puntos para repartir)
iconFn(13, (x, y) => {
  const dx = x - 7.5, dy = y - 8, a = Math.atan2(dy, dx) + Math.PI / 2, rr = Math.hypot(dx, dy);
  const k = Math.cos(a * 5) * 0.5 + 0.5;
  if (rr > 3 + 4.4 * Math.pow(k, 2.2)) return null;
  return -(dx + dy) > 1 ? P.Y : (dx + dy) > 2 ? P.g : P.G;
});

// --- R3.9a: los atributos de la pantalla de personaje ---
// 14 fuerza: un brazo que saca músculo (el hombro entra por la izquierda, el puño arriba a la derecha)
icon(14, [
  '................',
  '..........oooo..',
  '.........oLPLBo.',
  '.........oLLLBo.',
  '.........oBLLBo.',
  '..........oLLBo.',
  '....oooo..oLLBo.',
  '...oLPLLo.oLLBo.',
  '..oLLLLLLooLLBo.',
  'ooLLLLLLLLLLLBo.',
  'LLLLLLLLLLLLLBo.',
  'BBBBLLLLLLLLBko.',
  'kkkkBBBBBBBBkko.',
  'ooookkkkkkkkko..',
  '....ooooooooo...',
  '................',
]);
// 15 agilidad: una bota con un ala en el talón
icon(15, [
  '................',
  '......ooooooo...',
  '.....oPPPPPpno..',
  '.oo..okkkkkkko..',
  'oPwo.oLLLLLLBo..',
  'owwPooLLLLLLBo..',
  '.owwPoLLLLLLBo..',
  '..owwoLLLLLLBo..',
  '...oooLLLLLLLBo.',
  '.....oLLLLLLLLBo',
  '.....oLPLLLLLLBo',
  '.....oLLLLLLLLBo',
  '.....okkkkkkkkko',
  '......ooooooooo.',
  '................',
  '................',
]);
// 16 suerte: trébol de cuatro hojas con su tallo
iconFn(16, (x, y) => {
  const leaves = [[4.6, 4.0], [10.4, 4.0], [4.6, 9.4], [10.4, 9.4]];
  if ([[8, 12], [8, 13], [9, 14], [10, 15]].some(([sx, sy]) => sx === x && sy === y)) return P.u;
  let hit = null;
  for (const [cx, cy] of leaves) if (Math.hypot(x - cx, y - cy) < 3.4) hit = [cx, cy];
  if (!hit) return null;
  if (Math.abs(x - 7.5) < 0.6 || Math.abs(y - 6.7) < 0.6) return P.u;
  const t = -((x - hit[0]) + (y - hit[1]));
  return t > 1.8 ? P.V : t > -1.5 ? P.v : P.u;
});

encode(path.join(ROOT, 'assets/propio/menu.png'), c);
// Vista previa ×4 (para mirar las piezas de cerca)
if (process.argv.includes('--vista')) {
  const big = canvas(c.w * 4, c.h * 4, hex('#3a4a3a'));
  blit(big, c, 0, 0, c.w, c.h, 0, 0, 4);
  encode(process.argv[process.argv.indexOf('--vista') + 1], big);
}
console.log('assets/propio/menu.png');
