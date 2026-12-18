// Botones táctiles (R3.12b): assets/propio/botones.png y data/art/botones.json (dónde está cada pieza). Los lee
// ButtonArt (game/ui/button_art.gd).
//  - El cuerpo de cada botón: disco con aro de bronce biselado (la cara de afuera recibe la luz arriba a la izquierda y
//    la de adentro, al revés) y tapa abombada, clara arriba y oscura abajo. Cada uno con su color, y apretado
//    (hundido: el aro y la tapa dan vuelta la luz). La tapa es translúcida: se adivina lo que hay debajo.
//  - Los íconos, opacos: espada, poción, bota con ala (dash), bomba y uno por cada acción.
// Contorno oscuro de 1 px, cinco tonos por material y luz arriba a la izquierda (tools/arte/pincel.js).
// Uso: node tools/arte/botones.js [muestra.png]   (con un archivo, además arma una lámina con todos)
const fs = require('fs'), path = require('path');
const { encode, canvas, blit, hex, pal, put, get, rect, line, outline, circle, box, seg, any, inPoly, solid, fill, ball, pack, W, STEEL, GOLD, STONE, LX, LY } = require('./pincel.js');
const ROOT = path.resolve(__dirname, '../..');
const INK = hex('#160c12');
const LEATHER = pal('#3a1f18', '#5c3323', '#834d30', '#ab6c42', '#cf9560');
const BONE = pal('#8a6f58', '#bda283', '#e3cfa8', '#f7ebcb', '#fffdf0');

// ---------- Íconos (cada uno en su lienzo de 48 × 48) ----------
const I = {};
I.espada = () => { const c = canvas(64, 64);
  const ax = 12.5, ay = 51.5; const uv = (x, y) => [((x - ax) + (ay - y)) / Math.SQRT2, ((x - ax) - (ay - y)) / Math.SQRT2];
  // hoja: dos planos con el canal en el medio
  for (let y = 0; y < 64; y++) for (let x = 0; x < 64; x++) { const [u, v] = uv(x + 0.5, y + 0.5); if (u < 16 || u > 59) continue; const hw = u > 48 ? 5.6 * (59 - u) / 11 : 5.6 - (u - 16) * 0.015; if (Math.abs(v) > hw) continue;
    let t; if (v > -0.9 && v < 0.2 && u < 46) t = 0; else if (v >= 0.2 && v < 1.3 && u < 46) t = 2; else if (v < 0) t = v < -hw + 1.4 ? 5 : v < -hw + 3.2 ? 4 : 3; else t = v > hw - 1.5 ? 0 : v > hw - 3 ? 1 : 2; put(c, x, y, STEEL[t]); }
  // brillo que cruza la hoja
  for (let y = 0; y < 64; y++) for (let x = 0; x < 64; x++) { const [u, v] = uv(x + 0.5, y + 0.5); if (Math.abs(v) < 5 && get(c, x, y)) { const s = u - v * 0.5; if ((s > 37 && s < 41) || (s > 42.6 && s < 44)) { if (v > 1.2) put(c, x, y, STEEL[4]); else if (v < -1) put(c, x, y, STEEL[5]); } } }
  // guarda, empuñadura y pomo
  const P = (u, v) => [ax + (u + v) / Math.SQRT2, ay - (u - v) / Math.SQRT2];
  solid(c, seg(P(2, 0), P(13, 0), 3.1), LEATHER, { R: 3 });
  for (const u of [4, 6.6, 9.2, 11.8]) for (let v = -2.6; v <= 2.6; v += 0.5) { const [x, y] = P(u + v * 0.3, v); put(c, x, y, LEATHER[v < 0 ? 1 : 0]); }
  solid(c, any(seg(P(14.6, -10.4), P(14.6, 10.4), 2.7), circle(...P(15.8, -11.4), 3.2), circle(...P(15.8, 11.4), 3.2)), GOLD, { R: 3 });
  solid(c, circle(...P(14.8, 0), 3), pal('#5c0f1c', '#a81f30', '#e0485a', '#ffb0a8'), { R: 2.6 });
  solid(c, circle(...P(-1.2, 0), 4.8), GOLD, { R: 3.4 });
  put(c, ...P(-1.2, 0), GOLD[0]);
  outline(c, INK); return c; };
