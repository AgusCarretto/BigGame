class_name Altar
extends StaticBody2D
## Altar de bendiciones del descanso (letra &): estrado y pedestal de piedra (assets/propio/altar.png) con una luz
## dorada que flota en el cuenco y suelta motas. Al tocarlo se elige una de tres bendiciones; usado, la luz se apaga y
## queda un hilo de humo. Uno por piso por incursión (Blessings).

signal used(a: Altar)

const TEX: Texture2D = preload("res://assets/propio/altar.png")
const GLOW: Color = Color(1.0, 0.82, 0.42)

var spent: bool = false
var _t: float = 0.0
var _light: PointLight2D
var _motes: CPUParticles2D
var _use: Interactable


func _ready() -> void:
	collision_layer = Room.WALL_LAYER
	collision_mask = 0
	var shape := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(34, 14)
	shape.shape = r
	shape.position = Vector2(0, -7)
	add_child(shape)
	var sh := GroundShadow.new()
	sh.size = Vector2(44, 12)
	sh.alpha = 0.35
	sh.moves = false
	sh.show_behind_parent = true
	add_child(sh)
	var s := Sprite2D.new()
	s.texture = TEX
	s.centered = false
	s.position = Vector2(-20, -43)
	s.show_behind_parent = true
	# Un poco más oscuro que el dibujo: con su luz dorada y el ámbar de la mazmorra se lavaba (pulido M4.5).
	s.modulate = Color(0.78, 0.72, 0.66)
	add_child(s)
	_light = PointLight2D.new()
	_light.texture = FirePiece._glow()
	_light.color = GLOW
	_light.texture_scale = 1.6
	_light.position = Vector2(0, -44)
	add_child(_light)
	_motes = CPUParticles2D.new()
	_motes.amount = 10
	_motes.lifetime = 1.6
	_motes.position = Vector2(0, -44)
	_motes.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	_motes.emission_sphere_radius = 5.0
	_motes.direction = Vector2.UP
	_motes.spread = 30.0
	_motes.gravity = Vector2(0, -12)
	_motes.initial_velocity_min = 3.0
	_motes.initial_velocity_max = 9.0
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Color(1, 1, 0.9, 0.95), Color(GLOW, 0.0)])
	_motes.color_ramp = ramp
	add_child(_motes)
	_use = Interactable.new()
	_use.name = "Use"
	_use.verb = Interactable.Verb.TOUCH
	_use.reach = 36.0
	_use.position = Vector2(0, 10)
	_use.bubble_offset = Vector2(0, -74)
	_use.used.connect(func() -> void: used.emit(self))
	add_child(_use)
	_apply()


func spend() -> void:
	spent = true
	_apply()


func _apply() -> void:
	if _light == null:
		return
	_light.energy = 0.12 if spent else 0.55
	_motes.emitting = not spent
	_use.enabled = not spent


func _process(delta: float) -> void:
	_t += delta
	# Solo se anima si se ve (el piso entero está armado y las demás salas no se ven).
	var view: Rect2 = get_viewport().get_canvas_transform().affine_inverse() * get_viewport().get_visible_rect()
	if not view.grow(64.0).has_point(global_position):
		return
	if not spent:
		_light.energy = 0.5 + 0.08 * sin(_t * 2.5)
	queue_redraw()


## La luz del cuenco: un núcleo que respira con un halo; usado, un hilo de humo gris.
func _draw() -> void:
	var c := Vector2(0, -44 + floorf(1.5 * sin(_t * 1.8)))
	if spent:
		for i: int in 3:
			var y: float = -40.0 - fmod(_t * 8.0 + i * 6.0, 18.0)
			draw_rect(Rect2(Vector2(floorf(sin(y * 0.3) * 2.0), y), Vector2(1, 2)), Color(0.7, 0.66, 0.6, 0.4))
		return
	draw_circle(c, 7.0, Color(GLOW, 0.18))
	draw_circle(c, 4.5, Color(GLOW, 0.55))
	draw_circle(c, 2.5, Color(1, 0.97, 0.85))
