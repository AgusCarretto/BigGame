// Empedrado de la plaza: assets/propio/empedrado.png, 128×128 que se repite sin costura (Voronoi con distancias que
// dan la vuelta). Piedras irregulares de distintos tamaños, cada una con su tono (gris, beige, alguna más cálida o
// fría), luz desde arriba a la izquierda (borde claro) y sombra abajo a la derecha (borde oscuro), gastadas (motas y
// alguna grieta), y juntas de tierra con musgo y pasto. Estilo LPC, sin suavizado.
// El alfa marca qué es cada píxel para el shader del piso (ground.gdshader): 255 piedra, 200 junta de tierra, 160
// junta con musgo o pasto (cerca del borde de la plaza el shader pone más pasto en las juntas).
//   node tools/arte/empedrado.js
const path = require('path');
const { encode, canvas } = require('./png.js');
const ROOT = path.resolve(__dirname, '../..');
const N = 128;

let seed = 31337;
const rand = () => ((seed = (seed * 1664525 + 1013904223) >>> 0) / 4294967296);
const hex = h => [1, 3, 5].map(i => parseInt(h.slice(i, i + 2), 16));

// Semillas: grilla con temblor, de paso variable (piedras de distintos tamaños).
const seeds = [];
for (let gy = 0; gy < N; gy += 11) for (let gx = 0; gx < N; gx += 11) {
  if (rand() < 0.12) continue; // algunas se juntan con la vecina: piedra grande
  seeds.push({ x: gx + 2 + rand() * 8, y: gy + 2 + rand() * 8 });
}
for (let i = 0; i < 14; i++) seeds.push({ x: rand() * N, y: rand() * N }); // piedritas sueltas
const tones = [hex('#a59c8e'), hex('#9a9184'), hex('#b0a795'), hex('#8f8a82'), hex('#a8977f'), hex('#9aa0a0'), hex('#b5aa96')];
seeds.forEach(s => { const lift = Math.round((rand() - 0.5) * 22); s.tone = tones[Math.floor(rand() * tones.length)].map(v => v + lift + Math.round((rand() - 0.5) * 4)); s.moss = rand() < 0.3; s.crack = rand() < 0.08; });

const wrap = d => { d = Math.abs(d); return Math.min(d, N - d); };
const near = (x, y) => {
  let a = null, b = null, da = 1e9, db = 1e9;
  for (const s of seeds) {
    const d = Math.hypot(wrap(x - s.x), wrap(y - s.y));
    if (d < da) { db = da; b = a; da = d; a = s; } else if (d < db) { db = d; b = s; }
  }
  return { a, da, db };
};

const c = canvas(N, N);
const put = (x, y, rgb, alpha) => c.px.set([...rgb.map(v => Math.max(0, Math.min(255, Math.round(v)))), alpha], (y * N + x) * 4);
const DIRT = hex('#4a3f33'), DIRT_D = hex('#3a3129'), MOSS = hex('#56723a'), MOSS_L = hex('#6f8f45');
for (let y = 0; y < N; y++) for (let x = 0; x < N; x++) {
  const { a, da, db } = near(x + 0.5, y + 0.5);
  const edge = db - da; // distancia al borde de la piedra
  if (edge < 1.7) {
    const mossy = (a.moss || rand() < 0.08) && rand() < 0.75;
    if (mossy) put(x, y, rand() < 0.35 ? MOSS_L : MOSS, 160);
    else put(x, y, rand() < 0.5 ? DIRT : DIRT_D, 200);
    continue;
  }
  // Luz de arriba a la izquierda: el borde de arriba/izquierda más claro, el de abajo/derecha más oscuro.
  let dx = x + 0.5 - a.x, dy = y + 0.5 - a.y;
  if (Math.abs(dx) > N / 2) dx -= Math.sign(dx) * N;
  if (Math.abs(dy) > N / 2) dy -= Math.sign(dy) * N;
  const len = Math.hypot(dx, dy) || 1;
  const facing = (dx / len) * -0.7 + (dy / len) * -0.7; // >0 mira a la luz
  let k = 1.0;
  if (edge < 2.4) k = facing > 0.2 ? 1.18 : (facing < -0.2 ? 0.62 : 0.86);
  else if (edge < 4.0 && facing < -0.3) k = 0.86;
  // Gastado: motas claras y oscuras, y alguna grieta que cruza la piedra.
  const r = rand();
  if (r < 0.05) k *= 0.88; else if (r < 0.09) k *= 1.08;
  if (a.crack && Math.abs((dx * 0.8 + dy * 0.6) - 0.5) < 0.6 && edge > 2.5 && len < 6) k *= 0.7;
  put(x, y, a.tone.map(v => v * k), 255);
}
const out = path.join(ROOT, 'assets/propio/empedrado.png');
encode(out, c);
console.log('empedrado:', path.relative(ROOT, out), `${N}×${N}, ${seeds.length} piedras`);
