// Arma el plano de la región (docs/diseno/mundo.md §2): data/rooms/region.txt (128×96) y data/rooms/recetas/region.json.
// La aldea actual (data/rooms/aldea.txt, 48×34) queda en el centro tal cual (sin su borde de árboles ni la entrada
// vieja de la mazmorra) y alrededor se arman el Bosque Viejo (norte, con el acantilado, la cascada y la boca de la
// mazmorra), el Lago Espejo (oeste), la colina de Don Elías (este) y los campos del sur. Siempre igual (semilla fija).
//
//   node tools/mapas/region.js
//
// Leyenda (la misma de la aldea, más):
//   #  acantilado (3 filas: cara de roca)       M  boca de la mazmorra (arco de 3×3 en el acantilado; la celda de
//   W  cascada (3 de ancho, en el acantilado)      abajo al medio es la entrada)
//   Q  puente de troncos de este a oeste       k  claro del bosque (pasto sin árboles)
const fs = require('fs'), path = require('path');
const ROOT = path.resolve(__dirname, '../..');
const W = 128, H = 96;
const VILLAGE_AT = { x: 40, y: 34 };
let seed = 20261130;
const rand = () => ((seed = (seed * 1664525 + 1013904223) >>> 0) / 4294967296);

const g = Array.from({ length: H }, () => Array(W).fill('.'));
const inside = (x, y) => x >= 0 && y >= 0 && x < W && y < H;
const set = (x, y, ch) => { if (inside(x, y)) g[y][x] = ch; };
const get = (x, y) => (inside(x, y) ? g[y][x] : '#');
const rect = (x0, y0, x1, y1, ch) => { for (let y = y0; y <= y1; y++) for (let x = x0; x <= x1; x++) set(x, y, ch); };

// --- La aldea en el centro ---
const village = fs.readFileSync(path.join(ROOT, 'data/rooms/aldea.txt'), 'utf8').trim().split(/\r?\n/);
const VW = village[0].length, VH = village.length;
for (let y = 0; y < VH; y++) for (let x = 0; x < VW; x++) {
  let ch = village[y][x];
  const border = x === 0 || y === 0 || x === VW - 1 || y === VH - 1;
  if (border && (ch === 'A' || ch === 'a')) ch = '.';
  if (ch === 'D') ch = '-'; // la entrada vieja de la mazmorra: ahora está en el bosque
  if (ch === 'V') ch = '='; // Don Elías ya no está fijo en la plaza: va y viene con su rutina (data/rutinas.json)
  set(VILLAGE_AT.x + x, VILLAGE_AT.y + y, ch);
}
// Filas del arroyo de la aldea (las de agua y puente), para seguirlo afuera.
const streamRows = [];
for (let y = 0; y < VH; y++) if (/^[~nb]+$/.test(village[y])) streamRows.push(VILLAGE_AT.y + y);
const S0 = streamRows[0], S1 = streamRows[streamRows.length - 1];

// --- Bosque Viejo: todo el norte ---
const FOREST_END = VILLAGE_AT.y - 1;
rect(0, 0, W - 1, FOREST_END, 'X'); // X = bosque (se decide después qué celdas llevan árbol)
// Acantilado arriba de todo (3 filas), con la boca de la mazmorra y la cascada.
rect(0, 0, W - 1, 2, '#');
const MOUTH = { x: 62, y: 0 };
rect(MOUTH.x, 0, MOUTH.x + 2, 2, 'M');
const FALL = { x: 104, y: 0 };
rect(FALL.x, 0, FALL.x + 2, 2, 'W');

