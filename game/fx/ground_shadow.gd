class_name GroundShadow
extends Node2D
## Sombra ovalada en el piso (para lo que vuela). `scale_factor` la achica cuando lo que la proyecta sube.

var size: Vector2 = Vector2(16, 5)
var scale_factor: float = 1.0
var alpha: float = 0.45
## Las de las cosas quietas (árboles, barriles) no se mueven: se dibujan una vez y no procesan nada (en la región son
## más de mil).
var moves: bool = true


func _ready() -> void:
	z_index = -13
	if not moves:
		set_process(false)
		queue_redraw()


## Solo se redibuja cuando cambia (las de las cosas quietas se dibujan una vez; son muchas en la aldea).
var _drawn: Vector2 = Vector2(-1, -1)


func _process(_delta: float) -> void:
	var now := Vector2(size * scale_factor)
	if now != _drawn:
		_drawn = now
		queue_redraw()


func _draw() -> void:
	var s := size * scale_factor
	var pts := PackedVector2Array()
	for i in 20:
		var a: float = TAU * i / 20.0
		pts.append(Vector2(cos(a) * s.x / 2.0, sin(a) * s.y / 2.0))
	draw_colored_polygon(pts, Color(0.03, 0.02, 0.06, alpha))
