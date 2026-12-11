shader_type canvas_item;
// DESCARTADO (R3.3): con este material en los tiles, la luz 2D de Godot casi no llegaba. La muestra usa mapas de
// normales hechos en la CPU (tools/muestra/luz2d.gd, normal_map). Queda como registro del intento.
// R3.3 (muestra gráfica, camino A): normales calculadas en la GPU a partir del propio dibujo, sin hojas de normales.
// La altura de cada píxel sale de su brillo y de su alfa: los bordes del dibujo quedan biselados y las vetas y
// grietas, en relieve. Así cualquier sprite o tile recibe la luz 2D con volumen. Es una aproximación: un mapa de
// normales pintado o renderizado (camino B) da formas más limpias.
// La luz se calcula a mano (light()): con NORMAL o NORMAL_MAP, el cálculo de Godot dejaba los tiles sin luz.

uniform float strength = 2.2;
uniform float edge = 0.7;
// Cuánto de la luz llega igual, sin importar la normal (para que el relieve no apague lo plano).
uniform float wrap = 0.35;

varying vec3 bump;

float height_at(sampler2D tex, vec2 uv) {
	vec4 c = texture(tex, uv);
	float lum = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	return (lum * 0.55 + edge * 0.45) * c.a;
}

void fragment() {
	vec2 px = TEXTURE_PIXEL_SIZE;
	float l = height_at(TEXTURE, UV - vec2(px.x, 0.0));
	float r = height_at(TEXTURE, UV + vec2(px.x, 0.0));
	float u = height_at(TEXTURE, UV - vec2(0.0, px.y));
	float d = height_at(TEXTURE, UV + vec2(0.0, px.y));
	// x hacia la derecha, y hacia abajo (como la pantalla), z hacia el que mira.
	bump = normalize(vec3((l - r) * strength, (u - d) * strength, 1.0));
	COLOR = texture(TEXTURE, UV) * COLOR;
}

void light() {
	// Del píxel hacia la luz, con la luz un poco levantada sobre el piso.
	vec3 to_light = normalize(vec3(LIGHT_DIRECTION.xy, 0.8));
	float nl = clamp(dot(bump, to_light), 0.0, 1.0);
	nl = wrap + (1.0 - wrap) * nl;
	LIGHT = vec4(LIGHT_COLOR.rgb * COLOR.rgb * LIGHT_ENERGY, LIGHT_COLOR.a);
}
