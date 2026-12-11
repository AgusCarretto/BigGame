// Genera las plantillas del piso 5 de la mazmorra, La Cámara del Juramento (docs/diseno/mazmorra-zona1.md, sección 12;
// M5.4a), en data/rooms/zona1/plantillas/g5_*.txt y .json. Las marcas están puestas a mano, sala por sala.
// Igual que los pisos 1 a 4: celdas de 20 x 12 tiles, tres filas de cara de pared arriba, una abajo y a los costados;
// las puertas van en el centro del borde (columnas 9 y 10, filas 6 y 7) y las talla FloorPlan.
// El piso es el examen de la zona: combina lo aprendido (bombas, arquero, gusano, palancas, cristales, placas con babas
// y llaves) y enseña solo una cosa nueva, sola en su sala: un bloque que corta el rayo de luz.
// Letras nuevas: j el Caballero del Juramento (élite), m la mochila de Simón (su nota), f la piedra de la firma.
// Menos decoración y más intención: estandartes y emblemas en la pared norte, braseros de pie, nada suelto de más.
// Se comprueba acá que los rayos lleguen al ojo con los cristales bien puestos y el bloque corrido (y que con el
// bloque en su lugar no lleguen), y que las rejas de adentro encierren a los arqueros.
// Uso: node tools/mapas/plantillas_piso5.js
const fs = require('fs');
const path = require('path');

const W = 20, H = 12;
const OUT = path.join(__dirname, '..', '..', 'data', 'rooms', 'zona1', 'plantillas');

function base(cw, ch) {
  const w = cw * W, h = ch * H;
  const g = [];
  for (let y = 0; y < h; y++) {
    const row = [];
    for (let x = 0; x < w; x++) row.push(y < 3 || y === h - 1 || x === 0 || x === w - 1 ? '#' : '.');
    g.push(row);
  }
  for (let cx = 0; cx < cw; cx++) for (const x of [4, 15]) g[1][cx * W + x] = 'T';
  return g;
}

function put(g, marks, doors) {
  for (const [ch, x, y] of marks) {
    if (g[y][x] !== '.') throw new Error(`${ch} en ${x},${y} no cae en el piso`);
    for (const [cx, cy, side] of doors) {
      const x0 = cx * W, y0 = cy * H;
      const near = (side === 'N' && y === y0 + 3 && (x === x0 + 9 || x === x0 + 10)) ||
        (side === 'S' && y === y0 + H - 2 && (x === x0 + 9 || x === x0 + 10)) ||
        (side === 'W' && x === x0 + 1 && (y === y0 + 6 || y === y0 + 7)) ||
        (side === 'E' && x === x0 + W - 2 && (y === y0 + 6 || y === y0 + 7));
      if (near) throw new Error(`${ch} en ${x},${y} tapa una puerta`);
    }
    g[y][x] = ch;
  }
}

const row = (ch, y, x0, x1) => Array.from({ length: x1 - x0 + 1 }, (_, i) => [ch, x0 + i, y]);
const col = (ch, x, y0, y1) => Array.from({ length: y1 - y0 + 1 }, (_, i) => [ch, x, y0 + i]);
const vars = (s, sin, extra) => [0, 1].map(i => ({ semilla: s + i, ...(sin ? { sin } : {}), ...(extra || {}) }));
const R = (recorte, pieza, donde, cantidad, mas) => ({ recorte, pieza, donde, cantidad, ...(mas || {}) });
const EMBER = { color: '#ff9a40', energia: 0.4, escala: 0.55 };
// Lo de la receta alcanza en casi todas las salas: cada una suma lo suyo, poco y con intención.
const BRASERO = R('camara', 'brasero', 'junto_pared', [1, 1], { brillo: EMBER, lejos_de_botones: true, choca: [18, 8] });
const ESTANDARTE = R('camara', 'estandarte', 'pared_norte', [1, 1]);
// Pulido, ronda 1: en las salas grandes, braseros y candelabros de pie adentro (el centro quedaba vacío y oscuro).
const BRASERO_LIBRE = R('camara', 'brasero', 'libre', [2, 3], { brillo: EMBER, choca: [18, 8], lejos_de_botones: true });
const CANDELABRO = R('luz_pie', 'candelabro', 'libre', [1, 2], { brillo: { color: '#ffd890', energia: 0.6, escala: 0.9 }, choca: [10, 6], lejos_de_botones: true });
// Pulido, ronda 2: sin baldosas rotas en todo el piso (sobre la losa clara se leían como agujeros negros).
const SIN = ['barril', 'caja_a', 'cajita'];

