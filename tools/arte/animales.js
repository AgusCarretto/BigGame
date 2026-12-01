// Animales de la región (hito 4), dibujados píxel a píxel: assets/propio/animales.png, cuadros de 16×16.
//   node tools/arte/animales.js
// Hoja (filas; todos miran a la derecha, el juego los espeja):
//   0  gallina: quieta, quieta con la cola arriba, paso A, paso B, picotea (cabeza baja), picotea (al piso)
//   1  pato nadando: arriba, abajo (se mece en el agua), cabeza bajo el agua (busca comida)
//   2  mariposa: alas abiertas, a medias, cerradas (blanca: el juego la tiñe)
// Estilo LPC: contorno oscuro, luz desde arriba a la izquierda, sin suavizado. Siempre sale igual.
const path = require('path');
const { encode, canvas } = require('./png.js');
const ROOT = path.resolve(__dirname, '../..');
const S = 16;

const hex = h => [1, 3, 5].map(i => parseInt(h.slice(i, i + 2), 16)).concat(255);
const PAL = {
  o: hex('#3a2a26'), w: hex('#f4efe6'), s: hex('#cfc3b0'), d: hex('#a8987f'), r: hex('#d63c2f'), y: hex('#e8a13a'), k: hex('#1a1416'),
  // pato
  O: hex('#2a2420'), g: hex('#3f8f4e'), G: hex('#22603a'), b: hex('#9a7652'), B: hex('#6e5238'), c: hex('#e9dcc2'), W: hex('#f6f6f2'),
  // mariposa (blanca, se tiñe en el juego)
  m: hex('#ffffff'), M: hex('#c9c9d2'), K: hex('#2a2028'),
};

function frame(c, col, row, rows, dx = 0, dy = 0) {
  rows.forEach((line, y) => [...line].forEach((ch, x) => {
    if (ch === '.' || ch === ' ') return;
    const px = col * S + x + dx, py = row * S + y + dy;
    if (x + dx < 0 || x + dx >= S || y + dy < 0 || y + dy >= S) return;
    c.px.set(PAL[ch], (py * c.w + px) * 4);
  }));
}

// --- Gallina: cuerpo (con cola), cabeza aparte para moverla al picotear, patas aparte para el paso ---
const BODY = [
  '................',
  '................',
  '................',
  '................',
  '................',
  '................',
  '.........owwo...',
  '.oo......owwo...',
  '.ows....owwwo...',
  '.owsoooowwwwo...',
  '.owsswwwwwwwo...',
  '..owsswwwwwso...',
  '...odsssssdo....',
  '....oooooo......',
];
const TAIL_UP = ['.oo.............', 'owso............', 'owsso...........'];
const HEAD = ['.rr...', 'orro..', 'owwo..', 'owkwyy', 'owwo..'];
const LEGS = {
  quieta: ['......y.y.......', '.....yy.yy......'],
  pasoA: ['.....y...y......', '....yy...yy.....'],
  pasoB: ['.......yy.......', '......yyy.......'],
};
function hen(c, col, { head = [9, 2], legs = 'quieta', tailUp = false, neck = true }) {
  const body = BODY.map((l, y) => (!neck && y <= 7 ? l.slice(0, 8) + '........' : l));
  frame(c, col, 0, body);
  if (tailUp) frame(c, col, 0, TAIL_UP, 0, 6);
  frame(c, col, 0, ['', '', '', '', '', '', '', '', '', '', '', '', '', ''].concat(LEGS[legs]));
  frame(c, col, 0, HEAD, head[0], head[1]);
}

// --- Pato nadando (la línea del agua queda abajo: el cuerpo termina en la fila 12) ---
const DUCK = [
  '................',
  '................',
  '................',
  '................',
  '..........OOO...',
  '.........OggGO..',
  '.........OgkgyyO',
  '.........OggO...',
  '..O......OWWO...',
  '.ObO.OOOObbbO...',
  '.ObbObbbbbcbbO..',
  '.OBbbbbbbbcbbO..',
  '..OBBBBBBBBBO...',
  '...OOOOOOOOO....',
];
const DUCK_DIVE = [
  '................',
  '................',
  '................',
  '................',
  '................',
  '................',
  '..O.............',
  '.ObO............',
  '.ObbO...........',
  '.ObbbOOOOO......',
  '..ObbbbbbbOO....',
  '..OBbbbbbcbbO...',
  '...OBBBBBBBBO...',
  '....OOOOOOOO....',
];

// --- Mariposa (alas blancas con sombra, cuerpo oscuro), centrada en el cuadro ---
const WINGS = {
  abiertas: ['mm..K..mm', 'mMm.K.mMm', '.mmmKmmm.', '.mMmKmMm.', '..m.K.m..'],
  medias: ['.m..K..m.', '.mm.K.mm.', '..mmKmm..', '..mMKMm..', '....K....'],
  cerradas: ['....Km...', '....Kmm..', '....KmM..', '....Km...', '....K....'],
};

const c = canvas(S * 6, S * 3);
hen(c, 0, {});
hen(c, 1, { tailUp: true });
hen(c, 2, { legs: 'pasoA' });
hen(c, 3, { legs: 'pasoB' });
hen(c, 4, { head: [10, 6], neck: false });
hen(c, 5, { head: [10, 9], neck: false, tailUp: true });
frame(c, 0, 1, DUCK);
frame(c, 1, 1, DUCK, 0, 1);
frame(c, 2, 1, DUCK_DIVE);
['abiertas', 'medias', 'cerradas'].forEach((k, i) => frame(c, i, 2, WINGS[k], 4, 5));
const out = path.join(ROOT, 'assets/propio/animales.png');
encode(out, c);
console.log('animales:', path.relative(ROOT, out), `${c.w}×${c.h}`);