I.pocion = () => { const c = canvas(48, 48); const cx = 24, cy = 29;
  const GL = pal('#4c6b7e', '#7ea3b2', '#b5d3da', '#e6f6f6', '#ffffff');
  const body = circle(cx, cy, 13.2), neck = box(cx - 4.5, 10, 9, 9);
  solid(c, any(body, neck), GL, { R: 3 });
  // líquido: rojo rubí con superficie elíptica
  const RED = pal('#5a0c20', '#8e1428', '#c4233a', '#ea4a52', '#ff8a7c');
  const inside = (x, y) => Math.hypot(x - cx, y - cy) <= 11 && y > 23.5;
  for (let y = 0; y < 48; y++) for (let x = 0; x < 48; x++) { const X = x + 0.5, Y = y + 0.5; if (!inside(X, Y)) continue; const l = 0.52 - (X - cx) * 0.028 - (Y - cy) * 0.034; let t = Math.round(l * 4); const d = Math.hypot(X - cx, Y - cy); if (d > 9.6 && (X - cx) + (Y - cy) > 4) t = Math.min(4, t + 1); put(c, x, y, RED[Math.max(0, Math.min(4, t))]); }
  for (let x = 0; x < 48; x++) for (let y = 21; y < 27; y++) { const a = (x + 0.5 - cx) / 9.4, b = (y + 0.5 - 23.8) / 2.1; if (a * a + b * b <= 1) put(c, x, y, b < -0.2 ? RED[3] : RED[4]); }
  // vidrio vacío de arriba
  for (let y = 17; y < 23; y++) for (let x = 0; x < 48; x++) { const X = x + 0.5, Y = y + 0.5; if (Math.hypot(X - cx, Y - cy) < 11.2 && get(c, x, y) && !(Math.abs(X - cx) < 9.4 && Y > 22)) { const a = (X - cx) / 9.4, b = (Y - 23.8) / 2.1; if (a * a + b * b > 1) put(c, x, y, hex(X < cx ? '#8fb0bd' : '#64869a')); } }
  // brillos del vidrio
  [[15, 24], [14, 25], [14, 26], [13, 27], [13, 28], [13, 29], [14, 25], [15, 25], [14, 27], [14, 28]].forEach(([x, y]) => put(c, x, y, hex('#fff4ee')));
  [[15, 32], [16, 34]].forEach(([x, y]) => put(c, x, y, hex('#ffb9ae')));
  [[31, 37], [32, 36], [33, 35], [34, 33], [30, 38]].forEach(([x, y]) => put(c, x, y, hex('#ff9f90')));
  [[22, 31], [27, 33], [25, 28], [20, 35]].forEach(([x, y], i) => { put(c, x, y, RED[4]); if (i < 2) { put(c, x + 1, y, RED[3]); put(c, x, y + 1, RED[3]); } });
  // cuello: luz y sombra, labio y corcho
  for (let y = 12; y < 18; y++) { put(c, 20, y, GL[4]); put(c, 21, y, GL[3]); put(c, 27, y, GL[0]); }
  solid(c, box(cx - 6.5, 9, 13, 4, 1.6), GL, { R: 2 });
  solid(c, box(cx - 4, 3, 8, 6.5, 1.5), pal('#5b3820', '#8a5a34', '#b98250', '#dcab74', '#f2cf9c'), { R: 2.4 });
  put(c, 23, 6, hex('#7a4e2c')); put(c, 25, 7, hex('#7a4e2c'));
  // cordel con una etiqueta
  for (let x = 19; x <= 28; x++) put(c, x, 14, hex(x % 3 ? '#d9b36a' : '#8d6428'));
  outline(c, INK); return c; };
