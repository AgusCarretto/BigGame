// Auditoría estricta: una pieza sirve para personajes solo si TODOS sus PNG tienen opción CC0 u OGA-BY.
// uso: node audit.js <generator> <salida.json>
const fs = require('fs'), path = require('path');
const [G, OUT] = process.argv.slice(2);
const SS = path.join(G, 'spritesheets'), SD = path.join(G, 'sheet_definitions');
const walk = (d, ext, out = []) => { for (const e of fs.readdirSync(d, { withFileTypes: true })) { const p = path.join(d, e.name); if (e.isDirectory()) walk(p, ext, out); else if (p.endsWith(ext)) out.push(p); } return out; };
function parseCsv(t) {
  const rows = []; let row = [], f = '', q = false;
  for (let i = 0; i < t.length; i++) { const c = t[i];
    if (q) { if (c === '"') { if (t[i + 1] === '"') { f += '"'; i++; } else q = false; } else f += c; }
    else if (c === '"') q = true; else if (c === ',') { row.push(f); f = ''; }
    else if (c === '\n') { row.push(f); rows.push(row); row = []; f = ''; } else if (c !== '\r') f += c; }
  return rows;
}
const list = s => s.split(',').map(x => x.trim()).filter(Boolean);
const cred = new Map(parseCsv(fs.readFileSync(path.join(G, 'CREDITS.csv'), 'utf8')).slice(1).filter(r => r[0])
  .map(r => [r[0], { lic: list(r[3] || ''), authors: list(r[2] || ''), urls: list(r[4] || '') }]));
const defs = walk(SD, '.json').filter(f => !path.basename(f).startsWith('meta')).map(f => [f, JSON.parse(fs.readFileSync(f))]);
const dirCred = new Map();
for (const [, j] of defs) for (const c of j.credits || []) dirCred.set(c.file.replace(/\/$/, ''), { lic: c.licenses.map(x => x.trim()), authors: c.authors, urls: c.urls });
const find = p => { const hit = cred.get(p) || cred.get(path.posix.dirname(p) + '.png'); if (hit) return hit; for (let d = p; d !== '.'; d = path.posix.dirname(d)) if (dirCred.has(d)) return dirCred.get(d); };
const pngs = walk(SS, '.png').map(p => path.relative(SS, p).replace(/\\/g, '/'));
const free = l => /^(CC0|OGA-BY)/.test(l);
// Solo cuerpos que usa el juego
const BODIES = ['male', 'female', 'teen', 'child'];
const out = {};
for (const [f, j] of defs) {
  const dirs = new Set();
  for (const k of Object.keys(j).filter(k => /^layer_\d+$/.test(k))) for (const b of BODIES) if (j[k][b]) { const t = j[k][b]; if (!t.includes('${head}')) dirs.add(t); else for (const h of new Set(Object.values(j.replace_in_path.head))) dirs.add(t.replace('${head}', h)); }
  if (!dirs.size) continue;
  const used = pngs.filter(p => [...dirs].some(d => p.startsWith(d)));
  const info = used.map(p => [p, find(p)]);
  const sin = info.filter(([, c]) => !c).length;
  const no = info.filter(([, c]) => c && !c.lic.some(free));
  const credited = info.filter(([, c]) => c);
  // licencia a usar: CC0 si todos la ofrecen, si no OGA-BY (o CC0 por archivo)
  const lic = !credited.length || no.length ? null : credited.every(([, c]) => c.lic.some(l => l.startsWith('CC0'))) ? 'CC0' : [...new Set(credited.map(([, c]) => c.lic.find(l => l.startsWith('OGA-BY')) || c.lic.find(l => l.startsWith('CC0'))))].sort().join(' / ');
  out[path.basename(f, '.json')] = {
    file: path.relative(SD, f).replace(/\\/g, '/'), png: used.length, sinCredito: sin, noAptos: no.length, ejemploNoApto: no[0] ? `${no[0][0]} [${no[0][1].lic.join(', ')}]` : '',
    apta: !!lic, lic, dirs: [...dirs],
    authors: [...new Set(credited.flatMap(([, c]) => c.authors))], urls: [...new Set(credited.flatMap(([, c]) => c.urls))],
  };
}
fs.writeFileSync(OUT, JSON.stringify(out));
const all = Object.entries(out);
console.log('definiciones', all.length, 'aptas CC0/OGA-BY', all.filter(([, v]) => v.apta).length, 'con PNG sin crédito', all.filter(([, v]) => v.sinCredito).map(([k, v]) => `${k}:${v.sinCredito}`).length);
const pick = (process.env.PICK || '').split(' ').filter(Boolean);
console.log('Selección:');
for (const id of pick) { const v = out[id]; console.log(v ? `${v.apta ? 'OK ' : 'NO '} ${id.padEnd(32)} ${v.lic || v.ejemploNoApto}${v.sinCredito ? `  (sin crédito: ${v.sinCredito}/${v.png})` : ''}` : `?? ${id}`); }
console.log('\nArmas de asta, lanza y dagas:');
for (const [k, v] of all.filter(([k]) => /polearm|dagger|longsword|whip|trident|spear/.test(k))) console.log(`${v.apta ? 'OK ' : 'NO '} ${k.padEnd(32)} ${v.lic || v.ejemploNoApto}`);
