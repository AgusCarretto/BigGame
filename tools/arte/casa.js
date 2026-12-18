// La casa del protagonista (R3.12b): assets/propio/casa.png y data/art/casa.json (dónde está cada pieza), todo dibujado
// para esta habitación: la pared con vigas y friso, la ventana al campo (de día, al atardecer y de noche), el hogar de
// piedra con el retrato de la mamá, la cama de madera con su colcha de retazos, el baúl, la mesa puesta, el sillón...
// Los lee Interior ("atlas_extra" en data/rooms/interiores.json, que arma tools/mapas/interiores.js).
// Madera miel, contorno oscuro de 1 px, tonos contados y luz arriba a la izquierda (tools/arte/pincel.js).
// Uso: node tools/arte/casa.js
const fs = require('fs'), path = require('path');
const { encode, canvas, blit, hex, pal, put, get, col, mix, rect, rng, shade, outline, ell, box, any, fill, solid, wood, frame, knob, pack, OUT, W, FE, BR } = require('./pincel.js');
const ROOT = path.resolve(__dirname, '../..');
const A = {};

// ---------- Cama de madera con colcha de retazos: 60 × 98 ----------
A.cama = () => {
  const B = canvas(64, 100), r = rng(11);
  const X0 = 4, X1 = 59; // de poste a poste (56 px)
  // vetas de madera
  const wood = (x, y, w, h, base = 3, seed = 1) => { const q = rng(seed * 97 + x * 13 + y); const row = []; for (let j = 0; j < h; j++) row.push([q() * w | 0, 4 + (q() * 12 | 0), q()]);
    rect(B, x, y, w, h, (i, j) => { const [s, l, v] = row[j]; let t = base; if (v < 0.45 && i >= s && i < s + l) t -= 1; if (v > 0.85 && i >= s && i < s + l) t += 1; return W[Math.max(0, Math.min(5, t))]; }); };
  // --- respaldo: tablero con copete en arco ---
  const arch = x => { const u = (x - 31.5) / 24; return Math.round(5 + 7 * u * u); };
  for (let x = 8; x <= 55; x++) { const top = arch(x);
    for (let y = top; y < 34; y++) {
      const d = y - top; let t = d === 0 ? 5 : d === 1 ? 4 : d === 2 ? 3 : d === 3 ? 1 : 2;
      if (d > 3) { const plank = (x - 8) % 12; t = plank === 0 ? 1 : plank === 1 ? 4 : 3; if ((x * 13 + (y >> 2) * 7) % 17 < 2 && plank > 1) t -= 1; }
      put(B, x, y, W[t]);
    } }
  // sombra del copete y del colchón sobre el tablero
  for (let x = 8; x <= 55; x++) for (let y = 24; y < 34; y++) shade(B, x, y, -0.12 - (y - 24) * 0.03);
  // talla: un sol naciente con rayos (el hogar)
  const sun = [[31, 14], [32, 14], [30, 15], [31, 15], [32, 15], [33, 15], [29, 16], [30, 16], [31, 16], [32, 16], [33, 16], [34, 16]];
  sun.forEach(([x, y]) => put(B, x, y, y === 14 ? W[5] : W[4]));
  for (let x = 27; x <= 36; x++) put(B, x, 17, W[1]);
  [[31, 11], [32, 11], [31, 12], [32, 12], [27, 12], [28, 13], [36, 12], [35, 13], [25, 15], [26, 15], [37, 15], [38, 15]].forEach(([x, y]) => { put(B, x, y, W[5]); });
  [[33, 12], [29, 14], [37, 13], [39, 16], [27, 16]].forEach(([x, y]) => put(B, x, y, W[1]));
  // --- colchón y sábana bajera (se ven a los costados de la almohada) ---
  const SH = ['#8f8a9a', '#b9b3ba', '#ddd5cf', '#f3ecdf', '#fffaf0'].map(h => hex(h));
  rect(B, 9, 24, 46, 20, (i, j) => SH[j < 2 ? 3 : i < 2 ? 3 : i > 43 ? 1 : 2]);
  // --- almohada: dos, la de atrás asoma ---
  const pillow = (cx, cy, w, h, tone) => { for (let y = -h; y <= h; y++) for (let x = -w; x <= w; x++) {
      const u = Math.abs(x) / (w + 0.4), v = Math.abs(y) / (h + 0.4); if (Math.pow(u, 4.2) + Math.pow(v, 3.2) > 1) continue;
      const l = -x / w * 0.35 - y / h * 0.8; let t = l > 0.45 ? 4 : l > -0.25 ? 3 : l > -0.68 ? 2 : 1;
      put(B, cx + x, cy + y, tone[t]);
    } };
  const P = SH;
  pillow(31.5, 28, 20, 7, P);
  // pliegues y punto de costura de la almohada
  [[14, 23], [15, 24], [16, 24], [48, 23], [47, 24], [46, 24], [14, 32], [15, 31], [48, 32], [47, 31]].forEach(([x, y]) => put(B, x, y, SH[1]));
  for (let x = 24; x <= 38; x++) { const y = 29 + Math.round(1.6 * Math.sin((x - 24) / 14 * Math.PI)); put(B, x, y, SH[2]); if (x > 26 && x < 36) put(B, x, y + 1, SH[1]); }
  for (let x = 19; x <= 27; x++) put(B, x, 25, SH[4]);
  // contorno suave de la almohada
  for (let y = 18; y < 38; y++) for (let x = 8; x < 56; x++) { const a = Math.pow(Math.abs(x - 31.5) / 21.4, 4.2) + Math.pow(Math.abs(y - 28) / 8.4, 3.2); const b = Math.pow(Math.abs(x - 31.5) / 20.4, 4.2) + Math.pow(Math.abs(y - 28) / 7.4, 3.2); if (a <= 1 && b > 1) put(B, x, y, y > 28 ? hex('#6d6478') : hex('#9b93a2')); }
  // --- colcha de retazos ---
  const Q = { // oscuro, medio, claro, luz
    t: ['#7c2c24', '#a8452f', '#c9623f', '#e58a5c'], m: ['#9a6420', '#cc9335', '#e6b650', '#f7d780'],
    a: ['#2e4568', '#48698f', '#6a8fb4', '#97b8d2'], v: ['#47602f', '#688544', '#89a75c', '#b1c883'],
    c: ['#b29c78', '#dccba2', '#efe3c2', '#fff8e2'], p: ['#56304c', '#7c4a68', '#a26a88', '#c791a8'],
  };
  for (const k in Q) Q[k] = Q[k].map(h => hex(h));
  const plan = ['tcavmp', 'vmpctа'.replace('а', 'a'), 'acmtvc', 'mtvapm', 'pacmtv'];
  const qx = 8, qy = 43, cw = 8, ch = 8, n = 6, m = 5;
  const patch = (k, px, py, i, j, kind) => { // color de un punto del retazo con su dibujo
    const q = Q[k]; let t = 1;
    if (j === 0 || i === 0) t = 2; if (j === ch - 1 || i === cw - 1) t = 0;
    if (i === 0 && j === 0) t = 3;
    const a = i - 3.5, b = j - 3.5;
    if (t === 1) {
      if (kind === 0 && (i + j) % 4 === 0 && (i - j + 8) % 4 === 0) t = 3;
      if (kind === 1 && (Math.abs(Math.abs(a) + Math.abs(b) - 2) < 0.6)) t = 3;
      if (kind === 2 && i % 3 === 1) t = 2;
      if (kind === 3 && Math.abs(a) < 1 && Math.abs(b) < 2.6 || kind === 3 && Math.abs(b) < 1 && Math.abs(a) < 2.6) t = 3;
      if (kind === 4 && j % 3 === 1) t = 2;
    }
    return q[t];
  };
  for (let R = 0; R < m; R++) for (let C = 0; C < n; C++) { const k = plan[R][C], kind = (R * 2 + C * 3 + (R * C) % 2) % 5;
    for (let j = 0; j < ch; j++) for (let i = 0; i < cw; i++) put(B, qx + C * cw + i, qy + R * ch + j, patch(k, C, R, i, j, kind)); }
  // dobladillo: la colcha vuelta hacia atrás y la sábana doblada encima
  for (let x = 7; x <= 56; x++) { const s = Math.round(Math.sin(x / 5.2) * 0.7);
    for (let y = 37 + s; y <= 42 + s; y++) { const d = y - 37 - s; put(B, x, y, SH[d === 0 ? 4 : d < 3 ? 3 : d === 3 ? 2 : d === 4 ? 1 : 0]); }
    put(B, x, 43 + s, mix([...col(B, x, 43 + s)], hex('#1c0f1e'), 0.35)); }
  // puntillas de la sábana
  for (let x = 9; x <= 55; x += 4) { put(B, x, 40 + Math.round(Math.sin(x / 5.2) * 0.7), SH[4]); put(B, x + 1, 41 + Math.round(Math.sin(x / 5.2) * 0.7), hex('#c9879a')); }
  // volumen del cuerpo de la colcha: lomo claro a la izquierda, caída oscura a los costados y abajo
  for (let y = 43; y < 83; y++) for (let x = 8; x < 56; x++) { const u = (x - 31.5) / 24; let k = 0;
    if (u < -0.86) k = -0.1; else if (u < -0.2) k = 0.06; else if (u > 0.9) k = -0.34; else if (u > 0.74) k = -0.2; else if (u > 0.45) k = -0.07;
    if (y > 79) k -= 0.16; if (k) shade(B, x, y, k); }
  // arrugas largas
  for (let i = 0; i < 14; i++) { shade(B, 40 + (i >> 1), 50 + i, -0.16); shade(B, 41 + (i >> 1), 50 + i, 0.14); }
  for (let i = 0; i < 12; i++) { shade(B, 16 + (i >> 2), 60 + i, -0.14); shade(B, 17 + (i >> 2), 60 + i, 0.12); }
  // ribete de la colcha, que cuelga a los costados con ondas
  for (let y = 43; y < 84; y++) { const s = (y % 9) < 5 ? 1 : 0; for (const [bx, dir] of [[7, -1], [56, 1]]) for (let e = 0; e <= 1 + s; e++) put(B, bx + dir * e, y, Q.t[e === 1 + s ? 0 : dir < 0 ? 2 : 1]); }
  // --- piecera: baranda de madera con tablero ---
  for (let x = 8; x <= 55; x++) { const dip = Math.round(2 * Math.pow((x - 31.5) / 24, 2)); const top = 80 - 2 + dip;
    for (let y = top; y < 95; y++) { const d = y - top; let t = d === 0 ? 5 : d < 3 ? 4 : d === 3 ? 3 : d === 4 ? 1 : 2; if (d > 4) { t = (x - 8) % 12 === 0 ? 1 : (x - 8) % 12 === 1 ? 3 : 2; if ((y * 11 + (x >> 3) * 5) % 13 < 2) t = 1; if (y > 91) t = y === 92 ? 3 : 1; } put(B, x, y, W[t]); } }
  // vaciado del tablero: tres rombos tallados
  [19.5, 31.5, 43.5].forEach(cx => { for (let y = -3; y <= 3; y++) for (let x = -5; x <= 5; x++) { const d = Math.abs(x) * 0.6 + Math.abs(y); if (d <= 3.2) put(B, Math.floor(cx) + x, 87 + y, W[d > 2.3 ? (y < 0 || (y === 0 && x < 0) ? 5 : 1) : d < 1 ? 4 : 3]); } });
  // --- postes torneados con perilla ---
  const post = (x, y0, y1) => { for (let y = y0 + 7; y <= y1; y++) for (let i = 0; i < 6; i++) { const ring = (y - y0) % 15 === 8 || (y - y0) % 15 === 9; let t = [2, 4, 4, 3, 2, 1][i]; if (ring) t = Math.min(5, t + 1); if ((y - y0) % 15 === 10) t = Math.max(0, t - 2); put(B, x + i, y, W[t]); }
    for (let j = -4; j <= 3; j++) for (let i = -4; i <= 3; i++) { const a = i + 0.5, b = j + 0.5; if (a * a + b * b > 15) continue; const l = -a * 0.6 - b * 0.9; put(B, x + 3 + i, y0 + 4 + j, W[l > 2.2 ? 5 : l > 0.6 ? 4 : l > -1.4 ? 3 : l > -2.6 ? 2 : 1]); } };
  post(3, 8, 36); post(55, 8, 36);
  post(3, 73, 97); post(55, 73, 97);
  // ropa de cama encima de los postes de atrás no; contorno general
  outline(B);
  return B;
};

