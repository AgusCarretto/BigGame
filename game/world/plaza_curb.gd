class_name PlazaCurb
extends Node2D
## Cordón de la plaza: una línea clara del lado del sol y una oscura del otro, donde el empedrado toca el pasto.

var _cells: Dictionary = {}
var _tile: int = 32
var _dark: Color
var _light: Color


func setup(cells: Array[Vector2i], tile: int, dark: Color, light: Color) -> void:
	for c: Vector2i in cells:
		_cells[c] = true
	_tile = tile
	_dark = dark
	_light = light
	queue_redraw()


func _draw() -> void:
	var t := float(_tile)
	for c: Vector2i in _cells:
		var o := Vector2(c * _tile)
		if not _cells.has(c + Vector2i.UP):
			draw_rect(Rect2(o, Vector2(t, 2)), _light)
		if not _cells.has(c + Vector2i.LEFT):
			draw_rect(Rect2(o, Vector2(2, t)), _light)
		if not _cells.has(c + Vector2i.DOWN):
			draw_rect(Rect2(o + Vector2(0, t - 2), Vector2(t, 2)), _dark)
		if not _cells.has(c + Vector2i.RIGHT):
			draw_rect(Rect2(o + Vector2(t - 2, 0), Vector2(2, t)), _dark)
