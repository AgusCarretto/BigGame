class_name FloorWear
extends Node2D
## Desgaste del piso de una sala (R2.3), dibujado una vez por sala con su semilla: manchas de bordes desparejos,
## musgo contra las paredes y baldosas rotas con borde irregular (pozo de tierra, labio iluminado arriba, sombra
## abajo, astillas y grietas que salen del borde). Va en una sola imagen, encima de las losas y debajo de las manchas
## de la receta. Los valores están en la receta (`desgaste`) y cada sala puede pisarlos (`variantes[].desgaste`).
## Se dibuja en una imagen y se muestra en pedacitos (un Sprite2D por mancha, con su región): un sprite del tamaño de
## la sala hacía que cada luz de la sala lo volviera a pintar entero (de 405 a 269 FPS en la entrada).

## Colores (biblia de arte: nada de negro puro). Van en el tono de la piedra del piso (malva grisáceo), porque la
## luz ámbar de la zona ya los calienta: en marrón salían anaranjados.
const DIRT: Color = Color("#1a1416")
const DIRT_B: Color = Color("#1e171a")
const FACE: Color = Color("#140f11")
const FACE_HI: Color = Color("#2a2125")
const SHADOW: Color = Color("#0d0a0b")
const CHIP: Color = Color("#6f6268")
const RIM: Color = Color("#c8aea4")
const CRACK: Color = Color("#19121a")
const STAIN: Color = Color("#2c2026")
const MOSS: Color = Color("#232a1d")
const MOSS_HI: Color = Color("#313a26")

var _img: Image
var _rng := RandomNumberGenerator.new()
var _noise := FastNoiseLite.new()
var _floor: Callable # (Vector2i celda) -> bool
var _near_wall: Callable # (Vector2i celda) -> bool
var _reserved: Dictionary = {}
var _tile: int = 32
var _boxes: Array[Rect2i] = []


## `size_px`: la sala en píxeles. `is_floor` y `near_wall` reciben una celda. `reserved`: celdas donde no va una
## baldosa rota (puertas, piezas de puzzle).
func build(cfg: Dictionary, size_px: Vector2i, tile: int, seed_: int, is_floor: Callable, near_wall: Callable, reserved: Array) -> void:
	name = "FloorWear"
	z_index = -19
	_tile = tile
	_floor = is_floor
	_near_wall = near_wall
	for c: Vector2i in reserved:
		_reserved[c] = true
	_rng.seed = seed_
	_noise.seed = seed_
	_noise.frequency = 0.22
	_img = Image.create(size_px.x, size_px.y, false, Image.FORMAT_RGBA8)
	var cells: Array[Vector2i] = []
	for y: int in size_px.y / tile:
		for x: int in size_px.x / tile:
			if is_floor.call(Vector2i(x, y)):
				cells.append(Vector2i(x, y))
	if cells.is_empty():
		return
	var stains: Array = cfg.get("manchas", [3, 5])
	for i: int in _rng.randi_range(int(stains[0]), int(stains[1])):
		_stain(_spot(cells, false), _rng.randf_range(10.0, 24.0))
	var moss: float = float(cfg.get("musgo", 0.16))
	for c: Vector2i in cells:
		if near_wall.call(c) and _rng.randf() < moss:
			_moss(Vector2(c * tile) + Vector2(_rng.randf_range(4, 28), _rng.randf_range(2, 14)), _rng.randf_range(4.0, 9.0))
	var holes: Array = cfg.get("rotas", [2, 3])
	for i: int in _rng.randi_range(int(holes[0]), int(holes[1])):
		var c: Vector2i = _spot(cells, true)
		if c.x >= 0:
			_hole(Vector2(c * tile) + Vector2(16, 16) + Vector2(_rng.randf_range(-6, 6), _rng.randf_range(-6, 6)), _rng.randf_range(11.0, 16.0))
	var cracks: Array = cfg.get("grietas", [0, 0])
	for i: int in _rng.randi_range(int(cracks[0]), int(cracks[1])):
		_seam_crack(_spot(cells, false))
	var tex := ImageTexture.create_from_image(_img)
	var room := Rect2i(Vector2i.ZERO, size_px)
	for b: Rect2i in _boxes:
		var r: Rect2i = b.intersection(room)
		if r.size.x <= 0 or r.size.y <= 0:
			continue
		var s := Sprite2D.new()
		s.texture = tex
		s.centered = false
		s.region_enabled = true
		s.region_rect = Rect2(r)
		s.position = Vector2(r.position)
		# Sin las luces de la sala: la luz aditiva volvía marrón claro lo oscuro (el pozo parecía un bulto).
		s.light_mask = 0
		add_child(s)