// ---------- Baúl de guardado: 48 × 42, cerrado y abierto ----------
function cofre(open) {
  const C = canvas(48, 46), r = rng(5);
  const x0 = 3, x1 = 44, yb = 43; // base
  const bodyTop = 24;
  const plank = (x, y, w, h, tones, seed) => { const q = rng(seed); for (let j = 0; j < h; j++) { const s = q() * w | 0, l = 5 + (q() * 14 | 0), v = q(); for (let i = 0; i < w; i++) { let t = tones(i, j); if (v < 0.6 && i >= s && i < s + l) t -= 1; put(C, x + i, y + j, W[Math.max(0, Math.min(5, t))]); } } };
  // cuerpo: dos tablones
  plank(x0, bodyTop, x1 - x0 + 1, 9, (i, j) => j === 0 ? 4 : j === 8 ? 1 : 3, 3);
  plank(x0, bodyTop + 9, x1 - x0 + 1, 9, (i, j) => j === 0 ? 3 : j === 8 ? 1 : 2, 8);
  if (!open) {
    // tapa abovedada: se ve el lomo (arriba, claro) y el frente
    const hgt = 19;
    for (let j = 0; j < hgt; j++) { const u = j / (hgt - 1); const inset = j === 0 ? 4 : j === 1 ? 2 : j === 2 ? 1 : 0;
      for (let x = x0 - 1 + inset; x <= x1 + 1 - inset; x++) { let t = u < 0.12 ? 3 : u < 0.5 ? 4 : u < 0.72 ? 3 : 2; if (j === 6 || j === 12) t -= 2; if (j === 7 || j === 13) t += 1; if ((j * 7 + ((x + j * 5) >> 3) * 3) % 11 < 2) t -= 1; put(C, x, 4 + j, W[Math.max(0, Math.min(5, t))]); } }
    for (let x = x0 + 2; x <= x0 + 16; x++) put(C, x, 8, W[5]);
    // junta de la tapa
    rect(C, x0 - 1, 22, x1 - x0 + 3, 1, W[5]); rect(C, x0 - 1, 23, x1 - x0 + 3, 1, W[0]);
  }
  // flejes de hierro con remaches
  const strap = x => { const y0 = open ? bodyTop : 4; for (let y = y0; y <= yb - 1; y++) for (let i = 0; i < 5; i++) { let t = [3, 3, 2, 2, 1][i]; if (!open && y < 10) t = Math.min(4, t + 1); if (y === 23 && !open) t = 0; put(C, x + i, y, FE[t]); }
    [7, 18, 27, 38].forEach(y => { if (open && y < 24) return; put(C, x + 2, y, FE[4]); put(C, x + 3, y, FE[3]); put(C, x + 2, y + 1, FE[1]); put(C, x + 3, y + 1, FE[0]); }); };
  strap(x0 + 5); strap(x1 - 9);
  // cantoneras de bronce
  for (const [cx, dx] of [[x0, 1], [x1, -1]]) for (let j = 0; j < 6; j++) for (let i = 0; i + j < 6; i++) { put(C, cx + dx * i, yb - 2 - j, BR[i === 0 && dx > 0 || j === 5 - i ? 3 : 2]); if (j === 0) put(C, cx + dx * i, yb - 2, BR[1]); }
  // zócalo y patas
  rect(C, x0, yb - 1, x1 - x0 + 1, 1, W[1]);
  rect(C, x0 + 1, yb, 6, 2, W[1]); rect(C, x1 - 6, yb, 6, 2, W[1]);
  // manija de los costados
  // cerradura
  const lx = 19, ly = open ? 25 : 19;
  rect(C, lx, ly, 10, 11, (i, j) => BR[i === 0 || j === 0 ? 3 : i === 9 || j === 10 ? 1 : 2]);
  put(C, lx, ly, BR[4]); put(C, lx + 1, ly + 1, BR[4]); put(C, lx + 2, ly + 1, BR[3]);
  rect(C, lx + 4, ly + 3, 2, 2, OUT); rect(C, lx + 4, ly + 5, 2, 3, OUT); put(C, lx + 3, ly + 4, OUT); put(C, lx + 6, ly + 4, OUT);
  [[1, 9], [8, 1], [8, 9]].forEach(([a, b]) => put(C, lx + a, ly + b, BR[0]));
  outline(C);
  return C;
}
A.cofre = () => cofre(false);
A.cofre_abierto = () => cofre(true);

