// Deja al lado de cada archivo una copia comprimida (.gz, nivel 9). La página del juego (web/shell.html) baja el .gz
// y lo descomprime en el navegador; si no está, baja el original.
// Uso: node tools/web/comprimir.js <archivo> [<archivo> ...]
const fs = require('fs');
const zlib = require('zlib');
for (const f of process.argv.slice(2)) {
  const raw = fs.readFileSync(f);
  const gz = zlib.gzipSync(raw, { level: 9 });
  fs.writeFileSync(f + '.gz', gz);
  console.log(`${f}.gz: ${(raw.length / 1048576).toFixed(1)} MB -> ${(gz.length / 1048576).toFixed(1)} MB`);
}
