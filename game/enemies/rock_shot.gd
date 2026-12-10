class_name RockShot
extends Node2D
## Piedra que escupe el Gusano de Roca grande (M5.2): vuela en arco hasta `to`; en el piso, un círculo rojo que se
## llena avisa dónde cae. Al caer pega si el jugador está adentro y deja polvo.

signal landed(at: Vector2)

const WARN: Color = Color(1.0, 0.28, 0.18)
const TONES: Array[Color] = [Color(0.24, 0.2, 0.18), Color(0.45, 0.38, 0.32), Color(0.65, 0.56, 0.46)]

var from: Vector2
var to: Vector2
var time: float = 0.75
var height: float = 40.0
var radius: float = 14.0
var damage: int = 10
var _t: float = 0.0
var _done: bool = false


func _ready() -> void:
	top_level = true
	z_index = 4
	global_position = from


func _process(delta: float) -> void:
	if _done:
		return
	_t += delta
	var k: float = clampf(_t / time, 0.0, 1.0)
	global_position = from.lerp(to, k)
	queue_redraw()
	if k >= 1.0:
		_done = true
		var p: Node = get_tree().get_first_node_in_group(&"player")
		if p is Player and (p as Player).global_position.distance_to(to) <= radius:
			(p as Player).take_hit(damage, to)
		landed.emit(to)
		queue_free()


func _draw() -> void:
	var k: float = clampf(_t / time, 0.0, 1.0)
	var target: Vector2 = to - global_position
	# Aviso en el piso (en coordenadas del destino).
	draw_set_transform(target, 0.0, Vector2(1.0, 0.5))
	draw_circle(Vector2.ZERO, radius, Color(WARN, 0.12))
	draw_circle(Vector2.ZERO, radius * k, Color(WARN, 0.25))
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 24, Color(WARN, 0.8), 1.0)
	# Sombra bajo la piedra y la piedra en el aire.
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.5))
	draw_circle(Vector2.ZERO, 4.0, Color(0, 0, 0, 0.3))
	draw_set_transform(Vector2.ZERO)
	var up := Vector2(0, roundf(-sin(k * PI) * height))
	draw_circle(up, 4.0, TONES[0])
	draw_circle(up + Vector2(-0.5, -0.5), 3.0, TONES[1])
	draw_rect(Rect2(up + Vector2(-2, -2), Vector2(2, 1)), TONES[2])