I.dash = () => { const c = canvas(48, 48);
  // estelas de velocidad
  const TR = pal('#3f7fa8', '#79c0dc', '#d4f4fb');
  [[7, 26, 10], [6, 31, 10], [10, 36, 6]].forEach(([x0, y, l]) => { for (let i = 0; i < l; i++) { const t = i > l * 0.6 ? 2 : i > l * 0.25 ? 1 : 0; put(c, x0 + i, y, TR[t]); if (i > l * 0.3) put(c, x0 + i, y + 1, TR[Math.max(0, t - 1)]); } });
  // ala: tres plumas anchas en abanico, adentro del aro, con su canto en sombra
  const WG = pal('#6a83a6', '#a3bad0', '#dbe8f3', '#ffffff');
  const plume = (x, y, w) => { const f = seg([25, 21], [x, y], w, w * 0.62); fill(c, f, WG[0]); solid(c, (a, b) => f(a, b) && f(a + 0.6, b + 1.3), WG, { R: 2.2, amb: 0.72 }); const n = Math.hypot(x - 25, y - 21); for (let i = 5; i < n - 1; i += 0.5) put(c, 25 + (x - 25) * i / n, 21 + (y - 21) * i / n, WG[1]); };
  plume(8.5, 19, 3); plume(10.5, 12.5, 3.2); plume(17, 8, 3.3);
  // bota
  const B = pal('#4a2416', '#74401f', '#a3622f', '#cf8b45', '#f0bb70');
  solid(c, inPoly([[20, 14], [31, 14], [31, 25.5], [35, 27], [39.5, 29], [42, 32.5], [42, 37.5], [20, 37.5], [19, 31]]), B, { R: 4, amb: 0.52 });
  for (let x = 20; x < 32; x++) { put(c, x, 25, B[0]); put(c, x, 26, B[4]); }
  solid(c, box(18.5, 11.5, 14.5, 5.4, 2), pal('#7a4a22', '#b4793a', '#e0a85c', '#f8d693'), { R: 2.4 });
  solid(c, box(23, 22.6, 5.6, 5.6, 1), GOLD, { R: 1.6 }); put(c, 25, 25, B[0]); put(c, 26, 25, B[0]); put(c, 25, 26, B[0]); put(c, 26, 26, B[0]);
  for (let y = 29; y < 37; y++) put(c, 35 - Math.round((y - 28) * 0.15), y, y % 2 ? B[4] : B[1]);
  solid(c, box(18, 36.6, 25, 4.2, 1.5), pal('#2a1712', '#46291c', '#6d4530', '#946346'), { R: 2 });
  outline(c, INK); return c; };
I.bomba = () => { const c = canvas(48, 48); const N = pal('#0f1322', '#1e2438', '#323b56', '#50597a', '#8089a8', '#c3cbe0');
  ball(c, 22, 29, 14.2, N, 0.47);
  // brillo ancho y rebote
  [[14, 21, 4, 2], [13, 23, 3, 3]].forEach(([x, y, w, h]) => rect(c, x, y, w, h, N[5])); put(c, 17, 20, N[5]); put(c, 13, 26, N[4]);
  [[30, 38], [31, 37], [32, 36], [33, 34], [29, 39], [27, 40]].forEach(([x, y]) => put(c, x, y, hex('#6f5a72')));
  // boquilla y mecha
  solid(c, inPoly([[25, 11.5], [35, 17.5], [32, 22.5], [22, 16.5]]), STEEL, { R: 2.4 });
  const RO = pal('#6a4420', '#a87436', '#e0b068'); const f = [[30, 13], [31, 12], [32, 10], [33, 9], [35, 8], [37, 8], [38, 9]];
  f.forEach(([x, y], i) => { rect(c, x, y, 2, 2, RO[i % 2 ? 1 : 2]); put(c, x + 1, y + 1, RO[0]); });
  outline(c, INK);
  // chispa
  const S = [[41, 9, '#fffbe0'], [42, 9, '#ffe27a'], [40, 9, '#ffe27a'], [41, 8, '#ffe27a'], [41, 10, '#ffe27a'], [41, 6, '#ffb02e'], [41, 12, '#ff7a2e'], [44, 9, '#ffb02e'], [43, 7, '#ffd860'], [43, 11, '#ff9a3a'], [39, 7, '#ffb02e'], [45, 6, '#ff7a2e'], [42, 8, '#fff3b0'], [42, 10, '#ffd860'], [40, 8, '#ffd860'], [45, 12, '#ff7a2e'], [41, 4, '#ff7a2e']];
  S.forEach(([x, y, k]) => put(c, x, y, hex(k))); return c; };

// ---------- Acciones (48 × 48, el dibujo en unos 34 × 34) ----------
const WOOD = W;
const PAGE = pal('#a58f78', '#d3bf9f', '#efe2c4', '#fffaea');
// Flecha con volumen (dir: 'abajo', 'arriba', 'der', 'izq') con la punta en (x, y).
function arrow(c, x, y, dir, l = 14, p = GOLD) { const R = { abajo: (a, b) => [x + a, y - b], arriba: (a, b) => [x - a, y + b], der: (a, b) => [x - b, y + a], izq: (a, b) => [x + b, y - a] }[dir];
  solid(c, inPoly([[0, 0], [8, 8], [3.4, 8], [3.4, l], [-3.4, l], [-3.4, 8], [-8, 8]].map(q => R(...q))), p, { R: 2.6, amb: 0.58 }); }
