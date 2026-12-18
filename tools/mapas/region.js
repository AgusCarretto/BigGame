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
// Sorteo aparte para lo agregado después (flora, rocas del acantilado): no cambia lo que sale con rand().
let seed2 = 4242;
const rand2 = () => ((seed2 = (seed2 * 1664525 + 1013904223) >>> 0) / 4294967296);

const g = Array.from({ length: H }, () => Array(W).fill('.'));
const inside = (x, y) => x >= 0 && y >= 0 && x < W && y < H;
const set = (x, y, ch) => { if (inside(x, y)) g[y][x] = ch; };
const get = (x, y) => (inside(x, y) ? g[y][x] : '#');
// Si alguna celda a menos de r (sin contar la propia) es de alguno de esos caracteres.
function near(x, y, chars, r = 1) { for (let dy = -r; dy <= r; dy++) for (let dx = -r; dx <= r; dx++) if ((dx || dy) && chars.includes(get(x + dx, y + dy))) return true; return false; }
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

// --- Curvas (caminos y arroyo): Catmull-Rom por puntos de paso, en celdas; nada de giros en ángulo recto ---
const spline = (pts, per = 20) => {
  const out = [];
  for (let i = 0; i < pts.length - 1; i++) {
    const p0 = pts[Math.max(i - 1, 0)], p1 = pts[i], p2 = pts[i + 1], p3 = pts[Math.min(i + 2, pts.length - 1)];
    for (let k = 0; k < per; k++) {
      const t = k / per, t2 = t * t, t3 = t2 * t;
      out.push([0, 1].map(j => 0.5 * ((2 * p1[j]) + (-p0[j] + p2[j]) * t + (2 * p0[j] - 5 * p1[j] + 4 * p2[j] - p3[j]) * t2 + (-p0[j] + 3 * p1[j] - 3 * p2[j] + p3[j]) * t3)));
    }
  }
  out.push(pts[pts.length - 1]);
  return out;
};
const stamp = (x, y, r, fn) => {
  for (let cy = Math.floor(y - r - 1); cy <= y + r + 1; cy++) for (let cx = Math.floor(x - r - 1); cx <= x + r + 1; cx++)
    if ((cx + 0.5 - x) ** 2 + (cy + 0.5 - y) ** 2 <= r * r) fn(cx, cy);
};
// Ancho que se ensancha y angosta a lo largo (wobble) y, si fade, se afina en las puntas (el camino se desvanece).
const along = (pts, w, fn, { wobble = 0.25, fade = false, phase = 0 } = {}) => {
  const sm = spline(pts);
  sm.forEach(([x, y], k) => {
    let r = (w / 2) * (1 + wobble * Math.sin(k * 0.09 + phase) * Math.sin(k * 0.031 + phase * 2));
    if (fade) { const e = Math.min(k, sm.length - 1 - k) / (sm.length * 0.18); if (e < 1) r *= 0.45 + 0.55 * e; }
    stamp(x, y, Math.max(0.55, r), fn);
  });
};

// --- Agua: arroyo desde la cascada hasta el lago ---
const water = (x, y) => { if (get(x, y) !== 'M' && get(x, y) !== '#') set(x, y, '~'); };
// Pozón al pie de la cascada (redondo).
stamp(FALL.x + 1.5, 4.6, 2.7, water);
// Baja por el este con meandros; derecho donde lo cruza el puente de troncos (fila del camino del este) y dobla en
// curva hasta las filas del arroyo de la aldea.
const SMID = (S0 + S1 + 1) / 2;
along([[FALL.x + 1.5, 5], [FALL.x - 1, 12], [FALL.x + 4, 19], [FALL.x - 0.5, 27], [FALL.x + 3.5, 34], [FALL.x + 1.5, 41], [FALL.x + 1.5, 50], [FALL.x - 4, SMID - 0.5], [VILLAGE_AT.x + VW + 6, SMID], [VILLAGE_AT.x + VW - 1, SMID]], 3.1, water, { wobble: 0.12, phase: 1 });
// La plaza sigue empedrada hasta el puente (antes quedaba una mancha de tierra entre los dos).
{
  let b0 = 999, b1 = -1;
  for (let y = S0; y <= S1; y++) for (let x = VILLAGE_AT.x; x < VILLAGE_AT.x + VW; x++) if (get(x, y) === 'b') { b0 = Math.min(b0, x); b1 = Math.max(b1, x); }
  for (let y = S0 - 4; y < S0; y++) for (let x = b0; x <= b1; x++) if (get(x, y) === '-') set(x, y, '=');
}
// Adentro de la aldea el arroyo también curva (derecho solo bajo el puente de la plaza): se borra el tramo recto y se
// vuelve a trazar ondulado, sin pisar caminos, faroles ni nada de la aldea.
let BR0 = 999, BR1 = -1;
for (let y = S0; y <= S1; y++) for (let x = VILLAGE_AT.x; x < VILLAGE_AT.x + VW; x++) if (get(x, y) === 'b') { BR0 = Math.min(BR0, x); BR1 = Math.max(BR1, x); }
for (let y = S0; y <= S1; y++) for (let x = VILLAGE_AT.x; x < VILLAGE_AT.x + VW; x++) if (['~', 'n'].includes(get(x, y)) && (x < BR0 - 2 || x > BR1 + 2)) set(x, y, '.');
const soft = (x, y) => { if (['.', ',', 'j', '_', '~', 'n'].includes(get(x, y))) set(x, y, '~'); };
along([[VILLAGE_AT.x + VW + 1, SMID], [VILLAGE_AT.x + VW - 6, SMID + 1.1], [BR1 + 8, SMID - 0.6], [BR1 + 2, SMID], [BR0 - 2, SMID], [BR0 - 9, SMID + 1.1], [VILLAGE_AT.x + 9, SMID - 0.5], [VILLAGE_AT.x - 1, SMID + 0.3]], 3.1, soft, { wobble: 0.08, phase: 21 });
// Del oeste de la aldea al lago.
along([[VILLAGE_AT.x + 1, SMID], [VILLAGE_AT.x - 4, SMID + 0.3], [31, SMID + 2.5], [27, SMID + 4]], 3.1, water, { wobble: 0.1, phase: 2 });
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
// De la plaza al norte, por el bosque, hasta la boca: curvas suaves, más ancho al llegar a la boca.
along([[MOUTH.x + 1.5, VILLAGE_AT.y + 2], [MOUTH.x - 0.5, VILLAGE_AT.y - 5], [MOUTH.x + 3, 22], [MOUTH.x - 1, 14], [MOUTH.x + 1.5, 7], [MOUTH.x + 1.5, 3]], 2.6, path_, { phase: 3 });
stamp(MOUTH.x + 1.5, 4.5, 2.2, path_);
// Al este: de la calle de la aldea a la colina, derecho sobre el arroyo (puente de troncos).
const EAST_ROW = VILLAGE_AT.y + 11;
along([[VILLAGE_AT.x + VW - 3, EAST_ROW + 1], [VILLAGE_AT.x + VW + 6, EAST_ROW + 0.6], [FALL.x - 4, EAST_ROW + 1], [FALL.x + 7, EAST_ROW + 1], [112, EAST_ROW + 0.4]], 2.3, path_, { wobble: 0.15, phase: 4 });
for (let x = FALL.x - 4; x <= FALL.x + 7; x++) for (const y of [EAST_ROW, EAST_ROW + 1]) if (get(x, y) === '~') set(x, y, 'Q');
// Al oeste: de la aldea a la orilla del lago (el muelle).
along([[VILLAGE_AT.x + 2, EAST_ROW + 1], [VILLAGE_AT.x - 4, EAST_ROW + 1.4], [LAKE.x + LAKE.rx - 1, EAST_ROW + 1.6]], 2.3, path_, { wobble: 0.2, phase: 5 });
// Al sur: de la aldea a los campos y a las tres salidas cortadas (X, Z, Y), que se pierden en el borde del mapa.
const SOUTH_START = VILLAGE_AT.y + VH - 1;
along([[64.5, SOUTH_START], [63.5, 72], [65.5, 77], [64.5, 82.5]], 2.4, path_, { phase: 6 });
along([[12.5, 95.5], [13, 88], [20, 83], [38, 82.6], [52, 83.4], [64.5, 82.6], [80, 82.4], [98, 83.3], [111, 82.8], [117.5, 87], [118.5, 95.5]], 2.2, path_, { phase: 7 });
along([[64.5, 82.5], [65.5, 89], [64.5, 95.5]], 2.0, path_, { phase: 8 });

