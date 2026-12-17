// Copia al juego solo lo elegido en data/art/seleccion.json y genera los créditos.
//   node tools/arte/importar.js          importa: assets/lpc/**, data/art/parts.json, data/art/tiles.json,
//                                        data/credits.json y CREDITS.md
//   node tools/arte/importar.js --check  no copia nada: falla si un asset del juego no tiene crédito o si
//                                        alguno tiene la licencia sin confirmar (lo corre el export web)
//   node tools/arte/importar.js --check --final  además falla si queda algo PROVISORIO (export para la tienda)
// PROVISORIA: imágenes generadas y voces TTS de prueba (data/art/seleccion.json → provisorios). Sirven para probar
// en itch, pero nunca salen en una versión final: hay que reemplazarlas.
// La licencia de cada pieza sale de docs/arte-licencias.csv (se edita en tools/arte/registry.js).
const fs = require('fs'), path = require('path');
const { decode, encode, canvas, blit } = require('./png.js');

const ROOT = path.resolve(__dirname, '../..');
const LPC = path.join(ROOT, 'assets_src/lpc');
const G = path.join(LPC, 'generator'), SS = path.join(G, 'spritesheets');
const OUT_LPC = 'assets/lpc';
// Todo el arte y el sonido: CC0, OGA-BY o COMERCIAL-VERIFICADA (packs comprados o encargados, con la licencia
// guardada y revisada en docs/licencias/: ver comerciales.js). CC-BY, CC-BY-SA y GPL quedan afuera por la
// cláusula anti-DRM y Play Store. Las fuentes pueden ser SIL OFL; el arte propio no tiene restricciones.
const FREE = /^(CC0|OGA-BY)/;
const COM = require('./comerciales.js');
const comercialOk = (licencia, pack) => licencia === COM.LICENCIA && !!pack && COM.problemas(pack).length === 0;
const PROV = 'PROVISORIA';
const FINAL = process.argv.includes('--final');
const allowed = c => c.licencia === PROV || FREE.test(c.licencia) || comercialOk(c.licencia, c.pack) || c.licencia === 'propio' || (/^SIL OFL/.test(c.licencia) && /\.(ttf|otf|txt)$/i.test(c.archivo));
const rel = p => path.relative(ROOT, p).replace(/\\/g, '/');
const die = msg => { console.error('ERROR: ' + msg); process.exit(1); };

function parseCsv(text) {
  const rows = []; let row = [], cell = '', q = false;
  for (let i = 0; i < text.length; i++) {
    const c = text[i];
    if (q) { if (c === '"' && text[i + 1] === '"') { cell += '"'; i++; } else if (c === '"') q = false; else cell += c; }
    else if (c === '"') q = true;
    else if (c === ',') { row.push(cell); cell = ''; }
    else if (c === '\n') { row.push(cell.replace(/\r$/, '')); rows.push(row); row = []; cell = ''; }
    else cell += c;
  }
  if (cell || row.length) { row.push(cell); rows.push(row); }
  return rows;
}