// --- Agua: arroyo desde la cascada hasta el lago ---
const water = (x, y) => { if (get(x, y) !== 'M' && get(x, y) !== '#') set(x, y, '~'); };
// Pozón al pie de la cascada.
rect(FALL.x - 1, 3, FALL.x + 3, 5, '~');
// Baja por el este, con alguna curva, hasta las filas del arroyo de la aldea.
let sx = FALL.x;
for (let y = 6; y <= S1; y++) {
  if (y % 9 === 0) sx += y % 18 === 0 ? -1 : 1;
  for (let k = 0; k < 3; k++) water(sx + k, y);
}
// Hacia el oeste hasta la aldea, y desde la aldea hasta el lago.
for (const y of streamRows) {
  for (let x = VILLAGE_AT.x + VW; x <= sx + 2; x++) water(x, y);
  for (let x = 30; x < VILLAGE_AT.x; x++) water(x, y);
}
// Lago Espejo (oeste): una elipse con la isla en el medio.
const LAKE = { x: 17, y: 63, rx: 15, ry: 21 };
for (let y = LAKE.y - LAKE.ry; y <= LAKE.y + LAKE.ry; y++) for (let x = LAKE.x - LAKE.rx; x <= LAKE.x + LAKE.rx; x++) {
  const d = ((x - LAKE.x) / LAKE.rx) ** 2 + ((y - LAKE.y) / LAKE.ry) ** 2;
  if (d <= 1 + (rand() - 0.5) * 0.08) water(x, y);
}
rect(LAKE.x - 1, LAKE.y - 1, LAKE.x + 1, LAKE.y + 1, '.'); // la isla
set(LAKE.x, LAKE.y, 'A'); // el sauce de la isla
// Nenúfares adentro del agua y juncos en la orilla.
for (let y = 0; y < H; y++) for (let x = 0; x < 40; x++) {
  if (get(x, y) === '~' && rand() < 0.03 && ['~'].includes(get(x, y - 1)) && get(x, y + 1) === '~') set(x, y, 'n');
  if (get(x, y) === '.' && [[1, 0], [-1, 0], [0, 1], [0, -1]].some(([dx, dy]) => get(x + dx, y + dy) === '~') && rand() < 0.25) set(x, y, 'j');
}

// --- Caminos ---
const path_ = (x, y) => { const c = get(x, y); if (c === '.' || c === 'X' || c === ',' || c === 'j' || c === '_') set(x, y, '-'); };
// De la plaza al norte, por el bosque, hasta la boca (con alguna curva).
let px = MOUTH.x + 1;
for (let y = VILLAGE_AT.y + 1; y >= 3; y--) {
  if (y % 7 === 0 && y > 6) px += (y % 14 === 0) ? 1 : -1;
  path_(px, y); path_(px + 1, y);
}
for (let y = 3; y <= 5; y++) { path_(MOUTH.x + 1, y); path_(MOUTH.x + 2, y); }
// Al este: de la calle de la aldea a la colina, cruzando el arroyo por un puente de troncos.
const EAST_ROW = VILLAGE_AT.y + 11;
for (let x = VILLAGE_AT.x + VW - 2; x <= 116; x++) {
  if (get(x, EAST_ROW) === '~') { set(x, EAST_ROW, 'Q'); set(x, EAST_ROW + 1, 'Q'); continue; }
  path_(x, EAST_ROW); path_(x, EAST_ROW + 1);
}
// Al oeste: de la aldea a la orilla del lago (donde irá el muelle).
for (let x = LAKE.x + LAKE.rx - 2; x <= VILLAGE_AT.x + 1; x++) { path_(x, EAST_ROW); path_(x, EAST_ROW + 1); }
// Al sur: de la aldea a los campos y a las tres salidas cortadas (X, Z, Y).
const SOUTH_START = VILLAGE_AT.y + VH - 1;
for (let y = SOUTH_START; y < H; y++) { path_(64, y); path_(65, y); }
for (let x = 12; x <= 118; x++) { path_(x, 82); path_(x, 83); }
for (let y = 84; y < H; y++) { path_(12, y); path_(118, y); }

// --- Colina de Don Elías (este): camino en zigzag, cementerio cercado y prado de flores ---
const HILL = { x0: 110, y0: VILLAGE_AT.y, x1: 126, y1: 76 };
let zx = 116;
for (let y = EAST_ROW - 1; y >= HILL.y0 + 2; y--) {
  path_(zx, y);
  if ((EAST_ROW - y) % 3 === 0) { const nx = zx === 116 ? 112 : 116; for (let x = Math.min(zx, nx); x <= Math.max(zx, nx); x++) path_(x, y); zx = nx; }
}
// Cementerio: cerca alrededor, con una abertura al sur.
for (let x = 112; x <= 120; x++) { set(x, HILL.y0 + 1, 'f'); set(x, HILL.y0 + 6, x === 116 ? '-' : 'f'); }
for (let y = HILL.y0 + 1; y <= HILL.y0 + 6; y++) { set(112, y, 'f'); set(120, y, 'f'); }
// Prado de flores al pie.
for (let y = 58; y <= HILL.y1; y++) for (let x = HILL.x0 - 4; x <= HILL.x1; x++) if (get(x, y) === '.' && rand() < 0.45) set(x, y, ',');