## Cuántos pedazos dibujó (para los tests).
func pieces() -> int:
	return get_child_count()


## Una celda al azar; con `clear`, lejos de las paredes y de lo reservado (las baldosas rotas no van debajo de una
## placa ni en una puerta). Devuelve (-1, -1) si no encuentra.
func _spot(cells: Array[Vector2i], clear: bool) -> Vector2i:
	for tries: int in 30:
		var c: Vector2i = cells[_rng.randi() % cells.size()]
		if not clear:
			return c
		var ok: bool = not _near_wall.call(c)
		for dy: int in range(-1, 2):
			for dx: int in range(-1, 2):
				if _reserved.has(c + Vector2i(dx, dy)) or not _floor.call(c + Vector2i(dx, dy)):
					ok = false
		if ok:
			return c
	return Vector2i(-1, -1)


func _inside(p: Vector2, c: Vector2, r: float, rough: float) -> bool:
	var d: float = p.distance_to(c) / r + _noise.get_noise_2dv(p) * rough
	return d < 1.0


func _on_floor(p: Vector2i) -> bool:
	if p.x < 0 or p.y < 0 or p.x >= _img.get_width() or p.y >= _img.get_height():
		return false
	return _floor.call(Vector2i(p.x / _tile, p.y / _tile))


func _put(p: Vector2i, color: Color) -> void:
	if _on_floor(p):
		_img.set_pixelv(p, color)


## Mancha: transparente, con el borde punteado para que no tenga una línea dura.
func _stain(cell: Vector2i, r: float) -> void:
	var c: Vector2 = Vector2(cell * _tile) + Vector2(16, 16)
	var a: float = _rng.randf_range(0.14, 0.22)
	_boxes.append(Rect2i(Vector2i(c - Vector2(r, r) * 1.4), Vector2i(Vector2(r, r) * 2.8) + Vector2i.ONE))
	for y: int in range(int(c.y - r * 1.4), int(c.y + r * 1.4)):
		for x: int in range(int(c.x - r * 1.4), int(c.x + r * 1.4)):
			var p := Vector2(x, y)
			var d: float = p.distance_to(c) / r + _noise.get_noise_2dv(p * 0.6) * 0.55
			if d < 0.82 or (d < 1.0 and (x + y) % 2 == 0):
				_put(Vector2i(x, y), Color(STAIN, a))


## Musgo contra la pared: verde oscuro con algunos puntos claros, estirado a lo largo de la pared.
func _moss(c: Vector2, r: float) -> void:
	_boxes.append(Rect2i(Vector2i(c - Vector2(r * 1.8, r)), Vector2i(Vector2(r * 3.6, r * 2.0)) + Vector2i.ONE))
	for y: int in range(int(c.y - r), int(c.y + r)):
		for x: int in range(int(c.x - r * 1.8), int(c.x + r * 1.8)):
			var p := Vector2(x, y)
			var q := Vector2(c.x + (x - c.x) / 1.8, c.y + (y - c.y) / 0.7)
			if _inside(q, c, r, 0.6):
				var hi: bool = _rng.randf() < 0.18
				_put(Vector2i(x, y), Color(MOSS_HI if hi else MOSS, 0.65))


