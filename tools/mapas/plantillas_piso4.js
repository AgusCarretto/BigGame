// Genera las plantillas del piso 4 de la mazmorra, El Osario (docs/diseno/mazmorra-zona1.md, sección 12; M5.3), en
// data/rooms/zona1/plantillas/g4_*.txt y .json. Las marcas están puestas a mano, sala por sala.
// Igual que los pisos 1 a 3: celdas de 20 x 12 tiles, tres filas de cara de pared arriba, una abajo y a los costados;
// las puertas van en el centro del borde (columnas 9 y 10, filas 6 y 7) y las talla FloorPlan.
// Letras nuevas: a esqueleto arquero, t Capitán gemelo (élite), h la Encapuchada, d el pozo de los deseos.
// Los lugares de oleada pegados a la pared norte (fila 3) llevan un nicho encima si la sala tiene "nichos" en el piso.
// Se comprueba acá que los rayos de luz lleguen al ojo con los cristales bien puestos, y que las rejas de adentro
// encierren a los arqueros.
// Uso: node tools/mapas/plantillas_piso4.js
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
const vars = (s, sin, extra) => [0, 1].map(i => ({ semilla: s + i, ...(sin ? { sin } : {}), ...(extra || {}) }));
const R = (recorte, pieza, donde, cantidad, mas) => ({ recorte, pieza, donde, cantidad, ...(mas || {}) });
const CANDLE = { color: '#ffc070', energia: 0.32, escala: 0.4 };
// Las columnas y lo que sale de la receta; cada sala suma lo suyo.
const VELAS = R('osario', 'velas', 'junto_pared', [1, 2], { brillo: CANDLE, lejos_de_botones: true });

// Sigue el rayo desde Y (dirección dir) con los cristales en `faces` (en el orden en que aparecen en la plantilla,
// de arriba abajo y de izquierda a derecha) y dice si llega al ojo V.
function beamHits(g, dir, faces) {
  const D = { N: [0, -1], S: [0, 1], E: [1, 0], W: [-1, 0] };
  const crystals = [];
  let src = null;
  g.forEach((r, y) => r.forEach((ch, x) => { if (ch === 'G') crystals.push([x, y]); if (ch === 'Y') src = [x, y]; }));
  const face = {}; crystals.forEach(([x, y], i) => { face[x + ',' + y] = faces[i]; });
  let [x, y] = src, [dx, dy] = D[dir];
  for (let i = 0; i < 200; i++) {
    x += dx; y += dy;
    const ch = g[y] && g[y][x];
    if (!ch || '#TPC'.includes(ch)) return false;
    if (ch === 'V') return true;
    if (ch === 'G') [dx, dy] = face[x + ',' + y] === '/' ? [-dy, -dx] : [dy, dx];
  }
  return false;
}