// --- Campos del sur: parcelas sembradas con cerca ---
for (const [x0, y0] of [[44, 72], [56, 72], [70, 72], [82, 72], [44, 86], [70, 86], [82, 86]]) {
  const x1 = x0 + 9, y1 = y0 + 6;
  for (let y = y0; y <= y1; y++) for (let x = x0; x <= x1; x++) {
    if (['-', '~'].includes(get(x, y))) continue;
    const edge = x === x0 || x === x1 || y === y0 || y === y1;
    set(x, y, edge ? (x === x0 + 4 && y === y1 ? '-' : 'f') : 'g');
  }
}
// Fardos en los campos.
for (let i = 0; i < 14; i++) { const x = 40 + Math.floor(rand() * 60), y = 70 + Math.floor(rand() * 24); if (get(x, y) === '.') set(x, y, 'h'); }

// --- Edificios nuevos (mundo.md §5): la letra va en la celda de la puerta; el dibujo y la huella salen de la receta.
// Se despeja el lugar de cada uno (para que no caigan árboles encima) con "_", que al final vuelve a ser pasto.
const BUILDINGS = {
  P: { door: [93, 44], clear: [89, 36, 99, 44] },   // posada El Farol (casa grande)
  U: { door: [36, 43], clear: [34, 37, 40, 43] },   // carpintería de Fermín (y casa de Simón)
  Z: { door: [25, 41], clear: [19, 35, 29, 43] },   // cabaña de Ramiro, en la orilla (separada de la carpintería)
  O: { door: [121, 50], clear: [114, 42, 127, 50] }, // casa de Don Elías, con la torre a la izquierda
};
for (const [ch, b] of Object.entries(BUILDINGS)) {
  const [x0, y0, x1, y1] = b.clear;
  for (let y = y0; y <= y1; y++) for (let x = x0; x <= x1; x++) if (!['~', 'n', 'Q'].includes(get(x, y))) set(x, y, '_');
  set(b.door[0], b.door[1], ch);
  // Camino de la puerta hasta el camino más cercano de abajo.
  for (let y = b.door[1] + 1; y <= b.door[1] + 4 && get(b.door[0], y) !== '-'; y++) path_(b.door[0], y);
}
// Caminito de la casa de Elías: baja de la puerta, va al oeste por debajo de la torre y sube al camino del este.
for (let y = 51; y <= 53; y++) path_(121, y);
for (let x = 112; x <= 121; x++) path_(x, 53);
for (let y = 47; y <= 53; y++) path_(112, y);
// Muelle: dos filas de tablones que entran al lago desde el final del camino del oeste ("m" sobre el agua).
const DOCK = { x0: 18, x1: 29, y0: EAST_ROW + 1, y1: EAST_ROW + 2 };
for (let y = DOCK.y0; y <= DOCK.y1; y++) for (let x = DOCK.x0; x <= DOCK.x1; x++) {
  const c = get(x, y);
  set(x, y, ['~', 'n', 'j'].includes(c) ? 'm' : '-');
}

// --- Claros del bosque (para los secretos y el entrenamiento, más adelante) ---
const clearing = (cx, cy, r) => { for (let y = cy - r; y <= cy + r; y++) for (let x = cx - r; x <= cx + r; x++) if ((x - cx) ** 2 + (y - cy) ** 2 <= r * r && get(x, y) === 'X') set(x, y, 'k'); };
clearing(36, 18, 4);  // claro de entrenamiento
clearing(14, 26, 4);  // aserradero
clearing(84, 13, 3);  // círculo de hongos
clearing(10, 7, 3);   // árbol hueco
clearing(50, 9, 2);   // piedras rúnicas (una de las cinco)
// Caminitos angostos hasta los claros.
for (let x = 37; x <= MOUTH.x; x++) path_(x, 18);
for (let x = 15; x <= 36; x++) path_(x, 24);