// Sigue el rayo desde Y (dirección dir) con los cristales en `faces` (en el orden en que aparecen en la plantilla,
// de arriba abajo y de izquierda a derecha) y dice si llega al ojo V. Los bloques (K, H) cortan el rayo.
function beamHits(g, dir, faces) {
  const D = { N: [0, -1], S: [0, 1], E: [1, 0], W: [-1, 0] };
  const crystals = [];
  let src = null;
  g.forEach((r, y) => r.forEach((ch, x) => { if (ch === 'G') crystals.push([x, y]); if (ch === 'Y') src = [x, y]; }));
  const face = {}; crystals.forEach(([x, y], i) => { face[x + ',' + y] = faces[i]; });
  let [x, y] = src, [dx, dy] = D[dir];
  for (let i = 0; i < 300; i++) {
    x += dx; y += dy;
    const ch = g[y] && g[y][x];
    if (!ch || '#TPCKHF'.includes(ch)) return false;
    if (ch === 'V') return true;
    if (ch === 'G') [dx, dy] = face[x + ',' + y] === '/' ? [-dy, -dx] : [dy, dx];
  }
  return false;
}

const T = {
  // 1. La Entrada de la Cámara: escalera de subida, dos estandartes y un brasero. Puerta: norte (la guardia).
  g5_entrada: {
    tam: [1, 1], etiquetas: ['entrada'], puertas: [[0, 0, 'N']],
    marcas: [['S', 10, 8], ['^', 16, 3], ['P', 6, 5], ['P', 13, 5]],
    variantes: vars(1001, SIN, { con: [ESTANDARTE, BRASERO], desgaste: { manchas: [1, 2], rotas: [0, 0] } }),
  },
  // 2. La Guardia: la primera pelea mezcla todo (esqueletos, un arquero al fondo y un gusano que sale del piso). La
  // reja de combate baja la primera vez. Al norte, el cerrojo A (las bombas); al este, el rayo.
  g5_guardia: {
    tam: [1, 1], etiquetas: ['combate', 'paso'], puertas: [[0, 0, 'S'], [0, 0, 'E'], [0, 0, 'N']],
    marcas: [['P', 5, 5], ['P', 14, 5], ['P', 5, 9], ['P', 14, 9], ['E', 8, 6], ['E', 12, 8], ['a', 10, 4], ['g', 7, 9]],
    variantes: vars(1011, SIN, { con: [ESTANDARTE], desgaste: { manchas: [2, 3], rotas: [0, 0] } }),
  },
  // 3. El Rayo Cortado (lo único nuevo del piso, solo): el rayo baja del techo y choca contra un bloque. Corriendo el
  // bloque, llega al ojo. Abre la reja azul del norte.
  g5_rayo: {
    tam: [1, 1], etiquetas: ['puzzle'], puertas: [[0, 0, 'W'], [0, 0, 'N']],
    marcas: [['Y', 8, 4], ['K', 8, 7], ['V', 8, 10], ['P', 4, 5], ['P', 13, 8]],
    luz: ['S', [], [[8, 7], [9, 7]]],
    variantes: vars(1021, SIN, { con: [ESTANDARTE], desgaste: { manchas: [1, 2], rotas: [0, 0] } }),
  },
  // 4. Las Placas de las Babas (examen de placas): una placa de baba (el nido la llena si atraés a la baba), otra que
  // pide el bloque y un murciélago que molesta. Las dos a la vez abren la reja verde del norte.
  g5_babas: {
    tam: [1, 1], etiquetas: ['puzzle', 'combate'], puertas: [[0, 0, 'S'], [0, 0, 'N']],
    marcas: [['q', 5, 5], ['o', 4, 9], ['Q', 14, 4], ['K', 12, 7], ['M', 10, 6], ['P', 8, 8], ['P', 15, 7]],
    variantes: vars(1031, SIN, { desgaste: { manchas: [2, 3], rotas: [0, 0] } }),
  },
  // 5. La Galería de la Palanca (examen de palanca y arquero): dos arqueros arriba, detrás de una reja que abre la
  // palanca del sur, entre esqueletos. Al limpiarla aparece la llave A. Al este, el pozo; al oeste, el atajo de los
  // gusanos (de un lado).
  g5_palancas: {
    tam: [1, 1], etiquetas: ['combate', 'puzzle'], puertas: [[0, 0, 'S'], [0, 0, 'E'], [0, 0, 'W']],
    marcas: [...row('R', 5, 1, 18), ['a', 6, 4], ['a', 13, 3], ['E', 7, 8], ['E', 13, 8], ['L', 4, 9], ['C', 12, 9]],
    encierra: [[10, 8], [[6, 4], [13, 3]]],
    variantes: vars(1041, SIN, { con: [BRASERO], desgaste: { manchas: [2, 3], rotas: [0, 0] } }),
  },
  // 6. El Pozo (gancho, zona 2): un foso corta la sala; del otro lado, sobre una saliente, un cofre con un poste.
  g5_pozo: {
    tam: [1, 1], etiquetas: ['secreto'], puertas: [[0, 0, 'W']],
    marcas: [...col('U', 11, 3, 10), ...col('U', 12, 3, 10), ['C', 15, 5], ['B', 6, 5], ['B', 7, 9]],
    variantes: vars(1051, SIN, { con: [BRASERO], desgaste: { manchas: [1, 2], rotas: [0, 0] } }),
  },
  // 7. La Sala de las Bombas (examen de bombas): tres antorchas apagadas. Una se prende con la espada en llamas (el
  // brasero está en el rincón, detrás de unas rocas: una bomba); las otras dos están en islas en medio del foso: con bombas. Se apagan solas. Las tres
  // prendidas abren la reja amarilla del norte.
  g5_bombas: {
    tam: [1, 1], etiquetas: ['puzzle'], puertas: [[0, 0, 'S'], [0, 0, 'N']],
    marcas: [['F', 2, 9], ...row('r', 7, 1, 4), ...col('r', 4, 8, 10), ['A', 8, 5],
      ...row('U', 4, 11, 16), ['U', 11, 5], ['A', 12, 5], ['U', 13, 5], ['U', 14, 5], ['A', 15, 5], ['U', 16, 5], ...row('U', 6, 11, 16),
      ['P', 13, 9]],
    variantes: vars(1061, SIN, { desgaste: { manchas: [2, 3], rotas: [0, 0] } }),
  },
  // 8. La Sala de los Gusanos: oleadas de gusanos, esqueletos y un arquero; la reja de combate (al norte, los
  // cristales) baja la primera vez. Al limpiarla aparece la llave B. Al oeste, el cerrojo B (el Caballero); al este,
  // el atajo de un lado a la palanca.
  g5_gusanos: {
    tam: [1, 1], etiquetas: ['combate'], puertas: [[0, 0, 'S'], [0, 0, 'N'], [0, 0, 'W'], [0, 0, 'E']],
    marcas: [['g', 6, 7], ['g', 13, 7], ['E', 10, 5], ['P', 4, 4], ['P', 15, 4], ['2', 5, 9], ['2', 14, 8], ['2', 10, 7]],
    variantes: vars(1071, SIN, { con: [ESTANDARTE], desgaste: { manchas: [3, 4], rotas: [0, 0] } }),
  },
  // 9. La Galería de los Cristales (el puzzle de luz más largo, 2 x 1): el rayo baja, cuatro cristales lo llevan al ojo
  // y un bloque lo corta a mitad de camino. Un foso parte la sala: el puente de luz lo cruza. Resuelto, aparece la
  // llave grande. Al oeste, el atajo de un lado desde el descanso.
  g5_cristales: {
    tam: [2, 1], etiquetas: ['puzzle', 'tesoro'], puertas: [[0, 0, 'S'], [0, 0, 'W']],
    marcas: [['Y', 6, 3], ['G', 6, 8], ['K', 15, 8], ['G', 21, 8], ['G', 21, 4], ['G', 33, 4], ['V', 33, 9],
      ...col('U', 26, 3, 10), ...col('U', 27, 3, 10), ['C', 35, 6], ['P', 12, 5], ['P', 30, 7]],
    luz: ['S', ['/', '\\', '\\', '/'], [[15, 8], [15, 9]]],
    variantes: vars(1081, SIN, { con: [ESTANDARTE, BRASERO], desgaste: { manchas: [3, 4], rotas: [0, 0] } }),
  },
  // 10. El Caballero del Juramento: sala grande (2 x 2), columnas enteras donde se aturde al embestir. Cofre de equipo
  // al limpiarla.
  g5_elite: {
    tam: [2, 2], etiquetas: ['elite', 'combate'], puertas: [[1, 0, 'E'], [1, 0, 'N']],
    marcas: [['j', 20, 13], ['P', 9, 7], ['P', 30, 7], ['P', 9, 18], ['P', 30, 18], ['C', 20, 6]],
    variantes: vars(1091, SIN, {
      con: [ESTANDARTE, ESTANDARTE, BRASERO, BRASERO, BRASERO_LIBRE, CANDELABRO],
      desgaste: { manchas: [4, 6], rotas: [0, 0] },
    }),
  },
  // 11. La Antesala: fuente, altar y, frente a la puerta grande del jefe, la mochila con la nota de Simón. Al oeste,
  // una pared agrietada (la firma); al este, el atajo a los cristales.
  g5_descanso: {
    tam: [1, 1], etiquetas: ['descanso'], puertas: [[0, 0, 'N'], [0, 0, 'S'], [0, 0, 'W'], [0, 0, 'E']],
    marcas: [['$', 5, 8], ['&', 14, 8], ['m', 12, 4]],
    variantes: vars(1101, SIN, { con: [ESTANDARTE, ESTANDARTE], desgaste: { manchas: [1, 1], rotas: [0, 0] } }),
  },
  // La firma (secreto, detrás de la pared agrietada de la antesala): la piedra con "Carretto Inc." y oro.
  g5_firma: {
    tam: [1, 1], etiquetas: ['secreto', 'tesoro'], puertas: [[0, 0, 'E']],
    marcas: [['f', 9, 5], ['C', 13, 7]],
    variantes: vars(1111, SIN, { con: [BRASERO], desgaste: { manchas: [1, 2], rotas: [0, 0] } }),
  },
  // 12. La Sala del Rey (3 x 2, M5.4b): el Rey (k) delante del trono, el cofre del jefe (C) en el centro. Columnas
  // enteras a los costados; el trono, las tumbas y el sello los arma KingHall desde el JSON del piso. Sin braseros
  // sueltos en el medio: la pelea se lee mejor con el piso libre.
  g5_jefe: {
    tam: [3, 2], etiquetas: ['jefe'], puertas: [[1, 1, 'S']],
    marcas: [...[10, 20, 39, 49].flatMap(x => [['P', x, 6], ['P', x, 17]]), ['k', 29, 6], ['C', 29, 13]],
    variantes: vars(1121, SIN, {
      // Pulido M5.4b: candelabros contra las paredes (luz en los costados, donde están las tumbas), cascotes del techo
      // (en la fase 3 caen piedras) y cadenas en la pared del fondo.
      con: [ESTANDARTE, ESTANDARTE, ESTANDARTE, BRASERO, BRASERO, BRASERO, BRASERO,
        R('luz_pie', 'candelabro', 'junto_pared', [2, 3], { brillo: { color: '#ffd890', energia: 0.6, escala: 0.9 }, choca: [10, 6], lejos_de_botones: true }),
        R('rocas', 'piedrita_a', 'libre', [5, 7], { lejos_de_botones: true }), R('rocas', 'guijarro_a', 'libre', [4, 6], { lejos_de_botones: true }),
        R('suciedad', 'cadenas', 'pared_norte', [1, 2])],
      desgaste: { manchas: [6, 8], rotas: [0, 0] },
    }),
  },
};

