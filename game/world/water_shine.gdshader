shader_type canvas_item;
// Brillo del agua (WaterLife): destellos de un píxel (con una crucecita tenue) que titilan sueltos y una franja de luz
// que pasa despacio. Solo sobre los píxeles azules (la orilla de pasto de las piezas de borde no brilla).

uniform float glints = 0.6;  // fuerza de los destellos
uniform float band = 0.05;   // fuerza de la franja
varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

// Con mod: sin() de números grandes pierde precisión en la GPU y el sorteo se vuelve parejo.
float hash(vec2 p) {
	p = mod(p, 251.0);
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	float water = step(COLOR.g * 0.92, COLOR.b);
	vec2 px = floor(world);
	vec2 cell = floor(px / 4.0);
	float h = hash(cell);
	float tw = 0.0;
	if (h > 0.975) {
		tw = smoothstep(0.82, 1.0, sin(TIME * (1.2 + h * 1.5) + hash(cell + 7.0) * 6.2831));
	}
	vec2 in_cell = px - cell * 4.0 - vec2(1.0);
	float d = abs(in_cell.x) + abs(in_cell.y);
	float shape = d < 0.5 ? 1.0 : (d < 1.5 ? 0.35 : 0.0);
	// Franja cortada por otra onda más lenta: manchones de luz que pasan, no rayas parejas.
	float w = smoothstep(0.88, 1.0, sin(dot(px, vec2(0.02, 0.035)) - TIME * 0.7));
	float patches = smoothstep(0.2, 1.0, sin(dot(px, vec2(-0.017, 0.009)) + TIME * 0.23));
	COLOR.rgb += (tw * shape * glints + w * patches * band) * water * vec3(0.85, 0.95, 1.0);
}