## Baldosa rota (ronda 1 del pulido): un pedazo de losa que falta. Polígono de 6 a 8 puntas (bordes rectos, de
## piedra quebrada, no peludos), sombra arriba (la tira el borde), tierra más clara abajo con cascotes, el filo de
## abajo claro y a veces una grieta corta que sigue la dirección de las juntas. Con la luz arriba se leía como un bulto.
func _hole(c: Vector2, r: float) -> void:
	var box := Rect2i(Vector2i(c - Vector2(r, r) * 1.3), Vector2i(Vector2(r, r) * 2.6))
	_boxes.append(box.grow(9))
	var pts := PackedVector2Array()
	var n: int = _rng.randi_range(6, 8)
	var start: float = _rng.randf() * TAU
	for i: int in n:
		var ang: float = start + TAU * (float(i) + _rng.randf_range(-0.25, 0.25)) / float(n)
		# Más ancho que alto: en la vista 3/4 el piso se ve achatado.
		pts.append(c + Vector2(cos(ang), sin(ang) * 0.75) * r * _rng.randf_range(0.7, 1.1))
	var inside: Dictionary = {}
	for y: int in range(box.position.y, box.end.y):
		for x: int in range(box.position.x, box.end.x):
			var q := Vector2(x - posmod(x, 2) + 1, y - posmod(y, 2) + 1)
			if Geometry2D.is_point_in_polygon(q, pts):
				inside[Vector2i(x, y)] = true
	for p: Vector2i in inside:
		var depth: int = 0
		while depth < 4 and inside.has(p - Vector2i(0, depth + 1)):
			depth += 1
		var col: Color = DIRT if _noise.get_noise_2d(p.x * 0.8, p.y * 0.8) > -0.2 else DIRT_B
		# Un pozo, no un bulto: arriba la sombra que tira el borde, abajo la tierra un poco más clara.
		if depth < 3:
			col = SHADOW
		elif depth < 4:
			col = FACE
		elif not inside.has(p + Vector2i(0, 1)) or not inside.has(p + Vector2i(0, 2)):
			col = FACE_HI
		_put(p, col)
	# Borde de afuera: el filo de abajo agarra la luz; el resto, una línea oscura de piedra partida (cortada).
	for p: Vector2i in inside:
		if not inside.has(p + Vector2i(0, 1)) and posmod(p.x, 3) != 0:
			_put(p + Vector2i(0, 1), Color(RIM, 0.55))
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1)]:
			if not inside.has(p + d) and _rng.randf() < 0.6:
				_put(p + d, Color(CRACK, 0.7))
	# Cascotes en el fondo: piedritas de 2×1 claras.
	for p: Vector2i in inside:
		if _rng.randf() < 0.008 and inside.has(p + Vector2i(1, 0)) and inside.has(p - Vector2i(0, 3)):
			_put(p, Color(CHIP, 0.7))
			_put(p + Vector2i(1, 0), Color(CHIP, 0.4))
	# Grietas cortas que siguen las juntas (horizontales o verticales, con algún quiebre).
	for k: int in _rng.randi_range(0, 1):
		var dir: Vector2i = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)][_rng.randi() % 4]
		var p := Vector2i(c) + Vector2i(Vector2(dir) * r * 0.9)
		while inside.has(p):
			p += dir
		p += dir
		for step: int in _rng.randi_range(2, 5):
			if _rng.randf() < 0.25:
				p += Vector2i(dir.y, dir.x) * (1 if _rng.randf() < 0.5 else -1)
			p += dir
			_put(p, Color(CRACK, 0.85))


## Grieta fina (ronda 2 del pulido; reemplaza el dibujo de grieta de la receta, que parecía una ramita): sigue una
## junta de las losas, con algún escalón de un píxel y una ramita corta. Línea oscura con el borde de abajo claro.
func _seam_crack(cell: Vector2i) -> void:
	var horizontal: bool = _rng.randf() < 0.6
	var dir := Vector2i(1, 0) if horizontal else Vector2i(0, 1)
	if _rng.randf() < 0.5:
		dir = -dir
	var p: Vector2i = cell * _tile
	if horizontal:
		p += Vector2i(_rng.randi_range(2, _tile - 3), 16 * _rng.randi_range(0, 1) + 1)
	else:
		p += Vector2i(16 * _rng.randi_range(0, 1) + 1, _rng.randi_range(2, _tile - 3))
	var length: int = _rng.randi_range(7, 15)
	_boxes.append(Rect2i(p - Vector2i(17, 17), Vector2i(35, 35)))
	var side := Vector2i(dir.y, dir.x)
	for step: int in length:
		if _rng.randf() < 0.18:
			p += side * (1 if _rng.randf() < 0.5 else -1)
		p += dir
		_put(p, Color(CRACK, 0.75))
		_put(p + Vector2i(0, 1) if horizontal else p + Vector2i(1, 0), Color(RIM, 0.22))
		if _rng.randf() < 0.08:
			var q: Vector2i = p
			for b: int in _rng.randi_range(2, 4):
				q += dir + side
				_put(q, Color(CRACK, 0.55))
