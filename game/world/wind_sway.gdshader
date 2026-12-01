shader_type canvas_item;
// Viento (Wind.sway_material): la base del dibujo queda quieta y la punta se corre unos píxeles. Las ráfagas recorren
// el mapa de este a oeste y cada planta tiene su fase (sale de su posición), así no se mueven todas iguales.

uniform float height = 128.0; // alto del dibujo en píxeles (el sprite va con centered = false: y = 0 arriba)
uniform float amp = 1.2;      // cuánto se corre la punta, en píxeles

void vertex() {
	float k = clamp(1.0 - VERTEX.y / height, 0.0, 1.0);
	vec2 o = MODEL_MATRIX[3].xy;
	float ph = o.x * 0.021 + o.y * 0.013;
	float gust = 0.55 + 0.45 * sin(TIME * 0.31 + o.x * 0.004);
	VERTEX.x += (sin(TIME * 1.6 + ph) + 0.35 * sin(TIME * 3.7 + ph * 1.7)) * amp * gust * k;
}
