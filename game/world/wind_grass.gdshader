shader_type canvas_item;
// Viento sobre el pasto (Wind.grass_material): una franja apenas más clara cruza el campo, como cuando el viento
// acuesta las hojas. Va por píxel del juego (floor), así no se ve más fina que el arte.

uniform float strength = 0.06;
varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

// COLOR ya llega con la textura aplicada (Godot 4): solo se le suma la franja.
void fragment() {
	vec2 p = floor(world);
	float w = sin(dot(p, vec2(0.012, 0.005)) - TIME * 0.9);
	float band = smoothstep(0.8, 1.0, w) * (0.6 + 0.4 * sin(dot(p, vec2(0.003, -0.011)) + TIME * 0.2));
	COLOR.rgb += band * strength * vec3(0.8, 1.0, 0.45) * COLOR.a;
}
