// Genera docs/arte-licencias.csv: una fila por pieza usada o prevista.
// uso: node registry.js <audit.json> <salida.csv>
const fs = require('fs');
const A = JSON.parse(fs.readFileSync(process.argv[2])), OUT = process.argv[3];
const G = 'generator/';
const rows = [['id', 'uso', 'archivos', 'licencia', 'verificacion', 'prioridad_reemplazo', 'reemplazo_posible', 'autores', 'fuentes']];
const add = (...r) => rows.push(r);

const grupos = {
  protagonista: `body heads_human_male heads_human_female face_neutral face_happy face_angry face_sad face_shock eyebrows_thick shadow
    hair_cowlick hair_idol hair_bob hair_long_straight hair_long_center_part hair_natural hair_plain hair_buzzcut hair_parted3 hair_swoop_side
    hair_curly_short hair_page hair_ponytail2 hair_high_ponytail hair_braid hair_wavy hair_princess
    torso_clothes_longsleeve2 torso_clothes_tshirt torso_clothes_sleeveless2 legs_pants legs_leggings legs_skirts_plain feet_boots_basic feet_shoes_basic`,
  armadura: `torso_armour_leather torso_chainmail torso_armour_plate torso_armour_legion arms_bracers legs_armour feet_armour shoulders_pauldrons hat_cap_leather hat_helmet_nasal hat_helmet_greathelm`,
  arma: `weapon_sword_arming weapon_ranged_bow_normal weapon_ranged_bow_arrow quiver weapon_magic_gnarled weapon_magic_crystal weapon_magic_simple`,
  amuleto: `neck_amulet_star neck_gem_round neck_necklace_beaded_small`,
  npc: `heads_human_male_elderly heads_human_female_elderly beards_winter beards_trimmed cape_solid cape_tattered hat_hood_cloth facial_mask_plain torso_aprons_overalls torso_aprons_apron_full dress_bodice`,
  enemigo: `body_skeleton heads_skeleton`,
};
for (const [uso, ids] of Object.entries(grupos)) for (const id of ids.split(/\s+/).filter(Boolean)) {
  const p = A[id];
  if (!p) throw new Error('no existe ' + id);
  if (!p.apta) throw new Error(`${id} no tiene opción CC0/OGA-BY: ${p.ejemploNoApto}`);
  add(id, uso, p.dirs.map(d => G + 'spritesheets/' + d).join(' '), p.lic, 'archivo por archivo contra CREDITS', '', '', p.authors.join('; '), p.urls.join(' '));
}

// Packs de OpenGameArt
const base = 'https://opengameart.org/content/';
const mon = 'Charles Sanchez (CharlesGabriel); bagzie; bluecarrot16';
for (const [f, uso, prio, rep] of [
  ['slime', 'enemigo zona 1 y jefe', '2', 'baba dibujada por código'], ['slime-projectile', 'proyectil enemigo', '2', 'dibujar por código'],
  ['bat', 'enemigo zona 1', '3', 'puede ser OGA-BY: confirmar'], ['snake', 'enemigo zona 1', '2', 'buscar otro sprite'],
  ['small_worm', 'enemigo zona 1', '2', 'buscar otro sprite'], ['eyeball', 'enemigo zona 1 (tirador)', '2', 'buscar otro sprite'],
  ['big_worm', 'enemigo o élite', '2', 'buscar otro sprite'], ['bee', 'zona 2', '2', 'buscar otro sprite'],
  ['man_eater_flower', 'zona 2', '2', 'buscar otro sprite'], ['ghost', 'zona 6', '2', 'buscar otro sprite'], ['pumpking', 'zonas futuras', '2', 'buscar otro sprite'],
]) add('monster_' + f, uso, `monsters/lpc-monsters/${f}.png`, 'CC-BY-SA 3.0', 'sin confirmar: el zip no trae licencia (dato de búsqueda)', prio, rep, mon, base + 'lpc-monsters');

const atlas = 'Lanea Zimmerman (Sharm); Daniel Eddeland; Casper Nilsson; Johann CHARLOT; Skyler Robert Colladay; Daniel Armstrong (HughSpectrum); ver Attribution.txt';
add('tiles_base_out', 'cueva, aldea, castillo', 'tile-atlas/base_out_atlas.png', 'CC-BY-SA 3.0', 'Attribution.txt del zip', '3', 'parte de Sharm podría usarse como CC-BY u OGA-BY desde los assets base: sin confirmar', atlas, base + 'lpc-tile-atlas');
add('tiles_terrain', 'terreno, ruinas, vegetación', 'tile-atlas/terrain_atlas.png', 'CC-BY-SA 3.0', 'Attribution.txt del zip; revisar plantas y cultivos', '3', 'idem', atlas, base + 'lpc-tile-atlas');
for (const [f, uso] of [['dungeonex.png', 'muebles, rejas, huesos, telarañas'], ['dungeon10.png', 'escena de ejemplo (no usar en el juego)'], ['fire.png', 'fuego animado'], ['boil.png', 'caldero']])
  add('dungeon_' + f.replace('.png', ''), uso, 'dungeon-elements/' + f, 'CC-BY 3.0/4.0 u OGA-BY 3.0', 'sin confirmar: credit.txt no nombra licencia y las fuentes difieren', '1', 'si resulta solo CC-BY: decidir si se mantiene', 'Sharm; William.Thompsonj (contribuyente)', base + 'lpc-dungeon-elements');
