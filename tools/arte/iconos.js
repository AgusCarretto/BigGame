// Íconos y piezas propias de la v0.3, dibujados por código (estilo LPC: contorno oscuro, 3-4 tonos, luz arriba a
// la izquierda): materiales (hueso, ala, gelatina), armas y armadura del inventario, cofre del jefe y yunque.
// uso: node tools/arte/iconos.js → assets/propio/*.png (siempre igual)
const path = require('path');
const { encode, canvas } = require('./png.js');
const ROOT = path.resolve(__dirname, '../..');

const hex = h => [1, 3, 5].map(i => parseInt(h.slice(i, i + 2), 16)).concat(255);

// Lienzo con contorno automático alrededor de lo pintado; varios cuadros uno al lado del otro.
function lienzo(W, H) {
  const paint = new Map();
  return {
    set(x, y, col) { x = Math.round(x); y = Math.round(y); if (x >= 0 && y >= 0 && x < W && y < H) paint.set(x + ',' + y, hex(col)); },
    has: (x, y) => paint.has(x + ',' + y),
    save(file, outline = '#22161c') {
      const c = canvas(W, H), o = hex(outline);
      for (const [k] of paint) {
        const [x, y] = k.split(',').map(Number);
        for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) {
          const nx = x + dx, ny = y + dy;
          if (!paint.has(nx + ',' + ny) && nx >= 0 && ny >= 0 && nx < W && ny < H) c.px.set(o, (ny * W + nx) * 4);
        }
      }
      for (const [k, col] of paint) { const [x, y] = k.split(',').map(Number); c.px.set(col, (y * W + x) * 4); }
      encode(path.join(ROOT, file), c);
      console.log('dibujado', file);
    },
  };
}

// Distancia de un punto a un segmento.
function seg(px, py, ax, ay, bx, by) {
  const dx = bx - ax, dy = by - ay, t = Math.max(0, Math.min(1, ((px - ax) * dx + (py - ay) * dy) / (dx * dx + dy * dy)));
  return Math.hypot(px - ax - t * dx, py - ay - t * dy);
}

// Pinta lo que cumple `inside` con 4 tonos según la luz (arriba a la izquierda): mira si el vecino de arriba-izquierda
// o de abajo-derecha queda afuera.
function sombreado(L, W, H, inside, tones, ox = 0) {
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
    if (!inside(x, y)) continue;
    const lit = !inside(x - 1, y - 1) || !inside(x, y - 1);
    const dark = !inside(x + 1, y + 1) || !inside(x + 1, y);
    L.set(ox + x, y, lit && !dark ? tones[3] : dark && !lit ? tones[0] : tones[x + y < W ? 2 : 1]);
  }
}

// --- Hueso (16×16), en diagonal, con dos bolitas en cada punta.
(function hueso() {
  const L = lienzo(16, 16), a = [4.5, 11.5], b = [11.5, 4.5], d = [0.707, -0.707], n = [0.707, 0.707];
  const knobs = [];
  for (const [p, s] of [[a, -1], [b, 1]]) for (const k of [1, -1]) knobs.push([p[0] + d[0] * s * 0.9 + n[0] * k * 1.5, p[1] + d[1] * s * 0.9 + n[1] * k * 1.5]);
  const inside = (x, y) => seg(x, y, a[0], a[1], b[0], b[1]) <= 1.0 || knobs.some(([kx, ky]) => Math.hypot(x - kx, y - ky) <= 1.7);
  sombreado(L, 16, 16, inside, ['#a89676', '#d8cdb4', '#ece4d0', '#fffaf0']);
  L.save('assets/propio/hueso.png', '#3a2c22');
})();