// --- Colina de Don Elías (este): camino en zigzag, cementerio cercado y prado de flores ---
const HILL = { x0: 110, y0: VILLAGE_AT.y, x1: 126, y1: 76 };
// Sube en curvas hasta el cementerio (la abertura queda al sur, en x = 116).
along([[110, EAST_ROW + 0.5], [114, EAST_ROW - 1.5], [112.5, EAST_ROW - 4], [115.5, EAST_ROW - 6], [116.5, HILL.y0 + 7]], 1.9, path_, { wobble: 0.15, phase: 9 });
// Cementerio: cerca alrededor, con una abertura al sur.
for (let x = 112; x <= 120; x++) { set(x, HILL.y0 + 1, 'f'); set(x, HILL.y0 + 6, x === 116 ? '-' : 'f'); }
for (let y = HILL.y0 + 1; y <= HILL.y0 + 6; y++) { set(112, y, 'f'); set(120, y, 'f'); }
// Prado de flores al pie.
// (las flores del pie de la colina son manchones de un color: se arman con la flora, más abajo)

// --- Campos del sur: parcelas de distintos tamaños y cultivos (no una grilla de copias) ---
// Cada parcela: hileras sembradas (g) con pasillos de tierra arada entre medio (c), por donde camina la gente; unas
// cercadas (con tranquera abajo) y otras abiertas. El cultivo de cada una va en recipe.campos.
const FIELDS = [
  [42, 71, 9, 6, 'trigo', true], [53, 72, 7, 5, 'maiz', true], [68, 71, 11, 7, 'zapallo', false], [81, 72, 6, 4, 'repollo', true],
  [89, 71, 8, 6, 'lino', false], [44, 86, 7, 5, 'zanahoria', true], [54, 87, 6, 6, 'tomate', true], [70, 86, 10, 5, 'lechuga', false],
  [83, 86, 5, 7, 'trigo', true], [92, 87, 9, 4, 'maiz', false],
];
const field = (x0, y0, w, h, fence) => {
  const x1 = x0 + w - 1, y1 = y0 + h - 1;
  for (let y = y0; y <= y1; y++) for (let x = x0; x <= x1; x++) {
    if (['-', '~', 'Q', 'b'].includes(get(x, y))) continue;
    const edge = x === x0 || x === x1 || y === y0 || y === y1;
    if (edge) set(x, y, fence ? (x === x0 + Math.floor(w / 2) && y === y1 ? 'c' : 'f') : 'c');
    else set(x, y, (y - y0) % 2 === 1 ? 'g' : 'c');
  }
};
for (const [x0, y0, w, h, , fence] of FIELDS) field(x0, y0, w, h, fence);
// La huerta del granjero (en la aldea): sus hileras con pasillos.
for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) if (get(x, y) === 'g' && inside(x, y) && x >= VILLAGE_AT.x && x < VILLAGE_AT.x + VW && y < VILLAGE_AT.y + VH && (y % 2 === 1)) set(x, y, 'c');
// Desde cada tranquera (hueco de la cerca) sale un pasillo derecho hacia adentro, para que se entre sin pisar nada.
for (let y = 1; y < H - 1; y++) for (let x = 1; x < W - 1; x++) {
  const gate = get(x - 1, y) === 'f' && get(x + 1, y) === 'f' && ['-', 'c'].includes(get(x, y));
  if (!gate) continue;
  for (const dy of [1, -1]) for (let k = y + dy; ['g', 'c'].includes(get(x, k)); k += dy) set(x, k, 'c');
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
// R3.5: la casa del granjero (y del mozo) se muda de la calle principal al sur, junto a sus campos: la calle respira y
// abajo del arroyo hay más pueblo. Se arma después de los árboles y la flora (placeBuilding), así el sorteo de todo lo
// demás sale igual que antes.
const LATE_BUILDINGS = { C: { door: [85, 66], clear: [82, 60, 89, 66] } };
const placeBuilding = (ch, b) => {
  const [x0, y0, x1, y1] = b.clear;
  for (let y = y0; y <= y1; y++) for (let x = x0; x <= x1; x++) if (!['~', 'n', 'Q'].includes(get(x, y))) set(x, y, '_');
  set(b.door[0], b.door[1], ch);
  // Camino de la puerta hasta el camino más cercano de abajo.
  for (let y = b.door[1] + 1; y <= b.door[1] + 4 && get(b.door[0], y) !== '-'; y++) path_(b.door[0], y);
};
for (const [ch, b] of Object.entries(BUILDINGS)) placeBuilding(ch, b);
// --- Casas de los vecinos (armadas por partes con HouseGen: ninguna es un clon) ---
// Doce casas en barrios a distintas alturas: el alto (entre las de la calle y contra el bosque, en dos filas), el
// este (al este de la plaza) y el sur (pasando el arroyo, alrededor de la casa de Simón). Cada una con su callejón
// en curva hasta la calle y, según la casa, jardín cercado con flores, huertita o macetas. No tienen interior: la
// puerta está cerrada y al golpear contesta el dueño (dueno: nombre y frase en i18n).
// gen: ancho (tiles), pisos, puerta (columna), pared [material, color], techo, color_puerta, ventanas, postigos,
// chimenea (columna o -1), toldo, farol. La casa ocupa ancho columnas y 2 + 2 * pisos filas.
const NEIGHBORS = [
  { ch: '1', door: [43, 41], gen: { ancho: 4, pisos: 1, puerta: 2, pared: ['madera', 'crema'], techo: 'rojizo', color_puerta: 0, ventanas: 'maceteros', chimenea: 0 }, alley: [[43, 42], [43.5, 43.5], [44, 44.5]], deco: 'macetas' },
  { ch: '2', door: [53, 37], gen: { ancho: 5, pisos: 2, puerta: 2, pared: ['ladrillo', 'rojo'], techo: 'pizarra', color_puerta: 3, ventanas: 'postigos', postigos: '#3f6b4a', chimenea: 4, farol: true }, alley: [[53, 38], [51.5, 40], [51, 43], [51.5, 44.5]], garden: [56, 32, 59, 36, 'g'] },
  { ch: '3', door: [70, 36], gen: { ancho: 4, pisos: 1, puerta: 1, pared: ['madera', 'salvia'], techo: 'marron', color_puerta: 5, ventanas: 'simple', chimenea: -1 }, alley: [[70, 37], [74, 37.5], [75.5, 40], [76, 44.5]], garden: [73, 32, 76, 35, ','] },
  // R3.5: la de Mirta (4) estaba apretada entre la tienda y la casa del granjero: ahora está en el sur, frente al maizal.
  { ch: '4', late: true, door: [56, 69], gen: { ancho: 4, pisos: 1, puerta: 1, pared: ['piedra', 'claro'], techo: 'gris', color_puerta: 2, ventanas: 'maceteros', chimenea: 3 }, alley: [[56, 70], [59, 70.6], [62.5, 70.2]], deco: 'macetas' },
  { ch: '5', door: [88, 41], gen: { ancho: 5, pisos: 2, puerta: 2, pared: ['madera', 'celeste'], techo: 'naranja', color_puerta: 6, ventanas: 'postigos', postigos: '#8a4f3f', chimenea: 1, farol: true }, alley: [[88, 42], [87.5, 43.5], [88, 44.5]], deco: 'macetas' },
  { ch: '6', door: [46, 36], gen: { ancho: 5, pisos: 1, puerta: 2, pared: ['madera', 'amarillo'], techo: 'violeta', color_puerta: 1, ventanas: 'maceteros', chimenea: 4 }, alley: [[46, 37], [48.5, 37.8], [51, 40]], garden: [40, 32, 43, 36, ','] },
  { ch: '7', door: [95, 36], gen: { ancho: 5, pisos: 1, puerta: 2, pared: ['ladrillo', 'marron'], techo: 'rojizo', color_puerta: 7, ventanas: 'postigos', postigos: '#6b5a3a', chimenea: 0 }, alley: [[95, 37], [99, 38.5], [100.5, 42], [100, 45.5]], garden: [98, 32, 101, 36, 'g'] },
  { ch: '8', door: [88, 51], gen: { ancho: 5, pisos: 1, puerta: 1, pared: ['madera', 'lavanda'], techo: 'pizarra', color_puerta: 4, ventanas: 'simple', toldo: '#7a9a4a', chimenea: 3 }, alley: [[88, 52], [85.5, 52.5], [84.5, 49], [85, 46.5]], deco: 'macetas' },
  { ch: '9', door: [96, 53], gen: { ancho: 4, pisos: 2, puerta: 2, pared: ['piedra', 'gris'], techo: 'marron', color_puerta: 3, ventanas: 'maceteros', chimenea: 1, farol: true }, alley: [[96, 54], [92, 54.3], [87, 53.5], [85.5, 52.5]], deco: 'macetas' },
  { ch: '0', door: [57, 64], gen: { ancho: 5, pisos: 1, puerta: 2, pared: ['madera', 'terracota'], techo: 'gris', color_puerta: 0, ventanas: 'postigos', postigos: '#4f6e8a', chimenea: -1 }, alley: [[57, 65], [60, 65.5], [63.5, 65.5]], garden: [60, 61, 62, 64, ','] },
  // R3.5: dos columnas al este (con su huerta), para dejar lugar a la plazoleta del sur.
  { ch: 'I', door: [73, 65], gen: { ancho: 4, pisos: 2, puerta: 1, pared: ['ladrillo', 'claro'], techo: 'naranja', color_puerta: 2, ventanas: 'maceteros', chimenea: 2 }, alley: [[73, 66], [69, 66.5], [65.5, 66]], garden: [76, 60, 79, 64, 'g'] },
  { ch: 'J', deco: 'macetas', door: [78, 69], gen: { ancho: 6, pisos: 1, puerta: 3, pared: ['madera', 'durazno'], techo: 'violeta', color_puerta: 6, ventanas: 'postigos', postigos: '#5a7a5a', chimenea: 5, toldo: '#b0503a' }, alley: [[78, 70], [72, 70.5], [66, 70]], garden: [72, 66, 74, 69, ','] },
];
const placeNeighbor = (h) => {
  const g = h.gen, rows = 2 + 2 * g.pisos;
  // La puerta va centrada en la fachada (HouseGen).
  const x0 = Math.floor(h.door[0] + 0.5 - g.ancho / 2), x1 = Math.ceil(h.door[0] + 0.5 + g.ancho / 2) - 1;
  for (let y = h.door[1] - rows + 1; y <= h.door[1]; y++) for (let x = x0 - 1; x <= x1 + 1; x++) if (!['~', 'n', 'Q', 'b', '=', '-'].includes(get(x, y))) set(x, y, '_');
  set(h.door[0], h.door[1], h.ch);
  along(h.alley, 1.5, path_, { wobble: 0.2, phase: h.ch.charCodeAt(0) });
  if (h.garden) {
    const [gx0, gy0, gx1, gy1, inside] = h.garden;
    for (let y = gy0; y <= gy1; y++) for (let x = gx0; x <= gx1; x++) {
      const c = get(x, y);
      if (!['.', 'X', ',', '_', 'a'].includes(c)) continue;
      const edge = x === gx0 || x === gx1 || y === gy0 || y === gy1;
      set(x, y, edge ? (y === gy1 && x === gx0 + 1 ? '_' : 'f') : (inside === 'g' ? 'g' : (rand2() < 0.8 ? ',' : '_')));
    }
  }
};
// Las "late" (R3.5) se arman después de la flora, como LATE_BUILDINGS.
for (const h of NEIGHBORS) if (!h.late) placeNeighbor(h);
// Caminito de la casa de Elías: sale del camino del este, pasa por debajo de la torre y sube a la puerta.
along([[111, EAST_ROW + 1], [114, 51], [118.5, 53], [121.5, 51.5], [121.5, 50.5]], 1.7, path_, { wobble: 0.15, phase: 10 });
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
// Sendas del bosque (finas, en curva, se desvanecen en las puntas): a los claros, a la piedra rúnica y a la cascada,
// para que el bosque se pueda caminar.
const senda = (pts, ph) => along(pts, 1.5, (x, y) => { const c = get(x, y); if (c === 'X' || c === 'k' || c === '.' || c === ',') set(x, y, '-'); }, { wobble: 0.3, fade: true, phase: ph });
senda([[MOUTH.x, 19], [52, 17], [44, 19], [40, 18]], 11);
senda([[33, 21], [27, 25], [20, 25.5], [16, 26]], 12);
senda([[14, 23], [11, 17], [12, 12], [10, 9]], 13);
senda([[MOUTH.x, 11], [56, 9.5], [52, 9]], 14);
senda([[MOUTH.x + 3, 15], [72, 12], [80, 14], [84, 13]], 15);
senda([[87, 12], [93, 9], [99, 7.5], [FALL.x - 1, 6]], 16);
senda([[MOUTH.x + 3, 27], [75, 28], [88, 25], [96, 27]], 17);

// --- Secretos y lugares especiales (hito 5; game/world/secrets.gd los arma) ---
// Cada uno con lugar despejado; la receta lleva la lista (recipe.secretos). El estanque escondido queda rodeado por un
// cerco de arbustos (z) que se abre al resolver las piedras rúnicas.
const SECRETS = [];
const clearR = (cx, cy, r) => stamp(cx + 0.5, cy + 0.5, r, (x, y) => { if (['X', '.', ',', 'a', 'A', 'y', 'i', 'v', 'p', 'k'].includes(get(x, y))) set(x, y, '_'); });
clearR(10, 7, 2.6); SECRETS.push({ tipo: 'arbol_hueco', en: [10, 7] });
[[50, 9], [24, 13], [39, 27], [76, 22], [93, 13]].forEach(([x, y], id) => { clearR(x, y, 1.4); SECRETS.push({ tipo: 'runa', en: [x, y], id }); });
clearR(44, 13, 4.3);
stamp(44.5, 13.5, 2.3, (x, y) => set(x, y, '~'));
for (let y = 8; y <= 19; y++) for (let x = 39; x <= 50; x++) { const d = Math.hypot(x + 0.5 - 44.5, y + 0.5 - 13.5); if (d >= 3.0 && d < 4.1 && get(x, y) === '_') set(x, y, 'z'); }
SECRETS.push({ tipo: 'estanque', en: [44, 13] });
clearR(84, 13, 2.6); SECRETS.push({ tipo: 'hongos', en: [84, 13] });
clearR(36, 18, 3.6); SECRETS.push({ tipo: 'entrenamiento', en: [36, 18] });
clearR(14, 26, 3.6); SECRETS.push({ tipo: 'aserradero', en: [14, 26] });
SECRETS.push({ tipo: 'baldosa', en: [68, 48] });
SECRETS.push({ tipo: 'pozo', en: [60, 54] });
clearR(108, 3, 1.2); SECRETS.push({ tipo: 'grieta', en: [108, 2], frase: 'PROMISE_CRACK', mirar: [108, 3] });
SECRETS.push({ tipo: 'grieta', en: [123, 50], frase: 'PROMISE_CELLAR', mirar: [123, 51], pared: true });
SECRETS.push({ tipo: 'poste', en: [16, 62] });
SECRETS.push({ tipo: 'mirar', en: [19, 46], frase: 'PROMISE_HOOK' });
// Rocas marrones al pie del acantilado (q), lejos de la boca, la cascada y las sendas.
for (let x = 1; x < W - 1; x++) for (const y of [3, 4]) {
  const c = get(x, y);
  if ((c === 'X' || c === '.') && !near(x, y, ['M', 'W', '-', '~', 'q'], 2) && rand2() < (y === 3 ? 0.16 : 0.06)) set(x, y, 'q');
}
// --- Árboles: el bosque es tupido, con huecos; en el resto, bordes del mapa y algunos sueltos ---
for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
  const c = get(x, y);
  if (c === 'X') {
    const nearPath = [[1, 0], [-1, 0], [0, 1], [0, -1]].some(([dx, dy]) => ['-', '~', 'k', 'Q', '#', 'M', 'W'].includes(get(x + dx, y + dy)));
    const airy = near(x, y, ['-'], 2);
    set(x, y, !nearPath && !airy && (x + y) % 2 === 0 && rand() < 0.58 ? 'A' : (rand() < (airy ? 0.06 : 0.12) ? 'a' : (rand() < 0.08 ? ',' : '.')));
  } else if (c === 'k') set(x, y, rand() < 0.1 ? ',' : '.');
}
for (let x = 0; x < W; x++) { if (get(x, H - 1) === '.') set(x, H - 1, x % 3 === 0 ? 'A' : '.'); }
for (let y = 3; y < H; y++) for (const x of [0, W - 1]) if (get(x, y) === '.' && y % 3 === 0) set(x, y, 'A');
for (let y = FOREST_END + 1; y < H; y++) for (let x = 1; x < W - 1; x++) {
  const outsideVillage = x < VILLAGE_AT.x || x >= VILLAGE_AT.x + VW || y >= VILLAGE_AT.y + VH;
  if (outsideVillage && get(x, y) === '.' && rand() < 0.025 && !(x > 100 && y > 56 && y < 77)) set(x, y, (x + y) % 2 ? 'A' : 'a');
  else if (outsideVillage && get(x, y) === '.' && rand() < 0.012) set(x, y, ',');
}

