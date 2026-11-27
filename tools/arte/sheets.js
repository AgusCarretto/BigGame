// Hojas de contacto: monstruos, íconos (con grilla) y recortes de tiles
const path = require('path'), fs = require('fs');
const { decode, encode, canvas, blit } = require('./png.js');
const L = process.argv[2], OUT = path.join(L, '_previews'), BG = [54, 62, 74, 255];
const M = path.join(L, 'monsters/lpc-monsters');
const mons = fs.readdirSync(M).filter(f => f.endsWith('.png')).map(f => [f, decode(path.join(M, f))]);
let H = 0; for (const [, i] of mons) H += i.h + 8;
const c = canvas(800, H, BG); let y = 0;
for (const [n, i] of mons) { blit(c, i, 0, 0, i.w, i.h, 0, y); console.log(n, i.w, i.h, 'a partir de y=' + y); y += i.h + 8; }
encode(path.join(OUT, 'monstruos.png'), c);
const it = decode(path.join(L, 'items-effects/ItemsAndEffects/items1.png'));
const g = canvas(16 * 99, 11 * 99, BG);
for (let r = 0; r < 11; r++) for (let k = 0; k < 16; k++) blit(g, it, k * 32, r * 32, 32, 32, k * 99, r * 99, 3);
encode(path.join(OUT, 'objetos-grilla.png'), g);
const at = decode(path.join(L, 'tile-atlas/base_out_atlas.png'));
const t = canvas(1200, 600, BG);
blit(t, at, 384, 384, 400, 300, 0, 0, 2); blit(t, at, 768, 640, 256, 200, 800, 0, 1);
encode(path.join(OUT, 'tiles-recorte.png'), t);
