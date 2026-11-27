// Compositor mínimo de capas LPC: valida zPos, recoloreo y cobertura de animaciones.
// uso: node compose.js <generator> <outDir>
const fs = require('fs'), path = require('path');
const { decode, encode, canvas, blit } = require('./png.js');
const [G, OUT] = process.argv.slice(2);
const SS = path.join(G, 'spritesheets');

// Definiciones y paletas
const defs = {};
(function walk(d) { for (const e of fs.readdirSync(d, { withFileTypes: true })) { const p = path.join(d, e.name); if (e.isDirectory()) walk(p); else if (p.endsWith('.json') && !e.name.startsWith('meta')) defs[e.name.slice(0, -5)] = JSON.parse(fs.readFileSync(p)); } })(path.join(G, 'sheet_definitions'));
const J = p => JSON.parse(fs.readFileSync(path.join(G, 'palette_definitions', p)));
const hex = s => [1, 3, 5].map(i => parseInt(s.slice(i, i + 2), 16));
function ramp(material, color) {
  const pal = J(`${material}/${material}_ulpc.json`), base = J(`${material}/meta_${material}.json`).base;
  if (!pal[color]) throw new Error(`color ${color} no existe en ${material}`);
  return new Map(pal[base].map((c, i) => [hex(c).join(), hex(pal[color][i])]));
}
const folder = { combat: 'combat_idle', '1h_slash': 'backslash', '1h_backslash': 'backslash', '1h_halfslash': 'halfslash' };
const ROW_DIR = { n: 0, w: 1, s: 2, e: 3 };

// Capas de una pieza para una animación estándar o custom
function layers(item, body, anim) {
  const [name, color, headName] = item.split(':'), d = defs[name];
  if (!d) throw new Error('no existe definición ' + name);
  const out = [];
  for (const k of Object.keys(d).filter(k => /^layer_\d+$/.test(k))) {
    const l = d[k]; let dir = l[body];
    if (!dir) continue;
    dir = dir.replace('${head}', headName || (body === 'female' ? 'female' : 'male'));
    let file;
    if (l.custom_animation) { if (l.custom_animation !== anim) continue; file = path.join(SS, dir, `${color || d.variants[0]}.png`); }
    else {
      if (anim.includes('_1') || anim.includes('oversize')) continue;
      const a = folder[anim] || anim;
      const v = d.variants?.length ? (color || d.variants[0]).replace(/ /g, '_') : null;
      file = v ? path.join(SS, dir, a, `${v}.png`) : path.join(SS, dir, `${a}.png`);
    }
    let map = null;
    const rc = d.recolors && (d.recolors.material ? d.recolors : d.recolors.color_1);
    if (rc && color && !d.variants?.length) map = ramp(rc.material, color);
    out.push({ z: l.zPos, file, map, ok: fs.existsSync(file) });
  }
  return out;
}
// Dibuja un personaje: items = ['pieza:color'], devuelve canvas cuadrado de tamaño "size"
const missing = [];
function frame(ch, anim, dir, f, size = 64, baseAnim = anim) {
  const c = canvas(size, size);
  let ls = ch.items.flatMap(it => {
    const custom = layers(it, ch.body, anim);
    if (custom.length) return custom.map(l => ({ ...l, big: anim.includes('_1') || anim.includes('oversize') }));
    return anim === baseAnim ? [] : layers(it, ch.body, baseAnim);
  }).sort((a, b) => a.z - b.z);
  for (const l of ls) {
    if (!l.ok) { missing.push(path.relative(SS, l.file).replace(/\\/g, '/')); continue; }
    const img = decode(l.file), rows = 4, fs_ = img.h >= rows * 64 ? img.h / rows : img.h;
    const fsize = l.big ? fs_ : 64, row = img.h > fsize ? ROW_DIR[dir] : 0, off = (size - fsize) / 2;
    blit(c, img, Math.min(f, img.w / fsize - 1) * fsize, row * fsize, fsize, fsize, off, off, 1, l.map);
  }
  return c;
}