// --- Flora (hito 4): con su propio sorteo, para que lo de arriba salga igual que antes ---
//   v flores silvestres (manchones)   i pasto alto        y hongos            p piedritas
//   r roca grande (choca)             l tronco caído (choca)   u tocón (choca)   e árbol seco (choca)
const inVillage = (x, y) => x >= VILLAGE_AT.x && x < VILLAGE_AT.x + VW && y >= VILLAGE_AT.y && y < VILLAGE_AT.y + VH;
const free = (x, y) => get(x, y) === '.' && !inVillage(x, y);
// Lo que choca, lejos de caminos, agua, puentes y cercas (que nadie se trabe ni tape un paso).
const freeSolid = (x, y) => free(x, y) && !near(x, y, ['-', '~', 'Q', 'b', 'f', 'm', 'g', '=', 'r', 'l', 'u', 'e', 'A'], 2);
const MANCHONES = [];
const COLORS = ['roja', 'amarilla', 'azul', 'rosa', 'blanca'];
const patch = (cx, cy, r, ch, p) => {
  if (ch === 'v') MANCHONES.push({ en: [cx, cy], r, color: COLORS[Math.floor(rand2() * COLORS.length)] });
  for (let y = Math.floor(cy - r - 1); y <= cy + r + 1; y++) for (let x = Math.floor(cx - r - 1); x <= cx + r + 1; x++) {
    const d = Math.hypot((x - cx) / r, (y - cy) / (r * 0.75));
    if (d <= 1 + (rand2() - 0.5) * 0.5 && free(x, y) && rand2() < p) set(x, y, ch);
  }
};
// El prado del sureste (el vacío entre el arroyo, la colina y los campos): manchones de flores y pasto alto,
// bosquecitos con hongos a su sombra, rocas y troncos caídos.
const SE = { x0: 64, y0: 59, x1: 125, y1: 93 };
const inSE = (x, y) => x >= SE.x0 && x <= SE.x1 && y >= SE.y0 && y <= SE.y1;
const pick = (x0, y0, x1, y1) => [x0 + rand2() * (x1 - x0), y0 + rand2() * (y1 - y0)];
for (let i = 0; i < 12; i++) { const [cx, cy] = pick(92, 59, 124, 92); patch(cx, cy, 2 + rand2() * 2.5, 'v', 0.85); }
for (let i = 0; i < 7; i++) { const [cx, cy] = pick(HILL.x0 - 3, 56, HILL.x1, HILL.y1); patch(cx, cy, 1.8 + rand2() * 2, 'v', 0.85); }
for (let i = 0; i < 6; i++) { const [cx, cy] = pick(64, 59, 92, 70); patch(cx, cy, 1.5 + rand2() * 2, 'v', 0.6); }
for (let i = 0; i < 12; i++) { const [cx, cy] = pick(66, 59, 124, 92); patch(cx, cy, 1.2 + rand2() * 1.8, 'i', 0.65); }
for (const [gx, gy] of [[98, 64], [116, 84], [101, 88], [86, 62]]) {
  const n = 3 + Math.floor(rand2() * 4);
  for (let k = 0; k < n * 4 && k < 40; k++) {
    const x = Math.round(gx + (rand2() - 0.5) * 6), y = Math.round(gy + (rand2() - 0.5) * 4);
    if (free(x, y) && !near(x, y, ['-', '~', 'Q', 'f', 'g'], 1) && (x + y) % 2 === 0) set(x, y, 'A');
  }
  for (let k = 0; k < 10; k++) {
    const x = Math.round(gx + (rand2() - 0.5) * 9), y = Math.round(gy + (rand2() - 0.5) * 6);
    if (free(x, y)) set(x, y, near(x, y, ['A']) && rand2() < 0.5 ? 'y' : (rand2() < 0.4 ? 'a' : 'i'));
  }
}
const place = (ch, n, x0, y0, x1, y1) => { for (let k = 0, put = 0; put < n && k < 400; k++) { const [x, y] = pick(x0, y0, x1, y1).map(Math.round); if (freeSolid(x, y) && freeSolid(x + 1, y)) { set(x, y, ch); put++; } } };
place('r', 7, SE.x0, SE.y0, SE.x1, SE.y1);
place('l', 3, SE.x0, SE.y0, SE.x1, SE.y1);
place('u', 3, SE.x0, SE.y0, SE.x1, SE.y1);
place('e', 1, 92, 59, 124, 92);
for (let y = SE.y0; y <= SE.y1; y++) for (let x = SE.x0; x <= SE.x1; x++) if (free(x, y) && rand2() < 0.025) set(x, y, 'p');
// Los bordes de toda la región: hongos al pie de los árboles, pasto alto en las orillas y al borde del mapa,
// piedras al pie del acantilado y algún tronco o tocón en el borde del bosque.
for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
  if (!free(x, y) || inSE(x, y)) continue;
  const r = rand2();
  if (near(x, y, ['A']) && r < 0.05) set(x, y, 'y');
  else if (near(x, y, ['~'], 1) && !near(x, y, ['-', 'm', 'Q', 'b'], 2) && r < 0.07) set(x, y, 'i');
  else if ((x <= 2 || x >= W - 3 || y >= H - 3) && r < 0.12) set(x, y, 'i');
  else if (y >= 3 && y <= 5 && r < 0.06) set(x, y, 'p');
  else if (y >= 3 && y <= 5 && r < 0.075 && freeSolid(x, y)) set(x, y, 'r');
}
place('u', 4, 2, 6, 125, FOREST_END);
place('l', 3, 2, 6, 125, FOREST_END);

