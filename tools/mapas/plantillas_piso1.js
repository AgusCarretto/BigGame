// Genera las plantillas del piso 1 de la mazmorra, Las Galerías (docs/diseno/mazmorra-zona1.md, §11), en
// data/rooms/zona1/plantillas/g1_*.txt y .json. Las marcas están puestas a mano, sala por sala.
// Cada celda mide 20 x 12 tiles: arriba, tres filas de cara de pared (T, antorchas); abajo y a los costados, una fila.
// Las puertas van en el centro del borde (columnas 9 y 10, filas 6 y 7) y las talla FloorPlan.
// Letras: S jugador, ^ escalera de subida, X escalera de bajada, $ fuente, E esqueleto, M murciélago, B baba,
// W Capitán Esqueleto, P columna, C cofre, L palanca, Q placa, K bloque liviano, H bloque pesado, N barril,
// Z barril explosivo, R reja de adentro, F brasero, A antorcha, U pozo; 2 y 3, lugares de las oleadas.
// Uso: node tools/mapas/plantillas_piso1.js
const fs = require('fs');
const path = require('path');

const W = 20, H = 12;
const OUT = path.join(__dirname, '..', '..', 'data', 'rooms', 'zona1', 'plantillas');
const SIN_SOLIDOS = ['barril', 'barriles', 'caja_a', 'cajita'];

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

function put(g, marks) {
  for (const [ch, x, y] of marks) {
    if (g[y][x] !== '.') throw new Error(`${ch} en ${x},${y} no cae en el piso`);
    g[y][x] = ch;
  }
}

const row = (ch, y, x0, x1) => Array.from({ length: x1 - x0 + 1 }, (_, i) => [ch, x0 + i, y]);
const col = (ch, x, y0, y1) => Array.from({ length: y1 - y0 + 1 }, (_, i) => [ch, x, y0 + i]);
const vars = (s, sin, extra) => [0, 1].map(i => ({ semilla: s + i, ...(sin ? { sin } : {}), ...(extra || {}) }));
// R2.3: identidad de cada sala (una frase en piso1.json, "identidad"): qué decoración le sobra (sin), cuál suma (con,
// con_manchas) y cómo está gastado su piso (desgaste: manchas, musgo, rotas). El esqueleto colgado ya no va en todas:
// solo en el calabozo de los murciélagos y en el osario del élite.
const R = (recorte, pieza, donde, cantidad, mas) => ({ recorte, pieza, donde, cantidad, ...(mas || {}) });
const M = (recorte, pieza, prob, mas) => ({ recorte, pieza, prob, ...(mas || {}) });

