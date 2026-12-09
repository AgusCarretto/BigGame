// Genera las plantillas del piso 2 de la mazmorra, La Gruta de los Hongos (docs/diseno/mazmorra-zona1.md, §12; M5.1),
// en data/rooms/zona1/plantillas/g2_*.txt y .json. Las marcas están puestas a mano, sala por sala.
// Igual que el piso 1 (tools/mapas/plantillas_piso1.js): celdas de 20 x 12 tiles, tres filas de cara de pared arriba, una
// abajo y a los costados; las puertas van en el centro del borde y las talla FloorPlan.
// Letras nuevas: q placa de baba (solo la aprieta una baba, que queda pegada), o nido de babas, I Baba Reina.
// El puzzle de bloques (g2_bloques) se comprueba acá con una búsqueda: tiene que pedir exactamente 8 empujones.
// Uso: node tools/mapas/plantillas_piso2.js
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

function put(g, marks) {
  for (const [ch, x, y] of marks) {
    if (g[y][x] !== '.') throw new Error(`${ch} en ${x},${y} no cae en el piso`);
    g[y][x] = ch;
  }
}

const col = (ch, x, y0, y1) => Array.from({ length: y1 - y0 + 1 }, (_, i) => [ch, x, y0 + i]);
const vars = (s, sin, extra) => [0, 1].map(i => ({ semilla: s + i, ...(sin ? { sin } : {}), ...(extra || {}) }));
const R = (recorte, pieza, donde, cantidad, mas) => ({ recorte, pieza, donde, cantidad, ...(mas || {}) });
const M = (recorte, pieza, prob, mas) => ({ recorte, pieza, prob, ...(mas || {}) });
const GLOW = { color: '#d4f07a', energia: 0.24, escala: 0.34 };
const BLUE = { color: '#9ad8ff', energia: 0.2, escala: 0.3 };
// Charcos claros y pocos (pulido M5.1: oscuros y muchos parecían hojas repetidas).
const CHARCO = M('suciedad', 'charco', 0.01, { alfa: 0.35, color: '#c0e4c8' });

// Mínimo de empujones de un puzzle de bloques K sobre placas Q (BFS: bloques y región del jugador). P, U y las paredes
// frenan los bloques; el jugador arranca en la puerta sur.
function pushes(g, start) {
  const Hh = g.length, Ww = g[0].length;
  const wall = (x, y) => x <= 0 || x >= Ww - 1 || y <= 2 || y >= Hh - 1 || 'P#TUCLqo'.includes(g[y][x]);
  const blocks = [], plates = [];
  g.forEach((r, y) => r.forEach((c, x) => { if (c === 'K') blocks.push([x, y]); if (c === 'Q') plates.push([x, y]); }));
  const key = bs => bs.map(b => b.join(',')).sort().join(';');
  const reach = (px, py, bs) => {
    const occ = new Set(bs.map(b => b.join(',')));
    const seen = new Set([px + ',' + py]); const q = [[px, py]];
    while (q.length) {
      const [x, y] = q.shift();
      for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) {
        const nx = x + dx, ny = y + dy, k = nx + ',' + ny;
        if (!seen.has(k) && !wall(nx, ny) && !occ.has(k)) { seen.add(k); q.push([nx, ny]); }
      }
    }
    return seen;
  };
  const norm = s => [...s].sort()[0];
  const done = bs => plates.every(p => bs.some(b => b[0] === p[0] && b[1] === p[1]));
  const seen = new Set([key(blocks) + '|' + norm(reach(start[0], start[1], blocks))]);
  let frontier = [[blocks, start]];
  for (let d = 0; d < 40 && frontier.length; d++) {
    const next = [];
    for (const [bs, p] of frontier) {
      if (done(bs)) return d;
      const Rr = reach(p[0], p[1], bs);
      bs.forEach((b, i) => {
        for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) {
          const to = [b[0] + dx, b[1] + dy];
          if (!Rr.has((b[0] - dx) + ',' + (b[1] - dy)) || wall(to[0], to[1]) || bs.some(o => o[0] === to[0] && o[1] === to[1])) continue;
          const nb = bs.map((o, j) => (j === i ? to : o));
          const k = key(nb) + '|' + norm(reach(b[0], b[1], nb));
          if (!seen.has(k)) { seen.add(k); next.push([nb, [b[0], b[1]]]); }
        }
      });
    }
    frontier = next;
  }
  return -1;
}

