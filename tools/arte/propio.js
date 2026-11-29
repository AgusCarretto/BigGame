// Arte propio dibujado por código (estilo LPC: contorno oscuro, rampas de 3-4 tonos, luz arriba a la izquierda).
// uso: node tools/arte/propio.js  → assets/propio/*.png (siempre igual)
const fs = require('fs'), path = require('path');
const { encode, canvas } = require('./png.js');
const ROOT = path.resolve(__dirname, '../..');

// Poción roja de 16×16. Cada letra es un color; '.' es transparente.
const POCION = [
  '................',
  '......oooo......',
  '......owwo......',
  '.......oo.......',
  '......oggo......',
  '.....oggggo.....',
  '....ohrrrrro....',
  '...ohhrrrrrdo...',
  '...ohrrrrrrdo...',
  '...orrrrrrrdo...',
  '...orrrrrrddo...',
  '...odrrrrrddo...',
  '....oddddddo....',
  '.....oooooo.....',
  '................',
  '................',
];
const PAL = {
  o: [52, 28, 39, 255],   // contorno
  w: [196, 160, 112, 255], // corcho
  g: [170, 200, 220, 255], // vidrio del cuello
  h: [255, 196, 180, 255], // brillo
  r: [212, 52, 64, 255],   // líquido
  d: [140, 28, 52, 255],   // sombra del líquido
};

function draw(rows, file) {
  const c = canvas(rows[0].length, rows.length);
  rows.forEach((row, y) => [...row].forEach((ch, x) => { if (PAL[ch]) c.px.set(PAL[ch], (y * c.w + x) * 4); }));
  const out = path.join(ROOT, file);
  fs.mkdirSync(path.dirname(out), { recursive: true });
  encode(out, c);
  console.log('dibujado', file);
}
draw(POCION, 'assets/propio/pocion.png');