// --- Créditos: chequeo para el export ---
function check() {
  const credits = JSON.parse(fs.readFileSync(path.join(ROOT, 'data/credits.json'), 'utf8'));
  const byFile = new Map(credits.map(c => [c.archivo, c]));
  const errors = [];
  (function walk(d) {
    for (const e of fs.readdirSync(d, { withFileTypes: true })) {
      const p = path.join(d, e.name);
      if (e.isDirectory()) walk(p);
      else if (/\.(png|ogg|wav|ttf|otf)$/i.test(e.name) && !byFile.has(rel(p))) errors.push(`sin crédito: ${rel(p)}`);
    }
  })(path.join(ROOT, 'assets'));
  for (const c of credits) {
    if (/^sin confirmar/i.test(c.verificacion)) errors.push(`licencia sin confirmar: ${c.archivo} (${c.pieza}: ${c.verificacion})`);
    if (c.licencia === COM.LICENCIA) for (const p of c.pack ? COM.problemas(c.pack) : ['sin "pack" en el crédito']) errors.push(`pack comercial: ${p} (${c.archivo})`);
    else if (!allowed(c)) errors.push(`licencia no permitida (${c.licencia}; solo CC0, OGA-BY o ${COM.LICENCIA}): ${c.archivo} (${c.pieza})`);
    if (!fs.existsSync(path.join(ROOT, c.archivo))) errors.push(`crédito de un archivo que no existe: ${c.archivo}`);
    if (FINAL && c.licencia === PROV) errors.push(`provisorio (hay que reemplazarlo antes de una versión final): ${c.archivo}`);
  }
  const prov = credits.filter(c => c.licencia === PROV).length;
  if (prov && !FINAL) console.log(`Aviso: ${prov} archivo(s) PROVISORIOS (imágenes generadas, voces TTS). El export final (--final) no los deja pasar.`);
  if (errors.length) { errors.forEach(e => console.error('  ' + e)); die(`${errors.length} problema(s) de licencias: no se exporta.`); }
  console.log(`Licencias OK: ${credits.length} archivos con crédito confirmado.`);
}
if (process.argv.includes('--check')) { check(); process.exit(0); }

// --- Registro de licencias ---
const reg = new Map();
{
  const [head, ...rows] = parseCsv(fs.readFileSync(path.join(ROOT, 'docs/arte-licencias.csv'), 'utf8')).filter(r => r[0]);
  for (const r of rows) reg.set(r[0], Object.fromEntries(head.map((h, i) => [h, r[i] || ''])));
  // Los packs comerciales entran directo desde docs/licencias/packs.json (no hace falta regenerar el CSV).
  for (const [id, p] of Object.entries(COM.packs())) if (!reg.has(id))
    reg.set(id, { id, licencia: COM.LICENCIA, verificacion: `revisada a mano por ${p.revisado_por} el ${p.revisado_el}: ${p.licencia}`, autores: p.autores || '', fuentes: p.url || '' });
}
const sel = JSON.parse(fs.readFileSync(path.join(ROOT, 'data/art/seleccion.json'), 'utf8'));
const credits = [];
const credit = (archivo, pieza, extra) => {
  const r = reg.get(pieza);
  if (!r && !extra) die(`la pieza ${pieza} no está en docs/arte-licencias.csv`);
  credits.push(extra ? { archivo, pieza, ...extra } : { archivo, pieza, licencia: r.licencia, verificacion: r.verificacion, autores: r.autores, fuentes: r.fuentes,
    ...(r.licencia === COM.LICENCIA ? { pack: pieza } : {}) });
};
const copied = new Map(); // destino -> pieza
function copy(src, pieza) {
  const dst = path.join(ROOT, OUT_LPC, path.relative(LPC, src));
  if (copied.has(dst)) return rel(dst);
  fs.mkdirSync(path.dirname(dst), { recursive: true });
  fs.copyFileSync(src, dst);
  copied.set(dst, pieza);
  credit(rel(dst), pieza);
  return rel(dst);
}

// --- Definiciones del generador (como compose.js) ---
if (!fs.existsSync(G)) die('falta assets_src/lpc/generator: ver docs/arte-fuentes.md');
const defs = {};
(function walk(d) { for (const e of fs.readdirSync(d, { withFileTypes: true })) { const p = path.join(d, e.name); if (e.isDirectory()) walk(p); else if (p.endsWith('.json') && !e.name.startsWith('meta')) defs[e.name.slice(0, -5)] = JSON.parse(fs.readFileSync(p)); } })(path.join(G, 'sheet_definitions'));
const J = p => JSON.parse(fs.readFileSync(path.join(G, 'palette_definitions', p)));
const hex = s => [1, 3, 5].map(i => parseInt(s.slice(i, i + 2), 16));
function ramp(material, color) {
  const pal = J(`${material}/${material}_ulpc.json`), base = J(`${material}/meta_${material}.json`).base;
  if (!pal[color]) die(`color ${color} no existe en ${material}`);
  return { de: pal[base].map(hex), a: pal[color].map(hex) };
}

