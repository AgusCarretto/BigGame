class_name FallingRock
extends Node2D
## M5.4b: piedra que cae del techo después del salto del Rey (fase 3). Primero solo la sombra en el piso, que crece y
## se oscurece con un borde rojo (el aviso); al final la piedra baja de golpe, pega si el jugador está adentro (el
## esquive la atraviesa: Player.take_hit decide) y se rompe en polvo. Con reloj de juego.

signal landed(at: Vector2)

const WARN: Color = Color(1.0, 0.28, 0.18)
const TONES: Array[Color] = [Color(0.2, 0.16, 0.14), Color(0.42, 0.35, 0.29), Color(0.62, 0.53, 0.44)]
## Lo que tarda en bajar la piedra al final del aviso.
const DROP: float = 0.22
const HEIGHT: float = 180.0

var time: float = 1.1
var radius: float = 13.0
var damage: int = 18
var _t: float = 0.0
var _done: bool = false


func _ready() -> void:
	z_index = 4
	add_to_group(&"piedras_rey")


func _process(delta: float) -> void:
	if _done:
		return
	_t += delta
	queue_redraw()
	if _t >= time:
		_done = true
		var p: Node = get_tree().get_first_node_in_group(&"player")
		if p is Player and (p as Player).global_position.distance_to(global_position) <= radius + 4.0:
			(p as Player).take_hit(damage, global_position + Vector2(0, -4))
		DungeonFx.dust(get_parent(), Rect2(global_position - Vector2(9, 5), Vector2(18, 10)), 8)
		var audio: Node = get_node_or_null("/root/Audio")
		if audio:
			audio.call("play_sfx", "pebble", randf_range(0.8, 1.0))
		landed.emit(global_position)
		queue_free()


func _draw() -> void:
	var k: float = clampf(_t / time, 0.0, 1.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.5))
	draw_circle(Vector2.ZERO, radius * (0.4 + 0.6 * k), Color(0, 0, 0, 0.2 + 0.3 * k))
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 24, Color(WARN, 0.4 + 0.5 * k), 1.0)
	draw_set_transform(Vector2.ZERO)
	var fall: float = clampf((_t - (time - DROP)) / DROP, 0.0, 1.0)
	if fall <= 0.0:
		return
	var up := Vector2(0, roundf(-(1.0 - fall) * HEIGHT))
	draw_circle(up, 6.0, TONES[0])
	draw_circle(up + Vector2(-0.5, -0.5), 4.6, TONES[1])
	draw_rect(Rect2(up + Vector2(-3, -3), Vector2(3, 2)), TONES[2])
