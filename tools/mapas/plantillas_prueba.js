// Genera las plantillas de sala del piso de prueba de la mazmorra (data/rooms/zona1/plantillas/*.txt y .json).
// Cada celda mide 20 x 12 tiles: arriba, tres filas de cara de pared (la del medio lleva las antorchas, T); abajo y a
// los costados, una fila de pared. Letras: S jugador, E esqueleto, M murciélago, B baba, P columna, C cofre,
// L palanca, O portal a la aldea. Las puertas las talla FloorPlan en el centro del borde de cada celda.
// Uso: node tools/mapas/plantillas_prueba.js
const fs = require('fs');
const path = require('path');

const W = 20, H = 12;
const OUT = path.join(__dirname, '..', '..', 'data', 'rooms', 'zona1', 'plantillas');

function base(cw, ch) {
  const w = cw * W, h = ch * H;
  const g = [];
  for (let y = 0; y < h; y++) {
    const row = [];
    for (let x = 0; x < w; x++) {
      const wall = y < 3 || y === h - 1 || x === 0 || x === w - 1;
      row.push(wall ? '#' : '.');
    }
    g.push(row);
  }
  // Antorchas en la fila del medio de la cara de pared, lejos de las puertas (columnas 9 y 10 de cada celda).
  for (let cx = 0; cx < cw; cx++) for (const x of [4, 15]) g[1][cx * W + x] = 'T';
  return g;
}

function put(g, marks) {
  for (const [ch, x, y] of marks) {
    if (g[y][x] !== '.') throw new Error(`${ch} en ${x},${y} no cae en el piso`);
    g[y][x] = ch;
  }
}

const ALL4 = (cx, cy) => [[cx, cy, 'N'], [cx, cy, 'S'], [cx, cy, 'W'], [cx, cy, 'E']];
const T = {
  s_entrada: {
    tam: [1, 1], etiquetas: ['entrada'], puertas: ALL4(0, 0),
    marcas: [['S', 10, 8]],
    variantes: [{ semilla: 11 }, { semilla: 12, sin: ['barril', 'barriles'] }],
  },
  s_cruce: {
    tam: [1, 1], etiquetas: ['paso'], puertas: ALL4(0, 0),
    marcas: [['P', 4, 4], ['P', 15, 4], ['P', 4, 9], ['P', 15, 9]],
    variantes: [{ semilla: 21 }, { semilla: 22, sin: ['huesos'] }, { semilla: 23 }],
  },
  m_combate_v: {
    tam: [1, 2], etiquetas: ['combate'],
    puertas: [[0, 0, 'N'], [0, 0, 'W'], [0, 0, 'E'], [0, 1, 'W'], [0, 1, 'E'], [0, 1, 'S']],
    marcas: [['E', 6, 11], ['M', 14, 9], ['B', 7, 17], ['B', 13, 18], ['C', 10, 14], ['P', 4, 14], ['P', 15, 14]],
    variantes: [{ semilla: 31 }, { semilla: 32, sin: ['cajas', 'caja_a'] }],
  },
  m_palanca_v: {
    tam: [1, 2], etiquetas: ['puzzle'],
    puertas: [[0, 0, 'N'], [0, 0, 'W'], [0, 0, 'E'], [0, 1, 'W'], [0, 1, 'E'], [0, 1, 'S']],
    marcas: [['L', 4, 6], ['P', 6, 13], ['P', 13, 13], ['P', 6, 18], ['P', 13, 18]],
    variantes: [{ semilla: 41 }, { semilla: 42 }],
  },
  s_tesoro: {
    tam: [1, 1], etiquetas: ['tesoro', 'descanso'], puertas: ALL4(0, 0),
    marcas: [['C', 10, 5], ['O', 15, 8]],
    variantes: [{ semilla: 51 }, { semilla: 52, sin: ['huesos', 'colgado'] }],
  },
  m_elite_h: {
    tam: [2, 1], etiquetas: ['elite', 'combate'],
    puertas: [[0, 0, 'N'], [1, 0, 'N'], [0, 0, 'S'], [1, 0, 'S'], [0, 0, 'W'], [1, 0, 'E']],
    marcas: [['E', 14, 6], ['E', 25, 6], ['M', 20, 4], ['C', 32, 5], ['P', 8, 5], ['P', 31, 9]],
    variantes: [{ semilla: 61 }, { semilla: 62 }],
  },
};

fs.mkdirSync(OUT, { recursive: true });
for (const [id, t] of Object.entries(T)) {
  const g = base(t.tam[0], t.tam[1]);
  put(g, t.marcas);
  fs.writeFileSync(path.join(OUT, id + '.txt'), g.map(r => r.join('')).join('\n') + '\n');
  const json = { tamano: t.tam, etiquetas: t.etiquetas, puertas: t.puertas, variantes: t.variantes };
  fs.writeFileSync(path.join(OUT, id + '.json'), JSON.stringify(json, null, '\t') + '\n');
  console.log(id, `${t.tam[0] * W}x${t.tam[1] * H}`);
}
