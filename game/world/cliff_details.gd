class_name CliffDetails
extends Node2D
## Lo que hace que el acantilado no sea una pared lisa (dibujado de a píxel, sin suavizado, con la luz del estilo LPC
## desde arriba a la izquierda):
## - grietas dentadas con su borde claro;
## - salientes de roca (luz arriba, sombra abajo), a veces con musgo encima;
## - manchones de musgo en la cara;
## - raíces y enredaderas que cuelgan desde el borde de arriba y se mecen con el viento (Hanging, que solo se redibuja
##   cuando la cámara está cerca del acantilado).
## Las rocas al pie y las caras con hiedra las arma Village (letra q y recipe["acantilado"]).

const ROCK_L: Color = Color(0.62, 0.43, 0.29)
const ROCK_M: Color = Color(0.46, 0.31, 0.21)
const ROCK_D: Color = Color(0.25, 0.15, 0.1)
const CRACK: Color = Color(0.17, 0.1, 0.07)
const MOSS: Array[Color] = [Color(0.22, 0.36, 0.16), Color(0.32, 0.5, 0.2), Color(0.45, 0.62, 0.26)]

var height: float = 96.0
var columns: Array[int] = [] # columnas (en celdas) donde hay cara de roca (sin la boca ni la cascada)
var tile: float = 32.0
var _cracks: Array = [] # PackedVector2Array de píxeles
var _ledges: Array = [] # [Rect2, musgo]
var _moss: Array = [] # [posición, color]
var hanging: Hanging


func setup(cols: Array[int], cliff_height: float, tile_size: float) -> void:
	columns = cols
	height = cliff_height
	tile = tile_size
	var r := RandomNumberGenerator.new()
	r.seed = 4040
	for cx: int in columns:
		var x0: float = cx * tile
		if r.randf() < 0.3:
			_cracks.append(_crack(r, Vector2(x0 + r.randi_range(4, 28), r.randi_range(8, 40))))
		if r.randf() < 0.22:
			var w: int = r.randi_range(10, 22)
			_ledges.append([Rect2(x0 + r.randi_range(0, 32 - w), r.randi_range(24, int(height) - 26), w, 4), r.randf() < 0.6])
		if r.randf() < 0.35:
			var c := Vector2(x0 + r.randi_range(4, 28), r.randi_range(6, int(height) - 12))
			for i: int in r.randi_range(6, 16):
				_moss.append([c + Vector2(r.randi_range(-4, 4), r.randi_range(-3, 3)), MOSS[r.randi() % MOSS.size()]])
	hanging = Hanging.new()
	hanging.setup(columns, tile, r)
	add_child(hanging)


## Grieta: baja zigzagueando de a píxel, con alguna rama corta.
func _crack(r: RandomNumberGenerator, from: Vector2) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var p: Vector2 = from
	for i: int in r.randi_range(14, 40):
		pts.append(p)
		p += Vector2(r.randi_range(-1, 1), 1)
		if r.randf() < 0.08:
			var b: Vector2 = p
			for k: int in r.randi_range(2, 6):
				b += Vector2(1 if r.randf() < 0.5 else -1, 1)
				pts.append(b)
	return pts


func _draw() -> void:
	for pts: PackedVector2Array in _cracks:
		for p: Vector2 in pts:
			draw_rect(Rect2(p, Vector2.ONE), CRACK)
			draw_rect(Rect2(p + Vector2(-1, 0), Vector2.ONE), ROCK_L) # borde con luz (a la izquierda)
	for l: Array in _ledges:
		var rr: Rect2 = l[0]
		draw_rect(Rect2(rr.position, Vector2(rr.size.x, 1)), ROCK_L)
		draw_rect(Rect2(rr.position + Vector2(0, 1), Vector2(rr.size.x, 2)), ROCK_M)
		draw_rect(Rect2(rr.position + Vector2(1, 3), Vector2(rr.size.x - 2, 1)), ROCK_D)
		draw_rect(Rect2(rr.position + Vector2(2, 4), Vector2(rr.size.x - 4, 1)), Color(0, 0, 0, 0.25))
		if l[1]:
			for x: int in int(rr.size.x):
				if (x * 7 + int(rr.position.x)) % 3 != 0:
					draw_rect(Rect2(rr.position + Vector2(x, -1 - (x % 2)), Vector2(1, 1 + (x % 2))), MOSS[(x + int(rr.position.y)) % MOSS.size()])
	for m: Array in _moss:
		draw_rect(Rect2(m[0], Vector2.ONE), m[1])


## Raíces y enredaderas que cuelgan del borde de arriba; se mecen (más abajo, más) y se redibujan solo cerca.
class Hanging extends Node2D:
	const VINE: Color = Color(0.18, 0.33, 0.15)
	const LEAF: Array[Color] = [Color(0.27, 0.47, 0.2), Color(0.38, 0.6, 0.25)]
	const ROOT: Color = Color(0.3, 0.2, 0.13)
	var strands: Array = [] # [x, largo, fase, es_raíz]
	var _t: float = 0.0

	func setup(cols: Array[int], tile: float, r: RandomNumberGenerator) -> void:
		for cx: int in cols:
			for i: int in 2:
				if r.randf() < 0.32:
					strands.append([cx * tile + r.randi_range(2, 30), r.randi_range(18, 70), r.randf() * TAU, r.randf() < 0.35])

	func _process(delta: float) -> void:
		_t += delta
		var cam: Camera2D = get_viewport().get_camera_2d()
		if cam and cam.get_screen_center_position().y < 420.0:
			queue_redraw()

	func _draw() -> void:
		var cam: Camera2D = get_viewport().get_camera_2d()
		var cx: float = cam.get_screen_center_position().x if cam else 0.0
		for s: Array in strands:
			var x0: float = s[0]
			if absf(x0 - cx) > 400.0:
				continue
			var length: int = s[1]
			var root: bool = s[3]
			for y: int in length:
				var k: float = float(y) / float(length)
				var x: float = round(x0 + sin(_t * 1.4 + float(s[2])) * 1.6 * k * k + sin(y * 0.35 + float(s[2])) * 0.6)
				draw_rect(Rect2(x, y, 1, 1), ROOT if root else VINE)
				if not root and y % 5 == 2:
					var side: float = 1.0 if (y / 5) % 2 == 0 else -2.0
					draw_rect(Rect2(x + side, y, 2, 1), LEAF[(y / 5) % 2])
					draw_rect(Rect2(x + side * 0.5, y + 1, 1, 1), LEAF[0])
				elif root and y % 9 == 4 and y < length - 4:
					draw_rect(Rect2(x + 1, y + 1, 1, 1), ROOT)
					draw_rect(Rect2(x + 2, y + 2, 1, 1), ROOT)
