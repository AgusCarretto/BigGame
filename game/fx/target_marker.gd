class_name TargetMarker
extends Node2D
## Marca sutil debajo del enemigo elegido por el apuntado automático: un óvalo que respira y aparece o
## desaparece con un fundido corto.

var size: Vector2 = Vector2(24, 9)
var color: Color = Color(1.0, 0.89, 0.63)
var max_alpha: float = 0.5
var fade: float = 0.15

var _target: Node2D
var _alpha: float = 0.0
var _t: float = 0.0


func _ready() -> void:
	var cfg: Dictionary = CombatData.player()["feel"]["marker"]
	size = Vector2(cfg["size"][0], cfg["size"][1])
	color = Color(cfg["color"])
	max_alpha = float(cfg["alpha"])
	fade = float(cfg["fade"])
	z_index = -14


## El enemigo marcado; null apaga la marca con fundido.
func set_target(t: Node2D) -> void:
	if t != null and is_instance_valid(t):
		_target = t
	elif _target != null and t == null:
		_target = null


func target() -> Node2D:
	return _target


func visible_alpha() -> float:
	return _alpha


func _process(delta: float) -> void:
	_t += delta
	var alive: bool = _target != null and is_instance_valid(_target) and not _target.get_health().is_dead()
	if not alive:
		_target = null
	_alpha = move_toward(_alpha, max_alpha if alive else 0.0, max_alpha / maxf(0.01, fade) * delta)
	if alive:
		global_position = _target.global_position
	queue_redraw()


func _draw() -> void:
	if _alpha <= 0.0:
		return
	var pulse: float = 0.85 + 0.15 * sin(_t * 6.0)
	var c := Color(color, _alpha * pulse)
	var pts := PackedVector2Array()
	for i in 25:
		var ang: float = TAU * i / 24.0
		pts.append(Vector2(cos(ang) * size.x / 2.0, sin(ang) * size.y / 2.0))
	draw_polyline(pts, Color(c, c.a * 0.35), 3.0)
	draw_polyline(pts, c, 1.0)