I.hablar = () => { const c = canvas(48, 48); solid(c, any(box(7, 9, 34, 22, 7), inPoly([[13, 29], [24, 29], [12.5, 39.5]])), BONE, { R: 4, amb: 0.62 });
  for (const x of [15, 22, 29]) { rect(c, x, 18, 4, 4, hex('#5b3a3a')); put(c, x, 18, hex('#8a5f52')); put(c, x + 3, 21, hex('#3a2029')); } outline(c, INK); return c; };
// Puerta en arco dentro de un marco de piedra; abierta deja ver la luz de adentro.
function door(c, open) { solid(c, any(box(10, 18, 28, 24, 0), circle(24, 19, 14)), STONE, { R: 3 }); const hole = any(box(14, 19, 20, 23, 0), circle(24, 19.5, 10));
  for (let y = 0; y < 48; y++) for (let x = 0; x < 48; x++) if (hole(x + 0.5, y + 0.5)) put(c, x, y, open ? hex(y < 20 ? '#ffdf8a' : y < 31 ? '#ffc65c' : '#f0a03c') : WOOD[(x - 14) % 5 === 0 ? 1 : (x - 14) % 5 === 1 ? 4 : 3]);
  if (open) { solid(c, inPoly([[14, 14], [21, 18], [21, 45], [14, 42]]), WOOD, { R: 2.4 }); put(c, 19, 31, GOLD[4]); put(c, 19, 32, GOLD[2]); }
  else { for (const y of [19, 34]) { rect(c, 14, y, 20, 3, STEEL[0]); rect(c, 14, y, 20, 1, STEEL[2]); for (const x of [17, 23, 29]) put(c, x, y + 1, STEEL[4]); } solid(c, circle(30.5, 28.5, 2.2), GOLD, { R: 2 }); }
  solid(c, box(8, 41, 32, 4, 1), STONE, { R: 2 }); }
I.entrar = () => { const c = canvas(48, 48); door(c, true); arrow(c, 27.5, 18, 'arriba', 17); outline(c, INK); return c; };
I.salir = () => { const c = canvas(48, 48); door(c, true); arrow(c, 27.5, 41, 'abajo', 17); outline(c, INK); return c; };
I.golpear = () => { const c = canvas(48, 48); door(c, false); for (const [a, b] of [[[39, 14], [43, 10]], [[40, 20], [45, 19]], [[35, 9], [37, 4]]]) { line(c, a, b, GOLD[4]); line(c, [a[0], a[1] + 1], [b[0], b[1] + 1], GOLD[2]); } outline(c, INK); return c; };
// Escalones y una flecha.
function steps(c, up) { for (let i = 0; i < 4; i++) { const y = up ? 35 - i * 6 : 17 + i * 6, x = 8 + i * 4, w = 32 - i * 8 * 0 - i * 4; rect(c, x, y, w, 3, STONE[4 - (up ? 0 : i > 2 ? 2 : i > 0 ? 1 : 0)]); rect(c, x, y + 3, w, 3, STONE[up ? 1 : Math.max(0, 2 - i)]); for (let k = x + 5; k < x + w; k += 9) put(c, k, y + 4, STONE[0]); } }
I.bajar = () => { const c = canvas(48, 48); // la boca de una escalera: marco de piedra y escalones que se pierden abajo
  solid(c, box(6, 13, 36, 29, 2), STONE, { R: 3 }); rect(c, 10, 17, 28, 25, hex('#100a14'));
  for (let i = 0; i < 4; i++) { const y = 36 - i * 5, x = 10 + i * 2, w = 28 - i * 4; rect(c, x, y, w, 3, STONE[Math.max(0, 4 - i)]); rect(c, x, y + 3, w, 3, [STONE[1], STONE[0], hex('#2a2838'), hex('#1c1a28')][i]); }
  arrow(c, 24, 36, 'abajo', 31); outline(c, INK); return c; };
