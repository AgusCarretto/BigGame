// Símbolos que le faltan a la letra del juego (Pixel Operator HB): flechas, tilde, cruz y ▶ (seguir), dibujados en su misma
// grilla de 16 px (línea de base en la fila 13, números de 9 px de alto, trazo de 2 px). Salen como una fuente de
// mapa de bits (BMFont: .fnt de texto + .png) que assets/fonts/ui.tres usa de respaldo, así "Daño 5 → 7" se ve
// nítido también en la web (donde no hay fuentes del sistema que tapen el hueco).
// uso: node tools/arte/simbolos.js  → assets/propio/simbolos.png y simbolos.fnt (siempre igual)
const fs = require('fs'), path = require('path');
const { encode, canvas } = require('./png.js');
const ROOT = path.resolve(__dirname, '../..');

// Cada glifo: código Unicode, avance y filas desde arriba (16 filas; '#' = píxel). Línea de base: fila 13.
const GLIFOS = [
  [0x2192, 11, [ // →
    '', '', '', '', '',
    '.....##...',
    '......##..',
    '.......##.',
    '#########.',
    '#########.',
    '.......##.',
    '......##..',
    '.....##...',
  ]],
  [0x2190, 11, [ // ←
    '', '', '', '', '',
    '...##.....',
    '..##......',
    '.##.......',
    '#########.',
    '#########.',
    '.##.......',
    '..##......',
    '...##.....',
  ]],
  [0x2191, 11, [ // ↑
    '', '', '', '',
    '....##....',
    '...####...',
    '..##..##..',
    '.##.##.##.',
    '....##....',
    '....##....',
    '....##....',
    '....##....',
    '....##....',
  ]],
  [0x2193, 11, [ // ↓
    '', '', '', '',
    '....##....',
    '....##....',
    '....##....',
    '....##....',
    '....##....',
    '.##.##.##.',
    '..##..##..',
    '...####...',
    '....##....',
  ]],
  [0x2713, 11, [ // ✓
    '', '', '', '', '',
    '.........#',
    '........##',
    '.......##.',
    '##....##..',
    '.##..##...',
    '..####....',
    '...##.....',
  ]],
  [0x25B6, 10, [ // ▶ (seguir, en los diálogos; R3.11b)
    '', '', '', '', '', '',
    '##......',
    '####....',
    '######..',
    '########',
    '######..',
    '####....',
    '##......',
  ]],
  [0x2717, 10, [ // ✗
    '', '', '', '', '',
    '##....##',
    '.##..##.',
    '..####..',
    '...##...',
    '..####..',
    '.##..##.',
    '##....##',
  ]],
];

const H = 16, BASE = 13;
const W = Math.max(...GLIFOS.map(g => Math.max(...g[2].map(r => r.length))));
const img = canvas(W * GLIFOS.length + GLIFOS.length, H);
const lines = [
  'info face="Simbolos" size=16 bold=0 italic=0 charset="" unicode=1 stretchH=100 smooth=0 aa=1 padding=0,0,0,0 spacing=1,1 outline=0',
  `common lineHeight=${H} base=${BASE} scaleW=${img.w} scaleH=${H} pages=1 packed=0 alphaChnl=0 redChnl=4 greenChnl=4 blueChnl=4`,
  'page id=0 file="simbolos.png"',
  `chars count=${GLIFOS.length}`,
];
GLIFOS.forEach(([code, adv, rows], i) => {
  const x0 = i * (W + 1);
  const w = Math.max(...rows.map(r => r.length));
  rows.forEach((row, y) => [...row].forEach((ch, x) => {
    if (ch === '#') img.px.set([255, 255, 255, 255], ((y * img.w) + x0 + x) * 4);
  }));
  lines.push(`char id=${code} x=${x0} y=0 width=${w} height=${H} xoffset=0 yoffset=0 xadvance=${adv} page=0 chnl=15`);
});
const out = path.join(ROOT, 'assets/propio');
encode(path.join(out, 'simbolos.png'), img);
fs.writeFileSync(path.join(out, 'simbolos.fnt'), lines.join('\n') + '\n');
console.log(`simbolos: ${GLIFOS.length} glifos (${GLIFOS.map(g => String.fromCodePoint(g[0])).join(' ')})`);