// ---------- Ventana de campo con cortinas a cuadros y macetas (80 × 62); hora: dia, tarde, noche ----------
function ventana(hora) { const c = canvas(80, 64);
  const gx = 17, gy = 8, gw = 46, gh = 38;
  const SKY = { dia: pal('#8fc7e0', '#a9d8e8', '#c8e8ee', '#e6f5ee'), tarde: pal('#c8668a', '#e2867a', '#f3ab6c', '#fbd48a'), noche: pal('#141c40', '#1a2650', '#243462', '#304374') }[hora];
  const HILL = { dia: pal('#7fa860', '#5d8a4c', '#456e42'), tarde: pal('#9a6a5c', '#74505a', '#543c50'), noche: pal('#1c3040', '#162634', '#101c2a') }[hora];
  // marco de madera
  wood(c, gx - 5, gy - 5, gw + 10, gh + 10, { base: 3, seed: 4 }); frame(c, gx - 5, gy - 5, gw + 10, gh + 10, W[5], W[1]); frame(c, gx - 1, gy - 1, gw + 2, gh + 2, W[1], W[4]);
  for (let y = 0; y < gh; y++) for (let x = 0; x < gw; x++) { let k = SKY[Math.min(3, Math.floor((y + ((x + y) % 2) * 1.4) / 8))];
    const h1 = 27 + Math.round(3 * Math.sin(x / 8) + 1.5 * Math.sin(x / 3.1)), h2 = 32 + Math.round(2 * Math.sin(x / 6 + 2)); if (y >= h1) k = HILL[y === h1 ? 0 : 1]; if (y >= h2) k = HILL[2]; put(c, gx + x, gy + y, k); }
  if (hora === 'dia') for (const [x, y, w] of [[6, 8, 10], [8, 6, 6], [28, 13, 11], [31, 11, 6]]) rect(c, gx + x, gy + y, w, 2, hex('#ffffff'));
  if (hora === 'tarde') { fill(c, ell(gx + 33, gy + 23, 6, 6), (x, y) => y < gy + 27 ? hex('#fff0b0') : null); rect(c, gx + 5, gy + 9, 12, 1, hex('#f7c08a')); rect(c, gx + 26, gy + 12, 14, 1, hex('#f7c08a')); }
  if (hora === 'noche') { for (const [x, y] of [[4, 5], [12, 11], [19, 4], [27, 15], [40, 8], [8, 18], [33, 21], [16, 20], [43, 17]]) put(c, gx + x, gy + y, hex((x + y) % 3 ? '#cfd8f0' : '#8f9cc8')); fill(c, (x, y) => Math.hypot(x - gx - 34, y - gy - 8) < 5 && Math.hypot(x - gx - 37, y - gy - 6.5) > 4.4, hex('#fbf3c8')); rect(c, gx + 9, gy + 30, 2, 2, hex('#ffcf70')); rect(c, gx + 38, gy + 33, 2, 1, hex('#ffcf70')); }
  // travesaños y reflejo
  rect(c, gx + 21, gy, 4, gh, (i) => W[[4, 3, 3, 1][i]]); rect(c, gx, gy + 17, gw, 3, (i, j) => W[[4, 3, 1][j]]); rect(c, gx + 21, gy + 17, 4, 3, W[4]);
  if (hora !== 'noche') for (const [x, y] of [[3, 13], [4, 12], [5, 11], [6, 10], [4, 14], [5, 13], [6, 12], [29, 32], [30, 31], [31, 30], [32, 29]]) put(c, gx + x, gy + y, hex('#ffffff'));
  // cortinas a cuadros, recogidas a los costados
  const CU = pal('#8c2f2c', '#b8473a', '#d9705a', '#f2b496', '#fbe3cb');
  for (const s of [-1, 1]) for (let y = 0; y < 43; y++) { const open = y < 27 ? 17 - Math.round(9 * Math.sin(y / 27 * Math.PI / 2)) : 8 + Math.round((y - 27) * 0.28); const ex = s < 0 ? gx - 8 : gx + gw + 7;
    for (let i = 0; i < open; i++) { const x = ex - s * i, fold = (i + Math.round(y * (y < 27 ? 0.18 : -0.1))) % 5; const ch = (Math.floor(i / 2) % 2) + (Math.floor(y / 2) % 2); let t = ch === 2 ? 1 : ch === 1 ? 2 : 4; if (fold === 0) t = Math.max(0, t - 2); if (fold === 1) t = Math.max(0, t - 1); if (i === open - 1) t = Math.min(4, t + 1); put(c, x, 5 + y, CU[t]); }
    if (y === 27 || y === 28) for (let i = -1; i < 9; i++) put(c, ex - s * i, 5 + y, y === 27 ? BR[3] : BR[1]); }
  // cenefa: volado corto
  for (let x = gx - 8; x <= gx + gw + 7; x++) { const l = 6 + ((x % 6) < 3 ? 1 : 0); for (let y = 0; y < l; y++) { const ch = (Math.floor(x / 2) % 2) + (Math.floor(y / 2) % 2); let t = ch === 2 ? 1 : ch === 1 ? 2 : 4; if (x % 6 === 5) t = Math.max(0, t - 1); if (y === l - 1) t = 0; put(c, x, 4 + y, CU[t]); } }
  rect(c, gx - 11, 2, gw + 22, 2, (i, j) => W[j ? 2 : 5]); for (const x of [gx - 13, gx + gw + 11]) rect(c, x, 1, 3, 4, (i, j) => BR[i + j < 2 ? 4 : i + j < 4 ? 2 : 1]);
  // alféizar con tres macetitas
  wood(c, gx - 8, 50, gw + 16, 5, { base: 4, seed: 9, luz: 1 }); rect(c, gx - 6, 55, gw + 12, 1, W[1]);
  const pot = (x, f) => { rect(c, x, 43, 8, 2, pal('#e08a5a', '#c4683f')[0]); rect(c, x + 1, 45, 6, 5, (i) => pal('#d67c4e', '#c4683f', '#c4683f', '#a8502f', '#8a3d28', '#7a3424')[i]); rect(c, x, 44, 8, 1, hex('#8a3d28'));
    const G = pal('#2f5a35', '#4c8246', '#79ab5a'); for (const [a, b, k] of [[1, -1, 1], [3, -2, 1], [5, -1, 0], [2, -3, 2], [4, -4, 1], [0, -2, 2], [6, -3, 1], [7, -2, 0], [3, -5, 2], [5, -5, 1], [1, -4, 1]]) { put(c, x + a, 43 + b, G[k]); put(c, x + a, 42 + b, G[Math.min(2, k + 1)]); }
    for (const [a, b] of f.p) { put(c, x + a, 43 + b, f.c[0]); put(c, x + a + 1, 43 + b, f.c[1]); put(c, x + a, 44 + b, f.c[1]); put(c, x + a + 1, 44 + b, f.c[2]); } };
  pot(gx + 5, { p: [[0, -5], [4, -7], [6, -4]], c: pal('#ffd0d8', '#ee7f96', '#c2506c') }); pot(gx + 19, { p: [[2, -8], [5, -6], [0, -6]], c: pal('#fff4c0', '#f4c646', '#c88a28') }); pot(gx + 33, { p: [[1, -6], [5, -7], [3, -4]], c: pal('#d8d4ff', '#8f86dc', '#5f56a8') });
  outline(c); return c; }
A.ventana_dia = () => ventana('dia'); A.ventana_tarde = () => ventana('tarde'); A.ventana_noche = () => ventana('noche');

// ---------- Alfombra ovalada trenzada (144 × 84) ----------
A.alfombra = () => { const c = canvas(148, 88), cx = 74, cy = 44, RX = 72, RY = 42; const R = [pal('#6b2a2c', '#8f3c36', '#b25a48'), pal('#96662a', '#b5853e', '#cfa660'), pal('#968264', '#b8a37e', '#cfbd98'), pal('#3a5470', '#4f7089', '#7092a6'), pal('#968264', '#b8a37e', '#cfbd98'), pal('#7a3430', '#a04a3c', '#c46a50'), pal('#4d6238', '#6c8650', '#94aa70'), pal('#a8752e', '#cc9a48', '#e6c078')];
  fill(c, ell(cx, cy, RX, RY), (x, y) => { const dx = (x + 0.5 - cx) / RX, dy = (y + 0.5 - cy) / RY, d = Math.hypot(dx, dy), ring = (1 - d) * 15; const i = Math.floor(ring), f = ring - i; const a = Math.atan2(dy, dx), per = Math.max(6, Math.round(d * 56)); const tw = ((a / (2 * Math.PI) + 1) * per + f * 0.9 + (i % 2) * 0.5) % 1; const P = R[i % 8]; let t = f < 0.14 ? 0 : tw < 0.22 ? 0 : tw < 0.6 ? 1 : 2; if (d > 0.985) t = 0; return P[t]; });
  for (let y = 0; y < 88; y++) for (let x = 0; x < 148; x++) if (get(c, x, y)) { const s = (y - cy) / RY; if (s > 0.55) shade(c, x, y, -0.07); }
  outline(c, hex('#3a2028')); return c; };