// --- Ala de murciélago (16×16): membrana violeta con borde festoneado y nervaduras.
(function ala() {
  const L = lienzo(16, 16);
  const poly = [[1, 6], [6, 2], [10, 2], [15, 5], [14, 10], [12, 13], [10, 11], [8, 14], [6, 11], [3, 12], [2, 9]];
  const inPoly = (x, y) => {
    let c = false;
    for (let i = 0, j = poly.length - 1; i < poly.length; j = i++) {
      const [xi, yi] = poly[i], [xj, yj] = poly[j];
      if ((yi > y + 0.5) !== (yj > y + 0.5) && x + 0.5 < (xj - xi) * (y + 0.5 - yi) / (yj - yi) + xi) c = !c;
    }
    return c;
  };
  sombreado(L, 16, 16, inPoly, ['#4a2f5c', '#6a4a85', '#8462a0', '#a888c0']);
  for (const [tx, ty] of [[12, 12], [8, 13], [4, 11]]) for (let t = 0; t <= 1; t += 0.05) L.set(7 + (tx - 7) * t, 3 + (ty - 3) * t, '#2e1d3a');
  for (let x = 2; x < 15; x++) { const y = x < 7 ? 6 - (x - 1) * 0.8 : 2 + (x - 7) * 0.4; L.set(x, y, '#a888bf'); }
  L.save('assets/propio/ala.png', '#1c1022');
})();

// --- Gelatina (16×16): cubito verde temblón con brillo y burbujas.
(function gelatina() {
  const L = lienzo(16, 16);
  const inside = (x, y) => y >= 5 && y <= 13 && x >= 2 && x <= 13 && !((x === 2 || x === 13) && (y === 5 || y === 13)) && !(y === 5 && (x < 4 || x > 11));
  sombreado(L, 16, 16, inside, ['#3f8a3a', '#5fb24a', '#7fd060', '#c4f59a']);
  for (const [x, y] of [[4, 7], [5, 7], [4, 8]]) L.set(x, y, '#eaffd8');
  for (const [x, y] of [[9, 10], [11, 8]]) L.set(x, y, '#a6e884');
  L.save('assets/propio/gelatina.png', '#1d3a1a');
})();

// --- Espadas (16×16): la común (acero) y la del jefe (hoja de hueso con filo violeta).
function espada(file, blade, guard, grip) {
  const L = lienzo(16, 16);
  for (let t = 0; t <= 1; t += 0.02) { // hoja de (5,10) a (14,1)
    const x = 5 + 9 * t, y = 10 - 9 * t;
    L.set(x, y, blade[1]); L.set(x + 1, y, blade[0]); L.set(x, y - 1, blade[2]);
  }
  L.set(14, 1, blade[2]);
  for (let i = -2; i <= 2; i++) L.set(5 + i, 10 + i, i < 0 ? guard[1] : guard[0]); // guarda
  for (let i = 1; i <= 3; i++) L.set(5 - i, 10 + i, grip); // mango
  L.set(1, 14, guard[1]); L.set(2, 14, guard[0]); L.set(1, 13, guard[1]); // pomo
  L.save(file);
}
espada('assets/propio/icono_espada.png', ['#6d7480', '#b9c2cc', '#eef4fa'], ['#8a5a20', '#e0b048'], '#5a3a22');
espada('assets/propio/icono_espada_osea.png', ['#8a6ab0', '#e4dcc8', '#fffaf0'], ['#4a2a5a', '#9a6ac0'], '#3a2430');

// --- Armadura (16×16): chaleco de cuero con cinturón y hebilla.
(function armadura() {
  const L = lienzo(16, 16);
  const inside = (x, y) => {
    if (y < 2 || y > 14) return false;
    if (y <= 4) return (x >= 3 && x <= 5) || (x >= 10 && x <= 12); // hombreras
    if (y <= 6) return x >= 2 && x <= 13 && !(x >= 6 && x <= 9 && y === 5);
    return x >= 3 && x <= 12;
  };
  sombreado(L, 16, 16, inside, ['#5a3418', '#7e4c26', '#9c6434', '#c48a52']);
  for (let x = 3; x <= 12; x++) L.set(x, 11, '#3a2414');
  L.set(7, 11, '#e0b048'); L.set(8, 11, '#e0b048');
  for (let y = 7; y <= 10; y++) L.set(7.5, y, '#6a3e1e');
  L.save('assets/propio/icono_armadura.png', '#2a1608');
})();

