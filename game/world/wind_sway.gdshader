shader_type canvas_item;
// Viento (Wind.sway_material): la base del dibujo queda quieta y la punta se corre unos píxeles. Las ráfagas recorren
// el mapa de este a oeste y cada planta tiene su fase (sale de su posición), así no se mueven todas iguales.
// Con `birch`, el árbol es un abedul: el tronco marrón pasa a blanco con manchas oscuras (por píxel de la textura, así
// no "nadan") y la copa a un verde más claro y amarillo. Es el mismo dibujo OGA-BY, recoloreado al dibujarlo.

uniform float height = 128.0; // alto del dibujo en píxeles (el sprite va con centered = false: y = 0 arriba)
uniform float amp = 1.2;      // cuánto se corre la punta, en píxeles
uniform bool birch = false;

void vertex() {
	float k = clamp(1.0 - VERTEX.y / height, 0.0, 1.0);
	vec2 o = MODEL_MATRIX[3].xy;
	float ph = o.x * 0.021 + o.y * 0.013;
	float gust = 0.55 + 0.45 * sin(TIME * 0.31 + o.x * 0.004);
	VERTEX.x += (sin(TIME * 1.6 + ph) + 0.35 * sin(TIME * 3.7 + ph * 1.7)) * amp * gust * k;
}

void fragment() {
	if (birch) {
		vec3 c = COLOR.rgb;
		vec2 px = floor(UV / TEXTURE_PIXEL_SIZE);
		bool bark = c.r > c.g * 1.12 && c.b < c.g * 1.05;
		if (bark) {
			float lum = dot(c, vec3(0.3, 0.59, 0.11));
			vec3 white = mix(vec3(0.52, 0.5, 0.48), vec3(0.93, 0.91, 0.86), smoothstep(0.08, 0.3, lum));
			// Manchas: rayitas horizontales cortas, de a píxel.
			float row = fract(sin(px.y * 17.13) * 437.58);
			float mark = step(0.78, row) * step(mod(px.x + floor(row * 7.0), 4.0), 1.5);
			c = mix(white, vec3(0.18, 0.16, 0.16), mark * 0.85);
		} else {
			c = mix(c, c * vec3(1.14, 1.12, 0.78) + vec3(0.03, 0.03, 0.0), 0.65);
		}
		COLOR.rgb = c;
	}
}