// --- Personajes ---
const parts = {};
for (const [id, ch] of Object.entries(sel.personajes)) {
  const capas = [];
  for (const item of ch.piezas) {
    const [name, color] = item.split(':'), d = defs[name];
    if (!d) die(`no existe la definición ${name}`);
    const r = reg.get(name);
    if (!r) die(`${name} no está en docs/arte-licencias.csv`);
    if (!FREE.test(r.licencia)) die(`${id}: ${name} es ${r.licencia}; todo el arte tiene que ser CC0 u OGA-BY`);
    const variant = d.variants?.length ? (color || d.variants[0]).replace(/ /g, '_') : null;
    const rc = d.recolors && (d.recolors.material ? d.recolors : d.recolors.color_1);
    const rampa = rc && color && !variant ? ramp(rc.material, color) : null;
    for (const k of Object.keys(d).filter(k => /^layer_\d+$/.test(k))) {
      const l = d[k]; let dir = l[ch.cuerpo];
      if (!dir) continue;
      dir = dir.replace('${head}', ch.cuerpo === 'female' ? 'female' : 'male');
      const anims = {};
      for (const anim of ch.animaciones) {
        let file, frame = 64;
        if (l.custom_animation) {
          const m = /^(\w+?)_(128|192)$/.exec(l.custom_animation);
          if (!m || m[1] !== anim) continue;
          frame = Number(m[2]);
          file = path.join(SS, dir, `${variant || color}.png`);
        } else {
          file = variant ? path.join(SS, dir, anim, `${variant}.png`) : path.join(SS, dir, `${anim}.png`);
        }
        if (!fs.existsSync(file)) continue;
        const img = decode(file);
        anims[anim] = { png: 'res://' + copy(file, name), frame, frames: img.w / frame, filas: img.h / frame };
      }
      if (Object.keys(anims).length) capas.push({ id: `${name}_${k}`, z: l.zPos, anims, rampa, ...(rampa ? { material: rc.material } : {}) });
    }
  }
  capas.sort((a, b) => a.z - b.z);
  const sinCuerpo = ch.animaciones.filter(a => !capas.some(c => c.anims[a]));
  if (sinCuerpo.length) die(`${id}: ninguna capa tiene ${sinCuerpo.join(', ')}`);
  parts[id] = { capas };
}

// --- Apariencia: colores que se eligen al crear el personaje (rampas de palette_definitions) ---
// cuerpos: los personajes protagonistas; por_defecto: el color con que cada uno está en seleccion.json.
const protas = Object.entries(sel.personajes).filter(([, ch]) => ch.tipo === "protagonista");
const apariencia = { cuerpos: protas.map(([id]) => id), por_defecto: {}, grupos: {} };
for (const [grupo, a] of Object.entries(sel.apariencia || {})) {
  if (grupo.startsWith("_")) continue;
  apariencia.grupos[grupo] = { piezas: a.piezas, colores: a.colores.map(c => ({ id: c, rampa: ramp(a.material, c).a })) };
  for (const [id, ch] of protas) {
    // Cada capa del protagonista que toca este grupo tiene que tener una rampa del mismo material.
    for (const capa of parts[id].capas.filter(c => a.piezas.some(p => c.id.startsWith(p))))
      if (capa.material !== a.material) die(`${id}: la capa ${capa.id} no tiene rampa de ${a.material} (apariencia.${grupo})`);
    const pieza = ch.piezas.find(p => a.piezas.some(pre => p.startsWith(pre)));
    const color = pieza && pieza.split(':')[1];
    if (!a.colores.includes(color)) die(`${id}: el color de ${pieza} no está entre los de apariencia.${grupo}`);
    (apariencia.por_defecto[id] ||= {})[grupo] = color;
  }
}