const T = {
  // 1. La Entrada del Osario: escalera de subida, velas y nichos. Puertas: norte (la nave) y oeste (el arquero).
  g4_entrada: {
    tam: [1, 1], etiquetas: ['entrada'], puertas: [[0, 0, 'N'], [0, 0, 'W']],
    marcas: [['S', 10, 8], ['^', 2, 3]],
    variantes: vars(801, null, { con: [VELAS], desgaste: { manchas: [1, 2], rotas: [0, 0] } }),
  },
  // 2. La Capilla del Arquero (enseña el arquero, solo): un arquero al fondo y dos columnas para cubrirse. Al vencerlo
  // aparece la llave A.
  g4_arquero: {
    tam: [1, 1], etiquetas: ['combate'], puertas: [[0, 0, 'E']],
    marcas: [['a', 4, 7], ['P', 9, 5], ['P', 9, 9], ['C', 3, 4]],
    variantes: vars(811, null, { con: [VELAS, R('osario', 'lapida', 'junto_pared', [1, 2], { choca: [18, 8] })], desgaste: { manchas: [2, 3], rotas: [0, 1] } }),
  },
  // 3. La Nave: la sala del medio; dos esqueletos y un arquero entre columnas. Al norte, el cerrojo (llave A); al este,
  // los vitrales; al oeste, una pared agrietada (nicho con oro).
  g4_nave: {
    tam: [1, 1], etiquetas: ['combate', 'paso'], puertas: [[0, 0, 'N'], [0, 0, 'S'], [0, 0, 'W'], [0, 0, 'E']],
    marcas: [['P', 5, 4], ['P', 14, 4], ['P', 5, 9], ['P', 14, 9], ['E', 7, 6], ['E', 12, 8], ['a', 15, 5]],
    variantes: vars(821, null, { con: [VELAS], desgaste: { manchas: [3, 4], rotas: [0, 1] } }),
  },
  // 4. El Primer Vitral (enseña el camino de luz): un haz entra por el vitral roto, un cristal lo dobla hacia el ojo.
  // Abre la reja azul del norte.
  g4_luz1: {
    tam: [1, 1], etiquetas: ['puzzle'], puertas: [[0, 0, 'W'], [0, 0, 'N']],
    marcas: [['Y', 8, 3], ['G', 8, 8], ['V', 15, 8]],
    luz: ['S', ['\\']],
    variantes: vars(831, ['barril', 'caja_a', 'nicho'], { con: [VELAS], desgaste: { manchas: [2, 3], rotas: [0, 1] } }),
  },
  // 5. La Galería de los Arqueros: dos arqueros detrás de una reja, arriba; dos esqueletos abajo. La palanca del sur
  // abre la reja. Al limpiarla aparece la llave B. Al este, la cripta de la bolsa.
  g4_arqueros: {
    tam: [1, 1], etiquetas: ['combate', 'puzzle'], puertas: [[0, 0, 'S'], [0, 0, 'E']],
    marcas: [...row('R', 5, 1, 18), ['a', 6, 3], ['a', 13, 4], ['E', 7, 8], ['E', 12, 8], ['L', 3, 9], ['C', 15, 9]],
    encierra: [[10, 8], [[6, 3], [13, 4]]],
    variantes: vars(841, ['barril', 'caja_a'], { con: [VELAS], desgaste: { manchas: [3, 4], rotas: [0, 1] } }),
  },
  // 6. La Cripta de la Bolsa (el puzzle de las bombas): tres antorchas en islas, que se apagan solas. Dos están juntas
  // (una bomba en el medio prende las dos) y la tercera, lejos: hay que tirar dos bombas casi a la vez. Prendidas las
  // tres, aparece el cofre de la bolsa grande.
  g4_bolsa: {
    tam: [1, 1], etiquetas: ['puzzle', 'tesoro'], puertas: [[0, 0, 'W']],
    marcas: [...row('U', 3, 4, 8), ['U', 4, 4], ['A', 5, 4], ['U', 6, 4], ['A', 7, 4], ['U', 8, 4], ...row('U', 5, 4, 8),
      ...row('U', 3, 13, 15), ['U', 13, 4], ['A', 14, 4], ['U', 15, 4], ...row('U', 5, 13, 15), ['C', 10, 8]],
    variantes: vars(851, ['barril'], { con: [VELAS], desgaste: { manchas: [2, 3], rotas: [0, 1] } }),
  },
  // 7. La Sala de los Nichos: esqueletos que salen de los nichos de la pared, en oleadas de tres.
  g4_nichos: {
    tam: [1, 1], etiquetas: ['combate'], puertas: [[0, 0, 'S'], [0, 0, 'N']],
    marcas: [['E', 6, 7], ['E', 13, 7], ['P', 5, 9], ['P', 14, 9], ['2', 2, 3], ['2', 7, 3], ['2', 12, 3], ['2', 17, 3]],
    variantes: vars(861, ['barril', 'caja_a', 'cajita', 'nicho'], { con: [VELAS, R('osario', 'urna', 'junto_pared', [1, 1], { choca: [16, 10] })], desgaste: { manchas: [3, 5], rotas: [1, 1] } }),
  },
  // 8. El Pasillo de las Tumbas: largo (2 x 1), con columnas a los dos lados; emboscadas de murciélagos, esqueletos y un
  // arquero al fondo. Al este, el cerrojo B (los vitrales de arriba); al oeste, un muro falso (el pozo de los deseos).
  g4_pasillo: {
    tam: [2, 1], etiquetas: ['combate', 'paso'], puertas: [[1, 0, 'S'], [1, 0, 'E'], [0, 0, 'W']],
    marcas: [...[6, 14, 22, 33].flatMap(x => [['P', x, 4], ['P', x, 9]]),
      ['E', 12, 6], ['E', 25, 7], ['M', 18, 8], ['a', 35, 4], ['2', 10, 7], ['2', 20, 6], ['2', 31, 7]],
    variantes: vars(871, ['barril', 'caja_a'], { con: [VELAS, R('osario', 'lapida', 'junto_pared', [2, 3], { choca: [18, 8] }), R('osario', 'huesera', 'junto_pared', [1, 2])], desgaste: { manchas: [4, 6], rotas: [1, 2] } }),
  },
  // 9. El Segundo Vitral: el haz baja, un cristal lo manda al este por encima de un foso y otro lo sube al ojo. El foso
  // se cruza por arriba (o por el puente de luz). Abre la reja verde del norte.
  g4_luz2: {
    tam: [1, 1], etiquetas: ['puzzle'], puertas: [[0, 0, 'W'], [0, 0, 'N']],
    marcas: [['Y', 7, 3], ['G', 7, 9], ['G', 14, 9], ['V', 14, 4], ...[7, 8, 9, 10].flatMap(y => [['U', 10, y], ['U', 11, y]])],
    luz: ['S', ['\\', '/']],
    variantes: vars(881, ['barril', 'caja_a', 'nicho'], { con: [VELAS], desgaste: { manchas: [2, 3], rotas: [0, 1] } }),
  },
  // 10. La Capilla de la Encapuchada: una figura con capucha, de espaldas, al fondo. Al acercarte levanta la mano: se
  // cierran las rejas y salen esqueletos de los nichos. Se desvanece.
  g4_encapuchada: {
    tam: [1, 1], etiquetas: ['combate', 'historia'], puertas: [[0, 0, 'S'], [0, 0, 'N']],
    marcas: [['h', 12, 4], ['P', 5, 8], ['P', 14, 8], ['2', 2, 3], ['2', 7, 3], ['2', 17, 3]],
    variantes: vars(891, ['barril', 'caja_a', 'cajita', 'nicho'], { con: [VELAS, VELAS], desgaste: { manchas: [2, 3], rotas: [0, 1] } }),
  },
  // 11. El Relicario: cuatro antorchas en el orden que marca el mural; se apagan solas. Prendidas en orden, aparece la
  // llave grande. Al oeste, la puerta grande de los Capitanes.
  g4_orden: {
    tam: [1, 1], etiquetas: ['puzzle', 'tesoro'], puertas: [[0, 0, 'S'], [0, 0, 'W']],
    marcas: [['A', 3, 5], ['A', 7, 9], ['A', 13, 9], ['A', 16, 5], ['F', 10, 5], ['C', 10, 8]],
    variantes: vars(901, ['barril', 'caja_a', 'nicho'], { con: [VELAS, R('osario', 'urna', 'junto_pared', [1, 2], { choca: [16, 10] })], desgaste: { manchas: [2, 3], rotas: [0, 1] } }),
  },
  // 12. Los Capitanes gemelos: sala grande (2 x 2) con columnas donde se aturden al embestir. Cofre de equipo al
  // limpiarla.
  g4_elite: {
    tam: [2, 2], etiquetas: ['elite', 'combate'], puertas: [[1, 0, 'E'], [0, 0, 'W']],
    marcas: [['t', 13, 12], ['t', 26, 12], ['P', 9, 7], ['P', 30, 7], ['P', 9, 18], ['P', 30, 18], ['P', 20, 12], ['C', 20, 5]],
    variantes: vars(911, null, {
      con: [VELAS, VELAS, R('osario', 'velas', 'libre', [3, 4], { brillo: CANDLE }), R('osario', 'huesera', 'junto_pared', [2, 3]), R('osario', 'lapida', 'junto_pared', [1, 2], { choca: [18, 8] })],
      desgaste: { manchas: [5, 7], rotas: [1, 2] },
    }),
  },
  // 13. El Descanso: fuente, altar y la escalera al piso 5.
  g4_descanso: {
    tam: [1, 1], etiquetas: ['descanso'], puertas: [[0, 0, 'E']],
    marcas: [['$', 10, 6], ['X', 4, 5], ['&', 14, 5]],
    variantes: vars(921, ['barril'], { con: [VELAS], desgaste: { manchas: [1, 2], rotas: [0, 0] } }),
  },
  // El pozo de los deseos (secreto, detrás del muro falso del pasillo).
  g4_pozo: {
    tam: [1, 1], etiquetas: ['secreto'], puertas: [[0, 0, 'E']],
    marcas: [['d', 9, 6]],
    variantes: vars(931, ['barril', 'caja_a'], { con: [VELAS, VELAS], desgaste: { manchas: [1, 2], rotas: [0, 0] } }),
  },
  // Nicho de la pared agrietada de la nave: oro.
  g4_nicho: {
    tam: [1, 1], etiquetas: ['tesoro', 'secreto'], puertas: [[0, 0, 'E']],
    marcas: [['C', 10, 6]],
    variantes: vars(941, null, { con: [VELAS, R('osario', 'huesera', 'junto_pared', [1, 2])], desgaste: { manchas: [2, 3], rotas: [0, 1] } }),
  },
};

// ¿Se puede llegar de `from` a `to` caminando sin cruzar paredes, columnas, rejas ni pozos?
function reachable(g, from, to) {
  const solid = (x, y) => (x !== to[0] || y !== to[1]) && (!g[y] || !g[y][x] || '#TPRUC'.includes(g[y][x]));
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
  if (t.luz && !beamHits(g, t.luz[0], t.luz[1])) throw new Error(`${id}: el rayo no llega al ojo`);
  if (t.encierra) {
    const [from, inside] = t.encierra;
    for (const to of inside) if (reachable(g, from, to)) throw new Error(`${id}: la reja no encierra ${to}`);
  }
  fs.writeFileSync(path.join(OUT, id + '.txt'), g.map(r => r.join('')).join('\n') + '\n');
  const json = { tamano: t.tam, etiquetas: t.etiquetas, puertas: t.puertas, variantes: t.variantes };
  fs.writeFileSync(path.join(OUT, id + '.json'), JSON.stringify(json, null, '\t') + '\n');
  console.log(id, `${t.tam[0] * W}x${t.tam[1] * H}`);
}
