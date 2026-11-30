class_name Vignette
extends CanvasLayer
## Viñeta suave en los bordes de la pantalla (debajo de la interfaz). Fuerza y suavidad salen de la receta de la sala.

const SHADER_CODE: String = """
shader_type canvas_item;
uniform float strength = 0.5;
uniform float softness = 0.6;
uniform vec2 aspect = vec2(1.0, 1.0);
void fragment() {
	vec2 p = (UV - 0.5) * aspect;
	float d = length(p) / length(0.5 * aspect);
	float v = smoothstep(1.0 - softness, 1.15, d);
	COLOR = vec4(0.03, 0.01, 0.06, v * strength);
}
"""

var _rect: ColorRect
var _mat: ShaderMaterial


func _ready() -> void:
	layer = 3
	_rect = ColorRect.new()
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	var shader := Shader.new()
	shader.code = SHADER_CODE
	_mat = ShaderMaterial.new()
	_mat.shader = shader
	_rect.material = _mat
	add_child(_rect)
	get_viewport().size_changed.connect(_update_aspect)
	_update_aspect()


func configure(cfg: Dictionary) -> void:
	_mat.set_shader_parameter("strength", float(cfg.get("fuerza", 0.5)))
	_mat.set_shader_parameter("softness", float(cfg.get("suavidad", 0.6)))


func strength() -> float:
	return float(_mat.get_shader_parameter("strength"))


func _update_aspect() -> void:
	var s: Vector2 = get_viewport().get_visible_rect().size
	_mat.set_shader_parameter("aspect", Vector2(s.x / maxf(1.0, s.y), 1.0))
