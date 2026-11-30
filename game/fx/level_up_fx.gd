class_name LevelUpFx
extends Node2D
## Festejo de subir de nivel, pegado al jugador: una columna de luz dorada que sube y se apaga, dos anillos que se
## abren en el piso, chispas que suben y una luz que ilumina alrededor. Se borra solo.

const GOLD: Color = Color(1.0, 0.85, 0.35)
const DURATION: float = 1.1

var _t: float = 0.0
var _light: PointLight2D


func _ready() -> void:
	z_index = 5
	var p := CPUParticles2D.new()
	p.amount = 28
	p.lifetime = 0.9
	p.one_shot = true
	p.explosiveness = 0.75
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(12, 4)
	p.direction = Vector2.UP
	p.spread = 18.0
	p.gravity = Vector2(0, 30)
	p.initial_velocity_min = 50.0
	p.initial_velocity_max = 110.0
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.0
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Color(1, 1, 0.85, 1), Color(GOLD, 0.9), Color(GOLD, 0.0)])
	ramp.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
	p.color_ramp = ramp
	p.emitting = true
	add_child(p)
	_light = PointLight2D.new()
	var grad := Gradient.new()
	grad.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 128
	tex.height = 128
	_light.texture = tex
	_light.color = GOLD
	_light.energy = 1.4
	_light.texture_scale = 1.6
	_light.position = Vector2(0, -20)
	add_child(_light)


func _process(delta: float) -> void:
	_t += delta
	_light.energy = 1.4 * (1.0 - _t / DURATION)
	queue_redraw()
	if _t >= DURATION:
		queue_free()


func _draw() -> void:
	var k: float = clampf(_t / DURATION, 0.0, 1.0)
	# Columna de luz: sube rápido y se angosta mientras se apaga.
	var h: float = 70.0 * minf(1.0, k * 4.0)
	var w: float = 14.0 * (1.0 - k)
	for i in 6:
		var a: float = (1.0 - k) * 0.12 * (6 - i)
		draw_rect(Rect2(-w / 2.0 - i, -h, w + i * 2, h), Color(GOLD, a * 0.5))
	draw_rect(Rect2(-w / 4.0, -h, w / 2.0, h), Color(1, 1, 0.9, (1.0 - k) * 0.8))
	# Dos anillos en el piso (elipses), uno detrás del otro.
	for j in 2:
		var kk: float = clampf(k * 1.4 - j * 0.25, 0.0, 1.0)
		if kk <= 0.0 or kk >= 1.0:
			continue
		var r: float = 6.0 + 38.0 * (1.0 - pow(1.0 - kk, 2.0))
		var pts := PackedVector2Array()
		for s in 33:
			var ang: float = TAU * s / 32.0
			pts.append(Vector2(cos(ang) * r, sin(ang) * r * 0.4).round())
		draw_polyline(pts, Color(GOLD, 1.0 - kk), 2.0)