I.subir = () => { const c = canvas(48, 48); steps(c, true); arrow(c, 24, 6, 'arriba', 26); outline(c, INK); return c; };
I.abrir = () => { const c = canvas(48, 48);
  // cofre abierto con el brillo del oro
  solid(c, inPoly([[8, 9], [40, 9], [42, 22], [6, 22]]), WOOD, { R: 3, amb: 0.42 }); rect(c, 9, 15, 30, 7, hex('#2a1418'));
  for (let x = 9; x < 39; x++) { const h = 3 + Math.round(1.6 * Math.sin(x * 0.9) + 1.4 * Math.sin(x * 0.37)); for (let y = 22 - h; y < 25; y++) put(c, x, y, GOLD[y === 22 - h ? 4 : (x * 3 + y * 5) % 7 < 3 ? 3 : 2]); }
  solid(c, box(6, 24, 36, 17, 1), WOOD, { R: 3.4, amb: 0.5 }); rect(c, 6, 32, 36, 1, WOOD[1]);
  for (const x of [11, 32]) { rect(c, x, 24, 5, 17, STEEL[1]); rect(c, x, 24, 1, 17, STEEL[3]); rect(c, x + 4, 24, 1, 17, STEEL[0]); put(c, x + 2, 27, STEEL[4]); put(c, x + 2, 37, STEEL[4]); }
  solid(c, box(20, 25, 8, 9, 1), GOLD, { R: 2 }); rect(c, 23, 28, 2, 3, hex('#2a1418')); outline(c, INK); return c; };
I.mano = () => { const c = canvas(48, 48); const G = pal('#4a2a1c', '#7c4a2a', '#ad7040', '#d69a5c', '#f5c98a');
  // guante abierto hacia arriba
  solid(c, any(seg([15, 27], [13, 13], 3, 2.7), seg([21, 25], [20.5, 8.5], 3.1, 2.8), seg([27.4, 25], [28.3, 9.5], 3.1, 2.8), seg([33, 27], [35.4, 14], 2.8, 2.5), seg([13.5, 33], [5.8, 25.5], 3.1, 2.7), box(12, 23, 24, 14, 6)), G, { R: 2.8, amb: 0.56 });
  for (const [a, b] of [[[18, 15], [18, 25]], [[24, 14], [24, 25]], [[31, 16], [30, 25]]]) line(c, a, b, G[0]);
  line(c, [16, 30], [31, 29], G[1]); line(c, [20, 33], [30, 33], G[1]);
  solid(c, box(13.5, 36, 21, 6.5, 2), pal('#5c1f28', '#8a3038', '#b94a48', '#e27a66'), { R: 2.4 }); rect(c, 14, 39, 20, 1, hex('#5c1f28')); outline(c, INK); return c; };
I.pescar = () => { const c = canvas(48, 48); line(c, [30, 2], [30, 11], PAGE[2]);
  // flotador, anzuelo y lombriz
  solid(c, circle(30, 14, 5), pal('#6a1420', '#a82430', '#dc4848', '#ff9a86'), { R: 4 }); for (let y = 14; y < 20; y++) for (let x = 24; x < 36; x++) if (Math.hypot(x + 0.5 - 30, y + 0.5 - 14) <= 5 && y > 14) put(c, x, y, PAGE[x < 29 ? 3 : x < 33 ? 2 : 1]); rect(c, 25, 14, 10, 1, hex('#4a1018'));
  const pts = []; for (let i = 0; i <= 40; i++) { const a = -0.15 + i / 40 * Math.PI * 1.12; pts.push([21.5 + Math.cos(a) * 8.5, 33 + Math.sin(a) * 8.5]); }
  solid(c, (x, y) => seg([30, 20], [30, 33], 1.6)(x, y) || pts.some(p => Math.hypot(p[0] - x, p[1] - y) <= 1.7), STEEL, { R: 1.8, amb: 0.6 });
  solid(c, inPoly([[10, 35], [11.2, 25], [17.5, 31.5]]), STEEL, { R: 1.8 }); outline(c, INK); return c; };