// R3.5: lo que se mudó al sur, después del sorteo (ver LATE_BUILDINGS), con el callejón de C hasta el de la casa J.
for (const [ch, b] of Object.entries(LATE_BUILDINGS)) placeBuilding(ch, b);
for (const h of NEIGHBORS) if (h.late) placeNeighbor(h);
along([[85, 67], [84, 69], [81.5, 70.2], [78.5, 70.3]], 1.6, path_, { wobble: 0.2, phase: 31 });
// Pulido R3.5: de la calle al camino del norte (entre la herrería y la tienda) había pasto y un árbol: la ruta del
// primer día (plaza → boca) no se leía desde la plaza. Ahora un camino de tierra sube y dobla hasta el empedrado.
along([[66.5, 44.5], [67, 41.5], [66, 38.6], [63.5, 36.3]], 2.0, path_, { wobble: 0.15, phase: 32 });
// La huerta cercada de J quedaba delante de la puerta de I (que se corrió al este): se saca (J lleva macetas). Se
// sigue sorteando en su lugar de siempre (arriba), así la flora no cambia; acá se borra.
{ const [gx0, gy0, gx1, gy1] = NEIGHBORS.find(h => h.ch === 'J').garden;
  for (let y = gy0; y <= gy1; y++) for (let x = gx0; x <= gx1; x++) if ([',', 'f', 'g', '_'].includes(get(x, y))) set(x, y, '_'); }