// ¿Se puede llegar de `from` a `to` caminando sin cruzar paredes, columnas, rejas ni pozos?
function reachable(g, from, to) {
  const solid = (x, y) => (x !== to[0] || y !== to[1]) && (!g[y] || !g[y][x] || '#TPRUCr'.includes(g[y][x]));
  const seen = new Set([from.join(',')]); const q = [from];
  while (q.length) {
    const [x, y] = q.shift();
    if (x === to[0] && y === to[1]) return true;
    for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) {
      const nx = x + dx, ny = y + dy, k = nx + ',' + ny;
      if (!seen.has(k) && !solid(nx, ny)) { seen.add(k); q.push([nx, ny]); }
    }
  }
  return false;
}

fs.mkdirSync(OUT, { recursive: true });
for (const [id, t] of Object.entries(T)) {
  const g = base(t.tam[0], t.tam[1]);
  put(g, t.marcas, t.puertas);
  if (t.luz) {
    const [dir, faces, move] = t.luz;
    if (move) {
      if (beamHits(g, dir, faces)) throw new Error(`${id}: con el bloque en su lugar el rayo no tendría que llegar`);
      const moved = g.map(r => r.slice());
      const [[fx, fy], [tx, ty]] = move;
      if (moved[ty][tx] !== '.') throw new Error(`${id}: el bloque no se puede correr a ${tx},${ty}`);
      moved[ty][tx] = moved[fy][fx]; moved[fy][fx] = '.';
      if (!beamHits(moved, dir, faces)) throw new Error(`${id}: con el bloque corrido el rayo no llega al ojo`);
    } else if (!beamHits(g, dir, faces)) throw new Error(`${id}: el rayo no llega al ojo`);
  }
  if (t.encierra) {
    const [from, inside] = t.encierra;
    for (const to of inside) if (reachable(g, from, to)) throw new Error(`${id}: la reja no encierra ${to}`);
  }
  fs.writeFileSync(path.join(OUT, id + '.txt'), g.map(r => r.join('')).join('\n') + '\n');
  const json = { tamano: t.tam, etiquetas: t.etiquetas, puertas: t.puertas, variantes: t.variantes };
  fs.writeFileSync(path.join(OUT, id + '.json'), JSON.stringify(json, null, '\t') + '\n');
  console.log(id, `${t.tam[0] * W}x${t.tam[1] * H}`);
}
