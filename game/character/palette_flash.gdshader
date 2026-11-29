shader_type canvas_item;
// Capa del paper doll: cambia la rampa de 6 tonos del generador LPC, tiñe (aviso de ataque) y destella en blanco (golpe).

uniform vec3 ramp_from[6];
uniform vec3 ramp_to[6];
uniform int ramp_size = 0;
uniform vec4 tint : source_color = vec4(1.0, 0.25, 0.2, 1.0);
uniform float tint_amount : hint_range(0.0, 1.0) = 0.0;
uniform float flash : hint_range(0.0, 1.0) = 0.0;

varying vec4 modulate;

void vertex() {
	modulate = COLOR;
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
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
	COLOR = c * modulate;
}