// El pasto vacío entre el camino del sur, la casa J y el maizal: un árbol y un arbusto.
if (get(70, 68) === '.') set(70, 68, 'A');
if (get(67, 67) === '.') set(67, 67, 'a');

// --- R3.12c: huertas, el altar de los Diez y su sendero (después del sorteo: el resto del mapa no cambia) ---
// Las huertitas de los vecinos: la tranquera da a un pasillo (lo sembrado choca), con una planta de cada lado.
for (const h of NEIGHBORS) if (h.garden && h.garden[4] === 'g') {
  const [gx0, , , gy1] = h.garden;
  for (let y = gy1 - 2; y <= gy1; y++) if (['g', '_', '.'].includes(get(gx0 + 1, y))) set(gx0 + 1, y, 'c');
}
// La huerta de Tomás, un pasillo más larga hacia la calle: la última hilera ya no queda pegada a la cerca.
const HUERTA = { x0: 44, y0: 46, x1: 52, y1: 53, puerta: 48 };
for (let y = HUERTA.y0; y <= HUERTA.y1; y++) for (let x = HUERTA.x0; x <= HUERTA.x1; x++) {
  const edge = x === HUERTA.x0 || x === HUERTA.x1 || y === HUERTA.y0 || y === HUERTA.y1;
  set(x, y, edge ? (x === HUERTA.puerta && y === HUERTA.y0 ? 'c' : 'f') : (y - HUERTA.y0) % 2 === 1 && x !== HUERTA.puerta ? 'g' : 'c');
}
// Ningún árbol pegado a la cerca de un campo: su copa tapaba la esquina.
for (let y = 69; y < H - 1; y++) for (let x = 1; x < W - 1; x++) if (get(x, y) === 'A') {
  let near_ = false; for (let dy = -2; dy <= 1; dy++) for (let dx = -1; dx <= 1; dx++) near_ = near_ || get(x + dx, y + dy) === 'f';
  if (near_) set(x, y, '_');
}
// El altar: un claro al oeste del camino del norte. ALTAR es la celda de la base de la mesa; adelante, la ronda de losas.
const ALTAR = [48, 25];
const WILD = ['.', ',', '_', 'A', 'a', 'y', 'i', 'v', 'p', 'l', 'u', 'r', 'e'];
for (let y = 23; y <= 31; y++) for (let x = 40; x <= 57; x++) if (((x + 0.5 - 48.5) / 7.6) ** 2 + ((y + 0.5 - 27.6) / 4.6) ** 2 <= 1 && WILD.includes(get(x, y))) set(x, y, '_');
// Atrás del retablo, árboles que lo enmarcan (su copa asoma por arriba del arco); a los costados, arbustos.
for (const [x, y] of [[43, 22], [45, 21], [47, 22], [49, 21], [51, 22], [53, 21], [55, 23], [41, 24]]) if (WILD.includes(get(x, y))) set(x, y, 'A');
for (const [x, y] of [[43, 25], [54, 25], [41, 27], [55, 27], [44, 24], [53, 24]]) if (WILD.includes(get(x, y))) set(x, y, 'a');
// Manchones de flores en los bordes del claro.
for (const [cx, cy, r, color] of [[42.6, 28.6, 1.7, 'blanca'], [54.4, 28.8, 1.6, 'rosa'], [44.5, 30.4, 1.3, 'azul'], [57.2, 27.2, 1.2, 'amarilla'], [53.6, 31.4, 1.1, 'blanca']]) {
  MANCHONES.push({ en: [cx, cy], r, color });
  for (let y = Math.floor(cy - r); y <= cy + r; y++) for (let x = Math.floor(cx - r); x <= cx + r; x++) if (Math.hypot(x + 0.5 - cx, (y + 0.5 - cy) / 0.8) <= r && ['_', '.', 'a'].includes(get(x, y))) set(x, y, 'v');
}
// El sendero: sale del camino del norte, dobla entre los árboles y entra al claro de frente al altar.
const SENDERO = [[61.4, 27.6], [58.8, 28.0], [56.4, 29.4], [53.0, 30.2], [50.2, 30.4], [48.6, 29.8], [48.5, 28.4]];
along(SENDERO, 1.6, (x, y) => { if (WILD.includes(get(x, y))) set(x, y, '-'); }, { wobble: 0.12, phase: 41 });
for (const [x, y] of spline(SENDERO)) for (let dy = -1; dy <= 3; dy++) for (let dx = -1; dx <= 1; dx++) { const cx = Math.floor(x) + dx, cy = Math.floor(y) + dy; if (get(cx, cy) === 'A') set(cx, cy, dy > 1 && Math.abs(dx) === 1 ? 'a' : '_'); }
// Las lajas, los faroles de piedra y las matas, medidos a lo largo del sendero (en píxeles: los arma AltarOfTen).
const trail = { losas: [], faroles: [], matas: [] };
{
  let run = 0, prev = null, slab = 3.2, lamp = 3.3, tuft = 2.4, side = 1, n = 0, m = 0;
  const px = v => Math.round(v * 32);
  for (const [x, y] of spline(SENDERO)) {
    if (prev) {
      const dx = x - prev[0], dy = y - prev[1], d = Math.hypot(dx, dy) || 1e-6; run += d;
      const [nx, ny] = [-dy / d, dx / d];
      if (run >= slab) { const k = (n % 2 ? 0.2 : -0.2); trail.losas.push([px(x + nx * k), px(y + ny * k), 'losa_' + 'abcd'[(n * 3) % 4]]); slab = run + 0.86; n++; }
      if (run >= lamp && run < 14) { trail.faroles.push([px(x + nx * 1.45 * side), px(y + ny * 1.3 * side)]); side = -side; lamp = run + 3.1; }
      if (run >= tuft && run < 15) { const s = m % 2 ? 1 : -1; trail.matas.push([px(x + nx * 1.35 * s), px(y + ny * 1.25 * s) + 4, m % 3 ? 'mata_a' : 'mata_b']); tuft = run + 1.05; m++; }
    }
    prev = [x, y];
  }
}
// Matas en el borde del claro, alrededor de la ronda.
[[-4.9, 0.6], [5.0, 0.9], [-5.6, 2.2], [5.7, 2.5], [-4.6, 3.8], [4.5, 4.0], [-3.0, 4.9], [-5.2, -0.9], [5.4, -0.8]].forEach(([dx, dy], i) => { const x = ALTAR[0] + 0.5 + dx, y = ALTAR[1] + 1 + dy; if (['_', '.', ',', 'v', 'a'].includes(get(Math.floor(x), Math.floor(y)))) trail.matas.push([Math.round(x * 32), Math.round(y * 32), i % 2 ? 'mata_b' : 'mata_a']); });
// Ninguna mata delante de un farol: le tapaba el pie.
trail.matas = trail.matas.filter(([x, y]) => !trail.faroles.some(([fx, fy]) => Math.abs(x - fx) < 34 && y > fy - 12 && y < fy + 24));
SECRETS.push({ tipo: 'altar', en: ALTAR, letrero: [Math.round(60.1 * 32), Math.round(26.9 * 32)], ...trail });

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
recipe.acantilado = { recorte: 'acantilado', cara: ['cara_0', 'cara_1', 'cara_2'], boca: 'boca', hiedra: true,
  rocas: { grande: [60, 18], alta: [40, 16], redonda: [56, 16], chata: [56, 12], media: [24, 10], baja: [58, 12], baja_b: [46, 12], canto: [24, 10] } };
