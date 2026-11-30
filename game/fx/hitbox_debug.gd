class_name HitboxDebug
extends Node2D
## Dibuja las áreas de golpe cuando está prendido (desde el menú; apagado por defecto): cuerpos, alcances,
## cono de puntería y el tajo recién dado. Cada personaje dice sus formas con debug_shapes():
##   [centro, radio, color]  círculo
##   ["sector", centro, radio, desde, hasta, color]  porción de círculo (ángulos en radianes)

static var enabled: bool = false


func _ready() -> void:
	z_index = 90


func _process(_delta: float) -> void:
	visible = enabled
	if enabled:
		queue_redraw()


func _draw() -> void:
	for group: StringName in [&"player", &"enemies"]:
		for n: Node in get_tree().get_nodes_in_group(group):
			if n.has_method("debug_shapes"):
				for s: Array in n.call("debug_shapes"):
					_shape(s)


func _shape(s: Array) -> void:
	if s[0] is String and s[0] == "sector":
		var center: Vector2 = s[1] - global_position
		var r: float = s[2]
		var c: Color = s[5]
		var pts := PackedVector2Array([center])
		for i in 17:
			pts.append(center + Vector2.from_angle(lerpf(s[3], s[4], i / 16.0)) * r)
		draw_colored_polygon(pts, Color(c, c.a * 0.3))
		pts.append(center)
		draw_polyline(pts, c, 1.0)
	else:
		var center: Vector2 = s[0] - global_position
		var c: Color = s[2]
		draw_circle(center, s[1], Color(c, c.a * 0.15))
		draw_arc(center, s[1], 0.0, TAU, 32, c, 1.0)
