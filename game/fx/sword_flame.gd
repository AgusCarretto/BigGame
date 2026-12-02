class_name SwordFlame
extends Node2D
## La espada en llamas (brasero de la mazmorra): brasas que suben desde la hoja y una luz naranja. En el último
## segundo titila, para avisar que se apaga.

var lit: bool = false:
	set(v):
		lit = v
		if _sparks:
			_sparks.emitting = v
		if _light:
			_light.enabled = v
var aim: Vector2 = Vector2.DOWN
var left: float = 0.0
var _sparks: CPUParticles2D
var _light: PointLight2D
var _t: float = 0.0


func _ready() -> void:
	_sparks = CPUParticles2D.new()
	# Pocas brasas chicas y anaranjadas: con 34 aditivas de 6 px se volvía una mancha blanca (pulido M4.5).
	_sparks.amount = 18
	_sparks.lifetime = 0.45
	_sparks.texture = _dot()
	_sparks.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	_sparks.emission_sphere_radius = 4.0
	_sparks.direction = Vector2.UP
	_sparks.spread = 25.0
	_sparks.gravity = Vector2(0, -60)
	_sparks.initial_velocity_min = 8.0
	_sparks.initial_velocity_max = 22.0
	_sparks.scale_amount_min = 1.0
	_sparks.scale_amount_max = 2.0
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1.0, 0.82, 0.4, 0.9))
	ramp.add_point(0.4, Color(1.0, 0.45, 0.1, 0.75))
	ramp.set_color(ramp.get_point_count() - 1, Color(0.6, 0.15, 0.05, 0.0))
	_sparks.color_ramp = ramp
	_sparks.local_coords = false
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_sparks.material = mat
	_sparks.emitting = lit
	add_child(_sparks)
	_light = PointLight2D.new()
	var g := GradientTexture2D.new()
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(0.5, 0.0)
	g.width = 64
	g.height = 64
	var gr := Gradient.new()
	gr.set_color(0, Color(1, 1, 1, 1))
	gr.set_color(1, Color(1, 1, 1, 0))
	g.gradient = gr
	_light.texture = g
	_light.texture_scale = 1.6
	_light.color = Color(1.0, 0.6, 0.25)
	_light.energy = 0.9
	_light.enabled = lit
	add_child(_light)


func _process(delta: float) -> void:
	_t += delta
	# La llama va en la punta de la espada, hacia donde mira o pega.
	# A la altura de la mano que lleva la espada (no a los pies).
	_sparks.position = aim * 10.0 + Vector2(0, -6)
	_light.position = aim * 8.0 + Vector2(0, -6)
	var blink: bool = left < 1.0 and fmod(_t, 0.2) < 0.1
	_light.energy = (0.3 if blink else 0.75) + sin(_t * 23.0) * 0.08
	_sparks.modulate.a = 0.45 if blink else 1.0


static func _dot() -> ImageTexture:
	var img := Image.create(2, 2, false, Image.FORMAT_RGBA8)
	img.fill(Color.WHITE)
	return ImageTexture.create_from_image(img)
