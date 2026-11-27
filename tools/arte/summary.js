// Resumen del catálogo a partir de defs.json
const fs = require('fs');
const defs = JSON.parse(fs.readFileSync(process.argv[2], 'utf8'));
const G = process.argv[3];
const path = require('path');
// Mejor licencia disponible para TODAS las capas de la pieza
const best = d => {
  const cr = JSON.parse(fs.readFileSync(path.join(G, 'sheet_definitions', d.file), 'utf8')).credits || [];
  const has = re => cr.length && cr.every(c => c.licenses.some(l => re.test(l.trim())));
  return has(/^CC0/) ? 'CC0' : has(/^(CC0|OGA-BY)/) ? 'OGA-BY' : has(/^(CC0|OGA-BY|CC-BY(?!-SA))/) ? 'CC-BY' : has(/^(CC0|OGA-BY|CC-BY)/) ? 'CC-BY-SA' : cr.length ? '??' : 'SIN CREDITO';
};
const CORE = ['idle', 'walk', 'run', 'slash', 'thrust', 'shoot', 'spellcast', 'hurt'];
const a = d => d.anims.length ? d.anims : ['spellcast', 'thrust', 'walk', 'slash', 'shoot', 'hurt', 'watering'];
const miss = d => CORE.filter(x => !a(d).includes(x));
const groups = {};
for (const d of defs) {
  d.best = best(d); d.miss = miss(d);
  const g = d.file.split('/').slice(0, 2).join('/').replace(/\.json$/, '');
  (groups[g] ||= []).push(d);
}
fs.writeFileSync(process.argv[4], JSON.stringify(defs));
for (const [g, l] of Object.entries(groups)) {
  console.log(`\n## ${g} (${l.length})`);
  console.log(l.map(d => `${d.file.split('/').pop().replace('.json', '')}[${d.best}|${d.bodies.map(b => b.slice(0, 2)).join('')}|-${d.miss.join(',')}]`).join('; '));
}
const c = {}; for (const d of defs) c[d.best] = (c[d.best] || 0) + 1; console.log(c);
