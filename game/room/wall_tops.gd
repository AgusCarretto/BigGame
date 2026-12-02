class_name WallTops
extends Node2D
## Tope de las paredes visto desde arriba: bloques de piedra trabados con junta (con el tono del relleno de la receta)
## y un borde claro, gastado, del lado que da al piso.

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
	# Tope de piedra (pulido M4.5; antes, una banda lisa): bloques trabados con junta, cada uno con su tono. Se
	# dibuja con cuatro texturas de una baldosa armadas una sola vez (una llamada por celda, no decenas).
	var variants: Array = _variants()
	for c: Vector2i in _cells:
		draw_texture(variants[absi(hash(c)) % variants.size()], Vector2(c * _tile))
	for c: Vector2i in _cells:
		var o := Vector2(c * _tile)
		if not _is_wall.call(c + Vector2i.DOWN):
			draw_rect(Rect2(o + Vector2(0, t - w), Vector2(t, w)), _rim)
			# Canto gastado: unas muescas oscuras sobre el borde que da al piso.
			var hh: int = absi(hash(c))
			for k: int in 2:
				draw_rect(Rect2(o + Vector2(float((hh >> (k * 5)) % 28) + 2.0, t - w), Vector2(2, 1)), _fill.darkened(0.2))
		if not _is_wall.call(c + Vector2i.UP):
			draw_rect(Rect2(o, Vector2(t, w)), _rim)
		if not _is_wall.call(c + Vector2i.LEFT):
			draw_rect(Rect2(o, Vector2(w, t)), _rim)
		if not _is_wall.call(c + Vector2i.RIGHT):
			draw_rect(Rect2(o + Vector2(t - w, 0), Vector2(w, t)), _rim)


static var _cache: Dictionary = {}


## Cuatro baldosas de tope para este relleno: bloques de 16 × 8 trabados (la fila de abajo corrida 8 px), tono propio
## por bloque, canto claro arriba, junta oscura y alguna grieta.
func _variants() -> Array:
	var key: String = "%s:%d" % [_fill.to_html(), _tile]
	if _cache.has(key):
		return _cache[key]
	var out: Array = []
	var mortar: Color = _fill.darkened(0.35)
	for v: int in 4:
		var img := Image.create(_tile, _tile, false, Image.FORMAT_RGBA8)
		img.fill(mortar)
		for row: int in _tile / 8:
			var shift: int = 8 if row % 2 == 1 else 0
			for bx: int in range(-shift, _tile, 16):
				var x0: int = maxi(0, bx)
				var x1: int = mini(_tile, bx + 15)
				if x1 <= x0:
					continue
				var h: int = absi(hash(Vector3i(bx + v * 37, row, v)))
				var tone: Color = _fill.lightened(0.06 * float(h % 3)) if h % 5 != 0 else _fill.darkened(0.12)
				img.fill_rect(Rect2i(x0, row * 8, x1 - x0, 7), tone)
				img.fill_rect(Rect2i(x0, row * 8, x1 - x0, 1), tone.lightened(0.12))
				if h % 7 == 0:
					img.fill_rect(Rect2i(mini(x1 - 3, x0 + 2 + h % 9), row * 8 + 3, 2, 1), mortar)
		out.append(ImageTexture.create_from_image(img))
	_cache[key] = out
	return out