const T = {
  // 1. Entrada: escalera de subida, dos braseros.
  g1_entrada: {
    tam: [1, 1], etiquetas: ['entrada'], puertas: [[0, 0, 'N'], [0, 0, 'W'], [0, 0, 'E']],
    marcas: [['S', 10, 8], ['^', 2, 3], ['F', 6, 4], ['F', 14, 4]],
    variantes: vars(201, ['huesos', 'calaveras', 'hueso', 'calavera', 'cadenas'], { desgaste: { manchas: [2, 3], musgo: 0.06, rotas: [0, 1] } }),
  },
  // 2. Las Babas: dos oleadas, columnas, y el pozo del noroeste con el cofre del gancho en la saliente.
  g1_babas: {
    tam: [2, 1], etiquetas: ['combate'], puertas: [[1, 0, 'E'], [1, 0, 'N']],
    marcas: [['C', 2, 3], ['P', 4, 3], ...row('U', 5, 1, 5), ...col('U', 5, 3, 4),
      ['B', 14, 7], ['B', 20, 5], ['B', 25, 8], ['2', 15, 6], ['2', 22, 8], ['2', 32, 6],
      ['P', 12, 5], ['P', 12, 9], ['P', 27, 5], ['P', 27, 9]],
    variantes: vars(211, ['cadenas', 'calaveras', 'cajita', 'caja_a'], {
      con_manchas: [M('suciedad', 'charco', 0.02, { alfa: 0.45, color: '#b8c49a' })],
      desgaste: { manchas: [5, 7], musgo: 0.4, rotas: [1, 2] },
    }),
  },
  // 3. Las Palancas: partida por una reja azul (fila 5); la azul abre la reja y la puerta norte 12 s; la roja, el
  // cofre del rincón. R3.12a: otra palanca azul del lado de adentro (si la reja y la puerta se cierran con vos ahí, se
  // vuelven a abrir desde adentro) y, al oeste del cofre, pared (con la columna se pasaba por el costado).
  g1_palancas: {
    tam: [1, 1], etiquetas: ['puzzle'], puertas: [[0, 0, 'W'], [0, 0, 'N']],
    marcas: [['C', 17, 3], ['#', 15, 3], ...row('R', 4, 16, 18), ...row('R', 5, 1, 18), ['L', 6, 3], ['L', 3, 9], ['L', 16, 9]],
    variantes: vars(221, [...SIN_SOLIDOS, 'huesos', 'calaveras'], {
      con: [R('suciedad', 'cadenas', 'pared_norte', [2, 3])],
      desgaste: { manchas: [2, 3], musgo: 0.1, rotas: [1, 1] },
    }),
  },
  // 4. Las Placas: dos placas y un bloque liviano (2 empujones); aparece la llave chica A.
  g1_placas: {
    tam: [1, 1], etiquetas: ['puzzle'], puertas: [[0, 0, 'S'], [0, 0, 'E']],
    marcas: [['Q', 6, 5], ['Q', 13, 8], ['K', 13, 6], ['C', 10, 4]],
    variantes: vars(231, [...SIN_SOLIDOS, 'huesos', 'calaveras', 'hueso', 'calavera', 'cadenas'], {
      desgaste: { manchas: [1, 2], musgo: 0.05, rotas: [0, 0] },
    }),
  },
  // 5. Las Antorchas: brasero al medio y tres antorchas en las esquinas. R2.3: sin emboscada; el fuego se aprende
  // solo, sin enemigos.
  g1_antorchas: {
    tam: [1, 1], etiquetas: ['puzzle'], puertas: [[0, 0, 'S'], [0, 0, 'W'], [0, 0, 'E'], [0, 0, 'N']],
    marcas: [['F', 10, 7], ['A', 3, 4], ['A', 16, 4], ['A', 3, 10]],
    variantes: vars(241, [...SIN_SOLIDOS, 'cadenas', 'huesos'], {
      con_manchas: [M('suciedad', 'mancha', 0.05, { color: '#2a201c', alfa: 0.6 })],
      desgaste: { manchas: [4, 6], musgo: 0.02, rotas: [1, 2] },
    }),
  },
  // 6. Los Barriles: barriles y el explosivo junto a la pared agrietada del este. R2.3: sin murciélagos; el barril
  // se aprende solo (queda en el camino principal, entre las palancas y las antorchas).
  g1_barriles: {
    tam: [1, 1], etiquetas: ['puzzle', 'secreto'], puertas: [[0, 0, 'S'], [0, 0, 'W'], [0, 0, 'E']],
    marcas: [['N', 5, 8], ['N', 12, 4], ['Z', 18, 7]],
    variantes: vars(251, [...SIN_SOLIDOS, 'huesos', 'calaveras', 'telarana_a'], {
      con: [R('cajas', 'caja_b', 'junto_pared', [2, 3], { choca: [32, 16] }), R('barriles', 'barril_b', 'junto_pared', [1, 2], { choca: [26, 20] })],
      desgaste: { manchas: [3, 4], musgo: 0.08, rotas: [1, 2] },
    }),
  },
  // Nicho detrás de la pared agrietada de la sala 6: la llave de sobra y oro.
  g1_nicho: {
    tam: [1, 1], etiquetas: ['tesoro', 'secreto'], puertas: [[0, 0, 'W']],
    marcas: [['C', 8, 6], ['C', 12, 6]],
    variantes: vars(261, ['cadenas', 'barril', 'barriles', 'caja_a', 'cajita'], { desgaste: { manchas: [2, 3], musgo: 0.45, rotas: [2, 3] } }),
  },
  // 7. Los Murciélagos: emboscada (dos murciélagos, dos más y un esqueleto); aparece la llave chica B.
  g1_murcielagos: {
    tam: [1, 1], etiquetas: ['combate'], puertas: [[0, 0, 'E'], [0, 0, 'W']],
    marcas: [['M', 7, 4], ['M', 13, 4], ['2', 6, 5], ['2', 14, 5], ['3', 10, 8], ['C', 10, 5]],
    variantes: vars(271, null, {
      con: [R('huesos', 'colgado', 'pared_norte', [2, 2]), R('suciedad', 'telarana_b', 'esquina', [2, 2]), R('suciedad', 'cadenas', 'pared_norte', [2, 3])],
      desgaste: { manchas: [3, 5], musgo: 0.12, rotas: [1, 2] },
    }),
  },
  // 8. La Encrucijada: un esqueleto de guardia (R2.3: antes dos) y el cofre extra detrás de una reja chica con
  // cerrojo.
  g1_encrucijada: {
    tam: [1, 1], etiquetas: ['paso'], puertas: [[0, 0, 'S'], [0, 0, 'W'], [0, 0, 'E'], [0, 0, 'N']],
    // R3.8a: al este del cofre, pared (antes una columna: se abría desde el costado sin la llave).
    marcas: [['C', 2, 3], ['#', 3, 3], ...row('R', 4, 1, 2), ['E', 10, 7], ['P', 6, 9], ['P', 14, 9]],
    variantes: vars(281, ['barril', 'barriles', 'caja_a', 'cajita', 'calaveras'], { desgaste: { manchas: [3, 4], musgo: 0.08, rotas: [3, 4] } }),
  },
  // 9. La Llave Grande: dos placas (una con el bloque, la otra la apretás vos), el brasero y la antorcha tras una reja
  // chica que abren las placas; palanca de reinicio. Pared agrietada al este (para volver con bombas). R2.3: antes
  // eran tres placas, dos bloques y uno pesado; ahora junta solo dos cosas ya aprendidas (placa con bloque y fuego).
  g1_llave_grande: {
    tam: [1, 1], etiquetas: ['puzzle', 'tesoro'], puertas: [[0, 0, 'W'], [0, 0, 'N'], [0, 0, 'E']],
    // R3.8a: al oeste de la antorcha, pared (con la columna se llegaba a pegarle desde el costado).
    marcas: [['A', 17, 3], ['#', 16, 3], ...row('R', 4, 17, 18), ['Q', 5, 8], ['K', 5, 5], ['Q', 12, 8],
      ['F', 13, 4], ['C', 7, 3], ['L', 2, 4]],
    variantes: vars(291, [...SIN_SOLIDOS, 'huesos', 'calaveras', 'hueso', 'calavera'], { desgaste: { manchas: [1, 2], musgo: 0.06, rotas: [0, 1] } }),
  },
  // Nicho de la pared agrietada de la sala 9: materiales, para volver con bombas.
  g1_nicho_grieta: {
    tam: [1, 1], etiquetas: ['tesoro', 'secreto'], puertas: [[0, 0, 'W']],
    marcas: [['C', 10, 6]],
    variantes: vars(301, ['cadenas', 'barril', 'barriles', 'caja_a', 'cajita'], { desgaste: { manchas: [2, 3], musgo: 0.45, rotas: [2, 3] } }),
  },
  // 10. El Élite: sala ancha con columnas; el Capitán Esqueleto.
  g1_elite: {
    tam: [2, 1], etiquetas: ['elite', 'combate'], puertas: [[1, 0, 'S'], [1, 0, 'E']],
    marcas: [['W', 20, 6], ['P', 10, 5], ['P', 10, 9], ['P', 30, 5], ['P', 30, 9], ['C', 20, 4]],
    variantes: vars(311, ['barril', 'barriles', 'caja_a', 'cajita'], {
      con: [R('huesos', 'colgado', 'pared_norte', [2, 3]), R('huesos', 'huesos', 'libre', [3, 4]), R('huesos', 'calaveras', 'junto_pared', [2, 3])],
      con_manchas: [M('huesos', 'hueso', 0.04), M('huesos', 'calavera', 0.012)],
      desgaste: { manchas: [4, 6], musgo: 0.05, rotas: [4, 6] },
    }),
  },
  // 11. El Descanso: fuente que cura y escalera al piso 2.
  g1_descanso: {
    tam: [1, 1], etiquetas: ['descanso'], puertas: [[0, 0, 'W'], [0, 0, 'S']],
    marcas: [['$', 10, 6], ['X', 15, 5], ['&', 5, 5]],
    variantes: vars(321, ['huesos', 'calaveras', 'colgado', 'cadenas', 'hueso', 'calavera'], { desgaste: { manchas: [1, 2], musgo: 0.3, rotas: [0, 0] } }),
  },
  // 12. El Eco: sala secreta detrás del muro falso de la 7, con oro.
  g1_eco: {
    tam: [1, 1], etiquetas: ['secreto'], puertas: [[0, 0, 'E']],
    marcas: [['C', 9, 7]],
    variantes: vars(331, ['cadenas', 'barril', 'barriles', 'caja_a', 'cajita', 'huesos', 'calaveras'], {
      con_manchas: [M('suciedad', 'charco', 0.02, { alfa: 0.45, color: '#b8c49a' })],
      desgaste: { manchas: [2, 3], musgo: 0.5, rotas: [1, 2] },
    }),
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