const it = 'Tuomo Untinen (reemax); Gwes; Johannes Sjölund (wulax); Jetrel; ver credits.txt';
add('items_icons', 'iconos de objetos, pociones, pergaminos, linterna, shuriken', 'items-effects/ItemsAndEffects/items1.png', 'CC-BY-SA 3.0', 'sin confirmar: credits.txt no nombra licencia; lo de reemax podría ser OGA-BY', '1', 'dibujar por código o confirmar OGA-BY', it, base + 'lpc-items-and-game-effects');
add('items_effects', 'efectos de fuego, hielo, rayo, golpe, estado', 'items-effects/ItemsAndEffects/effects.png', 'CC-BY-SA 3.0', 'sin confirmar: idem', '1', 'partículas de Godot o dibujar por código', 'Tuomo Untinen (reemax); Johannes Sjölund (wulax)', base + 'lpc-items-and-game-effects');

for (const [id, uso, lic, base_] of [
  ['propio_lanza', 'arma: lanza', 'CC0 (derivada)', 'derivada de weapon_magic_simple, CC0'], ['propio_shuriken', 'arma: shuriken', 'propia', 'dibujada por código'],
  ['propio_bomba', 'objeto', 'propia', 'dibujada por código'], ['propio_gancho', 'objeto', 'propia', 'dibujado por código'], ['propio_corona', 'jefe zona 1', 'propia', 'dibujada por código; evita hat_formal_crown, que es CC-BY-SA'],
]) add(id, uso, '(por hacer)', lic, base_, '', '', 'proyecto', '');

// LPC Revised (ElizaWy): la licencia de cada PNG sale de su Credits.txt (tools/arte/revised.js).
const rev = require('./revised.js');
const pathR = require('path');
const walkR = d => fs.existsSync(d) ? fs.readdirSync(d, { withFileTypes: true }).flatMap(e => e.isDirectory() ? walkR(pathR.join(d, e.name)) : [pathR.join(d, e.name)]) : [];
for (const f of walkR(rev.DIR).filter(f => f.endsWith('.png')).sort()) {
  const relp = pathR.relative(rev.DIR, f).replace(/\\/g, '/');
  const c = rev.credit(f);
  if (!c) throw new Error('sin entrada en Credits.txt: ' + relp);
  add(lpcrId(relp), 'escenario', 'revised/' + relp, c.licencia, c.verificacion, '', '', c.autores, c.fuentes);
}
function lpcrId(relp) { return 'lpcr_' + relp.replace(/\.png$/, '').replace(/[^A-Za-z0-9]+/g, '_').replace(/_+$/, '').toLowerCase(); }
add('explosion_7', 'efecto: explosión del barril', 'explosion-7/explosion1_5.png', 'CC0', 'página de OpenGameArt revisada a mano el 2026-12-02', '', '', 'BenHickling', base + 'explosion-7');
add('bat_evert','enemigo: murciélago', 'bat-evert/bat.png', 'OGA-BY 3.0', 'página de OpenGameArt revisada a mano el 2026-11-29', '', '', 'bagzie; bluecarrot16 ("[LPC] Bat extended"; Evert pide no acreditarlo)', base + 'lpc-bat-combinedextended');

// Packs comprados o encargados (docs/licencias/packs.json): una fila por pack, licencia COMERCIAL-VERIFICADA.
const com = require('./comerciales.js');
for (const [id, p] of Object.entries(com.packs()).sort()) {
  const mal = com.problemas(id);
  if (mal.length) throw new Error(`pack comercial ${id} sin verificar: ${mal.join('; ')}`);
  add(id, 'pack comercial', p.archivos || '(ver data/art/seleccion.json)', com.LICENCIA, `revisada a mano por ${p.revisado_por} el ${p.revisado_el}: ${p.licencia}`, '', '', p.autores, p.url);
}

const q = v => /[",\n]/.test(v) ? `"${String(v).replace(/"/g, '""')}"` : v;
fs.writeFileSync(OUT, rows.map(r => r.map(q).join(',')).join('\n') + '\n');
const n = k => rows.slice(1).filter(r => r[5] === k).length;
console.log('filas', rows.length - 1, '| sin reemplazo', n(''), '| P1', n('1'), '| P2', n('2'), '| P3', n('3'));
