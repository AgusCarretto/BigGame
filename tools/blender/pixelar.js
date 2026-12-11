// R3.4b: pasa un render de Blender (tools/blender/muestra_b.py) al estilo del juego: alfa de todo o nada, colores
// de la paleta del arte original que reemplaza y contorno de 1 px con el tono más oscuro del material (biblia de
// arte, §3). Copia las normales con el mismo recorte.
//
// Uso: node tools/blender/pixelar.js <crudo.png> <normal_crudo.png> <salida sin .png> <colores> <fuente.png> [...]
//   <colores>: 0 = todos los colores de las fuentes; N = los N que mejor las resumen (k-medias).
// Deja <salida>.png y <salida>_n.png.
'use strict';
const P = require('../arte/png.js');

const [crudo, normal, salida, kArg, ...fuentes] = process.argv.slice(2);
if (!fuentes.length) {
	console.error('Uso: node tools/blender/pixelar.js <crudo.png> <normal_crudo.png> <salida> <colores> <fuente.png> [...]');
	process.exit(1);
}

const W = [2, 4, 3]; // peso de rojo, verde y azul en la distancia
const dist = (a, b) => W[0] * (a[0] - b[0]) ** 2 + W[1] * (a[1] - b[1]) ** 2 + W[2] * (a[2] - b[2]) ** 2;
const lum = (c) => 0.3 * c[0] + 0.59 * c[1] + 0.11 * c[2];

// --- Paleta ---
const counts = new Map();
for (const f of fuentes) {
	const im = P.decode(f);
	for (let i = 0; i < im.w * im.h; i++) {
		if (im.px[i * 4 + 3] < 128) continue;
		const key = (im.px[i * 4] << 16) | (im.px[i * 4 + 1] << 8) | im.px[i * 4 + 2];
		counts.set(key, (counts.get(key) || 0) + 1);
	}
}
const toRGB = (k) => [(k >> 16) & 255, (k >> 8) & 255, k & 255];
let palette = [...counts.entries()].sort((a, b) => b[1] - a[1]).map(([k]) => toRGB(k));
const k = parseInt(kArg, 10) || 0;
if (k > 0 && palette.length > k) {
	// k-medias, pesadas por cuántos píxeles usan cada color; arranca con los más usados que no se parecen entre sí.
	const pts = [...counts.entries()].map(([key, n]) => ({ c: toRGB(key), n }));
	let centers = [];
	for (const c of palette) {
		if (centers.every((d) => dist(c, d) > 900)) centers.push(c);
		if (centers.length === k) break;
	}
	for (let it = 0; it < 16; it++) {
		const acc = centers.map(() => [0, 0, 0, 0]);
		for (const p of pts) {
			let best = 0;
			for (let j = 1; j < centers.length; j++) if (dist(p.c, centers[j]) < dist(p.c, centers[best])) best = j;
			for (let q = 0; q < 3; q++) acc[best][q] += p.c[q] * p.n;
			acc[best][3] += p.n;
		}
		centers = acc.map((a, j) => (a[3] ? [0, 1, 2].map((q) => Math.round(a[q] / a[3])) : centers[j]));
	}
	// Cada centro se cambia por el color real de la fuente más cercano: la paleta queda hecha de colores del juego.
	palette = centers.map((c) => pts.reduce((b, p) => (dist(p.c, c) < dist(b.c, c) ? p : b)).c);
}
const nearest = (c) => palette.reduce((b, p) => (dist(p, c) < dist(b, c) ? p : b));
// El tono más oscuro del mismo material: el más parecido al color oscurecido, entre los más oscuros que él.
const darkest = (c) => {
	const target = c.map((v) => v * 0.5);
	const darker = palette.filter((p) => lum(p) < lum(c) * 0.8);
	return (darker.length ? darker : palette).reduce((b, p) => (dist(p, target) < dist(b, target) ? p : b));
};

// --- Color ---
const src = P.decode(crudo);
const nrm = P.decode(normal);
const { w, h } = src;
const out = P.canvas(w, h);
const solid = (x, y) => x >= 0 && y >= 0 && x < w && y < h && src.px[(y * w + x) * 4 + 3] >= 128;
for (let y = 0; y < h; y++) {
	for (let x = 0; x < w; x++) {
		const i = (y * w + x) * 4;
		if (!solid(x, y)) continue;
		const c = nearest([src.px[i], src.px[i + 1], src.px[i + 2]]);
		out.px.set([...c, 255], i);
	}
}
// Sin puntitos: un píxel distinto de sus cuatro vecinos, con tres o más de ellos de un mismo color, toma ese color
// (el render cae a veces justo entre dos colores de la paleta y salpica). Dos pasadas.
for (let pass = 0; pass < 2; pass++) {
	const prev = Buffer.from(out.px);
	const at = (x, y) => (y * w + x) * 4;
	for (let y = 1; y < h - 1; y++) {
		for (let x = 1; x < w - 1; x++) {
			if (!solid(x, y)) continue;
			const me = prev.readUInt32BE(at(x, y));
			const nb = [[x - 1, y], [x + 1, y], [x, y - 1], [x, y + 1]].filter(([u, v]) => solid(u, v)).map(([u, v]) => prev.readUInt32BE(at(u, v)));
			if (nb.length < 4 || nb.includes(me)) continue;
			const tally = new Map();
			for (const c of nb) tally.set(c, (tally.get(c) || 0) + 1);
			const [best, n] = [...tally.entries()].sort((p, q) => q[1] - p[1])[0];
			if (n >= 3) out.px.writeUInt32BE(best, at(x, y));
		}
	}
}
// Contorno: el borde de la silueta (un vecino transparente) pasa al tono más oscuro de su material.
const edge = [];
for (let y = 0; y < h; y++) {
	for (let x = 0; x < w; x++) {
		if (!solid(x, y)) continue;
		if (!solid(x - 1, y) || !solid(x + 1, y) || !solid(x, y - 1) || !solid(x, y + 1)) edge.push([x, y]);
	}
}
for (const [x, y] of edge) {
	const i = (y * w + x) * 4;
	out.px.set([...darkest([out.px[i], out.px[i + 1], out.px[i + 2]]), 255], i);
}
P.encode(salida + '.png', out);

// --- Normales (mismo recorte; afuera, plana) ---
const n = P.canvas(w, h);
for (let i = 0; i < w * h; i++) {
	if (src.px[i * 4 + 3] >= 128) n.px.set([nrm.px[i * 4], nrm.px[i * 4 + 1], nrm.px[i * 4 + 2], 255], i * 4);
	else n.px.set([128, 128, 255, 0], i * 4);
}
P.encode(salida + '_n.png', n);
console.log(`${salida}.png: ${w}x${h}, paleta de ${palette.length} colores, contorno de ${edge.length} px`);