// ---------- Mesa con mantel (92 × 52) ----------
A.mesa = () => { const c = canvas(96, 54); const CL = pal('#a8937c', '#cdbb9d', '#e8dcc0', '#f7f0dc', '#ffffff'), RE = pal('#8c2f2c', '#b8473a', '#d9705a');
  for (const x of [8, 80]) { wood(c, x, 34, 8, 18, { base: 2, v: 8, seed: x }); rect(c, x, 34, 2, 18, W[3]); rect(c, x + 6, 34, 2, 18, W[1]); rect(c, x - 1, 49, 10, 3, (i, j) => W[j ? 1 : 3]); }
  rect(c, 16, 36, 64, 4, (i, j) => W[j < 2 ? 1 : 0]);
  // tapa de madera que asoma y mantel encima
  wood(c, 2, 8, 92, 26, { base: 4, h: 9, seed: 3 }); rect(c, 2, 34, 92, 4, (i, j) => W[j === 0 ? 5 : j < 3 ? 2 : 1]);
  rect(c, 12, 6, 72, 28, (i, j) => { const m = i % 12, n = j % 10; const line = m === 5 || m === 6 || n === 4 || n === 5, cross = (m === 5 || m === 6) && (n === 4 || n === 5); return cross ? RE[1] : line ? mix(RE[2], CL[3], 0.35) : CL[3]; });
  rect(c, 12, 6, 72, 1, CL[4]);
  for (let x = 12; x < 84; x++) { const l = 11 + Math.round(1.4 * Math.sin(x / 4.2)); for (let j = 0; j < l; j++) { const fold = Math.sin(x / 4.2); let k = CL[fold > 0.5 ? 3 : fold > -0.4 ? 2 : 1]; const m = (x - 12) % 12; if (m === 5 || m === 6) k = mix(RE[fold > 0 ? 1 : 0], k, 0.25); if (j === l - 3) k = RE[fold > 0 ? 1 : 0]; if (j === 0) k = CL[4]; if (j === l - 1) k = CL[0]; put(c, x, 34 + j, k); } }
  outline(c); return c; };
// ---------- Comida de la mesa ----------
A.pan = () => { const c = canvas(34, 20); wood(c, 2, 9, 29, 8, { base: 3, h: 8, seed: 6 }); frame(c, 2, 9, 29, 8, W[5], W[1]); solid(c, ell(14, 8.5, 11, 6.2), pal('#7a4420', '#a8662c', '#d1904a', '#eab76e', '#fbdc9c'), { R: 5, amb: 0.5 }); for (const x of [8, 13, 18]) { for (let i = 0; i < 4; i++) { put(c, x + i, 8 - i, hex('#fbe6b4')); put(c, x + i, 9 - i, hex('#8a5424')); } }
  solid(c, ell(27, 12, 3.6, 3.4), pal('#b9833c', '#e0b25c', '#f7dc96', '#fff6d0'), { R: 3 }); outline(c); return c; };
A.jarra = () => { const c = canvas(26, 40); const G = pal('#2f5a35', '#4c8246', '#79ab5a');
  for (const [a, b, x, y] of [[12, 24, 5, 10], [13, 24, 10, 5], [14, 24, 17, 5], [14, 24, 21, 11], [13, 22, 13, 9]]) { const n = Math.max(Math.abs(x - a), Math.abs(y - b)); for (let i = 0; i <= n; i++) put(c, a + (x - a) * i / n, b + (y - b) * i / n, G[i % 4 ? 1 : 2]); }
  for (const [x, y] of [[7, 15], [17, 14], [10, 12], [19, 17], [6, 18]]) { rect(c, x, y, 3, 2, G[2]); put(c, x + 1, y + 1, G[0]); }
  const fl = (x, y, p) => { for (const [a, b] of [[0, -2], [2, 0], [0, 2], [-2, 0], [-1, -1], [1, -1], [1, 1], [-1, 1], [0, -1], [1, 0], [0, 1], [-1, 0]]) put(c, x + a, y + b, p[b < 0 ? 2 : b > 0 ? 0 : 1]); put(c, x, y, hex('#f7d050')); };
  const D = pal('#c9c0d8', '#f0ecf8', '#ffffff'), V = pal('#5f56a8', '#8f86dc', '#c0baf4'), R = pal('#a83a50', '#e0647c', '#ffa6b2'); fl(5, 9, D); fl(10, 5, R); fl(17, 4, V); fl(21, 10, D); fl(14, 10, D); fl(8, 13, V); fl(18, 14, R);
  const J = pal('#3c5f86', '#5f88ac', '#a9c4d4', '#e6eef0', '#ffffff'); solid(c, any(ell(13, 30, 7, 7.5), (x, y) => x > 9 && x < 17 && y > 19 && y < 27), J, { R: 4, amb: 0.66 }); rect(c, 8, 20, 10, 2, J[4]); rect(c, 7, 29, 12, 1, J[0]); rect(c, 7, 32, 12, 1, J[0]); for (let x = 7; x < 19; x += 3) put(c, x + 1, 30 + (x % 2), J[0]);
  for (const [x, y] of [[20, 24], [21, 25], [22, 26], [22, 27], [22, 28], [21, 29], [20, 30]]) { put(c, x, y, J[2]); put(c, x - 1, y, J[1]); } outline(c); return c; };
A.tazon = () => { const c = canvas(20, 14); solid(c, (x, y) => y > 5 && ell(10, 5, 8, 7.4)(x, y), pal('#6a3420', '#9a5230', '#c87a48', '#eaa874'), { R: 4 }); fill(c, ell(10, 5, 8, 2.6), hex('#eaa874')); fill(c, ell(10, 5.2, 6.6, 1.8), hex('#c4542c')); rect(c, 7, 4, 2, 1, hex('#f0b048')); put(c, 12, 5, hex('#6c8650')); put(c, 10, 5, hex('#f0b048')); outline(c); return c; };

// ---------- Cómoda con espejo, aparador con vajilla, ropero ----------
A.comoda = () => { const c = canvas(64, 46); wood(c, 3, 2, 58, 11, { base: 4, h: 6, seed: 5 }); rect(c, 3, 2, 58, 1, W[5]); rect(c, 3, 13, 58, 2, (i, j) => W[j ? 1 : 5]); wood(c, 4, 15, 56, 26, { base: 2, seed: 8 });
  for (const y of [17, 29]) for (const x of [6, 33]) { wood(c, x, y, 25, 10, { base: 3, seed: x + y }); frame(c, x, y, 25, 10, W[4], W[1]); knob(c, x + 11, y + 3); }
  rect(c, 4, 40, 56, 1, W[1]); for (const x of [4, 54]) rect(c, x, 41, 6, 4, (i, j) => W[i < 2 ? 3 : j > 2 ? 0 : 1]); outline(c); return c; };
A.aparador = () => { const c = canvas(56, 84); wood(c, 3, 3, 50, 44, { base: 1, seed: 4, v: 10 });
  wood(c, 1, 1, 54, 6, { base: 4, seed: 2, luz: 1 }); rect(c, 3, 7, 50, 2, W[0]); for (const x of [3, 49]) { wood(c, x, 7, 4, 40, { base: 3, v: 4, seed: x }); }
  const shelf = y => { wood(c, 5, y, 46, 3, { base: 4, seed: y, luz: 1 }); rect(c, 7, y + 3, 42, 2, W[0]); }; shelf(23); shelf(41);
  const P = pal('#3c5f86', '#7fa3bd', '#d4e2e4', '#f7fafa', '#ffffff'); const plate = (x, y, r) => { solid(c, ell(x, y, r, r), P, { R: 2, amb: 0.72 }); fill(c, (a, b) => { const d = Math.hypot(a - x, b - y); return d < r - 1.6 && d > r - 2.8; }, P[0]); put(c, x - 1, y - 1, P[4]); put(c, x, y, P[1]); };
  plate(14, 16.5, 6); plate(28, 16, 6.6); plate(42, 16.5, 6);
  const jar = (x, y, w, h, p, lid) => { rect(c, x, y, w, h, i => p[i === 0 ? 3 : i < w / 2 ? 2 : i < w - 1 ? 1 : 0]); rect(c, x, y - 2, w, 2, (i, j) => lid[j ? 0 : 1]); put(c, x + 1, y + 2, hex('#ffffff')); rect(c, x + 1, y + h - 4, w - 2, 2, hex('#f2e6cc')); };
  jar(9, 31, 7, 10, pal('#6a2030', '#a03442', '#cc5a54', '#f09a84'), pal('#a8752e', '#e6c078')); jar(18, 33, 6, 8, pal('#8a5a1c', '#c88a2e', '#eeb64e', '#ffe09a'), pal('#8c2f2c', '#d9705a')); jar(26, 31, 7, 10, pal('#34502e', '#527a44', '#7ea45e', '#b4cc8c'), pal('#a8752e', '#e6c078'));
  for (const x of [36, 43]) { solid(c, (a, b) => a > x && a < x + 6 && b > 35 && b < 41, P, { R: 2, amb: 0.7 }); put(c, x + 6, 37, P[2]); put(c, x + 6, 38, P[1]); rect(c, x + 1, 37, 4, 1, P[0]); }
  // mesada y puertas
  wood(c, 1, 46, 54, 8, { base: 4, h: 4, seed: 12 }); rect(c, 1, 46, 54, 1, W[5]); rect(c, 1, 53, 54, 2, (i, j) => W[j ? 0 : 5]); wood(c, 3, 55, 50, 25, { base: 2, seed: 7 });
  for (const x of [5, 29]) { wood(c, x, 57, 22, 21, { base: 3, seed: x }); frame(c, x, 57, 22, 21, W[4], W[1]); frame(c, x + 3, 60, 16, 15, W[1], W[4]); } knob(c, 22, 66); knob(c, 31, 66); for (const x of [3, 47]) rect(c, x, 79, 6, 4, (i, j) => W[i < 2 ? 3 : j > 2 ? 0 : 1]); outline(c); return c; };
