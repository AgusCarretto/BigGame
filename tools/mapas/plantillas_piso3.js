// Genera las plantillas del piso 3 de la mazmorra, Las Minas (docs/diseno/mazmorra-zona1.md, sección 12; M5.2), en
// data/rooms/zona1/plantillas/g3_*.txt y .json. Las marcas están puestas a mano, sala por sala.
// Igual que los pisos 1 y 2: celdas de 20 x 12 tiles, tres filas de cara de pared arriba, una abajo y a los costados;
// las puertas van en el centro del borde (columnas 9 y 10, filas 6 y 7) y las talla FloorPlan.
// Letras nuevas: g gusano de roca, w Gusano de Roca grande (élite), r roca (solo la rompe una explosión), c baba
// coronada. Los rieles van en el JSON del piso ("rieles" de cada sala).
// Se comprueba acá que las rocas tapen de verdad las salidas que tienen que tapar (búsqueda desde la entrada de la sala).
// Uso: node tools/mapas/plantillas_piso3.js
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

function put(g, marks, sides = []) {
  for (const [ch, x, y] of marks) {
    if (g[y][x] !== '.') throw new Error(`${ch} en ${x},${y} no cae en el piso`);
    const near = (x === 9 || x === 10) && ((y === 3 && sides.includes('N')) || (y === g.length - 2 && sides.includes('S'))) ||
      (y === 6 || y === 7) && ((x === 1 && sides.includes('W')) || (x === g[0].length - 2 && sides.includes('E')));
    if (near && ch !== 'r') throw new Error(`${ch} en ${x},${y} tapa una puerta`);
    g[y][x] = ch;
  }
}

const col = (ch, x, y0, y1) => Array.from({ length: y1 - y0 + 1 }, (_, i) => [ch, x, y0 + i]);
const row = (ch, y, x0, x1) => Array.from({ length: x1 - x0 + 1 }, (_, i) => [ch, x0 + i, y]);
const vars = (s, sin, extra) => [0, 1].map(i => ({ semilla: s + i, ...(sin ? { sin } : {}), ...(extra || {}) }));
const R = (recorte, pieza, donde, cantidad, mas) => ({ recorte, pieza, donde, cantidad, ...(mas || {}) });
// Pulido M5.2: el brillo del mineral no se veía (0,14); ahora se lee como tesoro en la penumbra.
const ORE = { color: '#ffd890', energia: 0.3, escala: 0.34 };

