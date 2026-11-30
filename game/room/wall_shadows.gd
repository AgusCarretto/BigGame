class_name WallShadows
extends Node2D
## Sombras suaves en el piso al pie de las paredes (cuadriláteros con degradé de opaco a transparente).

var _quads: Array = []


func setup(quads: Array) -> void:
	_quads = quads
	queue_redraw()


func _draw() -> void:
	for q: Array in _quads:
		draw_polygon(q[0], q[1])
