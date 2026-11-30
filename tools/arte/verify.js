// Verificación antes del commit: registro de licencias, enlaces y rutas
const fs = require('fs'), path = require('path'); const R = process.argv[2];
function parse(t) { return t.trim().split('\n').map(line => { const o = []; let f = '', q = false; for (let i = 0; i < line.length; i++) { const c = line[i]; if (q) { if (c === '"') { if (line[i + 1] === '"') { f += '"'; i++; } else q = false; } else f += c; } else if (c === '"') q = true; else if (c === ',') { o.push(f); f = ''; } else f += c; } o.push(f); return o; }); }
const [h, ...rows] = parse(fs.readFileSync(path.join(R, 'docs/arte-licencias.csv'), 'utf8'));
console.log('columnas', h.length, 'filas', rows.length, 'filas mal formadas', rows.filter(r => r.length !== h.length).length, 'ids repetidos', rows.length - new Set(rows.map(r => r[0])).size);
const chars = ['protagonista', 'armadura', 'arma', 'amuleto', 'npc'];
console.log('personajes con licencia no permitida', rows.filter(r => chars.includes(r[1]) && !/^(CC0|OGA-BY)/.test(r[3])).map(r => r[0]));
const missing = [];
// Un archivo con espacios en el nombre (LPC Revised) es una sola ruta; si no existe entera, se separa por espacios.
const pathsOf = f => fs.existsSync(path.join(R, 'assets_src/lpc', f)) ? [f] : f.split(' ');
for (const r of rows) for (const p of pathsOf(r[2]).filter(p => /\.png$|\/$/.test(p))) if (!fs.existsSync(path.join(R, 'assets_src/lpc', p))) missing.push(r[0] + ' ' + p);
console.log('rutas inexistentes', missing);
const doc = fs.readFileSync(path.join(R, 'docs/arte-inventario.md'), 'utf8');
console.log('enlaces rotos', [...doc.matchAll(/\]\(([^)#:]+)\)/g)].map(m => m[1]).filter(l => !fs.existsSync(path.join(R, 'docs', l))));
const ids = new Set(rows.map(r => r[0]));
console.log('piezas citadas en el inventario sin fila', [...new Set([...doc.matchAll(/`((?:weapon|heads|torso|legs|feet|hat|cape|beards|dress|facial|face)_[a-z0-9_]+)`/g)].map(m => m[1]))].filter(i => !ids.has(i)));
console.log('prioridad 1:', rows.filter(r => r[5] === '1').map(r => r[0]).join(' '));