const freeOrDie = (pieza, what) => {
  const r = reg.get(pieza);
  if (!r) die(`${what}: la pieza ${pieza} no está en docs/arte-licencias.csv`);
  if (r.licencia === COM.LICENCIA) {
    const p = COM.problemas(pieza);
    if (p.length) die(`${what}: el pack comercial ${pieza} no está verificado:\n  ${p.join('\n  ')}`);
  } else if (!FREE.test(r.licencia)) die(`${what}: ${pieza} es ${r.licencia}; todo el arte tiene que ser CC0, OGA-BY o ${COM.LICENCIA}`);
};

// Saca el agua salpicada por fuera de una pileta (la fuente de LPC Revised trae un anillo celeste alrededor): los
// píxeles celestes que quedan a los costados del borde, en cada fila, o debajo de él, en cada columna.
function cleanSplash(c, [px, py, w, h]) {
  const at = (x, y) => (y * c.w + x) * 4;
  const cyan = (x, y) => { const i = at(x, y), r = c.px[i], g = c.px[i + 1], b = c.px[i + 2]; return c.px[i + 3] > 0 && b > r + 30 && g > r + 10; };
  const solid = (x, y) => c.px[at(x, y) + 3] > 0 && !cyan(x, y);
  const clear = (x, y) => c.px.fill(0, at(x, y), at(x, y) + 4);
  for (let y = py; y < py + h; y++) {
    let l = -1, rr = -1;
    for (let x = px; x < px + w; x++) if (solid(x, y)) { if (l < 0) l = x; rr = x; }
    for (let x = px; x < px + w; x++) if (cyan(x, y) && (l < 0 || x < l || x > rr)) clear(x, y);
  }
  for (let x = px; x < px + w; x++) {
    let bottom = -1;
    for (let y = py; y < py + h; y++) if (solid(x, y)) bottom = y;
    for (let y = bottom + 1; y < py + h; y++) if (cyan(x, y)) clear(x, y);
  }
}

// --- Recortes: piezas de un PNG fuente, de 32×32 o de cualquier tamaño ([x, y] o [x, y, w, h]) ---
// Se empaquetan en filas; las piezas de 32×32 quedan alineadas a la grilla (sirven de tiles).
const tiles = {};
for (const r of sel.recortes) {
  freeOrDie(r.pieza, `recorte ${r.id}`);
  const src = decode(path.join(LPC, r.archivo)), S = r.tamano || 32;
  const pieces = Object.entries(r.piezas).map(([n, v]) => [n, v.length === 4 ? v : [v[0], v[1], S, S]]);
  const W = Math.max(8 * S, ...pieces.map(([, p]) => Math.ceil(p[2] / S) * S));
  let x = 0, y = 0, rowH = 0;
  const pos = {};
  for (const [n, [, , w, h]] of pieces) {
    if (x + w > W) { x = 0; y += rowH; rowH = 0; }
    pos[n] = [x, y, w, h];
    x += Math.ceil(w / S) * S;
    rowH = Math.max(rowH, Math.ceil(h / S) * S);
  }
  const c = canvas(W, y + rowH);
  for (const [n, [sx, sy, w, h]] of pieces) {
    if (sx + w > src.w || sy + h > src.h) die(`recorte ${r.id}.${n} se sale de ${r.archivo}`);
    blit(c, src, sx, sy, w, h, pos[n][0], pos[n][1]);
  }
  if (r.limpiar === 'salpicaduras') for (const n of Object.keys(pos)) cleanSplash(c, pos[n]);
  const out = path.join(ROOT, OUT_LPC, 'tiles', `${r.id}.png`);
  fs.mkdirSync(path.dirname(out), { recursive: true });
  encode(out, c);
  credit(rel(out), r.pieza);
  // pie: filas vacías debajo del dibujo de cada pieza (para apoyar el objeto donde termina el dibujo, no el recorte).
  const pie = {};
  for (const [n, [px, py, w, h]] of Object.entries(pos)) {
    let empty = 0;
    for (let yy = py + h - 1; yy >= py; yy--) {
      let any = false;
      for (let xx = px; xx < px + w && !any; xx++) any = c.px[(yy * c.w + xx) * 4 + 3] > 0;
      if (any) break;
      empty++;
    }
    if (empty > 0) pie[n] = empty;
  }
  tiles[r.id] = { png: 'res://' + rel(out), tamano: S, piezas: pos, pie };
}