I.carrete = () => { const c = canvas(48, 48); solid(c, circle(21, 25, 15), WOOD, { R: 4 }); solid(c, circle(21, 25, 10.5), PAGE, { R: 3 });
  for (let r = 4; r < 10; r += 2) for (let a = 0; a < 80; a++) { const x = 21 + Math.cos(a / 80 * 6.283) * r, y = 25 + Math.sin(a / 80 * 6.283) * r; put(c, x, y, PAGE[0]); }
  solid(c, circle(21, 25, 3.4), GOLD, { R: 3 }); solid(c, seg([21, 25], [37, 33], 2), STEEL, { R: 2 }); solid(c, circle(38, 34, 4), pal('#6a1420', '#a82430', '#dc4848', '#ff9a86'), { R: 3.4 }); line(c, [13, 13], [30, 4], PAGE[3]); outline(c, INK); return c; };
I.leer = () => { const c = canvas(48, 48);
  solid(c, inPoly([[3, 13], [24, 16], [45, 13], [45, 38], [24, 41], [3, 38]]), pal('#431a1e', '#6b2a2c', '#98443a', '#c26a4c'), { R: 2.6 });
  solid(c, inPoly([[6, 10], [14, 8.5], [24, 13], [24, 37.5], [14, 33.5], [6, 35]]), PAGE, { R: 2.4, amb: 0.72 }); solid(c, inPoly([[42, 10], [34, 8.5], [24, 13], [24, 37.5], [34, 33.5], [42, 35]]), PAGE, { R: 2.4, amb: 0.6 });
  for (let i = 0; i < 5; i++) { line(c, [9, 15 + i * 4], [20, 17 + i * 4], hex('#8d735e')); line(c, [28, 17 + i * 4], [i === 4 ? 33 : 39, 15 + i * 4 + (i === 4 ? 1 : 0)], hex('#8d735e')); }
  rect(c, 23, 13, 1, 25, PAGE[0]); rect(c, 24, 13, 1, 25, hex('#8d735e')); solid(c, inPoly([[31, 33], [35, 32], [35, 45], [33, 42.6], [31, 45]]), pal('#6a1420', '#a82430', '#dc4848'), { R: 1.6 }); outline(c, INK); return c; };
I.mirar = () => { const c = canvas(48, 48); solid(c, seg([28, 29], [40, 41], 3.4), WOOD, { R: 3.2 }); solid(c, circle(20, 20, 14.5), GOLD, { R: 3 });
  for (let y = 0; y < 48; y++) for (let x = 0; x < 48; x++) { const d = Math.hypot(x + 0.5 - 20, y + 0.5 - 20); if (d <= 10.6) { const l = (x - 20) + (y - 20); put(c, x, y, hex(d > 9.4 ? '#274a60' : l < -8 ? '#d9f2f4' : l < -3 ? '#a6d6de' : l < 6 ? '#79b4c4' : '#568fa4')); } }
  line(c, [14, 22], [22, 14], hex('#ffffff')); line(c, [14, 23], [23, 14], hex('#ffffff')); line(c, [19, 25], [25, 19], hex('#c8eaee')); outline(c, INK); return c; };
I.palanca = () => { const c = canvas(48, 48); solid(c, seg([23, 34], [33, 13], 2.2), STEEL, { R: 2.2, amb: 0.56 }); solid(c, circle(34.4, 10.6, 5.6), pal('#6a1420', '#a82430', '#dc4848', '#ff9a86', '#ffd8cc'), { R: 4.6 });
  solid(c, inPoly([[7, 42], [10, 32], [38, 32], [41, 42]]), STONE, { R: 3.4 }); rect(c, 15, 34, 18, 3, hex('#241c2c')); solid(c, circle(23, 35, 3.2), GOLD, { R: 2.6 });
  for (let i = 0; i < 9; i++) { const a = -2.55 + i * 0.1; put(c, 23 + Math.cos(a) * 21, 35 + Math.sin(a) * 21, GOLD[4]); put(c, 23 + Math.cos(a) * 20, 35 + Math.sin(a) * 20, GOLD[3]); } solid(c, inPoly([[3, 27], [5.4, 19.6], [10.4, 25]]), GOLD, { R: 1.8, amb: 0.7 }); outline(c, INK); return c; };
I.descansar = () => { const c = canvas(48, 48); const M = pal('#b07a2c', '#dca844', '#f6d272', '#fff0b0', '#fffbe0');
  solid(c, (x, y) => Math.hypot(x - 20, y - 26) <= 15.5 && Math.hypot(x - 27.5, y - 20) > 13.2, M, { R: 4, amb: 0.6 });
  const zed = (x, y, s, w) => { solid(c, any(box(x, y, s, w), box(x, y + s - w, s, w), seg([x + s - w * 0.6, y + w * 0.6], [x + w * 0.6, y + s - w * 0.6], w * 0.62)), pal('#7f95c0', '#b8c8e6', '#e8f0fb', '#ffffff'), { R: 1.8, amb: 0.7 }); }; zed(24, 17, 12, 3.2); zed(36, 6, 9, 2.6); outline(c, INK); return c; };