// --- Árboles: el bosque es tupido, con huecos; en el resto, bordes del mapa y algunos sueltos ---
for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
  const c = get(x, y);
  if (c === 'X') {
    const nearPath = [[1, 0], [-1, 0], [0, 1], [0, -1]].some(([dx, dy]) => ['-', '~', 'k', 'Q', '#', 'M', 'W'].includes(get(x + dx, y + dy)));
    set(x, y, !nearPath && (x + y) % 2 === 0 && rand() < 0.62 ? 'A' : (rand() < 0.12 ? 'a' : (rand() < 0.08 ? ',' : '.')));
  } else if (c === 'k') set(x, y, rand() < 0.1 ? ',' : '.');
}
for (let x = 0; x < W; x++) { if (get(x, H - 1) === '.') set(x, H - 1, x % 3 === 0 ? 'A' : '.'); }
for (let y = 3; y < H; y++) for (const x of [0, W - 1]) if (get(x, y) === '.' && y % 3 === 0) set(x, y, 'A');
for (let y = FOREST_END + 1; y < H; y++) for (let x = 1; x < W - 1; x++) {
  const outsideVillage = x < VILLAGE_AT.x || x >= VILLAGE_AT.x + VW || y >= VILLAGE_AT.y + VH;
  if (outsideVillage && get(x, y) === '.' && rand() < 0.025 && !(x > 100 && y > 56 && y < 77)) set(x, y, (x + y) % 2 ? 'A' : 'a');
  else if (outsideVillage && get(x, y) === '.' && rand() < 0.03) set(x, y, ',');
}

for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) if (get(x, y) === '_') set(x, y, '.');
const txt = g.map(r => r.join('')).join('\n') + '\n';
fs.writeFileSync(path.join(ROOT, 'data/rooms/region.txt'), txt);

// --- Receta: la de la aldea, con los aldeanos corridos a su lugar en la región y lo nuevo del mapa ---
const recipe = JSON.parse(fs.readFileSync(path.join(ROOT, 'data/rooms/recetas/aldea.json'), 'utf8'));
recipe._comentario = 'Receta de la región (la genera tools/mapas/region.js a partir de recetas/aldea.json). Todo lo de la aldea, más el acantilado, la boca de la mazmorra, la cascada, las orillas del lago y el puente de troncos.';
// La gente va con sus rutinas por horario (data/rutinas.json, Townsfolk): ya no hay aldeanos fijos en la receta.
recipe.aldeanos = [];
for (const a of recipe.aldeanos) {
  if (a.lugar) a.lugar = [a.lugar[0] + VILLAGE_AT.x, a.lugar[1] + VILLAGE_AT.y];
  if (a.puntos) a.puntos = a.puntos.map(p => [p[0] + VILLAGE_AT.x, p[1] + VILLAGE_AT.y]);
}
// Vidrios de cada modelo de casa (x, y, ancho, alto en el dibujo entero): se iluminan de noche.
recipe.modelos.porche.ventanas = [[34, 80, 38, 22]];
recipe.modelos.ladrillo.ventanas = [[84, 78, 24, 18], [50, 130, 24, 32]];
recipe.modelos.grande.ventanas = [[116, 130, 26, 26], [182, 100, 24, 28]];
recipe.acantilado = { recorte: 'acantilado', cara: ['cara_0', 'cara_1', 'cara_2'], boca: 'boca' };
recipe.cascada = { recorte: 'cascada', cuadros: ['c0', 'c1', 'c2', 'c3'], fps: 8 };
for (const [k, def] of Object.entries(JSON.parse(fs.readFileSync(path.join(__dirname, 'edificios.json'), 'utf8')))) recipe.casas[k] = Object.assign(recipe.casas[k] || {}, def);
fs.writeFileSync(path.join(ROOT, 'data/rooms/recetas/region.json'), JSON.stringify(recipe, null, '\t') + '\n');
const count = ch => txt.split(ch).length - 1;
console.log(`region.txt ${W}×${H}: árboles ${count('A')}, arbustos ${count('a')}, agua ${count('~') + count('n')}, caminos ${count('-')}`);