A.ropero = () => { const c = canvas(48, 88); for (let i = 0; i < 46; i++) { const d = Math.round(3 * ((i - 22.5) / 22.5) ** 2); for (let j = d; j < 9; j++) put(c, 1 + i, 1 + j, W[j === d ? 5 : j === d + 1 ? 4 : j === 8 ? 1 : 3]); }
  wood(c, 3, 10, 42, 72, { base: 2, seed: 3 }); rect(c, 3, 10, 42, 2, W[0]); for (const x of [5, 25]) { wood(c, x, 13, 18, 64, { base: 3, v: 9, seed: x }); frame(c, x, 13, 18, 64, W[4], W[1]); frame(c, x + 3, 17, 12, 24, W[1], W[5]); frame(c, x + 3, 46, 12, 26, W[1], W[5]); }
  // una flor tallada en cada puerta
  for (const x of [14, 34]) for (const [a, b, t] of [[0, -3, 5], [0, 3, 4], [-3, 0, 5], [3, 0, 4], [-2, -2, 4], [2, -2, 4], [-2, 2, 4], [2, 2, 1], [0, 0, 5], [0, -2, 4], [-2, 0, 4], [1, 1, 1]]) put(c, x + a, 29 + b, W[t]);
  knob(c, 20, 42); knob(c, 25, 42); rect(c, 3, 80, 42, 2, (i, j) => W[j ? 1 : 4]); for (const x of [3, 39]) rect(c, x, 82, 6, 4, (i, j) => W[i < 2 ? 3 : j > 2 ? 0 : 1]); outline(c); return c; };
A.mesita = () => { const c = canvas(34, 34); wood(c, 2, 2, 30, 9, { base: 4, h: 5, seed: 5 }); rect(c, 2, 2, 30, 1, W[5]); rect(c, 2, 11, 30, 2, (i, j) => W[j ? 1 : 5]); for (const x of [4, 25]) rect(c, x, 13, 5, 19, (i, j) => W[j === 18 ? 1 : [4, 3, 3, 2, 1][i]]); wood(c, 9, 13, 16, 9, { base: 3, seed: 2 }); frame(c, 9, 13, 16, 9, W[4], W[1]); knob(c, 16, 16); wood(c, 8, 26, 18, 3, { base: 2, seed: 6 }); rect(c, 8, 26, 18, 1, W[4]); outline(c); return c; };
// ---------- Estante de pared con libros y cositas ----------
A.estante = () => { const c = canvas(72, 34); const bk = (x, h, p, tilt) => { for (let j = 0; j < h; j++) for (let i = 0; i < 5; i++) put(c, x + i + (tilt ? Math.round((h - j) * 0.25) : 0), 24 - h + j, p[j === 0 ? 2 : i === 0 ? 2 : i === 4 ? 0 : 1]); for (const j of [3, h - 4]) for (let i = 0; i < 5; i++) put(c, x + i + (tilt ? Math.round((h - j) * 0.25) : 0), 24 - h + j, hex('#e6c078')); };
  const C = [pal('#6a2030', '#9c3442', '#c85c5c'), pal('#2e4a6c', '#48709a', '#78a0c0'), pal('#4d6238', '#6c8650', '#94aa70'), pal('#8a5a1c', '#c08a34', '#e6b65c'), pal('#4e2f52', '#744c78', '#a078a0')];
  [[6, 16, 0], [11, 18, 1], [16, 15, 2], [21, 17, 3]].forEach(([x, h, k]) => bk(x, h, C[k])); bk(26, 15, C[4], true);
  // caballito de madera tallado
  for (const [x, y, w, h, t] of [[42, 14, 10, 5, 4], [50, 9, 4, 7, 4], [53, 10, 4, 3, 4], [42, 19, 2, 4, 3], [50, 19, 2, 4, 3], [39, 14, 3, 5, 2], [50, 8, 2, 1, 5], [42, 14, 10, 1, 5], [40, 23, 15, 1, 2]]) rect(c, x, y, w, h, W[t]); put(c, 54, 11, OUT); rect(c, 45, 15, 4, 3, hex('#b8473a')); rect(c, 45, 15, 4, 1, hex('#d9705a'));
  solid(c, (x, y) => ell(63, 19, 4, 4.6)(x, y), pal('#2c4a6e', '#44709c', '#6d9cc4', '#a8cce4'), { R: 3 }); rect(c, 61, 12, 4, 3, hex('#6d9cc4')); rect(c, 60, 12, 6, 1, hex('#a8cce4'));
  wood(c, 2, 24, 68, 4, { base: 4, seed: 3, luz: 1 }); for (const x of [10, 58]) { rect(c, x, 28, 4, 2, W[2]); rect(c, x + 1, 30, 2, 2, W[1]); } outline(c); return c; };
// ---------- Perchero con capa, sombrero y morral ----------
A.perchero = () => { const c = canvas(58, 52); wood(c, 3, 4, 52, 6, { base: 3, seed: 2, luz: 1 }); const CA = pal('#22384e', '#325270', '#4a7294', '#7099b4');
  for (let y = 0; y < 38; y++) { const w = 5 + Math.round(y * 0.17 + (y > 4 ? 2 : 0)); for (let i = -w; i <= w; i++) { const f = Math.sin(i * 1.05 + y * 0.03); put(c, 15 + i, 9 + y, CA[y === 37 ? 0 : f > 0.5 ? 2 : f > -0.45 ? 1 : 0]); } } fill(c, ell(15, 11, 6, 4), (x, y) => CA[y < 11 ? 3 : 2]); rect(c, 14, 14, 3, 3, BR[3]); put(c, 16, 16, BR[1]);
  solid(c, ell(41, 12, 11.5, 4), pal('#8a6a2c', '#c09a48', '#e6c678', '#f9e6ac'), { R: 2.6 }); solid(c, ell(41, 8.5, 6.5, 5.5), pal('#8a6a2c', '#c09a48', '#e6c678', '#f9e6ac'), { R: 4 }); rect(c, 35, 10, 13, 2, hex('#a83a38'));
  for (let i = 0; i < 12; i++) { put(c, 35 + Math.round(i * 0.3), 16 + i, W[2]); put(c, 47 - Math.round(i * 0.3), 16 + i, W[1]); } solid(c, (x, y) => x > 33 && x < 49 && y > 27 && y < 41, pal('#4a2c1c', '#74482a', '#9c683c', '#c8925c'), { R: 3 }); solid(c, (x, y) => x > 33 && x < 49 && y > 27 && y < 34 + Math.sin((x - 34) / 15 * Math.PI) * 2, pal('#5c3822', '#8a5830', '#b47c48', '#dca870'), { R: 2 }); rect(c, 40, 33, 3, 3, BR[3]); put(c, 42, 35, BR[1]);
  for (const x of [14, 28, 40, 51]) { rect(c, x, 6, 3, 3, BR[2]); put(c, x, 6, BR[4]); put(c, x + 2, 8, BR[0]); } outline(c); return c; };
// ---------- Canasto con leña, felpudo, alturas, cuadro de familia ----------
A.lena = () => { const c = canvas(44, 38); const LG = pal('#4a2c1c', '#6f4628', '#94643a', '#b88a58', '#e8cc96', '#f7e6ba'); for (const [x, y, r] of [[12, 12, 5.4], [23, 9, 5.8], [33, 13, 5.2], [17.5, 17, 5], [28, 18, 5.2]]) { solid(c, ell(x, y, r, r), LG.slice(0, 3), { R: 2 }); fill(c, ell(x, y, r - 1.6, r - 1.6), (a, b) => { const d = Math.hypot(a + 0.5 - x, b + 0.5 - y); return LG[d < 1 ? 2 : Math.floor(d) % 2 ? 4 : 5]; }); }
  const M = pal('#5c3a1e', '#8c5f30', '#b98a4a', '#deb672'); for (let y = 0; y < 17; y++) { const w = 18 - Math.round(y * 0.16); for (let i = -w; i <= w; i++) { const a = Math.floor((i + 40) / 4), b = Math.floor(y / 3); let t = (a + b) % 2 ? 2 : 1; if (y % 3 === 0) t++; if ((i + 40) % 4 === 0) t = 0; if (i > w - 3) t = Math.max(0, t - 1); put(c, 22 + i, 18 + y, M[Math.min(3, t)]); } } rect(c, 3, 17, 38, 3, (i, j) => M[j === 0 ? 3 : (i % 4 < 2) ? 2 : 1]); outline(c); return c; };