I.empujar = () => { const c = canvas(48, 48); solid(c, box(22, 13, 22, 26, 3), STONE, { R: 4 }); line(c, [34, 17], [31, 24], STONE[0]); line(c, [31, 24], [35, 30], STONE[0]); line(c, [35, 17], [32, 24], STONE[4]); rect(c, 25, 33, 4, 2, STONE[1]);
  solid(c, box(20.5, 38, 25, 3.4, 1), pal('#4a3a30', '#7a6250', '#a88e74'), { R: 1.6 }); arrow(c, 22, 26, 'der', 19); outline(c, INK); return c; };
I.alimentar = () => { const c = canvas(48, 48); const F = pal('#8a3f1c', '#c4682c', '#ec9a48', '#ffcf86');
  solid(c, any((x, y) => ((x - 23) / 11) ** 2 + ((y - 19) / 6) ** 2 <= 1, inPoly([[32, 19], [40, 12], [40, 26]])), F, { R: 3.4 }); put(c, 16, 18, INK); put(c, 17, 18, INK); put(c, 16, 17, INK); line(c, [21, 15], [21, 23], F[0]);
  solid(c, (x, y) => y > 27 && ((x - 24) / 18) ** 2 + ((y - 27) / 14) ** 2 <= 1, pal('#2c4a6e', '#44709c', '#6d9cc4', '#a8cce4'), { R: 4 }); rect(c, 6, 26, 36, 3, hex('#c8e2ef')); rect(c, 6, 28, 36, 1, hex('#44709c')); for (let x = 12; x < 38; x += 6) { put(c, x, 34, hex('#e8f4fa')); put(c, x + 1, 34, hex('#e8f4fa')); } outline(c, INK); return c; };

// ---------- Botón: disco con aro biselado ----------
function button(r, face, pressed) { const n = r * 2 + 4, c = canvas(n, n), o = n / 2;
  const RING = pal('#3a2413', '#6b4521', '#a3742f', '#d8ab54', '#fbe3a0');
  for (let y = 0; y < n; y++) for (let x = 0; x < n; x++) { const dx = x + 0.5 - o, dy = y + 0.5 - o, d = Math.hypot(dx, dy); if (d > r + 0.1) continue;
    const nx = dx / (d || 1), ny = dy / (d || 1); let l = -(nx * -LX + ny * -LY); if (pressed) l = -l * 0.7;
    const e = r - d; let k;
    if (e < 0.6) k = INK;
    else if (e < 2.6) k = RING[Math.max(0, Math.min(4, Math.round(2 + l * 2.1)))]; // cara de afuera del aro
    else if (e < 3.6) k = RING[Math.max(0, Math.min(4, Math.round(2.4 + l * 1.4)))];
    else if (e < 5.2) k = RING[Math.max(0, Math.min(3, Math.round(1.2 - l * 1.4)))]; // cara de adentro, al revés
    else if (e < 6.3) k = INK;
    else { // tapa abombada: luz arriba, sombra abajo
      const R = r - 6.3, v = dy / R, u = dx / R; let s = 0.5 - v * 0.42 - u * 0.16; if (pressed) s = 0.28 - v * 0.1; if (!pressed && d > R - 1.4) s += l * 0.25;
      const t = Math.max(0, Math.min(face.length - 1, Math.round(s * (face.length - 1) + ((x + y) % 2 ? 0.12 : -0.12)))); k = face[t].slice(0, 3).concat(pressed ? 225 : 176); }
    put(c, x, y, k); }
  return c; }
const FACE = {
  ataque: pal('#2c1119', '#3f1722', '#57202c', '#723039', '#8d444a'), pocion: pal('#122420', '#1a342c', '#25483c', '#34604f', '#4a7a66'),
  dash: pal('#122035', '#1a2f4c', '#254164', '#35577e', '#4b7198'), bomba: pal('#231a20', '#33262e', '#46353e', '#5c4852', '#76606a'),
  accion: pal('#33200f', '#4a3015', '#66441d', '#86602b', '#a67e40'),
};

