// Genera docs/arte-catalogo-lpc.md (anexo) a partir de sheet_definitions.
// uso: node gen.js <defs2.json> <generator> <salida.md> <commit>
const fs = require('fs'), path = require('path');
const [IN, G, OUT, COMMIT] = process.argv.slice(2);
const defs = JSON.parse(fs.readFileSync(IN, 'utf8'));
const BODY = { male: 'H', female: 'M', teen: 'T', child: 'N', muscular: 'Mu', pregnant: 'E' };
const OK = /^(CC0|OGA-BY|CC-BY)/;
const raw = d => JSON.parse(fs.readFileSync(path.join(G, 'sheet_definitions', d.file), 'utf8'));
// Una animación cuenta como cubierta si existe estándar o en hoja especial (oversize / 128)
const covers = {
  idle: a => a.includes('idle'), walk: a => a.some(x => /^walk/.test(x)),
  ataque: a => a.some(x => /(slash|thrust|shoot|spellcast)/.test(x)), hurt: a => a.includes('hurt'),
};
const DEFAULTS = ['spellcast', 'thrust', 'walk', 'slash', 'shoot', 'hurt'];
const rows = defs.map(d => {
  const j = raw(d), cr = j.credits || [], a = d.anims.length ? d.anims : DEFAULTS;
  const sets = cr.map(c => c.licenses.map(l => l.trim()).filter(l => OK.test(l)));
  const common = sets.length ? sets.reduce((x, y) => x.filter(l => y.includes(l))) : [];
  return {
    cat: d.file.split('/').slice(0, 2).join('/').replace(/\.json$/, ''),
    id: d.file.split('/').pop().replace('.json', ''), name: d.name,
    bodies: d.bodies.map(b => BODY[b] || b).join(' '),
    miss: Object.keys(covers).filter(k => !covers[k](a)).join(', ') || '—',
    color: j.recolors ? 'paleta' : (j.variants?.length > 1 ? `${j.variants.length} variantes` : '—'),
    lic: common.length ? common.join(', ') : 'ver CREDITS.csv (varía por archivo): ' + [...new Set(sets.flat())].join(', '),
    authors: [...new Set(cr.flatMap(c => c.authors))].join(', '),
  };
});
const AUD = JSON.parse(fs.readFileSync(process.env.AUDIT));
rows.forEach(r => { r.apta = AUD[r.id]?.apta ? 'sí' : '**no**'; });
console.log('aptas en catálogo', rows.filter(r => r.apta === 'sí').length, 'de', rows.length);
const esc = s => String(s).replace(/\|/g, '/');
let md = `# Anexo: catálogo completo del generador LPC

Generado automáticamente desde \`sheet_definitions/\` del generador (commit ${COMMIT}). Resumen y recomendaciones: [arte-inventario.md](arte-inventario.md).

- **Cuerpos:** H hombre, M mujer, T adolescente, N niño, Mu musculoso, E embarazada.
- **Faltan:** cuáles de idle / walk / ataque / hurt no declara la pieza. "—" = las cuatro.
- **Licencias:** solo las permitidas por el GDD. Se omiten GPL y OGA-SA aunque el original también las ofrezca. El detalle por archivo (con URL de origen) está en \`CREDITS.csv\` y en \`sheet_definitions/\`.
- **Personajes:** si la pieza sirve para protagonista, NPCs y cosméticos: todos sus archivos, en los cuerpos hombre, mujer, adolescente y niño, ofrecen CC0 u OGA-BY (verificado archivo por archivo).
- Los escudos con patrón heráldico van agrupados en una sola fila.
`;
const shields = rows.filter(r => /^shield_heater.*pattern/.test(r.id));
const list = rows.filter(r => !shields.includes(r));
if (shields.length) list.push({ ...shields[0], id: `shield_heater*_pattern_* (${shields.length})`, name: 'Escudos heater con patrón', authors: [...new Set(shields.flatMap(r => r.authors.split(', ')))].join(', ') });
const cats = [...new Set(list.map(r => r.cat))].sort();
for (const c of cats) {
  md += `\n## ${c}\n\n| Pieza | Cuerpos | Faltan | Color | Personajes | Licencias | Autores |\n|---|---|---|---|---|---|---|\n`;
  for (const r of list.filter(r => r.cat === c)) md += `| \`${r.id}\` | ${r.bodies} | ${r.miss} | ${r.color} | ${r.apta} | ${esc(r.lic)} | ${esc(r.authors)} |\n`;
}
fs.writeFileSync(OUT, md);
console.log('filas', list.length, 'KB', (md.length / 1024) | 0, 'sin licencia común', rows.filter(r => r.lic.startsWith('ver ')).map(r => r.id));
