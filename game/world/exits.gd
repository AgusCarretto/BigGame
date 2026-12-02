class_name RoomExit
extends Area2D
## Salida de un piso: la escalera para bajar, la de subida (al piso de arriba o, desde el piso 1, a la boca de la
## mazmorra; siempre abierta, con la luz de afuera que entra por arriba) o el portal para volver a la aldea. Arranca cerrada (el portal se ve
## apagado; la escalera no está) y se abre al limpiar la sala, con luz, partículas y un sonido.
## Abierta, se usa con el botón de acción ("Bajar" o "Volver", con su globito): pisarla no hace nada, así nadie se
## va de un piso sin querer. Emite `used` cuando el jugador la usa.

signal used

enum Kind { STAIRS, PORTAL, STAIRS_UP }

const PLAYER_LAYER: int = 2
const STAIRS_TEX: Texture2D = preload("res://assets/propio/escalera.png")
const STAIRS_UP_TEX: Texture2D = preload("res://assets/propio/escalera_subida.png")
const DAYLIGHT: Color = Color(1.0, 0.92, 0.72)

var kind: Kind = Kind.PORTAL
var is_open: bool = false
var _t: float = 0.0
var _open_t: float = 0.0
var _light: PointLight2D
var _sparks: CPUParticles2D
var _stairs: Sprite2D
var _use: Interactable


func _ready() -> void:
	collision_layer = 0
	collision_mask = PLAYER_LAYER
	monitorable = false
	monitoring = false
	z_index = -15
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
	_light.color = Color(0.45, 0.85, 1.0) if kind == Kind.PORTAL else DAYLIGHT if kind == Kind.STAIRS_UP else Color(1.0, 0.85, 0.55)
	_light.energy = 0.0
	_light.texture_scale = 1.4
	add_child(_light)
	_sparks = CPUParticles2D.new()
	_sparks.amount = 14
	_sparks.lifetime = 1.2
	_sparks.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	_sparks.emission_sphere_radius = 9.0
	_sparks.direction = Vector2.UP
	_sparks.spread = 20.0
	_sparks.gravity = Vector2(0, -18)
	_sparks.initial_velocity_min = 4.0
	_sparks.initial_velocity_max = 12.0
	var ramp := Gradient.new()
	var c: Color = _light.color
	ramp.colors = PackedColorArray([Color(1, 1, 1, 0.9), Color(c, 0.0)])
	_sparks.color_ramp = ramp
	_sparks.emitting = false
	_sparks.z_index = 30
	add_child(_sparks)
	if kind == Kind.STAIRS:
		_stairs = Sprite2D.new()
		_stairs.texture = STAIRS_TEX
		_stairs.modulate.a = 0.0
		add_child(_stairs)
		visible = false
	elif kind == Kind.STAIRS_UP:
		# Va en la primera fila del piso, contra la pared norte: el pie del dibujo queda en el borde de abajo de su
		# baldosa y el hueco con el arco se mete en la cara de la pared (por eso se dibuja sobre ella).
		_stairs = Sprite2D.new()
		_stairs.texture = STAIRS_UP_TEX
		_stairs.position = Vector2(0, 16 - STAIRS_UP_TEX.get_height() / 2.0)
		_stairs.z_index = 3
		add_child(_stairs)
		_light.position = Vector2(0, -40)
		_light.texture_scale = 0.9
		# Polvo que cae despacio en la luz que entra.
		_sparks.position = Vector2(0, -38)
		_sparks.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		_sparks.emission_rect_extents = Vector2(10, 4)
		_sparks.direction = Vector2.DOWN
		_sparks.gravity = Vector2(0, 6)
		_sparks.initial_velocity_min = 2.0
		_sparks.initial_velocity_max = 5.0
		_sparks.lifetime = 2.2
		_sparks.amount = 8
		_sparks.z_index = 0


func open() -> void:
	if is_open:
		return
	is_open = true
	visible = true
	_use = Interactable.new()
	_use.name = "Use"
	_use.verb = Interactable.Verb.DOWN if kind == Kind.STAIRS else Interactable.Verb.UP if kind == Kind.STAIRS_UP else Interactable.Verb.BACK
	_use.reach = 28.0
	_use.bubble_offset = Vector2(0, -34)
	_use.used.connect(func() -> void: used.emit())
	add_child(_use)
	_open_t = 0.0
	_sparks.emitting = true
	if _stairs and kind == Kind.STAIRS:
		create_tween().tween_property(_stairs, "modulate:a", 1.0, 0.5)


## Lo que se usa con el botón de acción (null mientras está cerrada).
func use_point() -> Interactable:
	return _use


func _process(delta: float) -> void:
	_t += delta
	if is_open:
		_open_t += delta
		var glow: float = 0.55 if kind == Kind.STAIRS_UP else 0.9 + 0.1 * sin(_t * 5.0)
		_light.energy = minf(1.0, _open_t * 2.0) * glow
	queue_redraw()


func _draw() -> void:
	if kind != Kind.PORTAL:
		return
	# Portal: anillo de runas en el piso; apagado es piedra gris, abierto gira y brilla.
	var k: float = minf(1.0, _open_t * 2.0) if is_open else 0.0
	var stone := Color(0.42, 0.4, 0.5)
	var glow := Color(0.55, 0.9, 1.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.5))
	draw_circle(Vector2.ZERO, 15.0, Color(0.1, 0.09, 0.14, 0.9))
	draw_arc(Vector2.ZERO, 15.0, 0.0, TAU, 32, stone.lerp(glow, k), 2.0)
	for i in 8:
		var a: float = TAU * i / 8.0 + _t * 1.5 * k
		draw_rect(Rect2(Vector2.from_angle(a) * 11.0 - Vector2(1, 1), Vector2(2, 2)), stone.lerp(Color(1, 1, 1), k))
	if k > 0.0:
		draw_circle(Vector2.ZERO, 11.0 * k, Color(glow, 0.35 + 0.15 * sin(_t * 4.0)))
		draw_arc(Vector2.ZERO, 7.0, _t * 3.0, _t * 3.0 + PI, 16, Color(1, 1, 1, 0.8 * k), 1.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
