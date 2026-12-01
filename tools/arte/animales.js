// Animales de la región, dibujados por código a escala de los personajes LPC (una gallina llega a la rodilla):
// assets/propio/animales.png, cuadros de 32×32, todos mirando a la derecha (el juego los espeja).
//   node tools/arte/animales.js
// Filas:
//   0  gallina: quieta, quieta con la cola arriba, paso A, paso B, picotea (cabeza baja), picotea (al piso)
//   1  pato nadando: arriba, abajo (se mece), cabeza bajo el agua
//   2  mariposa: alas abiertas, a medias, cerradas (blanca: el juego la tiñe)
// Estilo LPC: volumen con luz desde arriba a la izquierda, plumas, contorno oscuro de 1 px, sin suavizado.
const path = require('path');
const { encode, canvas } = require('./png.js');
const ROOT = path.resolve(__dirname, '../..');
const S = 32;
const hex = h => [1, 3, 5].map(i => parseInt(h.slice(i, i + 2), 16)).concat(255);
const c = canvas(S * 6, S * 3);
let ox = 0, oy = 0;
const put = (x, y, col) => { x = Math.round(x); y = Math.round(y); if (x < 0 || y < 0 || x >= S || y >= S) return; c.px.set(col, ((oy + y) * c.w + ox + x) * 4); };
const get = (x, y) => (x < 0 || y < 0 || x >= S || y >= S) ? 0 : c.px[((oy + y) * c.w + ox + x) * 4 + 3];
// Elipse con luz: más clara arriba a la izquierda, más oscura abajo a la derecha.
const blob = (cx, cy, rx, ry, ramp) => {
  for (let y = Math.floor(cy - ry); y <= cy + ry; y++) for (let x = Math.floor(cx - rx); x <= cx + rx; x++) {
    const dx = (x + 0.5 - cx) / rx, dy = (y + 0.5 - cy) / ry, d = dx * dx + dy * dy;
    if (d > 1) continue;
    const l = -dx * 0.6 - dy * 0.8 + (1 - d) * 0.4;
    put(x, y, ramp[l > 0.55 ? 3 : l > 0.1 ? 2 : l > -0.45 ? 1 : 0]);
  }
};
const outline = col => {
  const pts = [];
  for (let y = 0; y < S; y++) for (let x = 0; x < S; x++) if (!get(x, y) && (get(x - 1, y) || get(x + 1, y) || get(x, y - 1) || get(x, y + 1))) pts.push([x, y]);
  pts.forEach(([x, y]) => put(x, y, col));
};
const OUT = hex('#2a1d18');
const WHITE = [hex('#b9ab98'), hex('#d8cdbd'), hex('#eee6da'), hex('#fffaf2')];
const SHADOW = hex('#a1937f');
const RED = [hex('#9e2a20'), hex('#c8392b'), hex('#e0563f'), hex('#f07a5e')];
const YEL = hex('#e8a13a'), YEL_D = hex('#b8741f');

// --- Gallina ---
function hen(col, { pose = 'quieta', legs = 0, tailUp = false }) {
  ox = col * S; oy = 0;
  const peck = pose === 'pica' ? 1 : pose === 'pica2' ? 2 : 0;
  // Patas
  const lx = [13, 17];
  const lo = legs === 1 ? [-1, 1] : legs === 2 ? [1, -1] : [0, 0];
  lx.forEach((x, i) => { for (let y = 25; y < 29; y++) put(x + lo[i], y, YEL_D); put(x + lo[i] - 1, 29, YEL); put(x + lo[i], 29, YEL); put(x + lo[i] + 1, 29, YEL); });
  // Cola
  const ty = tailUp ? -2 : 0;
  blob(6, 15 + ty, 3.5, 5, WHITE); blob(5, 12 + ty, 2, 3, WHITE);
  // Cuerpo y ala con plumas
  blob(14, 19, 8.5, 6.5, WHITE);
  blob(13, 19, 5, 3.5, [SHADOW, WHITE[0], WHITE[1], WHITE[2]]);
  for (const [x, y] of [[10, 19], [12, 20], [14, 20], [16, 19], [11, 21], [15, 21]]) put(x, y, SHADOW);
  // Cuello y cabeza (bajan al picotear)
  const hx = 21 + peck * 2, hy = 11 + peck * 5;
  blob(19 + peck, 15 + peck * 2, 3, 4, WHITE);
  blob(hx, hy, 3.6, 3.4, WHITE);
  // Cresta, barba, pico y ojo
  for (const [dx, dy] of [[-2, -4], [0, -5], [2, -4], [-1, -4], [1, -4]]) put(hx + dx, hy + dy, RED[dx === 0 ? 2 : 1]);
  put(hx, hy - 5, RED[3]);
  put(hx + 2, hy + 3, RED[1]); put(hx + 2, hy + 4, RED[0]);
  put(hx + 4, hy, YEL); put(hx + 5, hy + 1, YEL); put(hx + 4, hy + 1, YEL_D);
  put(hx + 1, hy - 1, hex('#1a1214')); put(hx + 1, hy - 2, hex('#ffffff'));
  outline(OUT);
}

