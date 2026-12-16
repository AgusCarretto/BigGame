class_name DashLesson
extends Node2D
## R3.7c: la práctica corta del dash, en la sala del enemigo que lo enseñó (ya vacía: es segura). Marcas en el piso
## delante del jugador; cada una se enciende cuando el jugador la cruza haciendo un dash. Con todas, "¡Así se hace!"
## y se va. Si el jugador sale de la sala, la práctica se pierde con ella (el dash ya está aprendido).
## También tiene el dibujo de la mochila vieja del aventurero (`Pack`), lo que queda en la escena.

signal finished

const MARK_RADIUS: float = 9.0
const HIT_RADIUS: float = 15.0
const GOLD: Color = Color(1.0, 0.84, 0.36)

var player: Player
var marks: Array[Vector2] = []
var lit: Array[bool] = []
var _t: float = 0.0
var _done: bool = false


var _from: Vector2
var _dir: Vector2
var _count: int = 3
var _gap: float = 44.0
var _area: Rect2


## Las marcas en línea desde `from`, sin salirse de `area` (la sala, con margen). Se ponen en el primer cuadro de
## física (hace falta el espacio físico): hacia `dir` si el camino está libre de paredes y objetos; si no, hacia el
## otro lado, abajo o arriba.
func setup(p: Player, from: Vector2, dir: Vector2, count: int, gap: float, area: Rect2) -> void:
	player = p
	_from = from
	_dir = dir
	_count = count
	_gap = gap
	_area = area.grow(-28.0)
	z_index = -1


func _place_marks() -> void:
	var dirs: Array[Vector2] = [_dir, -_dir, Vector2.DOWN, Vector2.UP, Vector2.RIGHT, Vector2.LEFT]
	var pick: Vector2 = _dir
	for d: Vector2 in dirs:
		if _clear(_from, _spot(d, _count - 1) + d * 16.0):
			pick = d
			break
	for i: int in _count:
		marks.append(to_local(_spot(pick, i)).round())
		lit.append(false)


func _spot(d: Vector2, i: int) -> Vector2:
	var at: Vector2 = _from + d * _gap * (i + 1)
	return Vector2(clampf(at.x, _area.position.x, _area.end.x), clampf(at.y, _area.position.y, _area.end.y))


## Libre para el dash: tres rayos (el centro y los costados del cuerpo) contra lo que frena al jugador.
func _clear(a: Vector2, b: Vector2) -> bool:
	if a.distance_to(b) < _gap * _count * 0.8:
		return false
	var space := get_world_2d().direct_space_state
	var side: Vector2 = (b - a).normalized().orthogonal() * 7.0
	for off: Vector2 in [Vector2.ZERO, side, -side]:
		var q := PhysicsRayQueryParameters2D.create(a + off, b + off, Player.WALL_LAYER)
		if player and is_instance_valid(player):
			q.exclude = [player.get_rid()]
		if not space.intersect_ray(q).is_empty():
			return false
	return true


func lit_count() -> int:
	return lit.count(true)


func _physics_process(delta: float) -> void:
	_t += delta
	if marks.is_empty():
		_place_marks()
	queue_redraw()
	if _done or player == null or not is_instance_valid(player):
		return
	if player.state != Player.State.DODGE:
		return
	for i: int in marks.size():
		if not lit[i] and to_local(player.global_position).distance_to(marks[i]) <= HIT_RADIUS:
			lit[i] = true
			var audio: Node = get_node_or_null("/root/Audio")
			if audio:
				audio.call("play_sfx", "coin", 1.2 + 0.15 * lit_count())
	if not lit.is_empty() and not lit.has(false):
		_done = true
		finished.emit()
		var t := create_tween()
		t.tween_interval(0.6)
		t.tween_property(self, "modulate:a", 0.0, 0.5)
		t.tween_callback(queue_free)


func _draw() -> void:
	for i: int in marks.size():
		var c: Vector2 = marks[i]
		if lit[i]:
			draw_circle(c, MARK_RADIUS, Color(GOLD, 0.55))
			draw_arc(c, MARK_RADIUS + 1.0, 0.0, TAU, 20, GOLD, 1.0)
		else:
			# Late de a poco: un anillo dorado con un punto en el medio.
			var k: float = 0.5 + 0.5 * sin(_t * 5.0 + i * 0.8)
			draw_arc(c, MARK_RADIUS, 0.0, TAU, 20, Color(GOLD, 0.55 + 0.35 * k), 1.0)
			draw_arc(c, MARK_RADIUS - 3.0, 0.0, TAU, 16, Color(GOLD, 0.2 + 0.2 * k), 1.0)
			draw_rect(Rect2(c - Vector2(1, 1), Vector2(2, 2)), Color(GOLD, 0.8))


## La mochila vieja del aventurero, aplastada entre las piedras, con las botas gastadas al lado. Dibujada por código.
class Pack extends Node2D:
	func _draw() -> void:
		var dark := Color(0.16, 0.1, 0.07)
		var leather := Color(0.42, 0.27, 0.16)
		var light := Color(0.56, 0.38, 0.22)
		var strap := Color(0.3, 0.19, 0.11)
		# Sombra.
		draw_rect(Rect2(-9, 3, 22, 3), Color(0, 0, 0, 0.3))
		# Cascotes alrededor ("entre las piedras que dejó el gusano"): piedritas con su lado oscuro.
		for r: Rect2 in [Rect2(-15, -1, 5, 4), Rect2(-12, 3, 3, 2), Rect2(14, 2, 4, 3), Rect2(-2, 4, 3, 2), Rect2(18, -2, 3, 3)]:
			draw_rect(r, Color(0.36, 0.32, 0.28))
			draw_rect(Rect2(r.position, Vector2(r.size.x, 1)), Color(0.52, 0.47, 0.41))
			draw_rect(Rect2(r.position + Vector2(0, r.size.y - 1), Vector2(r.size.x, 1)), Color(0.2, 0.17, 0.15))
		# Mochila: cuerpo, tapa caída y correa.
		draw_rect(Rect2(-8, -8, 13, 11), dark)
		draw_rect(Rect2(-7, -7, 11, 9), leather)
		draw_rect(Rect2(-7, -7, 11, 3), light)
		draw_rect(Rect2(-3, -4, 3, 2), Color(0.75, 0.62, 0.3))
		draw_rect(Rect2(-9, -2, 2, 5), strap)
		# Las botas, una tumbada.
		draw_rect(Rect2(7, -4, 4, 7), dark)
		draw_rect(Rect2(8, -3, 2, 5), leather)
		draw_rect(Rect2(7, 2, 6, 2), dark)
		draw_rect(Rect2(11, -1, 6, 4), dark)
		draw_rect(Rect2(12, 0, 4, 2), leather)
