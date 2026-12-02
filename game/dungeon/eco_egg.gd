class_name EcoEgg
extends Node2D
## Easter egg de la sala del eco (piso 1, mazmorra-zona1.md §8): un charco quieto y un hongo que brilla. Si el
## jugador se queda quieto en la sala `quieto` segundos, la música pasa a la caja de música y del charco suben
## burbujas. Al moverse o salir, vuelve la música de la mazmorra. Todo dibujado por código.

signal music_requested(id: String)

## Agua más azul y saturada de lo real: la luz ámbar de la mazmorra la multiplica y la apaga a gris.
const WATER: Array[Color] = [Color(0.04, 0.14, 0.22), Color(0.07, 0.24, 0.36), Color(0.16, 0.4, 0.56), Color(0.55, 0.86, 1.0)]
const SHROOM: Color = Color(0.62, 1.0, 0.72)

var room_rect: Rect2
var puddle: Vector2
var shroom: Vector2
var still_needed: float = 20.0
var player: Node2D
var active: bool = false
var _still: float = 0.0
var _last: Vector2 = Vector2.INF
var _t: float = 0.0
var _bubbles: CPUParticles2D
var _light: PointLight2D


func _ready() -> void:
	z_index = -14
	_light = PointLight2D.new()
	_light.texture = FirePiece._glow()
	_light.color = SHROOM
	_light.energy = 0.8
	_light.texture_scale = 1.7
	_light.position = shroom + Vector2(0, -8)
	add_child(_light)
	_bubbles = CPUParticles2D.new()
	_bubbles.position = puddle
	_bubbles.amount = 12
	_bubbles.lifetime = 1.4
	_bubbles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_bubbles.emission_rect_extents = Vector2(18, 4)
	_bubbles.direction = Vector2.UP
	_bubbles.spread = 10.0
	_bubbles.gravity = Vector2(0, -10)
	_bubbles.initial_velocity_min = 6.0
	_bubbles.initial_velocity_max = 14.0
	_bubbles.scale_amount_min = 1.0
	_bubbles.scale_amount_max = 2.0
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Color(0.8, 0.95, 1.0, 0.0), Color(0.85, 0.97, 1.0, 0.9), Color(0.85, 0.97, 1.0, 0.0)])
	ramp.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
	_bubbles.color_ramp = ramp
	_bubbles.z_index = 20
	_bubbles.emitting = false
	add_child(_bubbles)


## Segundos que lleva quieto (para los tests).
func still_time() -> float:
	return _still


func _process(delta: float) -> void:
	_t += delta
	if player == null or not is_instance_valid(player):
		return
	var here: bool = room_rect.has_point(player.global_position)
	# Solo se anima (y se vuelve a dibujar) con el jugador en la sala: el resto del tiempo no cuesta nada.
	if here:
		_light.energy = 0.75 + 0.1 * sin(_t * 1.7)
		queue_redraw()
	var moved: bool = _last != Vector2.INF and player.global_position.distance_to(_last) > 0.5
	_last = player.global_position
	if not here or moved:
		_still = 0.0
		if active:
			_set_active(false)
		return
	_still += delta
	if not active and _still >= still_needed:
		_set_active(true)


func _set_active(on: bool) -> void:
	active = on
	_bubbles.emitting = on
	music_requested.emit("caja" if on else "mazmorra")


## El charco: varias elipses que se pisan (borde orgánico), barro mojado alrededor, piedritas en el borde, el reflejo
## verde del hongo y ondas que se abren. Los hongos: tres de distinto tamaño, el grande con el sombrero que brilla.
func _draw() -> void:
	var blobs: Array = [[Vector2(0, 0), 34.0], [Vector2(-22, -3), 20.0], [Vector2(20, 3), 22.0], [Vector2(6, -6), 18.0]]
	for layer: int in 4:
		for b: Array in blobs:
			draw_set_transform(puddle + (b[0] as Vector2), 0.0, Vector2(1.0, 0.42))
			var r: float = float(b[1])
			match layer:
				0:
					draw_circle(Vector2.ZERO, r + 5.0, Color(0.18, 0.13, 0.1, 0.55))
				1:
					draw_circle(Vector2.ZERO, r + 1.0, WATER[0].darkened(0.3))
				2:
					draw_circle(Vector2.ZERO, r - 1.0, WATER[0])
				3:
					draw_circle(Vector2(-3, -3), r * 0.7, WATER[1])
	draw_set_transform(puddle, 0.0, Vector2(1.0, 0.42))
	draw_circle(Vector2(-10, -8), 12.0, WATER[2])
	draw_arc(Vector2(-4, -2), 33.0, PI * 1.08, PI * 1.55, 14, WATER[3], 1.0)
	# reflejo del hongo
	draw_circle(Vector2(22, -10), 5.0, Color(SHROOM, 0.25 + 0.1 * sin(_t * 1.7)))
	var rings: int = 3 if active else 1
	for i: int in rings:
		var k: float = fmod(_t * (0.5 if active else 0.25) + i / float(rings), 1.0)
		draw_arc(Vector2(4, 2), 4.0 + k * 22.0, 0.0, TAU, 24, Color(WATER[3], 0.5 * (1.0 - k)), 1.0)
	draw_set_transform(Vector2.ZERO)
	for p: Vector2 in [Vector2(-46, 2), Vector2(-40, 8), Vector2(38, -6), Vector2(44, 1), Vector2(-8, 16), Vector2(14, 15)]:
		draw_rect(Rect2((puddle + p).floor(), Vector2(2, 2)), Color(0.42, 0.37, 0.33))
		draw_rect(Rect2((puddle + p).floor(), Vector2(1, 1)), Color(0.62, 0.56, 0.5))
	_mushroom(shroom + Vector2(-10, 4), 0.6, 0.5)
	_mushroom(shroom + Vector2(9, 3), 0.75, 0.65)
	_mushroom(shroom, 1.0, 1.0)


func _mushroom(b: Vector2, k: float, glow_k: float) -> void:
	var glow: float = (0.75 + 0.25 * sin(_t * 1.7 + b.x)) * glow_k
	var h: float = round(9.0 * k)
	var w: float = round(8.0 * k)
	draw_rect(Rect2(b + Vector2(-1, -h), Vector2(3, h)), Color(0.86, 0.84, 0.72))
	draw_rect(Rect2(b + Vector2(1, -h), Vector2(1, h)), Color(0.62, 0.6, 0.52))
	draw_circle(b + Vector2(0.5, -h - 2), w + 4.0, Color(SHROOM, 0.14 * glow))
	draw_colored_polygon(PackedVector2Array([b + Vector2(-w, -h), b + Vector2(-w * 0.6, -h - 4 * k), b + Vector2(0, -h - 6 * k), b + Vector2(w * 0.7, -h - 4 * k), b + Vector2(w + 1, -h)]), SHROOM.darkened(0.45))
	draw_colored_polygon(PackedVector2Array([b + Vector2(-w + 1, -h - 1), b + Vector2(-w * 0.5, -h - 4 * k), b + Vector2(0, -h - 5 * k), b + Vector2(w * 0.3, -h - 3 * k), b + Vector2(-1, -h - 1)]), SHROOM.lerp(Color.WHITE, 0.3 * glow))
	draw_rect(Rect2((b + Vector2(w * 0.4, -h - 3 * k)).floor(), Vector2(1, 1)), Color(1, 1, 0.9))
	draw_rect(Rect2((b + Vector2(-w * 0.4, -h - 4 * k)).floor(), Vector2(1, 1)), Color(1, 1, 0.9))