// ¿Se puede llegar de `from` a `to` caminando (sin pasar por paredes, rocas, columnas, pozos)? `to` puede ser el hueco
// de una puerta (en la plantilla todavía es pared).
function reachable(g, from, to) {
  const Hh = g.length, Ww = g[0].length;
  const solid = (x, y) => (x !== to[0] || y !== to[1]) && (x < 0 || y < 0 || x >= Ww || y >= Hh || '#TPrUC'.includes(g[y][x]));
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

const T = {
  // 1. La Boca de la Mina: escalera de subida, vías que entran al norte, una vagoneta cargada. Puertas: norte (el
  // cruce) y oeste (el socavón del gusano).
  g3_entrada: {
    tam: [1, 1], etiquetas: ['entrada'], puertas: [[0, 0, 'N'], [0, 0, 'W']],
    marcas: [['S', 10, 8], ['^', 2, 3]],
    variantes: vars(601, null, {
      con: [R('minas', 'vagoneta_carga', 'junto_pared', [1, 1], { choca: [24, 14] }), R('minas', 'mineral', 'junto_pared', [1, 1])],
      desgaste: { manchas: [1, 2], rotas: [0, 0] },
    }),
  },
  // 2. El Socavón (enseña el gusano, solo y sin apuro): un gusano y nada más. Al vencerlo aparece la llave chica A.
  g3_gusano: {
    tam: [1, 1], etiquetas: ['combate'], puertas: [[0, 0, 'E']],
    marcas: [['g', 7, 6], ['C', 9, 4]],
    variantes: vars(611, null, {
      con: [R('minas', 'pico', 'junto_pared', [1, 1]), R('minas', 'carretilla', 'junto_pared', [1, 1], { choca: [22, 12] })],
      desgaste: { manchas: [2, 3], rotas: [0, 1] },
    }),
  },
  // 3. El Cruce: la sala del medio; dos vías que se cruzan, puntales y lo que salga del sorteo. Al norte, el cerrojo
  // (llave A); al este, una pared agrietada (el atajo que se abre desde la vía muerta).
  g3_cruce: {
    tam: [1, 1], etiquetas: ['combate', 'paso'], puertas: [[0, 0, 'N'], [0, 0, 'S'], [0, 0, 'W'], [0, 0, 'E']],
    marcas: [['P', 5, 4], ['P', 14, 4], ['P', 5, 9], ['P', 14, 9], ['E', 7, 5], ['M', 13, 9], ['g', 12, 5]],
    variantes: vars(621, null, {
      con: [R('minas', 'vagoneta', 'junto_pared', [1, 1], { choca: [24, 14] })],
      desgaste: { manchas: [3, 4], rotas: [0, 1] },
    }),
  },
  // 4. El Depósito de Vagonetas (combina el piso 1 y el 2): un bloque sobre una losa y una baba sobre la placa de baba
  // (con su nido), con un murciélago molestando. Las dos placas abren la reja verde del norte (el pozo).
  g3_vagonetas: {
    tam: [1, 1], etiquetas: ['puzzle'], puertas: [[0, 0, 'E'], [0, 0, 'N']],
    marcas: [['K', 6, 7], ['Q', 6, 4], ['q', 14, 4], ['o', 15, 9], ['M', 11, 8]],
    variantes: vars(631, null, {
      con: [R('minas', 'vagoneta', 'junto_pared', [1, 2], { choca: [24, 14] }), R('minas', 'vagoneta_carga', 'junto_pared', [0, 1], { choca: [24, 14] })],
      desgaste: { manchas: [2, 3], rotas: [0, 1] },
    }),
  },
  // 5. El Pozo: un pozo corta la esquina noreste; del otro lado, sobre una saliente, un cofre (la promesa del gancho,
  // zona 2). Al oeste, un muro falso con polvo (la baba coronada).
  g3_pozo: {
    tam: [1, 1], etiquetas: ['secreto'], puertas: [[0, 0, 'S'], [0, 0, 'W']],
    marcas: [...col('U', 13, 3, 5), ...row('U', 6, 13, 18), ['C', 16, 4], ['B', 6, 5], ['B', 8, 9]],
    variantes: vars(641, null, {
      con: [R('minas', 'mineral', 'junto_pared', [1, 2], { brillo: ORE })],
      desgaste: { manchas: [2, 3], rotas: [0, 1] },
    }),
  },
  // La guarida de la baba coronada (secreto, detrás del muro falso del pozo).
  g3_coronada: {
    tam: [1, 1], etiquetas: ['secreto'], puertas: [[0, 0, 'E']],
    marcas: [['c', 8, 6]],
    variantes: vars(651, null, {
      con: [R('minas', 'mineral', 'libre', [2, 3], { brillo: ORE }), R('minas', 'mineral', 'junto_pared', [2, 3])],
      desgaste: { manchas: [1, 2], rotas: [0, 0] },
    }),
  },
  // 6. Las Antorchas (piso 1 con gusanos): un brasero y tres antorchas; al prender dos, emboscada de gusanos. Las tres
  // prendidas abren la reja amarilla del norte.
  g3_antorchas: {
    tam: [1, 1], etiquetas: ['puzzle', 'combate'], puertas: [[0, 0, 'S'], [0, 0, 'N']],
    marcas: [['F', 10, 6], ['A', 4, 4], ['A', 15, 4], ['A', 4, 9], ['2', 7, 8], ['2', 13, 8], ['2', 13, 5]],
    variantes: vars(661, null, {
      con: [R('minas', 'pico', 'junto_pared', [0, 1])],
      desgaste: { manchas: [2, 3], rotas: [0, 1] },
    }),
  },
  // 7. La Emboscada: la sala de combate grande; esqueletos y un gusano, después murciélagos y gusanos. Al limpiarla
  // aparece el cofre grande con las bombas. Al norte, la puerta grande (el élite); al este, las rocas.
  g3_emboscada: {
    tam: [1, 1], etiquetas: ['combate', 'tesoro'], puertas: [[0, 0, 'S'], [0, 0, 'E'], [0, 0, 'N']],
    marcas: [['E', 6, 5], ['E', 13, 5], ['g', 10, 8], ['P', 4, 8], ['P', 15, 8], ['2', 6, 8], ['2', 13, 8], ['2', 10, 4], ['C', 10, 6]],
    variantes: vars(671, null, {
      con: [R('huesos', 'calaveras', 'junto_pared', [1, 1]), R('minas', 'carretilla', 'junto_pared', [0, 1], { choca: [22, 12] })],
      desgaste: { manchas: [3, 5], rotas: [1, 1] },
    }),
  },
  // 8. Las Rocas (enseña la bomba, sin enemigos): rocas tapan la salida al sur y la del este. La espada rebota; una
  // bomba al lado las rompe.
  g3_rocas: {
    tam: [1, 1], etiquetas: ['puzzle'], puertas: [[0, 0, 'W'], [0, 0, 'S'], [0, 0, 'E']],
    marcas: [['r', 8, 10], ['r', 9, 10], ['r', 10, 10], ['r', 11, 10], ['r', 9, 9],
      ['r', 17, 5], ['r', 17, 6], ['r', 17, 7], ['r', 17, 8], ['r', 18, 5], ['r', 18, 8]],
    tapa: [[2, 6], [[9, 11], [10, 11], [19, 6], [19, 7]]],
    variantes: vars(681, ['barril', 'caja_a'], {
      con: [R('minas', 'mineral', 'junto_pared', [2, 2])],
      desgaste: { manchas: [2, 3], rotas: [0, 1] },
    }),
  },
  // 9. El Derrumbe: galería medio caída; gusanos y un esqueleto entre rocas sueltas. Al limpiarla aparece la llave B y
  // se abre la reja del sur (la vía muerta). Un cofre metido entre rocas (con bomba).
  g3_derrumbe: {
    tam: [1, 1], etiquetas: ['combate'], puertas: [[0, 0, 'N'], [0, 0, 'S']],
    marcas: [['C', 10, 5], ['g', 6, 7], ['g', 13, 8], ['E', 8, 4],
      ['r', 4, 9], ['r', 4, 10], ['r', 3, 8], ['r', 2, 8], ['r', 1, 8], ['C', 2, 10],
      ['r', 14, 4], ['r', 3, 4]],
    // Pulido M5.2: el cofre entre rocas estaba en la esquina sureste, debajo de los botones táctiles; pasó al suroeste.
    tapa: [[10, 6], [[2, 10]]],
    variantes: vars(691, null, {
      con: [R('minas', 'pico', 'libre', [1, 1]), R('minas', 'mineral', 'junto_pared', [1, 2])],
      desgaste: { manchas: [4, 5], rotas: [1, 2] },
    }),
  },
  // 10. La Vía Muerta: la vagoneta descarrilada y la pared rajada que da al cruce (el atajo a la entrada).
  g3_atajo: {
    tam: [1, 1], etiquetas: ['paso'], puertas: [[0, 0, 'N'], [0, 0, 'W']],
    marcas: [['C', 15, 4], ['M', 12, 8]],
    variantes: vars(701, null, {
      con: [R('minas', 'vagoneta', 'libre', [1, 1], { choca: [24, 14] }), R('minas', 'mineral', 'junto_pared', [1, 1])],
      desgaste: { manchas: [3, 4], rotas: [1, 1] },
    }),
  },
  // 11. Los Explosivos (el puzzle de las bombas): dos antorchas en islas rodeadas de pozos; ni la espada ni la llama
  // llegan: hay que prenderlas con una bomba desde el borde. Prendidas, aparece la llave grande. Al este, una pared
  // agrietada (nicho).
  g3_explosivos: {
    tam: [1, 1], etiquetas: ['puzzle', 'tesoro'], puertas: [[0, 0, 'W'], [0, 0, 'E']],
    marcas: [['A', 5, 4], ...row('U', 3, 3, 7), ['U', 3, 4], ['U', 4, 4], ['U', 6, 4], ['U', 7, 4], ...row('U', 5, 3, 7),
      ['A', 14, 4], ...row('U', 3, 12, 16), ['U', 12, 4], ['U', 13, 4], ['U', 15, 4], ['U', 16, 4], ...row('U', 5, 12, 16),
      ['C', 10, 8]],
    variantes: vars(711, ['barril'], {
      con: [R('minas', 'mineral', 'junto_pared', [1, 1])],
      desgaste: { manchas: [2, 3], rotas: [0, 1] },
    }),
  },
  // 12. El Gusano de Roca grande: sala L (2 x 2) cruzada por vías, con puntales y unas rocas. Cofre de equipo al
  // limpiarla.
  g3_elite: {
    tam: [2, 2], etiquetas: ['elite', 'combate'], puertas: [[1, 1, 'S'], [1, 0, 'E']],
    marcas: [['w', 20, 14], ['P', 9, 7], ['P', 30, 7], ['P', 9, 18], ['P', 30, 18], ['C', 20, 5], ['r', 14, 11], ['r', 27, 16], ['r', 25, 9]],
    variantes: vars(721, null, {
      con: [R('minas', 'vagoneta', 'junto_pared', [1, 2], { choca: [24, 14] }), R('minas', 'vagoneta_carga', 'junto_pared', [1, 1], { choca: [24, 14] }),
        R('minas', 'mineral', 'libre', [3, 4], { brillo: ORE }), R('minas', 'pico', 'libre', [1, 2]), R('minas', 'carretilla', 'junto_pared', [1, 1], { choca: [22, 12] }),
        R('huesos', 'huesos', 'libre', [1, 2])],
      desgaste: { manchas: [5, 7], rotas: [1, 2] },
    }),
  },
  // 13. El Descanso: fuente, altar y la escalera al piso 4, en una cámara de minero con su vagoneta.
  g3_descanso: {
    tam: [1, 1], etiquetas: ['descanso'], puertas: [[0, 0, 'W']],
    marcas: [['$', 10, 6], ['X', 15, 5], ['&', 5, 5]],
    variantes: vars(731, ['barril'], {
      con: [R('minas', 'vagoneta_carga', 'junto_pared', [1, 1], { choca: [24, 14] })],
      desgaste: { manchas: [1, 2], rotas: [0, 0] },
    }),
  },
  // Nicho de la pared agrietada de los explosivos: oro y materiales.
  g3_nicho: {
    tam: [1, 1], etiquetas: ['tesoro', 'secreto'], puertas: [[0, 0, 'W']],
    marcas: [['C', 10, 6]],
    variantes: vars(741, null, { con: [R('minas', 'mineral', 'junto_pared', [2, 3], { brillo: ORE })], desgaste: { manchas: [2, 3], rotas: [0, 1] } }),
  },
};

fs.mkdirSync(OUT, { recursive: true });
for (const [id, t] of Object.entries(T)) {
  const g = base(t.tam[0], t.tam[1]);
  put(g, t.marcas, t.tam[0] === 1 ? t.puertas.map(d => d[2]) : []);
  if (t.tapa) {
    const [from, blocked] = t.tapa;
    for (const to of blocked) if (reachable(g, from, to)) throw new Error(`${id}: las rocas no tapan ${to}`);
  }
  fs.writeFileSync(path.join(OUT, id + '.txt'), g.map(r => r.join('')).join('\n') + '\n');
  const json = { tamano: t.tam, etiquetas: t.etiquetas, puertas: t.puertas, variantes: t.variantes };
  fs.writeFileSync(path.join(OUT, id + '.json'), JSON.stringify(json, null, '\t') + '\n');
  console.log(id, `${t.tam[0] * W}x${t.tam[1] * H}`);
}
