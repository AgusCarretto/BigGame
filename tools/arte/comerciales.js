// Packs comprados o encargados con licencia comercial: categoría COMERCIAL-VERIFICADA.
// Cada pack está en docs/licencias/packs.json, con su licencia guardada en el repo (docs/licencias/<pack>/),
// revisada a mano, y tiene que permitir juegos comerciales, Play Store y productos hechos con IA.
// La lógica es la misma que la de Credits.pack_problems() (game/credits.gd), que usa tests/licenses_test.gd.
const fs = require('fs'), path = require('path'), crypto = require('crypto');

const ROOT = path.resolve(__dirname, '../..');
const ARCHIVO = 'docs/licencias/packs.json';
const LICENCIA = 'COMERCIAL-VERIFICADA';
const PERMISOS = ['juegos_comerciales', 'play_store', 'hecho_con_ia'];
const CAMPOS = ['nombre', 'autores', 'url', 'licencia', 'licencia_sha256', 'revisado_por', 'revisado_el'];

let cache = null;
function packs() {
  if (!cache) {
    const f = path.join(ROOT, ARCHIVO);
    cache = fs.existsSync(f) ? JSON.parse(fs.readFileSync(f, 'utf8')).packs || {} : {};
  }
  return cache;
}

// Lista de problemas del pack (vacía si está bien).
function problemas(id) {
  const p = packs()[id];
  if (!p) return [`el pack "${id}" no está en ${ARCHIVO}`];
  const e = [];
  for (const k of CAMPOS) if (!String(p[k] || '').trim()) e.push(`${id}: falta "${k}"`);
  for (const k of PERMISOS) {
    if (p.permite?.[k] !== true) e.push(`${id}: no está revisado que la licencia permita ${k}`);
    if (!String(p.citas?.[k] || '').trim()) e.push(`${id}: falta la cita de la licencia para ${k}`);
  }
  if (p.licencia) {
    const f = path.join(ROOT, p.licencia);
    if (!p.licencia.startsWith('docs/licencias/') || !fs.existsSync(f)) e.push(`${id}: la licencia tiene que estar guardada en docs/licencias/ (${p.licencia})`);
    else if (p.licencia_sha256 && crypto.createHash('sha256').update(fs.readFileSync(f)).digest('hex') !== p.licencia_sha256)
      e.push(`${id}: ${p.licencia} cambió desde la revisión (sha256 distinto): hay que volver a revisarla`);
  }
  return e;
}

module.exports = { ARCHIVO, LICENCIA, PERMISOS, packs, problemas };