// --- Pato nadando (el cuerpo termina en la línea del agua) ---
const BROWN = [hex('#5e4430'), hex('#7d5c40'), hex('#9a7652'), hex('#b8946c')];
const GREEN = [hex('#18452a'), hex('#22603a'), hex('#2f7f4c'), hex('#5aa86e')];
function duck(col, { bob = 0, dive = false }) {
  ox = col * S; oy = S;
  if (dive) {
    blob(14, 22 + bob, 8, 5, BROWN);
    blob(8, 17 + bob, 3, 4, BROWN); blob(7, 14 + bob, 2, 2, BROWN);
    for (let x = 8; x < 22; x++) put(x, 26 + bob, hex('#3f6f84'));
  } else {
    blob(14, 21 + bob, 10, 5.5, BROWN);
    blob(12, 20 + bob, 6, 3, [BROWN[0], BROWN[1], hex('#c9b59a'), hex('#e0d2bc')]);
    blob(4, 18 + bob, 2.5, 2.5, BROWN);
    put(3, 16 + bob, hex('#2a2a2a')); put(4, 16 + bob, hex('#ffffff'));
    blob(22, 14 + bob, 2.4, 3.5, BROWN);
    for (let x = 20; x < 25; x++) put(x, 17 + bob, hex('#f4f4ee'));
    blob(23, 10 + bob, 3.6, 3.4, GREEN);
    put(27, 10 + bob, hex('#e8b03a')); put(28, 11 + bob, hex('#e8b03a')); put(27, 11 + bob, hex('#c48c22')); put(28, 10 + bob, hex('#f0c050'));
    put(24, 9 + bob, hex('#0f1a12')); put(24, 8 + bob, hex('#ffffff'));
  }
  outline(OUT);
}

// --- Mariposa (blanca con sombra, cuerpo oscuro), centrada ---
const WINGS = {
  abiertas: ['mm..K..mm', 'mMm.K.mMm', '.mmmKmmm.', '.mMmKmMm.', '..m.K.m..'],
  medias: ['.m..K..m.', '.mm.K.mm.', '..mmKmm..', '..mMKMm..', '....K....'],
  cerradas: ['....Km...', '....Kmm..', '....KmM..', '....Km...', '....K....'],
};
const PAL = { m: hex('#ffffff'), M: hex('#c9c9d2'), K: hex('#2a2028') };

hen(0, {});
hen(1, { tailUp: true });
hen(2, { legs: 1 });
hen(3, { legs: 2 });
hen(4, { pose: 'pica' });
hen(5, { pose: 'pica2', tailUp: true });
duck(0, {});
duck(1, { bob: 1 });
duck(2, { dive: true });
['abiertas', 'medias', 'cerradas'].forEach((k, i) => {
  ox = i * S; oy = 2 * S;
  WINGS[k].forEach((line, y) => [...line].forEach((ch, x) => { if (PAL[ch]) put(x + 12, y + 13, PAL[ch]); }));
});
const out = path.join(ROOT, 'assets/propio/animales.png');
encode(out, c);
console.log('animales:', path.relative(ROOT, out), `${c.w}×${c.h}`);