// Personajes de prueba
const human = (sex, skin, extra) => ({ body: sex, items: [`body:${skin}`, `heads_human_${sex}:${skin}`, `face_neutral:${skin}`, ...extra] });
const cast = {
  chico_inicial: human('male', 'light', ['hair_parted3:chestnut', 'torso_clothes_longsleeve2:forest', 'legs_pants:brown', 'feet_boots_basic:brown']),
  chico_cuero: human('male', 'bronze', ['hair_curly_short:black', 'torso_armour_leather:brown', 'legs_pants:charcoal', 'feet_boots_basic:black', 'arms_bracers:iron', 'weapon_sword_arming:iron']),
  chico_placas: human('male', 'light', ['hair_swoop_side:blonde', 'torso_armour_plate:steel', 'legs_armour:steel', 'feet_armour:steel', 'weapon_sword_arming:steel']),
  chica_inicial: human('female', 'light', ['hair_ponytail2:redhead', 'torso_clothes_longsleeve2:sky', 'legs_pants:brown', 'feet_boots_basic:brown']),
  chica_arco: human('female', 'brown', ['hair_high_ponytail:black', 'torso_armour_leather:forest', 'legs_leggings:brown', 'feet_boots_basic:brown', 'weapon_ranged_bow_normal:medium']),
  chica_baston: human('female', 'amber', ['hair_bob:violet', 'torso_clothes_longsleeve2:purple', 'legs_pants:navy', 'feet_boots_basic:black', 'weapon_magic_gnarled:medium']),
  anciano: { body: 'male', items: ['body:light', 'heads_human_male_elderly:light', 'face_neutral:light:elderly', 'beards_winter:white', 'hair_long_straight:white', 'torso_clothes_longsleeve2:maroon', 'cape_solid:maroon', 'legs_pants:charcoal', 'feet_boots_basic:brown', 'weapon_magic_simple'] },
  hechicera: human('female', 'light', ['hair_long_straight:white', 'legs_skirts_plain:purple', 'dress_bodice:purple', 'feet_boots_basic:black', 'hat_hood_cloth:purple', 'weapon_magic_crystal']),
  herrero: human('male', 'taupe', ['hair_buzzcut:black', 'beards_trimmed:black', 'torso_clothes_sleeveless2:charcoal', 'torso_aprons_overalls:leather', 'legs_pants:brown', 'feet_boots_basic:black']),
  tendera: human('female', 'olive', ['hair_braid:dark_brown', 'torso_clothes_longsleeve2:yellow', 'torso_aprons_apron_full:white', 'legs_pants:maroon', 'feet_boots_basic:brown']),
  encapuchado: human('male', 'light', ['torso_clothes_longsleeve2:black', 'cape_solid:black', 'legs_pants:black', 'feet_boots_basic:black', 'facial_mask_plain:black', 'hat_hood_cloth:black']),
  elite_esqueleto: { body: 'male', items: ['body_skeleton', 'heads_skeleton', 'torso_chainmail', 'hat_helmet_nasal:iron', 'weapon_sword_arming:iron'] },
};

const BG = [54, 62, 74, 255];
const names = Object.keys(cast), cols = 6, S = 4;
const sheet = canvas(cols * 64 * S, Math.ceil(names.length / cols) * 64 * S, BG);
names.forEach((n, i) => {
  try { blit(sheet, frame(cast[n], 'walk', 's', 0), 0, 0, 64, 64, (i % cols) * 64 * S, (i / cols | 0) * 64 * S, S); }
  catch (e) { console.log(n, 'ERROR', e.message); }
});
encode(path.join(OUT, 'preview-personajes.png'), sheet);
console.log('orden:', names.join(', '));
console.log('faltantes en pose quieta:', [...new Set(missing)]);

// Tira de animaciones del chico con cuero + espada
const strip = canvas(9 * 128 * 2, 4 * 128 * 2, BG);
const rows = [['walk', 'walk', 's', 9], ['walk', 'walk', 'e', 9], ['slash_128', 'slash', 's', 6], ['slash_128', 'slash', 'e', 6]];
rows.forEach(([anim, base, dir, n], r) => { for (let f = 0; f < n; f++) blit(strip, frame(cast.chico_cuero, anim, dir, f, 128, base), 0, 0, 128, 128, f * 256, r * 256, 2); });
encode(path.join(OUT, 'preview-animaciones.png'), strip);

// Cobertura real (archivo por archivo) para las animaciones que usaría el juego
console.log('\nCobertura por personaje (archivos que faltan):');
for (const n of names) {
  const gaps = [];
  for (const anim of ['idle', 'walk', 'hurt']) {
    const bad = cast[n].items.filter(it => { const l = layers(it, cast[n].body, anim); return !l.length || l.some(x => !x.ok); }).map(i => i.split(':')[0]);
    if (bad.length) gaps.push(`${anim}: ${bad.join(' ')}`);
  }
  console.log(n.padEnd(16), gaps.join(' | ') || 'completo (idle, walk, hurt)');
}
