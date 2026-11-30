class_name WallTops
extends Node2D
## Tope de las paredes visto desde arriba: relleno oscuro y un borde claro del lado que da al piso.

var _cells: Array[Vector2i] = []
var _tile: int = 32
var _fill: Color
var _rim: Color
var _rim_width: int = 2
var _is_wall: Callable


func setup(cells: Array[Vector2i], tile: int, fill: Color, rim: Color, rim_width: int, is_wall: Callable) -> void:
	_cells = cells
	_tile = tile
	_fill = fill
	_rim = rim
	_rim_width = rim_width
	_is_wall = is_wall
	queue_redraw()


func _draw() -> void:
	var t := float(_tile)
	var w := float(_rim_width)
	for c: Vector2i in _cells:
		var o := Vector2(c * _tile)
		draw_rect(Rect2(o, Vector2(t, t)), _fill)
	for c: Vector2i in _cells:
		var o := Vector2(c * _tile)
		if not _is_wall.call(c + Vector2i.DOWN):
			draw_rect(Rect2(o + Vector2(0, t - w), Vector2(t, w)), _rim)
		if not _is_wall.call(c + Vector2i.UP):
			draw_rect(Rect2(o, Vector2(t, w)), _rim)
		if not _is_wall.call(c + Vector2i.LEFT):
			draw_rect(Rect2(o, Vector2(w, t)), _rim)
		if not _is_wall.call(c + Vector2i.RIGHT):
			draw_rect(Rect2(o + Vector2(t - w, 0), Vector2(w, t)), _rim)
