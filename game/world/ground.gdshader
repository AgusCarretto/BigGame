shader_type canvas_item;
// El piso de la región (Ground): pasto, tierra y agua dibujados por píxel del juego desde una máscara de una celda por
// texel (r = tierra, g = agua), suavizada por el filtro y deformada con ruido. Así los caminos curvan, se ensanchan y
// se desvanecen, y los bordes son irregulares, pero cada píxel es de un solo terreno: borde duro, sin suavizado.
// Estilo LPC en los bordes: contorno oscuro del pasto, sombra sobre la tierra donde el pasto queda al norte, labio de
// tierra y línea oscura en la orilla, agua baja más clara. El agua se mueve (olitas y espuma) y casi nunca destella.
// Las texturas de pasto, tierra y agua son las piezas de 32 px de terrain_summer (LPC Revised), sorteadas por celda.

uniform sampler2D mask : filter_linear, repeat_disable;
uniform sampler2D noise : filter_linear, repeat_enable;
uniform sampler2D atlas : filter_nearest;
uniform sampler2D tilled : filter_nearest; // tierra arada (tilled_soil de LPC Revised)
uniform vec2 tilled_tile;
uniform sampler2D cobble : filter_nearest, repeat_enable; // empedrado (alfa: 255 piedra, 200 junta, 160 junta con musgo)
uniform vec2 map_cells = vec2(128.0, 96.0);
uniform vec2 grass_tiles[6];
uniform float grass_cdf[6];
uniform vec2 dirt_tiles[6];
uniform vec2 water_tile;
uniform float warp_px = 9.0;     // cuánto se tuercen los bordes (píxeles)
uniform float wind_band = 0.06;  // franja de viento sobre el pasto
uniform float waves = 0.22;      // fuerza de las olitas
uniform float glints = 0.5;      // fuerza de los destellos (pocos y de a ratos)

varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

