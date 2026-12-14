class_name RegionMap
extends Control
## El mapa chico de la región (diario y pestaña Mapa en la superficie): el plano (agua, bosque, caminos, casas, plaza)
## a `zoom` píxeles por celda, una marca numerada por misión y "estás acá" (R3.6b), que late.

var marks: Array = []
## Celda del jugador en la región (-1 si no está en ella).
var you: Vector2i = Vector2i(-1, -1)
var zoom: int = 2
var _t: float = 0.0
static var _tex: ImageTexture


func _init(cell_zoom: int = 2) -> void:
	zoom = cell_zoom
	var t: ImageTexture = texture()
	custom_minimum_size = Vector2(t.get_size()) * zoom + Vector2(4, 4)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


static func texture() -> ImageTexture:
	if _tex == null:
		var rows: PackedStringArray = FileAccess.get_file_as_string("res://data/rooms/region.txt").strip_edges().split("\n")
		var img := Image.create(rows[0].length(), rows.size(), false, Image.FORMAT_RGBA8)
		for y: int in rows.size():
			for x: int in rows[y].length():
				var ch: String = rows[y][x]
				var c := Color(0.36, 0.56, 0.3)
				if "~nbQm".contains(ch):
					c = Color(0.24, 0.45, 0.6)
				elif ch == "A" or ch == "a":
					c = Color(0.2, 0.38, 0.2)
				elif "-gc".contains(ch):
					c = Color(0.62, 0.5, 0.33)
				elif ch == "=":
					c = Color(0.65, 0.63, 0.58)
				elif "#MW".contains(ch):
					c = Color(0.4, 0.28, 0.2)
				elif "HTRCEGPUZO1234567890IJ".contains(ch):
					c = Color(0.72, 0.32, 0.25)
				img.set_pixel(x, y, c)
		_tex = ImageTexture.create_from_image(img)
	return _tex


func _process(delta: float) -> void:
	if you.x >= 0 and is_visible_in_tree():
		_t += delta
		queue_redraw()


func _draw() -> void:
	var t: ImageTexture = texture()
	var r := Rect2(Vector2(2, 2), Vector2(t.get_size()) * zoom)
	draw_rect(r.grow(2), Color(0.13, 0.09, 0.08))
	draw_rect(r.grow(1), Color(0.55, 0.42, 0.24))
	draw_texture_rect(t, r, false)
	for m: Array in marks:
		var p: Vector2 = r.position + Vector2(m[0]) * zoom + Vector2(1, 1)
		draw_rect(Rect2(p - Vector2(7, 9), Vector2(14, 18)), Color(0.13, 0.09, 0.08))
		draw_rect(Rect2(p - Vector2(6, 8), Vector2(12, 16)), QuestIcon.SIDE)
		draw_string(UiText.font(), p + Vector2(-4, 5), str(m[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, UiText.SIZE, Color(0.13, 0.09, 0.08))
	if you.x >= 0:
		var p: Vector2 = (r.position + Vector2(you) * zoom + Vector2(1, 1)).floor()
		var k: float = fmod(_t, 1.1) / 1.1
		draw_arc(p, 4.0 + k * 10.0, 0.0, TAU, 24, Color(0.55, 1.0, 0.55, 1.0 - k), 1.5)
		draw_rect(Rect2(p - Vector2(4, 4), Vector2(8, 8)), Door.OUT)
		draw_rect(Rect2(p - Vector2(3, 3), Vector2(6, 6)), Color(0.55, 1.0, 0.55))
		draw_rect(Rect2(p - Vector2(3, 3), Vector2(6, 2)), Color(0.85, 1.0, 0.85))