A.felpudo = () => { const c = canvas(52, 22); const M = pal('#5c3a1e', '#8c6236', '#b48c50', '#d6b276'); rect(c, 3, 2, 46, 18, (i, j) => { const e = i < 3 || i > 42 || j < 3 || j > 14; let t = (i + j) % 2 ? 1 : 2; if (j % 4 === 0) t--; if (e) return pal('#6b2a2c', '#8f3c36', '#b25a48')[(i + j) % 3 === 0 ? 2 : 1]; return M[Math.max(0, t)]; }); for (let y = 3; y < 19; y += 2) { put(c, 2, y, M[3]); put(c, 49, y, M[2]); put(c, 1, y, M[2]); put(c, 50, y, M[1]); }
  for (const [x, y] of [[24, 7], [25, 7], [26, 7], [27, 7], [23, 8], [28, 8], [22, 9], [29, 9], [22, 10], [29, 10], [23, 11], [28, 11], [24, 12], [27, 12], [25, 13], [26, 13]]) put(c, x, y, hex('#f2e0b4')); outline(c, hex('#3a2028')); return c; };
A.alturas = () => { const c = canvas(16, 60); wood(c, 3, 2, 10, 55, { base: 4, v: 10, seed: 3 }); frame(c, 3, 2, 10, 55, W[5], W[2]); const M = [[48, 0], [44, 1], [40, 0], [37, 1], [32, 0], [30, 1], [24, 0], [21, 1], [17, 0], [13, 1]]; M.forEach(([y, k]) => { rect(c, k ? 8 : 4, y, 4, 1, hex(k ? '#3a6a98' : '#a83a38')); }); for (const y of [8, 28, 46]) put(c, 11, y, W[1]); outline(c); return c; };
A.retrato = () => { const c = canvas(24, 26); wood(c, 2, 2, 20, 22, { base: 3, seed: 3 }); frame(c, 2, 2, 20, 22, BR[4], BR[1]); frame(c, 3, 3, 18, 20, BR[2], BR[2]); rect(c, 4, 4, 16, 18, (i, j) => pal('#d8c49a', '#c8b084', '#b89a70')[Math.min(2, Math.floor((i + j) / 11))]);
  // la mamá (murió la noche que nació el protagonista: está sola), con una flor en el pelo
  fill(c, ell(12, 10, 4.8, 5.4), hex('#4a281c')); fill(c, (x, y) => y > 10 && y < 17 && Math.abs(x - 12) < 4.6, hex('#4a281c')); fill(c, ell(12, 10.6, 3, 3.6), hex('#e8b48c')); rect(c, 9, 6, 6, 2, hex('#6e4028')); put(c, 9, 8, hex('#6e4028')); put(c, 14, 8, hex('#4a281c'));
  rect(c, 11, 14, 2, 2, hex('#d09a70')); fill(c, (x, y) => y > 15.4 && y < 22 && ell(12, 22, 7.8, 6.6)(x, y), (x, y) => hex((x + y) % 5 === 0 ? '#b4695c' : x < 12 ? '#a04a48' : '#843a3e')); for (const [x, y] of [[10, 16], [11, 17], [12, 17], [13, 16]]) put(c, x, y, hex('#f2e6cc'));
  put(c, 11, 10, OUT); put(c, 13, 10, OUT); put(c, 11, 12, hex('#b0604c')); put(c, 12, 13, hex('#b0604c')); put(c, 13, 12, hex('#b0604c')); for (const [x, y] of [[15, 6], [16, 7], [15, 8], [14, 7]]) put(c, x, y, hex('#ffffff')); put(c, 15, 7, hex('#f7d050')); outline(c); return c; };
A.vela = () => { const c = canvas(16, 24); rect(c, 6, 10, 4, 9, i => pal('#fffaf0', '#f2e6cc', '#dccba2', '#b89a70')[i]); put(c, 6, 11, hex('#ffffff')); put(c, 5, 12, hex('#f2e6cc')); put(c, 5, 13, hex('#dccba2')); fill(c, ell(8, 20, 6, 2.2), (x, y) => BR[y < 20 ? 3 : 1]); rect(c, 13, 18, 2, 3, BR[2]); rect(c, 7, 8, 1, 2, OUT); outline(c); return c; }; // la llama la pone el juego (CandleFlames), en (8, 8)

// ---------- Hogar de piedra de río con repisa de madera (100 × 108) ----------
A.hogar = () => { const c = canvas(104, 110), q = rng(17), cx = 52; const ST = pal('#4a4450', '#6a6270', '#8b8290', '#aba2a8', '#cbc3c0', '#e6e0d6'); const WM = pal('#544238', '#776254', '#9a8472', '#bba891', '#d8c9b0', '#ece2cc');
  const bodyL = 12, bodyR = 92; rect(c, bodyL, 2, bodyR - bodyL, 98, hex('#2c2430'));
  const arch = (x, y, g = 0) => y < 100 && (y > 72 ? Math.abs(x - cx) < 22 + g : Math.hypot(x - cx, (y - 72) * 1.15) < 22 + g);
  // piedras: filas de cantos redondeados, cada uno con su volumen
  const stone = (x, y, w, h, P) => { const r = Math.min(3.6, h / 2 - 0.5); const ins = any((a, b) => { const dx = Math.max(x + r - a, a - (x + w - r), 0), dy = Math.max(y + r - b, b - (y + h - r), 0); return a > x && b > y && a < x + w && b < y + h && Math.hypot(dx, dy) <= r; });
    for (let j = Math.floor(y); j < y + h; j++) for (let i = Math.floor(x); i < x + w; i++) { const a = i + 0.5, b = j + 0.5; if (!ins(a, b)) continue; const u = (a - x) / w, v = (b - y) / h; let l = 0.62 - v * 0.5 - u * 0.2; if (!ins(a - 1, b) || !ins(a, b - 1)) l += 0.22; if (!ins(a + 1, b) || !ins(a, b + 1)) l -= 0.25; l += (q() - 0.5) * 0.07; put(c, i, j, P[Math.max(0, Math.min(5, Math.round(l * 5)))]); } };
  for (let y = 3, k = 0; y < 98; k++) { const h = 8 + (k % 3 === 1 ? 2 : 0); let x = bodyL + 1 - (k % 2) * 5; while (x < bodyR - 2) { const w = 10 + Math.floor(q() * 9); const x0 = Math.max(bodyL + 1, x), x1 = Math.min(bodyR - 1, x + w); if (x1 - x0 > 4) stone(x0, y, x1 - x0, Math.min(h, 98 - y), q() < 0.35 ? WM : ST); x += w + 1; } y += h + 1; }
  // arco de dovelas
  for (let i = 0; i < 9; i++) { const a0 = Math.PI + i / 9 * Math.PI, a1 = Math.PI + (i + 1) / 9 * Math.PI; for (let y = 40; y < 74; y++) for (let x = 20; x < 84; x++) { const dx = x + 0.5 - cx, dy = (y + 0.5 - 72) * 1.15, d = Math.hypot(dx, dy); if (d < 21.5 || d > 30.5 || dy > 0) continue; const a = Math.atan2(dy, dx) + 2 * Math.PI; if (a < a0 || a >= a1) continue; const m = Math.min(a - a0, a1 - a) * d; let s = m < 0.8 || d > 29.6 ? 0 : d > 28.2 ? 5 : a < 4.7 ? 4 : 3; if (m < 1.8 && a1 - a < a - a0) s = Math.max(0, s - 1); if (i === 4) s = Math.min(5, s + (m < 0.8 ? 0 : 1)); put(c, x, y, WM[s]); } }
  // boca: fondo tiznado con brasas
  fill(c, (x, y) => arch(x, y), (x, y) => { const g = (y - 60) / 40, e = Math.abs(x - cx) / 22; if (y > 93) return hex((x * 7 + y * 3) % 5 === 0 ? '#e8742c' : (x * 5 + y) % 4 === 0 ? '#a83c1c' : '#4a1c18'); const brick = (y % 7 === 0) || ((x + (Math.floor(y / 7) % 2) * 6) % 12 === 0); return mix(hex(brick ? '#140c12' : '#231519'), hex('#7a2c18'), Math.max(0, g * 0.75 - e * 0.35)); });
  fill(c, (x, y) => arch(x, y) && !arch(x - 2, y - 2), hex('#0e080c'));
  // repisa
  wood(c, 4, 36, 96, 9, { base: 4, h: 5, seed: 4 }); rect(c, 4, 36, 96, 1, W[5]); rect(c, 4, 44, 96, 4, (i, j) => W[[5, 3, 2, 1][j]]); rect(c, 10, 48, 84, 2, (i, j) => hex('#1c1218'));
  for (const x of [13, 82]) { rect(c, x, 48, 9, 10, (i, j) => j > 4 + (9 - j) * 0 && i + 0 < 0 ? null : W[i === 0 ? 4 : i > 6 ? 1 : 3]); rect(c, x + 1, 58, 7, 2, W[1]); }
  // losa de la base
  rect(c, 2, 98, 100, 10, (i, j) => { const s = (i + 6) % 25; return WM[s === 0 ? 0 : s === 1 ? 5 : j === 0 ? 5 : j < 4 ? 4 : j === 4 ? 3 : j < 9 ? 2 : 1]; });
  for (let x = 30; x < 76; x++) for (let y = 98; y < 102; y++) put(c, x, y, mix([...col(c, x, y)], hex('#ff9a4a'), 0.3));
  // sobre la repisa: el retrato, una vela a cada lado y un florerito
  const on = (n, x, y) => { const s = A[n](); blit(c, s, 0, 0, s.w, s.h, Math.round(x - s.w / 2), y - s.h); }; on('retrato', 52, 39); on('vela', 24, 40); on('vela', 80, 40);
  const G = pal('#2f5a35', '#4c8246', '#79ab5a'); solid(c, ell(37, 36, 3.4, 4), pal('#6a3420', '#9a5230', '#c87a48', '#eaa874'), { R: 3 }); for (const [x, y, k] of [[36, 31, 1], [37, 30, 2], [38, 31, 0], [35, 29, 1], [39, 29, 1], [37, 28, 2]]) put(c, x, y, G[k]); for (const [x, y] of [[34, 27], [37, 25], [40, 27]]) { rect(c, x, y, 2, 2, hex('#e0647c')); put(c, x, y, hex('#ffc2c8')); }
  solid(c, ell(66, 36.4, 5, 3.2), pal('#6a1a24', '#9c3038', '#c8524e', '#ee8c7c'), { R: 3 }); rect(c, 66, 32, 1, 2, W[1]); put(c, 67, 32, G[1]); put(c, 68, 31, G[2]);
  outline(c); return c; };

