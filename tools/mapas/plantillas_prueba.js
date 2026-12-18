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
  // --- Hito M2: una sala de prueba por puzzle (docs/diseno/mazmorra-zona1.md, §6) ---
  // Q placa, K bloque liviano, H bloque pesado, N barril, Z barril explosivo, R reja de adentro, F brasero, A antorcha,
  // Y rayo de luz, G cristal, V ojo de piedra, U pozo; 2 y 3, donde salen la segunda y la tercera oleada.
  p_galeria: {
    tam: [3, 1], etiquetas: ['paso'],
    puertas: [[1, 0, 'N'], [0, 0, 'S'], [1, 0, 'S'], [2, 0, 'S'], [2, 0, 'E']],
    marcas: [['P', 6, 5], ['P', 6, 9], ['P', 53, 5], ['P', 53, 9], ['P', 25, 7], ['P', 34, 7]],
    variantes: [{ semilla: 71 }, { semilla: 72 }],
  },
  p_oleadas: {
    tam: [1, 1], etiquetas: ['combate'], puertas: [[0, 0, 'N'], [0, 0, 'S']],
    marcas: [['B', 6, 6], ['B', 13, 6], ['2', 4, 5], ['2', 15, 5], ['2', 10, 9], ['3', 6, 8], ['3', 13, 8], ['C', 10, 5], ['P', 3, 8], ['P', 16, 8]],
    variantes: [{ semilla: 81 }, { semilla: 82 }],
  },
  p_palancas: {
    tam: [1, 1], etiquetas: ['puzzle'], puertas: [[0, 0, 'N'], [0, 0, 'S']],
    marcas: [['L', 3, 4], ['L', 7, 9],
      ['R', 12, 3], ['R', 12, 4], ['R', 12, 5], ['R', 12, 6], ['R', 12, 7], ['R', 12, 8], ['R', 12, 9], ['R', 12, 10],
      ['R', 13, 7], ['R', 14, 7], ['R', 15, 7], ['R', 16, 7], ['R', 17, 7], ['R', 18, 7],
      ['L', 15, 4], ['C', 16, 9]],
    variantes: [{ semilla: 91, sin: ['barril', 'barriles', 'caja_a', 'cajita'] }, { semilla: 92, sin: ['barril', 'barriles', 'caja_a', 'cajita'] }],
  },
  p_placas: {
    tam: [1, 1], etiquetas: ['puzzle'], puertas: [[0, 0, 'N'], [0, 0, 'S'], [0, 0, 'E']],
    marcas: [['N', 4, 5], ['Q', 4, 8], ['K', 15, 5], ['Q', 15, 8], ['Q', 10, 5], ['C', 7, 4], ['B', 12, 9]],
    variantes: [{ semilla: 101, sin: ['barril', 'barriles', 'caja_a', 'cajita'] }, { semilla: 102, sin: ['barril', 'barriles', 'caja_a', 'cajita'] }],
  },
  p_bloques: {
    tam: [1, 1], etiquetas: ['puzzle'], puertas: [[0, 0, 'W'], [0, 0, 'E']],
    marcas: [['K', 12, 5], ['Q', 12, 8], ['H', 9, 6], ['H', 14, 9], ['K', 5, 8]],
    variantes: [{ semilla: 111, sin: ['barril', 'barriles', 'caja_a', 'cajita'] }, { semilla: 112, sin: ['barril', 'barriles', 'caja_a', 'cajita'] }],
  },
  p_muro: {
    tam: [1, 1], etiquetas: ['secreto'], puertas: [[0, 0, 'W'], [0, 0, 'S']],
    marcas: [['P', 4, 5], ['P', 15, 5]],
    variantes: [{ semilla: 121 }, { semilla: 122 }],
  },
  p_secreta: {
    tam: [1, 1], etiquetas: ['secreto'], puertas: [[0, 0, 'N']],
    marcas: [['C', 10, 6]],
    variantes: [{ semilla: 131 }, { semilla: 132 }],
  },
  p_barril: {
    tam: [1, 1], etiquetas: ['puzzle'], puertas: [[0, 0, 'W'], [0, 0, 'S']],
    marcas: [['Z', 8, 10], ['A', 10, 9], ['Z', 4, 5], ['N', 15, 5], ['C', 15, 8]],
    variantes: [{ semilla: 141, sin: ['barril', 'barriles', 'caja_a', 'cajita'] }, { semilla: 142, sin: ['barril', 'barriles', 'caja_a', 'cajita'] }],
  },
  p_nicho: {
    tam: [1, 1], etiquetas: ['tesoro'], puertas: [[0, 0, 'N']],
    marcas: [['C', 10, 6]],
    variantes: [{ semilla: 151 }, { semilla: 152 }],
  },
  p_antorchas: {
    tam: [1, 1], etiquetas: ['puzzle'], puertas: [[0, 0, 'N'], [0, 0, 'E']],
    marcas: [['F', 10, 6], ['A', 3, 4], ['A', 16, 4], ['A', 3, 10], ['C', 10, 9]],
    variantes: [{ semilla: 161, sin: ['barril', 'barriles', 'caja_a', 'cajita'] }, { semilla: 162, sin: ['barril', 'barriles', 'caja_a', 'cajita'] }],
  },
  p_antorchas2: {
    tam: [1, 1], etiquetas: ['puzzle'], puertas: [[0, 0, 'N'], [0, 0, 'W'], [0, 0, 'E']],
    marcas: [['F', 10, 6], ['A', 4, 4], ['A', 16, 5], ['A', 6, 10], ['C', 13, 9], ['L', 13, 3]],
    variantes: [{ semilla: 171, sin: ['barril', 'barriles', 'caja_a', 'cajita'] }, { semilla: 172, sin: ['barril', 'barriles', 'caja_a', 'cajita'] }],
  },
  p_luz: {
    tam: [1, 1], etiquetas: ['puzzle'], puertas: [[0, 0, 'N'], [0, 0, 'W']],
    marcas: [['Y', 2, 5], ['G', 8, 5], ['G', 8, 9], ['V', 16, 9], ['C', 16, 5],
      ...[3, 4, 5, 6, 7, 8, 9, 10].flatMap(y => [['U', 11, y], ['U', 12, y]])],
    variantes: [{ semilla: 181, sin: ['barril', 'barriles', 'caja_a', 'cajita', 'calaveras', 'huesos'] }, { semilla: 182, sin: ['barril', 'barriles', 'caja_a', 'cajita', 'calaveras', 'huesos'] }],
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