float hash(vec2 p) {
	p = mod(p, 251.0);
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

vec2 warp(vec2 p) {
	return (texture(noise, p / 640.0).rg - 0.5) * 2.0 * warp_px + (texture(noise, p / 120.0).rg - 0.5) * 1.5;
}

// Los caminos se tuercen más que el agua (el borde del agua tiene que seguir cerca de su choque). b = plaza.
// a = tierra arada: casi sin torcer, para que las parcelas tengan bordes prolijos.
vec4 field(vec2 p) {
	vec2 w = warp(p);
	vec2 scale = 1.0 / 32.0 / map_cells;
	vec4 a = texture(mask, (p + w * 1.5) * scale);
	vec4 b = texture(mask, (p + w * 0.8) * scale);
	vec4 c = texture(mask, (p + w * 0.25) * scale);
	return vec4(a.r, b.g, a.b, c.a);
}

vec3 tile(vec2 origin, vec2 px, float h) {
	vec2 t = floor(mod(px, 32.0));
	if (h > 0.5) t.x = 31.0 - t.x;
	if (fract(h * 7.31) > 0.5) t.y = 31.0 - t.y;
	return texelFetch(atlas, ivec2(origin + t), 0).rgb;
}

void fragment() {
	vec2 px = floor(world) + 0.5;
	vec4 f = field(px);
	vec4 fx = field(px + vec2(1.0, 0.0));
	vec4 fy = field(px + vec2(0.0, 1.0));
	vec2 gtill = vec2(fx.a - f.a, fy.a - f.a);
	float sd_t = (f.a - 0.5) / max(length(gtill), 0.003);
	vec2 gplaza = vec2(fx.b - f.b, fy.b - f.b);
	float sd_p = (f.b - 0.5 + (texture(noise, px / 7.0).r - 0.5) * 0.08) / max(length(gplaza), 0.003);
	vec2 gdirt = vec2(fx.r - f.r, fy.r - f.r);
	vec2 gwater = vec2(fx.g - f.g, fy.g - f.g);
	// Manchones donde la tierra se termina: el borde se desarma en parches (y los caminos sin salida se desvanecen).
	// Borde liso; solo donde el camino se va terminando (poca tierra en la celda) se desarma en manchones.
	float cell_dirt = texture(mask, px / 32.0 / map_cells).r;
	float patch = (texture(noise, px / 23.0).b - 0.5) * mix(0.18, 0.04, smoothstep(0.7, 0.95, cell_dirt));
	float sd_d = (f.r - 0.5 + patch) / max(length(gdirt), 0.003);
	float sd_w = (f.g - 0.5) / max(length(gwater), 0.003);
	vec2 cell = floor(px / 32.0);
	float hc = hash(cell + 3.1);
	vec3 col;
	if (sd_w > 0.0) {
		// Agua: labio de tierra, línea oscura, agua baja y espuma; adentro, olitas que se mueven.
		col = tile(water_tile, px, hc);
		float t = TIME;
		if (sd_w < 2.5) {
			vec3 earth = sd_w < 1.0 ? vec3(0.42, 0.3, 0.2) : vec3(0.3, 0.21, 0.15);
			col = earth;
		} else if (sd_w < 3.5) {
			col = vec3(0.1, 0.2, 0.25);
		} else if (sd_w < 8.0) {
			col = mix(col, col * 1.18 + 0.03, (1.0 - (sd_w - 3.5) / 4.5) * 0.7);
			float foam = step(0.8, sin(px.x * 0.33 + px.y * 0.21 + t * 1.8)) * step(sd_w, 5.5);
			col = mix(col, vec3(0.82, 0.93, 0.98), foam * 0.55);
		} else {
			// Olitas: crestas cortas de un píxel que avanzan y se arman y desarman.
			float crest = sin(px.y * 0.3 + sin(px.x * 0.07 + t * 0.45) * 1.8 - t * 1.0);
			float cut = texture(noise, px / 40.0 + vec2(t * 0.012, t * 0.004)).g;
			float w = step(0.95, crest) * step(0.68, cut);
			float trough = step(crest, -0.97) * step(0.72, cut);
			col = mix(col, col * 1.25 + 0.06, w * waves * 2.4);
			col = mix(col, col * 0.86, trough * waves * 1.5);
			// Destellos: muy pocos, en ráfagas (una puerta lenta los prende y los apaga).
			vec2 gcell = floor(px / 5.0);
			float hg = hash(gcell + 17.0);
			if (hg > 0.996) {
				float gate = step(0.75, sin(t * 0.35 + hg * 40.0));
				float tw = smoothstep(0.85, 1.0, sin(t * 3.0 + hg * 90.0));
				vec2 inc = px - gcell * 5.0 - vec2(2.5);
				float d = abs(inc.x) + abs(inc.y);
				col += vec3(0.9, 0.97, 1.0) * gate * tw * glints * (d < 0.6 ? 1.0 : (d < 1.6 ? 0.35 : 0.0));
			}
		}
	} else if (sd_p > 0.0) {
		// Empedrado: piedras gastadas con musgo; cerca del borde el pasto se mete entre las juntas y el borde es oscuro.
		vec4 cb = texelFetch(cobble, ivec2(mod(px, 128.0)), 0);
		col = cb.rgb;
		if (cb.a < 0.95) {
			float grassy = (1.0 - clamp(sd_p / 14.0, 0.0, 1.0)) * 0.9 + (cb.a < 0.7 ? 0.25 : 0.0);
			if (hash(px + 5.0) < grassy) {
				int gi = int(hash(cell + 3.1) * 5.999);
				col = tile(grass_tiles[min(gi, 5)], px, hash(cell + 7.7)) * 0.9;
			}
		}
		if (sd_p < 1.0) col = vec3(0.19, 0.16, 0.13);
	} else if (sd_t > 0.0) {
		// Tierra arada: surcos de LPC, con un borde oscuro y una lomita apenas más clara.
		col = texelFetch(tilled, ivec2(tilled_tile + mod(px, 32.0)), 0).rgb;
		if (sd_t < 1.0) {
			col = vec3(0.24, 0.16, 0.1);
		} else if (sd_t < 2.5) {
			col *= 1.12;
		}
	} else if (sd_d > 0.0) {
		// Tierra (sorteada por celda); sombra de 1 a 2 px donde el pasto queda al norte y un borde apenas más oscuro.
		int i = int(hc * 5.999);
		col = tile(dirt_tiles[i], px, hash(cell + 7.7));
		float north = clamp(normalize(gdirt + vec2(0.0001)).y, 0.0, 1.0);
		if (sd_d < 2.2 && north > 0.35) {
			col *= 0.74;
		} else if (sd_d < 1.0) {
			col *= 0.88;
		}
	} else {
		// Pasto (sorteado por celda con sus pesos), con contorno oscuro junto a la tierra y una franja de viento.
		// Base: una de las cuatro piezas comunes por celda (se ven iguales, no hacen cuadros).
		int i = 0;
		float hb = hc * grass_cdf[3];
		for (int k = 0; k < 3; k++) {
			if (hb > grass_cdf[k]) i = k + 1;
		}
		col = tile(grass_tiles[i], px, hash(cell + 7.7));
		// Las variantes (pasto seco, florcitas) en manchones con forma, con el borde tramado de a píxel.
		float blob = texture(noise, px / 300.0 + 0.37).b * 0.7 + texture(noise, px / 90.0).g * 0.3;
		if (blob + (hash(px + 9.0) - 0.5) * 0.05 > 0.66) {
			int v = 4 + int(hash(floor(px / 160.0)) * 1.999);
			col = tile(grass_tiles[v], px, hash(cell + 2.2));
		}
		if (sd_d > -1.1 || sd_w > -1.1 || sd_p > -1.1 || sd_t > -1.1) {
			col = col * 0.5 + vec3(0.02, 0.06, 0.02);
		} else if (sd_d > -2.2) {
			col *= 1.07;
		}
		float w = sin(dot(px, vec2(0.012, 0.005)) - TIME * 0.9);
		float band = smoothstep(0.8, 1.0, w) * (0.6 + 0.4 * sin(dot(px, vec2(0.003, -0.011)) + TIME * 0.2));
		col += band * wind_band * vec3(0.8, 1.0, 0.45);
	}
	COLOR = vec4(col, 1.0) * COLOR;
}