// --- Hojas sueltas (monstruos que no son del generador): se copian enteras ---
const hojas = {};
for (const h of sel.hojas || []) {
  freeOrDie(h.pieza, `hoja ${h.id}`);
  const src = path.join(LPC, h.archivo), out = path.join(ROOT, OUT_LPC, 'hojas', `${h.id}.png`);
  fs.mkdirSync(path.dirname(out), { recursive: true });
  fs.copyFileSync(src, out);
  copied.set(out, h.pieza);
  credit(rel(out), h.pieza);
  const img = decode(src);
  hojas[h.id] = { png: 'res://' + rel(out), cuadro: h.cuadro, columnas: img.w / h.cuadro, filas: img.h / h.cuadro, animaciones: h.animaciones || {} };
}

// --- Arte propio y externo (fuentes, sonidos) ---
for (const p of sel.propios) {
  if (!fs.existsSync(path.join(ROOT, p.archivo))) die(`falta ${p.archivo}: correr node tools/arte/propio.js`);
  credit(p.archivo, p.pieza, { licencia: 'propio', verificacion: 'arte propio del proyecto', autores: 'Carretto.Inc', fuentes: p.descripcion });
}
for (const e of sel.externos) {
  const src = path.resolve(ROOT, e.origen), dst = path.join(ROOT, e.archivo);
  if (fs.existsSync(src)) {
    fs.mkdirSync(path.dirname(dst), { recursive: true });
    fs.copyFileSync(src, dst);
  } else if (!fs.existsSync(dst)) {
    die(`falta ${e.origen} y no hay copia en ${e.archivo}`);
  } // si no está el origen (otra PC, otra carpeta de Pozo Profundo), se usa la copia que ya está en el repo
  if (e.licencia === COM.LICENCIA) {
    const p = e.pack ? COM.problemas(e.pack) : ['falta "pack"'];
    if (p.length) die(`${e.archivo}: el pack comercial no está verificado:\n  ${p.join('\n  ')}`);
  }
  credit(e.archivo, e.pieza, { licencia: e.licencia, verificacion: e.verificacion, autores: e.autores, fuentes: e.fuentes, ...(e.pack ? { pack: e.pack } : {}) });
}

for (const p of sel.provisorios || []) {
  if (!fs.existsSync(path.join(ROOT, p.archivo))) die(`falta ${p.archivo} (provisorio)`);
  credit(p.archivo, p.pieza, { licencia: PROV, verificacion: 'provisoria: ' + p.origen, autores: p.autores, fuentes: p.descripcion });
}

// --- Limpieza: lo que quedó de una selección anterior se borra ---
(function prune(d) {
  if (!fs.existsSync(d)) return;
  for (const e of fs.readdirSync(d, { withFileTypes: true })) {
    const p = path.join(d, e.name);
    if (e.isDirectory()) { prune(p); if (!fs.readdirSync(p).length) fs.rmdirSync(p); }
    else if (e.name.endsWith('.png') && !copied.has(p) && !credits.some(c => c.archivo === rel(p))) { fs.unlinkSync(p); if (fs.existsSync(p + '.import')) fs.unlinkSync(p + '.import'); }
  }
})(path.join(ROOT, OUT_LPC));