const T = {
  // 1. La Bajada: escalera de subida y hongos; nada de huesos. Puertas: oeste (la placa de baba) y norte (atajo de
  // vuelta desde los charcos, de un lado).
  g2_entrada: {
    tam: [1, 1], etiquetas: ['entrada'], puertas: [[0, 0, 'N'], [0, 0, 'W']],
    marcas: [['S', 10, 8], ['^', 2, 3]],
    variantes: vars(401, ['huesos'], {
      con: [R('hongos', 'ramo_naranja', 'junto_pared', [1, 2])],
      desgaste: { manchas: [2, 3], musgo: 0.2, rotas: [0, 1] },
    }),
  },
  // 2. La Placa de Baba (enseña la mecánica nueva, sin apuro): un nido y una placa de baba. La baba sigue al jugador
  // a saltos; si cae cerca de la placa, se pega encima y la reja verde del norte se abre para siempre.
  g2_placa_baba: {
    tam: [1, 1], etiquetas: ['puzzle'], puertas: [[0, 0, 'E'], [0, 0, 'N']],
    marcas: [['o', 4, 8], ['q', 13, 5]],
    variantes: vars(411, ['huesos', 'esporas'], {
      con_manchas: [CHARCO],
      desgaste: { manchas: [4, 5], musgo: 0.35, rotas: [0, 1] },
    }),
  },
  // 3. Los Murciélagos: emboscada en penumbra entre los hongos (dos colgados, después dos más y dos babas); aparece la
  // llave chica A. Al oeste, un muro falso con polvo (opcional: la gruta secreta).
  g2_murcielagos: {
    tam: [1, 1], etiquetas: ['combate'], puertas: [[0, 0, 'S'], [0, 0, 'E'], [0, 0, 'W']],
    marcas: [['M', 6, 4], ['M', 13, 5], ['2', 5, 7], ['2', 15, 7], ['2', 10, 9], ['C', 10, 4]],
    variantes: vars(421, null, {
      con: [R('suciedad', 'telarana_a', 'esquina', [2, 2]), R('hongos', 'azul', 'libre', [1, 2], { brillo: BLUE })],
      desgaste: { manchas: [3, 5], musgo: 0.25, rotas: [0, 1] },
    }),
  },
  // 4. Los Charcos: la sala del medio; babas que caen del techo en dos tandas, columnas y charcos.
  g2_charcos: {
    tam: [1, 1], etiquetas: ['combate', 'paso'], puertas: [[0, 0, 'W'], [0, 0, 'E'], [0, 0, 'N'], [0, 0, 'S']],
    marcas: [['B', 5, 5], ['B', 14, 5], ['B', 10, 9], ['P', 5, 8], ['P', 14, 8], ['2', 7, 6], ['2', 12, 6], ['2', 10, 4], ['C', 17, 4]],
    variantes: vars(431, ['telarana_b'], {
      con_manchas: [M('suciedad', 'charco', 0.02, { alfa: 0.4, color: '#c0e4c8' })],
      desgaste: { manchas: [5, 7], musgo: 0.4, rotas: [0, 1] },
    }),
  },
  // 5. El Polvo (enseña la otra mecánica nueva, sin enemigos): sala cerrada; por la junta de la pared norte cae polvo.
  // Es un muro falso: tres golpes. Al este, una pared agrietada (para volver con bombas).
  g2_polvo: {
    tam: [1, 1], etiquetas: ['puzzle', 'secreto'], puertas: [[0, 0, 'W'], [0, 0, 'N'], [0, 0, 'E']],
    marcas: [],
    variantes: vars(441, ['huesos', 'telarana_b'], {
      con: [R('hongos', 'chato_lila', 'junto_pared', [1, 2], { brillo: { color: '#c8a0ff', energia: 0.26, escala: 0.38 } })],
      desgaste: { manchas: [2, 3], musgo: 0.15, rotas: [1, 1] },
    }),
  },
  // 6. Los Bloques: el único puzzle largo del piso (dos bloques, dos placas metidas entre columnas: 8 empujones). Al
  // resolverlo aparece la llave grande. Palanca de reinicio. Al oeste, el atajo de un lado a la sala del apagón.
  g2_bloques: {
    tam: [1, 1], etiquetas: ['puzzle', 'tesoro'], puertas: [[0, 0, 'S'], [0, 0, 'W'], [0, 0, 'N']],
    marcas: [['P', 4, 4], ['Q', 5, 4], ['P', 6, 4], ['P', 4, 5], ['P', 6, 5],
      ['P', 14, 5], ['P', 15, 5], ['P', 16, 5], ['Q', 15, 6], ['P', 14, 7], ['P', 16, 7],
      ['K', 6, 7], ['K', 13, 8], ['C', 10, 4], ['L', 2, 9]],
    empujones: 8,
    variantes: vars(451, ['huesos', 'esporas'], { desgaste: { manchas: [1, 2], musgo: 0.12, rotas: [0, 1] } }),
  },
  // 7. El Apagón: pelea donde los hongos se apagan y vuelven ("apagon" en el piso); aparece la llave chica B.
  g2_apagon: {
    tam: [1, 1], etiquetas: ['combate'], puertas: [[0, 0, 'S'], [0, 0, 'E']],
    marcas: [['E', 10, 6], ['B', 5, 8], ['B', 14, 8], ['2', 6, 5], ['2', 13, 5], ['C', 10, 4]],
    variantes: vars(461, ['telarana_b'], {
      con: [R('hongos', 'verde', 'libre', [2, 3], { brillo: GLOW }), R('huesos', 'calaveras', 'junto_pared', [1, 1])],
      desgaste: { manchas: [3, 4], musgo: 0.2, rotas: [0, 1] },
    }),
  },
  // 8. La Combinación: placa de baba + bloque sobre placa (lo del piso 1) con dos murciélagos molestando. Las dos placas
  // abren la reja amarilla de adentro, delante de la puerta grande del oeste (la Reina).
  g2_combinado: {
    tam: [1, 1], etiquetas: ['puzzle', 'combate'], puertas: [[0, 0, 'S'], [0, 0, 'W'], [0, 0, 'N']],
    marcas: [...col('R', 2, 3, 10), ['q', 7, 5], ['Q', 13, 4], ['K', 13, 7], ['o', 16, 9], ['M', 9, 8], ['M', 12, 10]],
    variantes: vars(471, ['huesos'], {
      con_manchas: [CHARCO],
      desgaste: { manchas: [2, 3], musgo: 0.3, rotas: [0, 1] },
    }),
  },
  // 9. La Reina: sala L (2 x 2) con columnas rotas y charcos de baba; la Baba Reina al medio. Cofre de equipo al
  // limpiarla. Pared agrietada al oeste (bombas).
  g2_elite: {
    tam: [2, 2], etiquetas: ['elite', 'combate'], puertas: [[1, 1, 'E'], [1, 0, 'E'], [0, 1, 'W']],
    marcas: [['I', 20, 13], ['P', 9, 7], ['P', 30, 7], ['P', 9, 18], ['P', 30, 18], ['C', 20, 5]],
    variantes: vars(481, ['huesos', 'telarana_b'], {
      // Sala grande: más cosas en el medio para que ninguna pantalla quede vacía (pulido M5.1).
      con: [R('hongos', 'ramo_verde', 'junto_pared', [3, 4], { brillo: GLOW }), R('huesos', 'calaveras', 'junto_pared', [1, 2]),
        R('hongos', 'perla', 'libre', [5, 6], { brillo: GLOW }), R('hongos', 'azul', 'libre', [3, 4], { brillo: BLUE }),
        R('hongos', 'verde', 'libre', [3, 4], { brillo: GLOW }), R('hongos', 'ramo_blanco', 'libre', [2, 3]),
        R('hongos', 'chato_lila', 'libre', [2, 3]), R('huesos', 'huesos', 'libre', [2, 3]), R('hongos', 'esporas', 'libre', [2, 3])],
      con_manchas: [M('suciedad', 'charco', 0.02, { alfa: 0.4, color: '#c0e4c8' })],
      desgaste: { manchas: [4, 5], musgo: 0.3, rotas: [0, 1] },
    }),
  },
  // 10. El Descanso: fuente, altar y la escalera al piso 3; un claro de hongos grandes.
  g2_descanso: {
    tam: [1, 1], etiquetas: ['descanso'], puertas: [[0, 0, 'W'], [0, 0, 'S']],
    marcas: [['$', 10, 6], ['X', 15, 5], ['&', 5, 5]],
    variantes: vars(491, ['huesos', 'esporas', 'telarana_b'], {
      con: [R('hongos', 'perla', 'junto_pared', [1, 2], { brillo: GLOW })],
      desgaste: { manchas: [1, 2], musgo: 0.4, rotas: [0, 0] },
    }),
  },
  // La gruta secreta, detrás del muro falso de los murciélagos: hongos grandes que brillan y oro.
  g2_hongal: {
    tam: [1, 1], etiquetas: ['secreto'], puertas: [[0, 0, 'E']],
    marcas: [['C', 9, 7]],
    variantes: vars(501, ['huesos'], {
      con: [R('hongos', 'azul', 'libre', [2, 3], { brillo: BLUE }), R('hongos', 'ramo_verde', 'junto_pared', [2, 3], { brillo: GLOW })],
      con_manchas: [CHARCO],
      desgaste: { manchas: [2, 3], musgo: 0.55, rotas: [0, 1] },
    }),
  },
  // Nichos de las paredes agrietadas (para volver con bombas): materiales y oro.
  g2_nicho_a: {
    tam: [1, 1], etiquetas: ['tesoro', 'secreto'], puertas: [[0, 0, 'W']],
    marcas: [['C', 10, 6]],
    variantes: vars(511, ['huesos'], { desgaste: { manchas: [2, 3], musgo: 0.5, rotas: [0, 1] } }),
  },
  g2_nicho_b: {
    tam: [1, 1], etiquetas: ['tesoro', 'secreto'], puertas: [[0, 0, 'E']],
    marcas: [['C', 10, 6]],
    variantes: vars(521, ['huesos'], { desgaste: { manchas: [2, 3], musgo: 0.5, rotas: [0, 1] } }),
  },
};

fs.mkdirSync(OUT, { recursive: true });
for (const [id, t] of Object.entries(T)) {
  const g = base(t.tam[0], t.tam[1]);
  put(g, t.marcas);
  if (t.empujones) {
    const n = pushes(g, [10, 10]);
    if (n !== t.empujones) throw new Error(`${id}: el puzzle pide ${n} empujones, no ${t.empujones}`);
  }
  fs.writeFileSync(path.join(OUT, id + '.txt'), g.map(r => r.join('')).join('\n') + '\n');
  const json = { tamano: t.tam, etiquetas: t.etiquetas, puertas: t.puertas, variantes: t.variantes };
  fs.writeFileSync(path.join(OUT, id + '.json'), JSON.stringify(json, null, '\t') + '\n');
  console.log(id, `${t.tam[0] * W}x${t.tam[1] * H}`, t.empujones ? `(${t.empujones} empujones)` : '');
}
