// Íconos de 16×16 de la progresión nueva (R3.1, docs/diseno/progresion.md):
// - icono_placa_capitan.png: Placa del Capitán (material de élite, piso 1): un pedazo de escudo de hierro abollado
//   con el borde dorado del Capitán.
// - icono_cristal_mina.png: Cristal de la Mina (material de élite, piso 3): tres prismas celestes.
// - icono_placa_juramento.png: Placa del Juramento (material de élite, piso 5): placa clara con el sol de los Diez.
// - icono_fragmento_corazon.png: un cuarto de corazón rojo con brillo.
// - icono_amuleto_marta.png: el Amuleto de Marta (accesorio): una flor de luna de plata en un cordón.
// Luz arriba a la izquierda, contorno oscuro de 1 px (biblia de arte). Zona 1: nada de violeta.
// Uso: node tools/arte/progresion.js
const path = require('path');
const { encode, canvas } = require('./png.js');
const ROOT = path.resolve(__dirname, '../..');
const out = f => path.join(ROOT, 'assets/propio', f);
const hex = h => [parseInt(h.slice(1, 3), 16), parseInt(h.slice(3, 5), 16), parseInt(h.slice(5, 7), 16), 255];

function draw(file, rows, pal) {
  const c = canvas(16, 16);
  rows.forEach((row, y) => [...row].forEach((ch, x) => {
    if (pal[ch]) c.px.set(pal[ch], (y * 16 + x) * 4);
  }));
  encode(out(file), c);
}

const O = hex('#16100c');

draw('icono_placa_capitan.png', [
  '................',
  '....oooooooo....',
  '...orrrrrrrro...',
  '..orllhhhhhmro..',
  '..orlhhhhmmmro..',
  '..orhhhhmmmdro..',
  '..orhhhmmmddro..',
  '..orhhmmdmmdro..',
  '..ormmmmddddro..',
  '...ormmmdddro...',
  '...ormmddddro...',
  '....ormddro.....',
  '.....orrro......',
  '......ooo.......',
  '................',
  '................',
], { o: O, r: hex('#c8a24a'), l: hex('#d8d4dc'), h: hex('#a8a4b0'), m: hex('#7e7a88'), d: hex('#55525e') });

draw('icono_cristal_mina.png', [
  '................',
  '.......o........',
  '......olo.......',
  '.....ollco...o..',
  '.....olcco..olo.',
  '..o..olccbo.olbo',
  '.olo.olccbo.ocbo',
  '.olbooocbboooccbo',
  '.ocbbolcbboocbbo',
  '.ocbbolcbbo.obo.',
  '.ocbboocbbo.obo.',
  '..obboocboo..o..',
  '..oooooooooooo..',
  '..ossssssssssso.',
  '...oooooooooooo.',
  '................',
].map(r => r.slice(0, 16)), { o: O, l: hex('#e6fbff'), c: hex('#8fdcf0'), b: hex('#3f9cc4'), s: hex('#66574a') });

draw('icono_placa_juramento.png', [
  '................',
  '...oooooooooo...',
  '..ollllllllllo..',
  '..ollhhhhhhhmo..',
  '..olhhhyyhhhmo..',
  '..olhhyyyyhhmo..',
  '..olhyyyyyyhmo..',
  '..olhhyyyyhhmo..',
  '..olhhhyyhhhmo..',
  '..olhhhhhhhhmo..',
  '..ohhhhhhhhmmo..',
  '...ommmmmmmmo...',
  '....oooooooo....',
  '................',
  '................',
  '................',
], { o: O, l: hex('#f2ead8'), h: hex('#cfc4ac'), m: hex('#968a74'), y: hex('#f0c24a') });

draw('icono_fragmento_corazon.png', [
  '................',
  '................',
  '..oooo..........',
  '.ollrro.........',
  'olwlrrro........',
  'olllrrro........',
  'orlrrrrooooo....',
  'orrrrrrrrrdo....',
  '.orrrrrrrddo....',
  '..orrrrrddo.....',
  '...orrrddo......',
  '....ordo........',
  '.....oo.........',
  '................',
  '................',
  '................',
], { o: O, w: hex('#fff4ec'), l: hex('#ff8a8a'), r: hex('#d8333f'), d: hex('#8e1c2a') });

draw('icono_amuleto_marta.png', [
  '................',
  '..oo........oo..',
  '...oc......co...',
  '....oc....co....',
  '.....oc..co.....',
  '......oooo......',
  '.....owwwlo.....',
  '....owlwwlmo....',
  '....owwyywmo....',
  '....olwyylmo....',
  '....owllmmmo....',
  '.....olmmmo.....',
  '......oooo......',
  '................',
  '................',
  '................',
], { o: O, c: hex('#8a6a4a'), w: hex('#eef2f6'), l: hex('#bcc6d2'), m: hex('#7f8a98'), y: hex('#f0d878') });

console.log('progresion: icono_placa_capitan, icono_cristal_mina, icono_placa_juramento, icono_fragmento_corazon, icono_amuleto_marta');