// El camino del norte (plaza → boca de la mazmorra) es empedrado: empedrado = lugares importantes (mundo.md §3.1).
// Solo cambia el material de las celdas de camino de esta franja (Village las pinta como la plaza), no el trazado.
recipe.empedrado = [{ en: [MOUTH.x - 5, 3, 13, VILLAGE_AT.y - 1], de: "-" }];
recipe.cascada = { recorte: 'cascada', cuadros: ['c0', 'c1', 'c2', 'c3'], fps: 8 };
// Campos: rectángulo [x0, y0, ancho, alto] y su cultivo; lo sembrado fuera de ellos (la huerta) rota entre estos.
recipe.campos = FIELDS.map(([x, y, w, h, cultivo]) => ({ en: [x, y, w, h], cultivo }));
// La huerta de Tomás (R3.12c): lo alto atrás (tomates en sus tutores y maíz) y lo bajo adelante, para que se vea todo.
for (const [x, y, cultivo] of [[45, 47, 'tomate'], [49, 47, 'maiz'], [45, 49, 'zanahoria'], [49, 49, 'lechuga'], [45, 51, 'zapallo'], [49, 51, 'repollo']]) recipe.campos.push({ en: [x, y, 3, 1], cultivo });
recipe.cultivos_huerta = ['tomate', 'lechuga', 'zapallo', 'zanahoria', 'repollo'];
// Casas de los vecinos: armadas por HouseGen (gen), con su dueño y, algunas, macetas junto a la puerta.
NEIGHBORS.forEach((h, i) => {
  const deco = h.deco === 'macetas' ? [
    { recorte: 'macetas', pieza: i % 2 ? 'flores' : 'helecho', en: [-34, -2], choca: [30, 8] },
    { recorte: 'macetas', pieza: i % 2 ? 'helecho' : 'flores', en: [34, -2], choca: [30, 8] },
  ] : [];
  recipe.casas[h.ch] = { gen: Object.assign({ semilla: 100 + i }, h.gen), dueno: { nombre: `OWNER_${h.ch}`, frase: `KNOCK_${h.ch}` }, decor: deco };
});
// Flora del hito 4 (letras v i y p r l u e): qué piezas sortea cada una; las rocas, con su choque [ancho, fondo].
const silvestres = [];
for (const c of ['roja', 'amarilla', 'azul', 'rosa', 'blanca']) for (const k of ['a', 'b', 'c', 'd']) silvestres.push(`${c}_${k}`);
recipe.flora_manchones = MANCHONES;
recipe.secretos = SECRETS;
// R3.5: el tablero de pedidos va en la plazoleta del sur (QuestWorld), cruzando el puente desde la fuente.
recipe.tablero = [67, 60];
// Pulido R3.5: piezas sueltas (Village._build_loose; base en celdas): arbolitos en maceta junto al banco del este de la
// plaza (la mitad este quedaba vacía), macetas junto al tablero, una canasta en el puesto y el balde del bebedero.
recipe.sueltos = [
  { recorte: 'macetas_int', pieza: 'arbolito', en: [67.15, 52.0], choca: [16, 8] },
  { recorte: 'macetas_int', pieza: 'arbolito', en: [70.0, 52.0], choca: [16, 8] },
  { recorte: 'macetas', pieza: 'flores', en: [70.6, 47.4], choca: [30, 8] },
  // R3.12c: un rincón de macetas donde estaba la estatua (que ahora es el altar del bosque).
  { recorte: 'macetas_int', pieza: 'arbolito', en: [58.7, 47.9], choca: [16, 8] },
  { recorte: 'macetas', pieza: 'flores', en: [57.75, 48.2], choca: [30, 8] },
  { recorte: 'macetas', pieza: 'helecho', en: [59.65, 48.2], choca: [30, 8] },
  { recorte: 'macetas', pieza: 'flores', en: [66.1, 60.9], choca: [30, 8] },
  { recorte: 'macetas', pieza: 'helecho', en: [64.9, 63.95], choca: [30, 8] },
  { recorte: 'canastas', pieza: 'canasta', en: [68.55, 62.0], choca: [20, 10] },
  { recorte: 'baldes', pieza: 'balde', en: [79.95, 63.95], choca: [14, 8] },
];
recipe.flora = {
  silvestres,
  pasto_alto: ['mata_a', 'mata_b', 'mata_c', 'alto_a', 'alto_b', 'alto_c', 'medio_a', 'medio_b', 'medio_c'],
  hongos: {
    chicos: ['naranja', 'blanco', 'verde', 'ramo_naranja', 'ramo_blanco', 'ramo_verde', 'esporas', 'esporas_b'],
    grandes: ['rojo', 'marron', 'perla', 'azul', 'ocre', 'pizarra', 'chato_naranja', 'chato_marron', 'chato_lila'],
  },
  piedritas: ['piedrita', 'guijarro'],
  rocas: { grande: [60, 18], alta: [40, 16], redonda: [56, 16], chata: [56, 12], baja: [58, 12], baja_b: [46, 12], media: [24, 10], canto: [24, 10] },
};
// Rocas en sus tres colores (sufijo _g gris pardo, _a azulada): mismo choque.
for (const [k, hit] of Object.entries({ ...recipe.flora.rocas })) { recipe.flora.rocas[k + '_g'] = hit; recipe.flora.rocas[k + '_a'] = hit; }
// Árboles (todas las especies de trees_summer): especie según la zona (la primera que corresponde, con sus pesos) y
// la pieza distinta de las vecinas. "abedul" es el árbol alto recoloreado por shader.
recipe.arboles_especies = {
  claro: ['claro_1', 'claro_2', 'claro_3', 'claro_4', 'claro_alto', 'claro_alto_b'],
  copa: ['copa_1', 'copa_2', 'copa_oscura'],
  oscuro: ['oscuro_1', 'oscuro_2', 'oscuro_alto'],
  pino: ['pino_1', 'pino_2', 'pino_chico', 'pino_alto'],
  abedul: ['claro_alto', 'claro_alto_b'],
};
recipe.arboles_zonas = [
  { cerca_agua: 2, pesos: { abedul: 4, claro: 3, copa: 2, oscuro: 1 } },
  { hasta_y: 12, pesos: { pino: 5, oscuro: 3, claro: 2 } },
  { hasta_y: 33, pesos: { claro: 4, oscuro: 4, pino: 2, copa: 1, abedul: 1 } },
  { pesos: { claro: 5, copa: 3, abedul: 2, oscuro: 2, pino: 1 } },
];
recipe.arbustos = ['arbusto_a', 'arbusto_b', 'redondo', 'hojas', 'hojas_b', 'puntas', 'matas', 'matas_b', 'conifera', 'cipres_b', 'cipres_c'];
recipe.arbustos_choque = { conifera: [14, 8], cipres_b: [16, 8], cipres_c: [16, 8], agave: [50, 12] };
for (const [k, def] of Object.entries(JSON.parse(fs.readFileSync(path.join(__dirname, 'edificios.json'), 'utf8')))) recipe.casas[k] = Object.assign(recipe.casas[k] || {}, def);
// Las casas con historia que eran el mismo modelo teñido pasan a HouseGen (misma puerta y mismo ancho que antes, así
// no se mueven sus interiores ni sus detalles). La tienda, la herrería, la posada y la de Elías siguen con su arte.
const STORY = {
  H: { ancho: 5, pisos: 1, puerta: 3, pared: ['madera', 'beige'], techo: 'marron', color_puerta: 1, ventanas: 'maceteros', chimenea: 1, farol: true },
  G: { ancho: 5, pisos: 1, puerta: 0, pared: ['madera', 'gris'], techo: 'pizarra', color_puerta: 5, ventanas: 'postigos', postigos: '#6a7f99', chimenea: 3 },
  U: { ancho: 5, pisos: 1, puerta: 0, pared: ['madera', 'marron'], techo: 'rojizo', color_puerta: 7, ventanas: 'simple', chimenea: 4 },
  Z: { ancho: 5, pisos: 1, puerta: 3, pared: ['madera', 'celeste'], techo: 'gris', color_puerta: 4, ventanas: 'simple', chimenea: -1 },
  C: { ancho: 6, pisos: 2, puerta: 2, pared: ['ladrillo', 'pizarra'], techo: 'naranja', color_puerta: 2, ventanas: 'maceteros', chimenea: 5 },
  E: { ancho: 6, pisos: 2, puerta: 3, pared: ['piedra', 'marron'], techo: 'violeta', color_puerta: 6, ventanas: 'postigos', postigos: '#7a4a6a', chimenea: 0, farol: true },
};
Object.entries(STORY).forEach(([k, g], i) => { const c = recipe.casas[k]; c.gen = Object.assign({ semilla: 200 + i }, g); delete c.tinte; delete c.espejo; });
fs.writeFileSync(path.join(ROOT, 'data/rooms/recetas/region.json'), JSON.stringify(recipe, null, '\t') + '\n');
const count = ch => txt.split(ch).length - 1;
console.log(`region.txt ${W}×${H}: árboles ${count('A')}, arbustos ${count('a')}, agua ${count('~') + count('n')}, caminos ${count('-')}`);