// ---------- Sillas y sillón ----------
// De costado, mirando a la derecha (la de la izquierda de la mesa; la otra va espejada).
A.silla = () => { const c = canvas(30, 46); const CU = pal('#8c2f2c', '#b8473a', '#d9705a', '#f2a488');
  // patas de atrás y respaldo alto
  rect(c, 4, 4, 4, 40, i => W[[4, 4, 3, 2][i]]);
  for (const y of [8, 14, 20]) rect(c, 7, y, 3, 3, (i, j) => W[j === 0 ? 5 : j === 2 ? 1 : 3]);
  rect(c, 3, 2, 6, 3, (i, j) => W[j === 0 ? 5 : j === 1 ? 4 : 2]);
  // asiento con almohadón
  rect(c, 5, 27, 21, 5, (i, j) => W[j === 0 ? 5 : j === 1 ? 4 : j < 4 ? 3 : 1]); solid(c, (x, y) => x > 8 && x < 26 && y > 21 && y < 28 && Math.hypot(Math.max(11 - x, x - 23, 0), Math.max(23.5 - y, y - 25.5, 0)) <= 3, CU, { R: 3, amb: 0.56 });
  for (const x of [8, 22]) rect(c, x, 32, 4, 12, (i, j) => W[j === 11 ? 1 : [4, 3, 2, 1][i]]); rect(c, 4, 32, 4, 12, (i) => W[[3, 2, 2, 1][i]]); rect(c, 12, 37, 10, 2, (i, j) => W[j ? 1 : 3]); outline(c); return c; };
// De espaldas (delante de la mesa).
A.silla_atras = () => { const c = canvas(30, 44); for (const x of [4, 22]) rect(c, x, 4, 4, 38, (i, j) => W[j > 36 ? 1 : [4, 3, 3, 1][i]]); rect(c, 3, 3, 24, 5, (i, j) => W[[5, 4, 3, 3, 1][j]]); for (const x of [10, 14, 18]) rect(c, x, 8, 3, 17, (i) => W[[4, 3, 1][i]]); rect(c, 4, 24, 22, 5, (i, j) => W[[5, 4, 3, 2, 1][j]]); rect(c, 8, 34, 14, 2, (i, j) => W[j ? 1 : 3]); for (const x of [4, 22]) { put(c, x + 1, 2, W[5]); put(c, x + 2, 2, W[4]); } outline(c); return c; };
// Sillón de orejas con una manta tejida sobre un brazo, mirando hacia abajo.
A.sillon = () => { const c = canvas(48, 52); const V = pal('#3c1a22', '#5c2630', '#7f3840', '#a24e50', '#c26c66', '#e09a8a');
  const round = (x, y, w, h, r) => (a, b) => a > x && b > y && a < x + w && b < y + h && Math.hypot(Math.max(x + r - a, a - (x + w - r), 0), Math.max(y + r - b, b - (y + h - r), 0)) <= r;
  for (const x of [7, 37]) rect(c, x, 44, 4, 6, (i, j) => W[j === 5 ? 0 : [3, 2, 2, 1][i]]);
  solid(c, round(7, 2, 34, 34, 9), V, { R: 5, amb: 0.5 }); for (const [x, y] of [[17, 12], [24, 10], [31, 12], [20, 18], [28, 18]]) { put(c, x, y, V[0]); put(c, x - 1, y - 1, V[4]); put(c, x + 1, y + 1, V[1]); }
  solid(c, round(6, 36, 36, 11, 3), V, { R: 3.4, amb: 0.4 }); solid(c, round(10, 25, 28, 13, 4), V, { R: 4.4, amb: 0.6 });
  solid(c, round(2, 20, 11, 27, 5), V, { R: 4.6, amb: 0.55 }); solid(c, round(35, 20, 11, 27, 5), V, { R: 4.6, amb: 0.48 });
  // manta a rayas con flecos
  const M = [pal('#3a5470', '#567894', '#7fa0b4'), pal('#b8a486', '#dccbaa', '#f2e6cc'), pal('#8a5a1c', '#c08a34', '#e6b65c')]; for (let y = 18; y < 40; y++) for (let x = 35; x < 46; x++) { if (y < 20 && (x < 37 || x > 43)) continue; const k = M[[0, 0, 1, 2, 1, 0, 0, 1][Math.floor((y - 18) / 3) % 8]]; let tt = (x + y) % 3 === 0 ? 0 : 1; if (x < 38) tt = 2; if (x > 43) tt = 0; put(c, x, y, k[tt]); } for (let x = 35; x < 46; x += 2) { put(c, x, 40, M[1][2]); put(c, x, 41, M[1][0]); }
  // almohadón
  solid(c, (x, y) => Math.abs(x - 20) ** 3 + Math.abs(y - 23) ** 3 < 190, pal('#9a6420', '#cc9335', '#e6b650', '#f7d780', '#fff0b8'), { R: 4, amb: 0.56 }); put(c, 20, 23, hex('#9a6420')); put(c, 19, 22, hex('#fff0b8')); outline(c); return c; };
// Canasto con ovillos de lana y las agujas.
A.lanas = () => { const c = canvas(28, 26); const ball = (x, y, r, p) => { solid(c, ell(x, y, r, r), p, { R: 4, amb: 0.55 }); for (let i = -3; i < 4; i++) { put(c, x + i, y + i * 0.5 - 1, p[0]); put(c, x + i * 0.6, y - i, p[p.length - 1]); } };
  for (let i = 0; i < 12; i++) { put(c, 10 + i, 12 - i, W[5]); put(c, 18 - i * 0.7, 12 - i, W[4]); } put(c, 21, 1, hex('#e0647c')); put(c, 22, 1, hex('#a83a50')); put(c, 10, 1, hex('#e0647c')); ball(9, 11, 5, pal('#2e4a6c', '#48709a', '#78a0c0', '#b0cce0')); ball(19, 11.5, 5, pal('#6a2030', '#9c3442', '#c85c5c', '#f0a094')); ball(14, 13, 4.6, pal('#8a5a1c', '#c08a34', '#e6b65c', '#fbe09c'));
  const M = pal('#5c3a1e', '#8c5f30', '#b98a4a', '#deb672'); for (let y = 0; y < 10; y++) { const w = 11 - Math.round(y * 0.2); for (let i = -w; i < w; i++) { let tt = (Math.floor((i + 40) / 3) + Math.floor(y / 2)) % 2 ? 2 : 1; if (y === 0) tt = 3; if (i > w - 3) tt = Math.max(0, tt - 1); put(c, 14 + i, 14 + y, M[tt]); } } outline(c); return c; };

