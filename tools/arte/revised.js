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
// Nombres comparables: sin "(all seasons)", sin espacios, guiones ni comas, en minúscula.
const norm = s => s.toLowerCase().replace(/\(.*?\)/g, '').replace(/[^a-z0-9]+/g, '');

// Archivos cuyo nombre no coincide con su entrada del Credits.txt (revisados a mano el 2026-11-30, todos OGA-BY 3.0).
const ALIAS = {
  'Beds, Single  A': 'Single Beds A',
  'Beds, Single B': 'Single Beds B',
  'Table, Rough Wood': 'Tables, Rough Wood',
  'Wood Bridge A - No Rails': 'Wood Bridge A (rails, no rails)',
};

function credit(png) {
  const abs = path.isAbsolute(png) ? png : path.join(DIR, png);
  // El Credits.txt puede estar en la carpeta del PNG o en una de arriba (Doors/32x64px Doors/...).
  let dir = path.dirname(abs), creditsFile = null;
  while (dir.startsWith(DIR)) {
    if (fs.existsSync(path.join(dir, 'Credits.txt'))) { creditsFile = path.join(dir, 'Credits.txt'); break; }
    dir = path.dirname(dir);
  }
  if (!creditsFile) return null;
  const file = path.basename(abs, '.png');
  const base = norm(ALIAS[file] || file);
  const entries = parse(creditsFile);
  // Una entrada puede nombrar varias piezas ("12-Panel Door, 15-Panel Door"); gana el nombre más largo que coincida.
  const cands = [];
  for (const e of entries) for (const alt of e.name.split(',')) {
    const n = norm(alt);
    if (n && (base === n || base.startsWith(n) || n.startsWith(base))) cands.push([n.length, e]);
  }
  const hit = cands.sort((a, b) => b[0] - a[0])[0]?.[1];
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