// --- R3.4a: mapas de normales para la luz 2D de la mazmorra (tools/arte/normales.js) ---
// De cada recorte (pieza por pieza), del arte propio de las recetas de la zona 1 (atlas_extra) y de lo que liste
// seleccion.json → "normales". Llevan el mismo crédito que el original (obra derivada: "derivado").
{
  const NORMALES = require('./normales.js');
  const list = new Map();
  const add = (png, piezas) => { const f = png.replace('res://', ''); if (!list.has(f)) list.set(f, { archivo: f, rects: Object.values(piezas || {}) }); };
  for (const t of Object.values(tiles)) add(t.png, t.piezas);
  const recetas = path.join(ROOT, 'data/rooms/zona1/recetas');
  for (const f of fs.readdirSync(recetas).filter(f => f.endsWith('.json'))) {
    const r = JSON.parse(fs.readFileSync(path.join(recetas, f), 'utf8'));
    for (const a of Object.values(r.atlas_extra || {})) add(a.png, a.piezas);
  }
  for (const f of sel.normales || []) add(f, {});
  // R3.5: relieve propio por archivo (seleccion.json → "normales_fuerza"): las columnas, más planas, no se ven verdosas.
  for (const [f, k] of Object.entries(sel.normales_fuerza || {})) if (list.has(f)) list.get(f).fuerza = k;
  let n = 0;
  for (const [orig, dst] of NORMALES.build(ROOT, [...list.values()])) {
    const c = credits.find(c => c.archivo === orig);
    if (!c) die(`normales de ${orig}: el original no tiene crédito`);
    credits.push({ ...c, archivo: dst, derivado: orig });
    n++;
  }
  console.log(`Normales: ${n} mapas en ${NORMALES.OUT}.`);
}

// --- Salidas ---
const json = (f, o) => fs.writeFileSync(path.join(ROOT, f), JSON.stringify(o, null, '\t') + '\n');
json('data/art/parts.json', parts);
json('data/art/tiles.json', tiles);
json('data/art/hojas.json', hojas);
json('data/art/apariencia.json', apariencia);
credits.sort((a, b) => a.archivo.localeCompare(b.archivo));
json('data/credits.json', credits);
const byPiece = new Map();
for (const c of credits) { if (!byPiece.has(c.pieza)) byPiece.set(c.pieza, { ...c, archivos: [] }); byPiece.get(c.pieza).archivos.push(c.archivo); }
const byLic = {};
for (const p of byPiece.values()) (byLic[p.licencia] ||= []).push(p);
// R3.10a: el nombre del juego sale de i18n/textos.csv (GAME_NAME: inglés, español), el único lugar donde está.
const gameName = /^GAME_NAME,([^,\r\n]*),([^\r\n]*)$/m.exec(fs.readFileSync(path.join(ROOT, 'i18n/textos.csv'), 'utf8'));
if (!gameName) die('falta GAME_NAME en i18n/textos.csv');
let md = `# Créditos de ${gameName[2]} (${gameName[1]})\n\nGenerado por \`node tools/arte/importar.js\`: no editar a mano.\n`;
for (const lic of Object.keys(byLic).sort()) {
  md += `\n## ${lic}\n`;
  for (const p of byLic[lic]) md += `\n- **${p.pieza}**: ${p.autores}${p.fuentes ? `\n  - Fuente: ${p.fuentes}` : ''}${/^sin confirmar/i.test(p.verificacion) ? `\n  - Licencia sin confirmar: ${p.verificacion}` : ''}\n  - Archivos: ${p.archivos.length}\n`;
}
fs.writeFileSync(path.join(ROOT, 'CREDITS.md'), md);
console.log(`Importado: ${Object.keys(parts).length} personajes, ${Object.keys(tiles).length} recortes, ${Object.keys(hojas).length} hojas, ${credits.length} archivos con crédito.`);
