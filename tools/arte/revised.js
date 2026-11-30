// Licencias de LPC Revised (ElizaWy): cada carpeta trae un Credits.txt con una entrada por pieza
// ("Barrel", "Lighting, Wall", "Tile"...). credit(png) busca la entrada de un PNG por su nombre.
// uso directo: node tools/arte/revised.js  → lista cada PNG de assets_src/lpc/revised con su licencia
const fs = require('fs'), path = require('path');
const ROOT = path.resolve(__dirname, '../..');
const DIR = path.join(ROOT, 'assets_src/lpc/revised');
const COMMIT = 'f07f7f5892e67c932c68f70bb04472f2c64e46bc';

function parse(file) {
  const lines = fs.readFileSync(file, 'utf8').replace(/\r/g, '').split('\n');
  const entries = [];
  let cur = null;
  for (let i = 0; i < lines.length; i++) {
    const l = lines[i];
    if (/^-{5,}\s*$/.test(lines[i + 1] || '') && l.trim() && !/^\s/.test(l)) {
      cur = { name: l.trim(), artists: '', sources: [], license: '', details: '' };
      entries.push(cur);
      i++;
      continue;
    }
    if (!cur) continue;
    const m = /^\s+(ARTIST\(S\)|SOURCE|LICENSE|DETAILS):\s*(.*)$/.exec(l);
    if (m) {
      if (m[1] === 'SOURCE') cur.sources.push(m[2].trim());
      else if (m[1] === 'LICENSE') cur.license = m[2].trim();
      else if (m[1] === 'ARTIST(S)') cur.artists = m[2].trim();
      else cur.details = m[2].trim();
    }
  }
  return entries;
}

// "Tile A.png" → entrada "Tile A" o, si no está, la más larga que sea prefijo ("Tile").
function credit(png) {
  const abs = path.isAbsolute(png) ? png : path.join(DIR, png);
  const creditsFile = path.join(path.dirname(abs), 'Credits.txt');
  if (!fs.existsSync(creditsFile)) return null;
  const base = path.basename(abs, '.png').toLowerCase();
  const entries = parse(creditsFile);
  const hit = entries.find(e => e.name.toLowerCase() === base)
    || entries.filter(e => base.startsWith(e.name.toLowerCase().replace(/[,\s]+$/, '')) || e.name.toLowerCase().startsWith(base))
      .sort((a, b) => b.name.length - a.name.length)[0];
  if (!hit) return null;
  const rel = path.relative(DIR, abs).replace(/\\/g, '/');
  return {
    licencia: hit.license.replace(/^OGA-by/i, 'OGA-BY'),
    verificacion: `Credits.txt de LPC Revised (entrada "${hit.name}"), commit ${COMMIT.slice(0, 7)}`,
    autores: hit.artists,
    fuentes: [`https://github.com/ElizaWy/LPC/blob/${COMMIT}/${encodeURI(rel)}`, ...hit.sources].join(' '),
  };
}

module.exports = { parse, credit, DIR, COMMIT };

if (require.main === module) {
  const walk = d => fs.readdirSync(d, { withFileTypes: true }).flatMap(e => e.isDirectory() ? walk(path.join(d, e.name)) : [path.join(d, e.name)]);
  for (const f of walk(DIR).filter(f => f.endsWith('.png'))) {
    const c = credit(f);
    console.log(`${c ? c.licencia.padEnd(28) : 'SIN ENTRADA'.padEnd(28)} ${path.relative(DIR, f)}  ${c ? '| ' + c.autores : ''}`);
  }
}
