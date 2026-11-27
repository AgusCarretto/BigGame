// Analiza el generador LPC: licencias por PNG y catálogo de sheet_definitions.
const fs = require('fs'), path = require('path');
const G = process.argv[2], OUT = process.argv[3];

function parseCsv(t) {
  const rows = []; let row = [], f = '', q = false;
  for (let i = 0; i < t.length; i++) {
    const c = t[i];
    if (q) { if (c === '"') { if (t[i + 1] === '"') { f += '"'; i++; } else q = false; } else f += c; }
    else if (c === '"') q = true;
    else if (c === ',') { row.push(f); f = ''; }
    else if (c === '\n') { row.push(f); rows.push(row); row = []; f = ''; }
    else if (c !== '\r') f += c;
  }
  if (f || row.length) { row.push(f); rows.push(row); }
  return rows;
}
function walk(d, ext, out = []) {
  for (const e of fs.readdirSync(d, { withFileTypes: true })) {
    const p = path.join(d, e.name);
    if (e.isDirectory()) walk(p, ext, out); else if (p.endsWith(ext)) out.push(p);
  }
  return out;
}
const allowed = l => /^(CC0|OGA-BY|CC-BY-SA|CC-BY)(\b|\+| |$)/i.test(l.trim());
const noSA = l => /^(CC0|OGA-BY|CC-BY(?!-SA))/i.test(l.trim());

const rows = parseCsv(fs.readFileSync(path.join(G, 'CREDITS.csv'), 'utf8')).slice(1).filter(r => r[0]);
const cred = new Map(), tokens = {};
for (const r of rows) {
  const lic = (r[3] || '').split(',').map(s => s.trim()).filter(Boolean);
  cred.set(r[0], { lic, authors: r[2], urls: r[4] });
  for (const l of lic) tokens[l] = (tokens[l] || 0) + 1;
}
const SS = path.join(G, 'spritesheets');
const pngs = walk(SS, '.png').map(p => path.relative(SS, p).replace(/\\/g, '/'));
// 2º nivel: créditos por carpeta de sheet_definitions (lo que usa la web del generador)
const dirCred = new Map();
for (const jf of walk(path.join(G, 'sheet_definitions'), '.json'))
  for (const c of JSON.parse(fs.readFileSync(jf, 'utf8')).credits || [])
    dirCred.set(c.file.replace(/\/$/, ''), { lic: c.licenses.map(x => x.trim()), authors: c.authors.join(','), urls: c.urls.join(',') });
let viaDir = 0;
const find = p => {
  const hit = cred.get(p) || cred.get(path.posix.dirname(p) + '.png');
  if (hit) return hit;
  for (let d = p; d !== '.'; d = path.posix.dirname(d)) if (dirCred.has(d)) return dirCred.get(d);
};
const noCred = pngs.filter(p => !find(p));
viaDir = pngs.filter(p => !cred.get(p) && !cred.get(path.posix.dirname(p) + '.png') && find(p)).length;
console.log('acreditados solo por carpeta (JSON)', viaDir, 'PNG sin opción permitida', pngs.filter(p => find(p) && !find(p).lic.some(allowed)).length);
const gplOnly = [...cred].filter(([, v]) => v.lic.length && !v.lic.some(allowed)).map(([k]) => k);
const empty = [...cred].filter(([, v]) => !v.lic.length).map(([k]) => k);
const withNoSA = pngs.filter(p => find(p)?.lic.some(noSA)).length;

// Catálogo
const SD = path.join(G, 'sheet_definitions');
const defs = [];
for (const f of walk(SD, '.json')) {
  if (path.basename(f).startsWith('meta')) continue;
  const j = JSON.parse(fs.readFileSync(f, 'utf8'));
  const layers = Object.keys(j).filter(k => /^layer_\d+$/.test(k)).map(k => j[k]);
  if (!layers.length) continue;
  const bodies = new Set(), dirs = [];
  for (const l of layers) for (const [k, v] of Object.entries(l)) {
    if (k === 'zPos' || k === 'custom_animation' || k === 'is_mask' || typeof v !== 'string') continue;
    bodies.add(k); dirs.push(v);
  }
  // PNGs que usa la definición (rutas con plantilla ${...} se cortan en la plantilla)
  const used = pngs.filter(p => dirs.some(d => p.startsWith(d.split('${')[0])));
  const licOk = used.filter(p => find(p)?.lic.some(allowed)).length;
  const lics = new Set(); (j.credits || []).forEach(c => c.licenses.forEach(l => lics.add(l.trim())));
  const entryNoSA = (j.credits || []).length && j.credits.every(c => c.licenses.some(noSA));
  const entryOk = (j.credits || []).every(c => c.licenses.some(allowed));
  defs.push({
    file: path.relative(SD, f).replace(/\\/g, '/'), name: j.name, type: j.type_name || '',
    bodies: [...bodies], anims: j.animations || [], variants: (j.variants || []).length,
    recolors: j.recolors ? JSON.stringify(j.recolors).slice(0, 200) : '',
    z: layers.map(l => l.zPos), custom: [...new Set(layers.map(l => l.custom_animation).filter(Boolean))],
    lics: [...lics], entryOk, entryNoSA, png: used.length, licOk,
    authors: [...new Set((j.credits || []).flatMap(c => c.authors))], dirs,
  });
}
fs.writeFileSync(OUT, JSON.stringify(defs, null, 1));
console.log('filas CSV', rows.length, 'PNG', pngs.length);
console.log('tokens de licencia', tokens);
const by = {}; for (const p of noCred) { const k = p.split('/').slice(0, 4).join('/'); by[k] = (by[k] || 0) + 1; }
console.log('PNG sin crédito', noCred.length, Object.entries(by).sort((a, b) => b[1] - a[1]).slice(0, 40), noCred.slice(0, 8));
console.log('solo GPL u otra no permitida', gplOnly.length, gplOnly.slice(0, 30));
console.log('filas sin licencia', empty.length, empty.slice(0, 10));
console.log('PNG con opción sin share-alike (CC0/OGA-BY/CC-BY)', withNoSA);
console.log('definiciones', defs.length, 'con alguna entrada no permitida', defs.filter(d => !d.entryOk).map(d => d.file));
const t = {}; for (const d of defs) { const k = d.file.split('/')[0]; t[k] = (t[k] || 0) + 1; } console.log(t);