// El joystick: la base (aro de bronce fino y disco oscuro) y la perilla abombada; y la chapita del número.
function stickBase() { const r = 34, n = r * 2 + 4, c = canvas(n, n), o = n / 2; const RING = pal('#3a2413', '#6b4521', '#a3742f', '#d8ab54', '#fbe3a0');
  for (let y = 0; y < n; y++) for (let x = 0; x < n; x++) { const dx = x + 0.5 - o, dy = y + 0.5 - o, d = Math.hypot(dx, dy); if (d > r + 0.1) continue; const l = -(dx / (d || 1) * -LX + dy / (d || 1) * -LY), e = r - d; let k = [22, 16, 26, 120]; if (e < 0.6) k = INK; else if (e < 2.2) k = RING[Math.max(0, Math.min(4, Math.round(2 + l * 2.1)))]; else if (e < 3.4) k = RING[Math.max(0, Math.min(3, Math.round(1.2 - l * 1.4)))]; else if (e < 4.2) k = [12, 8, 16, 200]; put(c, x, y, k); }
  // cuatro flechas: hacia dónde se empuja
  for (const [a, b] of [[0, -1], [0, 1], [-1, 0], [1, 0]]) for (let i = 0; i < 4; i++) for (let j = -i; j <= i; j++) { const q = 26 - i; put(c, o + a * q + (a ? 0 : j) - (a > 0 || (!a && 0) ? 1 : 0), o + b * q + (b ? 0 : j) - (b > 0 ? 1 : 0), [216, 190, 140, 170]); }
  return c; }
function stickKnob() { const c = canvas(32, 32); solid(c, circle(16, 16, 13), pal('#4a3015', '#7a5526', '#b4873c', '#dcb566', '#f8e2a6'), { R: 5, amb: 0.5 }); fill(c, circle(16, 16, 8.4), (x, y) => { const s = 0.5 + (y + 0.5 - 16) / 8.4 * 0.36 + (x + 0.5 - 16) / 8.4 * 0.16; return pal('#5a3c1a', '#7c5628', '#a0743a', '#c4964e')[Math.max(0, Math.min(3, Math.round(s * 3)))]; }); outline(c, INK); return c; }
function badge() { const c = canvas(20, 20); solid(c, circle(10, 10, 9), pal('#6b4521', '#a3742f', '#d8ab54', '#fbe3a0'), { R: 2, amb: 0.5 }); fill(c, circle(10, 10, 7), (x, y) => hex(y < 8 ? '#231523' : '#2f1d2e')); outline(c, INK); return c; }

const OF = { espada: ['ataque', 36], pocion: ['pocion', 26], dash: ['dash', 26], bomba: ['bomba', 26] };
const items = {};
for (const k of Object.keys(I)) items[k] = I[k]();
for (const [cara, r] of [['ataque', 36], ['pocion', 26], ['dash', 26], ['bomba', 26], ['accion', 30]]) {
  items['boton_' + cara] = button(r, FACE[cara], false);
  items['boton_' + cara + '_apretado'] = button(r, FACE[cara], true);
}
items.palanca_base = stickBase(); items.palanca_perilla = stickKnob(); items.chapa = badge();
const { hoja, piezas } = pack(items, 384);
encode(path.join(ROOT, 'assets/propio/botones.png'), hoja);
fs.writeFileSync(path.join(ROOT, 'data/art/botones.json'), JSON.stringify({ _comentario: 'Lo genera tools/arte/botones.js (no editar a mano): [x, y, ancho, alto] de cada pieza en assets/propio/botones.png.', piezas }, null, '\t') + '\n');
console.log('botones.png', hoja.w + '×' + hoja.h, Object.keys(piezas).length, 'piezas');

if (process.argv[2]) {
  const c = canvas(440, 300, hex('#56784a')); let x = 4, y = 4;
  for (const k of Object.keys(I)) { const [cara, r] = OF[k] || ['accion', 30]; const b = items['boton_' + cara], i = items[k]; if (x + b.w > 436) { x = 4; y += 74; } blit(c, b, 0, 0, b.w, b.h, x, y); blit(c, i, 0, 0, i.w, i.h, x + b.w / 2 - i.w / 2, y + b.h / 2 - i.h / 2); x += b.w + 4; }
  encode(process.argv[2], c);
}