// --- Cofre (2 cuadros de 24×20: cerrado y abierto): madera con zunchos de hierro y cerradura dorada.
(function cofre() {
  const L = lienzo(48, 20);
  const wood = ['#5a3418', '#7e4c26', '#9c6434', '#c48a52'], iron = ['#3a3c44', '#6a6e78', '#9aa0aa'];
  for (const f of [0, 1]) {
    const ox = f * 24;
    // caja
    for (let y = 9; y < 19; y++) for (let x = 2; x < 22; x++) {
      const band = x === 4 || x === 5 || x === 18 || x === 19;
      L.set(ox + x, y, band ? iron[y === 9 ? 2 : 1] : wood[y === 9 ? 3 : y > 16 ? 0 : x < 3 ? 2 : 1 + ((x + (y > 13 ? 2 : 0)) % 6 === 0 ? 1 : 0)]);
    }
    if (f === 0) { // tapa cerrada, abovedada
      for (let y = 2; y < 9; y++) for (let x = 2; x < 22; x++) {
        if (y < 4 && (x < 3 + (4 - y) || x > 20 - (4 - y))) continue;
        const band = x === 4 || x === 5 || x === 18 || x === 19;
        L.set(ox + x, y, band ? iron[y < 4 ? 2 : 1] : wood[y < 4 ? 3 : y > 7 ? 0 : 2]);
      }
      for (const [x, y, c] of [[11, 7, '#e0b048'], [12, 7, '#e0b048'], [11, 8, '#a07020'], [12, 8, '#fff0a0'], [11, 9, '#a07020'], [12, 9, '#e0b048'], [11, 10, '#a07020'], [12, 10, '#a07020']]) L.set(ox + x, y, c);
    } else { // abierto: tapa hacia atrás y brillo dorado adentro
      for (let y = 0; y < 4; y++) for (let x = 2; x < 22; x++) L.set(ox + x, y, (x === 4 || x === 5 || x === 18 || x === 19) ? iron[1] : wood[y === 0 ? 3 : 1]);
      for (let y = 4; y < 9; y++) for (let x = 3; x < 21; x++) L.set(ox + x, y, y < 6 ? '#2a1a10' : (x + y) % 3 === 0 ? '#fff0a0' : '#e0b048');
    }
  }
  L.save('assets/propio/cofre.png', '#22140a');
})();

// --- Yunque sobre un tronco (32×28) para la herrería.
(function yunque() {
  const L = lienzo(32, 28);
  const iron = ['#2a2c34', '#44474f', '#62666f', '#8c919b'];
  const inside = (x, y) => {
    if (y >= 4 && y <= 7) return x >= 4 && x <= 27 && !(x < 9 && y > 5) && !(x < 6 && y > 4); // cara con cuerno a la izquierda
    if (y >= 8 && y <= 11) return x >= 11 && x <= 22;
    if (y >= 12 && y <= 14) return x >= 9 && x <= 24;
    return false;
  };
  sombreado(L, 32, 28, inside, iron);
  for (let x = 6; x <= 26; x++) L.set(x, 4, '#b4b9c2');
  const wood = ['#4a2a16', '#6e4024', '#8f5a32', '#b07642'];
  for (let y = 15; y < 27; y++) for (let x = 8; x < 25; x++) L.set(x, y, y === 15 ? wood[3] : x < 10 ? wood[2] : x > 22 ? wood[0] : wood[(x % 4 === 0) ? 0 : 1]);
  L.save('assets/propio/yunque.png', '#16100c');
})();