// Planta de hojas largas en su maceta de barro, con platito.
A.planta = () => { const c = canvas(46, 62), q = rng(13); const G = pal('#1f4030', '#2f5f3c', '#467f46', '#6aa352', '#9cc868');
  const leaf = (a, l, w, t) => { for (let s = 0; s <= l; s += 0.4) { const k = s / l, x = 23 + Math.cos(a) * s, y = 40 + Math.sin(a) * s + k * k * l * 0.42, ww = w * Math.sin(Math.PI * Math.min(1, 0.2 + k * 0.8)); for (let o = -ww; o <= ww; o += 0.4) { const px = x - Math.sin(a) * o, py = y + Math.cos(a) * o; put(c, px, py, G[Math.max(0, Math.min(4, t + (Math.abs(o) < 0.4 ? 1 : o * Math.cos(a) < 0 ? 0 : -1) + (k > 0.8 ? 1 : 0)))]); } } };
  for (let i = 0; i < 7; i++) leaf(Math.PI * (1.06 + i * 0.147), 20 + q() * 3, 2.4, 1); for (let i = 0; i < 6; i++) leaf(Math.PI * (1.14 + i * 0.146), 24 + q() * 6, 2.6, 2); for (let i = 0; i < 4; i++) leaf(Math.PI * (1.28 + i * 0.15), 28 + q() * 6, 2.4, 3);
  const P = pal('#5f2c1e', '#8a4429', '#b5643a', '#d98c58', '#f2bb8c'); solid(c, (x, y) => y > 40 && y < 57 && Math.abs(x - 23) < 11 - (y - 40) * 0.2, P, { R: 5, amb: 0.5 }); solid(c, box(10, 38, 26, 5, 1), P, { R: 2, amb: 0.62 }); rect(c, 13, 48, 20, 1, P[1]); for (let x = 14; x < 33; x += 4) { put(c, x, 46, P[4]); put(c, x + 1, 47, P[1]); put(c, x - 1, 47, P[1]); } solid(c, ell(23, 57.5, 13, 2.8), P, { R: 2, amb: 0.46 });
  outline(c); return c; };
// El gato de la plaza, enroscado y dormido (dos cuadros: respira).
const gato = up => () => { const c = canvas(34, 24); const F = pal('#6b3216', '#a3521f', '#d97a2c', '#f2a24c', '#ffcb80'); solid(c, ell(18, 14.5 - up * 0.5, 12, 7.6 + up * 0.5), F, { R: 6, amb: 0.5 });
  for (const x of [14, 18, 22, 26]) for (let y = 0; y < 5; y++) put(c, x + (y >> 1), 8 - up + y + Math.abs(x - 19) * 0.25, F[1]); // rayas del lomo
  solid(c, ell(9, 15.5, 6.2, 5.2), F, { R: 3.4, amb: 0.56 }); for (const [x, t] of [[5, 2], [11, 2]]) { put(c, x, 10, F[2]); put(c, x + 1, 10, F[2]); put(c, x, 9, F[1]); put(c, x + 1, 9, F[3]); put(c, x + (x < 8 ? 0 : 1), 8, F[1]); }
  for (const [x, y] of [[6, 15], [7, 16], [11, 16], [12, 15]]) put(c, x, y, F[0]); put(c, 9, 17, hex('#e88a8a')); put(c, 8, 19, hex('#fff0d8')); put(c, 9, 19, hex('#fff0d8')); put(c, 10, 19, hex('#fff0d8')); put(c, 8, 11, F[1]); put(c, 10, 11, F[1]);
  for (let i = 0; i < 17; i++) { const x = 28 - i, y = 18 + Math.round(Math.sin(i / 16 * Math.PI) * 2); for (let k = 0; k < 3; k++) put(c, x, y + k, i > 13 ? hex(k === 0 ? '#fff0d8' : '#e4c8a0') : F[k === 0 ? 3 : k === 1 ? 2 : 1]); if (i % 4 === 1 && i < 13) { put(c, x, y, F[1]); put(c, x, y + 1, F[1]); } } outline(c); return c; };
A.gato_a = gato(0); A.gato_b = gato(1);
// Las botas de andar, al lado de la puerta.
A.botas = () => { const c = canvas(26, 20); const B = pal('#3a1f18', '#5f3524', '#8a5030', '#b5743f', '#dba468'); const boot = (x, y) => { solid(c, any(box(x, y, 7, 12, 1), box(x, y + 8, 11, 5, 2)), B, { R: 3, amb: 0.52 }); rect(c, x, y, 7, 2, (i, j) => B[j ? 2 : 4]); rect(c, x, y + 12, 11, 1, B[0]); put(c, x + 3, y + 5, B[4]); put(c, x + 4, y + 7, B[4]); }; boot(12, 3); boot(3, 5); outline(c); return c; };
// Umbral de la puerta: dos losas gastadas.
A.umbral = () => { const c = canvas(52, 20), q = rng(8); const U = pal('#4a4246', '#6b6063', '#8d8280', '#aba09a', '#c8beb4'); for (let y = 0; y < 20; y++) for (let x = 0; x < 52; x++) { const j = x === 25 + (y > 10 ? 1 : 0) || y === 19; let t = 2 + (y < 2 ? 2 : y < 4 ? 1 : 0) - (y > 15 ? 1 : 0); const v = q(); if (v < 0.08) t--; else if (v > 0.93) t++; if (Math.abs(x - 26) < 15 && y > 4 && y < 14 && v > 0.5) t = Math.max(t, 3); if (x < 1 || x > 50) t = 1; put(c, x, y, U[j ? 0 : Math.max(0, Math.min(4, t))]); } return c; };

// ---------- Pared de atrás (384 × 102): revoque con vigas, friso de tablas y zócalo ----------
A.pared = () => { const c = canvas(384, 104), q = rng(21); const PL = pal('#c2a988', '#d6bf9c', '#e6d3b2', '#efdfc1', '#f6ead1');
  const N = []; for (let i = 0; i < 24 * 8; i++) N.push(q()); const noise = (x, y) => { const a = x / 18, b = y / 12, i = Math.floor(a), j = Math.floor(b), u = a - i, v = b - j, g = (m, n) => N[((n % 8 + 8) % 8) * 24 + ((m % 24 + 24) % 24)]; return (g(i, j) * (1 - u) + g(i + 1, j) * u) * (1 - v) + (g(i, j + 1) * (1 - u) + g(i + 1, j + 1) * u) * v; };
  for (let y = 0; y < 66; y++) for (let x = 0; x < 384; x++) { let v = noise(x, y) + (q() - 0.5) * 0.1 - (y < 18 ? (18 - y) * 0.016 : 0) + (y > 50 ? -(y - 50) * 0.012 : 0); put(c, x, y, PL[Math.max(0, Math.min(4, Math.round(1.1 + v * 3)))]); }
  // grietitas y un parche donde falta revoque
  for (const [x0, y0, l, d] of [[92, 40, 13, 1], [214, 16, 10, -1], [352, 30, 14, 1]]) { let x = x0, y = y0; for (let i = 0; i < l; i++) { put(c, x, y, PL[0]); put(c, x + 1, y, PL[4]); y++; if (q() < 0.55) x += d; } }
  // viga de arriba, con su sombra, y postes
  wood(c, 0, 0, 384, 11, { base: 2, seed: 3 }); rect(c, 0, 0, 384, 1, W[1]); rect(c, 0, 9, 384, 2, (i, j) => W[j ? 0 : 4]); for (let x = 0; x < 384; x++) for (let y = 11; y < 15; y++) shade(c, x, y, -0.22 + (y - 11) * 0.05);
  for (const x of [0, 246, 374]) { wood(c, x, 11, 10, 55, { base: 2, v: 10, seed: x + 3 }); rect(c, x, 11, 1, 55, W[4]); rect(c, x + 1, 11, 1, 55, W[3]); rect(c, x + 9, 11, 1, 55, W[0]); for (let y = 11; y < 66; y++) { shade(c, x + 10, y, -0.2); shade(c, x + 11, y, -0.1); } // riostras
    for (const s of [-1, 1]) for (let i = 0; i < 15; i++) for (let k = 0; k < 5; k++) { const px = s > 0 ? x + 10 + i : x - 1 - i; put(c, px, 25 - i + k, W[k === 0 ? 4 : k === 4 ? 0 : k === 3 ? 1 : 2]); } rect(c, x + 3, 15, 2, 2, W[0]); rect(c, x + 5, 60, 2, 2, W[0]); }
  // friso de tablas y zócalo
  for (let x = 0; x < 384; x++) for (let y = 66; y < 96; y++) { const m = x % 12; let t = m === 0 ? 1 : m === 1 ? 4 : 3; if (m > 1 && ((x * 13 + (y >> 3) * 7) % 11 < 2)) t = 2; if (y > 88) t--; put(c, x, y, W[Math.max(0, t)]); }
  rect(c, 0, 63, 384, 5, (i, j) => W[[5, 4, 3, 1, 0][j]]); rect(c, 0, 89, 384, 7, (i, j) => W[[4, 3, 2, 2, 2, 1, 0][j]]);
  for (let x = 0; x < 384; x++) for (let y = 96; y < 104; y++) put(c, x, y, [20, 8, 14, Math.max(0, 110 - (y - 96) * 14)]);
  return c; };

const items = {};
for (const k of Object.keys(A)) items[k] = A[k]();
const { hoja, piezas } = pack(items, 512);
encode(path.join(ROOT, 'assets/propio/casa.png'), hoja);
fs.writeFileSync(path.join(ROOT, 'data/art/casa.json'), JSON.stringify({ _comentario: 'Lo genera tools/arte/casa.js (no editar a mano): [x, y, ancho, alto] de cada pieza.', casa: { png: 'res://assets/propio/casa.png', piezas } }, null, '\t') + '\n');
console.log('casa.png', hoja.w + '×' + hoja.h, Object.keys(piezas).length, 'piezas');
