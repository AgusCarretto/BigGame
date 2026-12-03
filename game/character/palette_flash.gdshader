shader_type canvas_item;
// Capa del paper doll: cambia la rampa de 6 tonos del generador LPC, tiñe (aviso de ataque) y destella en blanco (golpe).

uniform vec3 ramp_from[6];
uniform vec3 ramp_to[6];
uniform int ramp_size = 0;
uniform vec4 tint : source_color = vec4(1.0, 0.25, 0.2, 1.0);
uniform float tint_amount : hint_range(0.0, 1.0) = 0.0;
uniform float flash : hint_range(0.0, 1.0) = 0.0;
// Brillo de un arma mejorada: tinte que late y un destello que recorre la hoja.
uniform vec4 glow : source_color = vec4(1.0, 0.85, 0.5, 1.0);
uniform float glow_amount : hint_range(0.0, 1.0) = 0.0;

// Contorno de 1 px (R2.2: los murciélagos se perdían contra el piso).
uniform vec4 outline_color : source_color = vec4(0.06, 0.03, 0.08, 1.0);
uniform float outline : hint_range(0.0, 1.0) = 0.0;

varying vec4 modulate;

void vertex() {
	modulate = COLOR;
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	bool edge = false;
	if (outline > 0.0 && c.a < 0.5) {
		vec2 px = TEXTURE_PIXEL_SIZE;
		float a = max(max(texture(TEXTURE, UV + vec2(px.x, 0.0)).a, texture(TEXTURE, UV - vec2(px.x, 0.0)).a),
				max(texture(TEXTURE, UV + vec2(0.0, px.y)).a, texture(TEXTURE, UV - vec2(0.0, px.y)).a));
		edge = a > 0.5;
	}
	for (int i = 0; i < 6; i++) {
		if (i >= ramp_size) {
			break;
		}
		if (distance(c.rgb, ramp_from[i]) < 0.01) {
			c.rgb = ramp_to[i];
			break;
		}
	}
	c.rgb = mix(c.rgb, tint.rgb, tint_amount);
	c.rgb = mix(c.rgb, vec3(1.0), flash);
	if (glow_amount > 0.0 && c.a > 0.01) {
		float pulse = 0.5 + 0.5 * sin(TIME * 3.0);
		float sweep = smoothstep(0.9, 1.0, sin(TIME * 2.2 - (UV.x + UV.y) * 60.0));
		c.rgb = mix(c.rgb, glow.rgb, glow_amount * (0.3 + 0.25 * pulse));
		c.rgb = mix(c.rgb, vec3(1.0), glow_amount * 0.7 * sweep);
	}
	if (edge) {
		c = vec4(outline_color.rgb, outline_color.a * outline);
	}
	COLOR = c * modulate;
}
