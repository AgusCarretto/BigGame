class_name RoomExit
extends Area2D
## Salida de un piso: la escalera para bajar o el portal para volver a la aldea. Arranca cerrada (el portal se ve
## apagado; la escalera no está) y se abre al limpiar la sala, con luz, partículas y un sonido.
## Emite `used` cuando el jugador la pisa estando abierta: cuenta el paso de afuera a adentro, mirado en cada paso
## de física con las posiciones de ese momento. No se usa body_entered porque Godot lo avisa un paso de física
## tarde: si el jugador pisaba la salida cerrada justo cuando moría el último enemigo, el aviso llegaba con la
## salida ya abierta y lo mandaba a la aldea (y en los tests, que teletransportan, pasaba seguido).

signal used

enum Kind { STAIRS, PORTAL }

const PLAYER_LAYER: int = 2
const STAIRS_TEX: Texture2D = preload("res://assets/propio/escalera.png")

var kind: Kind = Kind.PORTAL
var is_open: bool = false
var _t: float = 0.0
var _open_t: float = 0.0
var _light: PointLight2D
var _sparks: CPUParticles2D
var _stairs: Sprite2D
var _shape: CollisionShape2D
## Si el jugador estaba encima en el último paso de física (o al abrirse la salida).
var _was_inside: bool = false


func _ready() -> void:
	collision_layer = 0
	collision_mask = PLAYER_LAYER
	monitorable = false
	monitoring = false
	z_index = -15
	_shape = CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 11.0
	_shape.shape = circle
	add_child(_shape)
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
	_light.color = Color(0.45, 0.85, 1.0) if kind == Kind.PORTAL else Color(1.0, 0.85, 0.55)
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


func open() -> void:
	if is_open:
		return
	is_open = true
	visible = true
	# Si el jugador ya está parado encima al abrirse, no cuenta: tiene que salir y entrar.
	_was_inside = player_inside()
	_open_t = 0.0
	_sparks.emitting = true
	if _stairs:
		create_tween().tween_property(_stairs, "modulate:a", 1.0, 0.5)


func _physics_process(_delta: float) -> void:
	if not is_open:
		return
	var inside: bool = player_inside()
	if inside and not _was_inside:
		used.emit()
	_was_inside = inside


## Si los pies del jugador tocan la salida ahora mismo.
func player_inside() -> bool:
	var p: Node = get_tree().get_first_node_in_group(&"player")
	if not p is Player:
		return false
	var feet: CollisionShape2D = p.get_node_or_null("Feet")
	if feet == null or feet.shape == null:
		return false
	return _shape.shape.collide(_shape.global_transform, feet.shape, feet.global_transform)


func _process(delta: float) -> void:
	_t += delta
	if is_open:
		_open_t += delta
		_light.energy = minf(1.0, _open_t * 2.0) * (0.9 + 0.1 * sin(_t * 5.0))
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
