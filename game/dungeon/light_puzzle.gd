class_name LightPuzzle
extends Node2D
## Caminos con luz (docs/diseno/mazmorra-zona1.md, §6), dibujados por código (arte propio, luz aditiva):
## - el rayo entra por un agujero del techo (letra Y) y sale hacia `dir`;
## - los cristales (G) lo doblan 90°: "/" o "\"; un golpe de espada los gira 90° (cambia de uno al otro);
## - el ojo de piedra (V) se abre cuando el rayo le llega;
## - los pozos (U) no se pueden cruzar, salvo donde pasa el rayo: ahí aparece un puente de luz.
## Se ve el rayo entero siempre: el puzzle es mirar, no adivinar. RoomPuzzle dice qué tiles frenan el rayo.

signal crystal_turned(crystal: Crystal)

const TILE: int = 32
const BEAM: Color = Color(1.0, 0.93, 0.62)
const MAX_STEPS: int = 200

var source: Vector2i = Vector2i(-1, -1)
var dir: Vector2i = Vector2i.RIGHT
## Tiles (del mundo) que frenan el rayo: Callable(tile: Vector2i) -> bool.
var blocked: Callable
var crystals: Dictionary = {} # Vector2i -> Crystal
var eye: Eye
var pits: PitField
var path: Array[Vector2] = []
var lit_tiles: Dictionary = {} # tiles por donde pasa el rayo
var _t: float = 0.0


func _ready() -> void:
	z_index = -11
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = mat


## Recorre el rayo desde la fuente y actualiza el ojo y los puentes. Devuelve si llega al ojo.
func trace() -> bool:
	path.clear()
	lit_tiles.clear()
	var hit_eye: bool = false
	if source.x < 0:
		return false
	var t: Vector2i = source
	var d: Vector2i = dir
	path.append(_center(t))
	for i: int in MAX_STEPS:
		var n: Vector2i = t + d
		if eye and n == eye.tile:
			path.append(_center(n) - Vector2(d) * 10.0)
			hit_eye = true
			break
		if crystals.has(n):
			t = n
			path.append(_center(t))
			lit_tiles[t] = true
			d = (crystals[n] as Crystal).bend(d)
			continue
		if blocked.is_valid() and bool(blocked.call(n)):
			path.append(_center(t) + Vector2(d) * 15.0)
			break
		t = n
		lit_tiles[t] = true
	if path.size() == 1:
		path.append(_center(t))
	if pits:
		pits.set_bridges(lit_tiles)
	if eye:
		eye.set_lit(hit_eye)
	queue_redraw()
	return hit_eye


static func _center(t: Vector2i) -> Vector2:
	return Vector2(t * TILE) + Vector2(16, 16)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	if source.x < 0:
		return
	var shimmer: float = 0.85 + 0.15 * sin(_t * 5.0)
	# La columna de luz que baja del techo hasta el tile de la fuente.
	var c: Vector2 = _center(source)
	var top := c + Vector2(0, -96)
	draw_colored_polygon(PackedVector2Array([top + Vector2(-7, 0), top + Vector2(7, 0), c + Vector2(13, 4), c + Vector2(-13, 4)]), Color(BEAM, 0.16 * shimmer))
	draw_colored_polygon(PackedVector2Array([top + Vector2(-3, 0), top + Vector2(3, 0), c + Vector2(6, 2), c + Vector2(-6, 2)]), Color(BEAM, 0.22 * shimmer))
	# Manchón en el piso.
	for i: int in 3:
		draw_circle(c + Vector2(0, 4), 14.0 - i * 4.0, Color(BEAM, 0.12 + i * 0.08))
	# Motas de polvo en la luz.
	for i: int in 6:
		var y: float = fmod(_t * 14.0 + i * 17.0, 90.0)
		var x: float = sin(_t * 1.3 + i * 2.1) * (3.0 + y * 0.08)
		draw_rect(Rect2((top + Vector2(x, y)).floor(), Vector2(1, 1)), Color(1, 1, 0.9, 0.6))
	# El rayo, en tres capas: halo, cuerpo y núcleo.
	if path.size() < 2:
		return
	var pts := PackedVector2Array()
	for p: Vector2 in path:
		pts.append(p + Vector2(0, -6))
	draw_polyline(pts, Color(BEAM, 0.14 * shimmer), 10.0)
	draw_polyline(pts, Color(BEAM, 0.35 * shimmer), 5.0)
	draw_polyline(pts, Color(1, 1, 0.95, 0.85), 2.0)
	# Brillo en el piso a lo largo del rayo.
	for t: Vector2i in lit_tiles:
		if pits == null or not pits.has(t):
			draw_rect(Rect2(Vector2(t * TILE) + Vector2(4, 10), Vector2(24, 12)), Color(BEAM, 0.05))
		else:
			# Puente de luz sobre el pozo: losas que laten, con borde más claro.
			var a: float = 0.7 + 0.2 * sin(_t * 4.0 + t.x + t.y)
			var r := Rect2(Vector2(t * TILE), Vector2(32, 32))
			draw_rect(r.grow(-1), Color(BEAM, 0.18 * a))
			for i: int in 4:
				var plank := Rect2(r.position + Vector2(2, 3 + i * 7), Vector2(28, 5))
				draw_rect(plank, Color(BEAM, 0.45 * a))
				draw_rect(Rect2(plank.position, Vector2(28, 1)), Color(1, 1, 0.95, 0.6 * a))


## Cristal giratorio sobre un pedestal: dobla el rayo 90° y gira con un golpe.
class Crystal extends StaticBody2D:
	signal turned(c: Crystal)

	var tile: Vector2i
	## "/" o "\".
	var facing: String = "/"
	var sfx: Callable
	var _angle: float = 0.0 # 0 = "/", 90 = "\" (para la animación)
	var _last_hit: int = -100000
	var _t: float = 0.0

	func _ready() -> void:
		collision_layer = Room.WALL_LAYER
		collision_mask = 0
		add_to_group(&"golpeables")
		var shape := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(20, 12)
		shape.shape = r
		shape.position = Vector2(0, -6)
		add_child(shape)
		var sh := GroundShadow.new()
		sh.size = Vector2(22, 7)
		sh.alpha = 0.35
		sh.moves = false
		add_child(sh)
		_angle = 0.0 if facing == "/" else 90.0
		position = Vector2(tile * 32) + Vector2(16, 30)

	## Hacia dónde sale el rayo que entra con dirección d.
	func bend(d: Vector2i) -> Vector2i:
		if facing == "/":
			return Vector2i(-d.y, -d.x)
		return Vector2i(d.y, d.x)

	func hit_point_for(_from: Vector2) -> Vector2:
		return global_position + Vector2(0, -18)

	func sword_hit(_player: Node2D, _aim: Vector2, _fire: bool) -> void:
		if Time.get_ticks_msec() - _last_hit < 300:
			return
		_last_hit = Time.get_ticks_msec()
		turn()

	func turn() -> void:
		facing = "\\" if facing == "/" else "/"
		if sfx.is_valid():
			sfx.call("crystal", 1.0)
		var tw := create_tween()
		tw.tween_property(self, "_angle", 0.0 if facing == "/" else 90.0, 0.15)
		turned.emit(self)

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var out := Door.OUT
		# Pedestal bajo.
		draw_rect(Rect2(-10, -12, 20, 12), out)
		draw_rect(Rect2(-9, -11, 18, 10), Door.STONE)
		draw_rect(Rect2(-9, -11, 18, 1), Door.STONE_LIGHT)
		draw_rect(Rect2(-9, -3, 18, 2), Door.STONE_DARK)
		# El cristal: un rombo celeste que late suave, con la cara espejada en diagonal.
		var c := Vector2(0, -24)
		var glow: float = 0.85 + 0.15 * sin(_t * 3.0)
		var body := PackedVector2Array([c + Vector2(0, -11), c + Vector2(8, 0), c + Vector2(0, 11), c + Vector2(-8, 0)])
		draw_colored_polygon(body, out)
		var inner := PackedVector2Array([c + Vector2(0, -9), c + Vector2(6, 0), c + Vector2(0, 9), c + Vector2(-6, 0)])
		draw_colored_polygon(inner, Color(0.45, 0.8, 0.95) * glow)
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -9), c + Vector2(6, 0), c]), Color(0.75, 0.95, 1.0) * glow)
		# Cara espejada: la diagonal que dobla el rayo.
		var a: float = deg_to_rad(-45.0 + _angle)
		var v := Vector2.from_angle(a) * 7.0
		draw_line(c - v, c + v, out, 3.0)
		draw_line(c - v, c + v, Color(1, 1, 0.9), 1.0)


## Ojo de piedra: un bloque con un ojo tallado que se abre y brilla cuando el rayo le llega.
class Eye extends StaticBody2D:
	signal opened(e: Eye)

	var tile: Vector2i
	var is_lit: bool = false
	var sfx: Callable
	var _p: float = 0.0
	var _light: PointLight2D

	func _ready() -> void:
		collision_layer = Room.WALL_LAYER
		collision_mask = 0
		var shape := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(28, 16)
		shape.shape = r
		shape.position = Vector2(0, -8)
		add_child(shape)
		var sh := GroundShadow.new()
		sh.size = Vector2(30, 8)
		sh.alpha = 0.4
		sh.moves = false
		add_child(sh)
		_light = PointLight2D.new()
		_light.texture = FirePiece._glow()
		_light.color = Color(0.6, 0.85, 1.0)
		_light.texture_scale = 2.0
		_light.position = Vector2(0, -18)
		_light.energy = 0.0
		add_child(_light)
		_p = 1.0 if is_lit else 0.0
		_light.energy = _p
		position = Vector2(tile * 32) + Vector2(16, 30)

	func set_lit(on: bool) -> void:
		if on == is_lit:
			return
		is_lit = on
		if on and sfx.is_valid():
			sfx.call("portal", 0.8)
		var tw := create_tween()
		tw.tween_method(func(x: float) -> void:
			_p = x
			_light.energy = x
			queue_redraw(), _p, 1.0 if on else 0.0, 0.4)
		if on:
			opened.emit(self)

	func _draw() -> void:
		var out := Door.OUT
		draw_rect(Rect2(-14, -30, 28, 30), out)
		draw_rect(Rect2(-13, -29, 26, 28), Door.STONE)
		draw_rect(Rect2(-13, -29, 26, 2), Door.STONE_LIGHT)
		draw_rect(Rect2(-13, -5, 26, 4), Door.STONE_DARK)
		# Ceja tallada.
		draw_rect(Rect2(-9, -24, 18, 1), Door.STONE_DARK)
		# El ojo: cerrado es una raya; abierto, blanco con el iris celeste que brilla.
		var c := Vector2(0, -16)
		var h: float = roundf(lerpf(0.0, 4.0, _p))
		draw_rect(Rect2(c + Vector2(-8, -1 - h), Vector2(16, 2 + h * 2.0)), out)
		if h >= 1.0:
			draw_rect(Rect2(c + Vector2(-7, -h), Vector2(14, h * 2.0)), Color(0.95, 0.95, 0.9))
			draw_rect(Rect2(c + Vector2(-2, -minf(h, 3.0)), Vector2(4, minf(h, 3.0) * 2.0)), Color(0.35, 0.7, 1.0))
			draw_rect(Rect2(c + Vector2(-1, -1), Vector2(1, 1)), Color(1, 1, 1))


## Los pozos de la sala (letra U): un hueco con borde de piedra que no se puede cruzar, salvo por un puente de luz.
class PitField extends Node2D:
	var tiles: Array[Vector2i] = []
	var _bodies: Dictionary = {} # Vector2i -> CollisionShape2D
	var _bridges: Dictionary = {}
	var _t: float = 0.0

	static var _tex_cache: Dictionary = {}

	static func _tile_tex(up: bool, down: bool, left: bool, right: bool, v: int) -> ImageTexture:
		var key: String = "%s%s%s%s%d" % [up, down, left, right, v]
		if _tex_cache.has(key):
			return _tex_cache[key]
		var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
		img.fill(Color(0.02, 0.015, 0.015))
		var h: int = absi(hash(v * 7919 + 13))
		if not up:
			for y: int in 18:
				var c: Color = Color(0.36, 0.29, 0.24).lerp(Color(0.05, 0.04, 0.035), float(y) / 18.0)
				if y % 5 == 4:
					img.fill_rect(Rect2i(0, y, 32, 1), c.darkened(0.45))
					continue
				img.fill_rect(Rect2i(0, y, 32, 1), c)
				for jx: int in range(((y / 5) % 2) * 5, 32, 10):
					img.set_pixel(jx, y, c.darkened(0.45))
			for y: int in 8:
				img.fill_rect(Rect2i(0, 18 + y, 32, 1), Color(0.05, 0.04, 0.035).lerp(Color(0.02, 0.015, 0.015), y / 8.0))
			img.fill_rect(Rect2i(0, 0, 32, 2), Door.STONE_LIGHT)
			img.fill_rect(Rect2i(0, 2, 32, 1), Door.STONE_DARK)
			if v % 3 == 0:
				var rx: int = 6 + h % 19
				for y: int in 11:
					img.set_pixel(clampi(rx + int(floorf(sin(y * 0.7) * 1.5)), 0, 31), 2 + y, Color(0.3, 0.2, 0.12).lerp(Color(0.02, 0.015, 0.015), y / 14.0))
		for i: int in 3:
			img.set_pixel(2 + (h >> (i * 4)) % 28, 22 + (h >> (i * 3 + 2)) % 8, Color(0.16, 0.13, 0.11))
		if not down:
			img.fill_rect(Rect2i(0, 30, 32, 2), Door.STONE)
			img.fill_rect(Rect2i(0, 30, 32, 1), Door.STONE_LIGHT)
		if not left:
			img.fill_rect(Rect2i(0, 0, 2, 32), Door.STONE)
			for x: int in 3:
				for y: int in 32:
					img.set_pixel(2 + x, y, img.get_pixel(2 + x, y).darkened(0.35))
		if not right:
			img.fill_rect(Rect2i(30, 0, 2, 32), Door.STONE_DARK)
		var tex := ImageTexture.create_from_image(img)
		_tex_cache[key] = tex
		return tex

	func _ready() -> void:
		z_index = -13
		var body := StaticBody2D.new()
		# R3.8a: un pozo es un desnivel: no se usa nada a través de él.
		body.collision_layer = Room.WALL_LAYER | Interaction.SIGHT_LAYER
		body.collision_mask = 0
		add_child(body)
		for t: Vector2i in tiles:
			var s := CollisionShape2D.new()
			var r := RectangleShape2D.new()
			r.size = Vector2(30, 30)
			s.shape = r
			s.position = Vector2(t * 32) + Vector2(16, 16)
			body.add_child(s)
			_bodies[t] = s

	func has(t: Vector2i) -> bool:
		return _bodies.has(t)

	func bridged(t: Vector2i) -> bool:
		return _bridges.has(t)

	func set_bridges(lit: Dictionary) -> void:
		_bridges.clear()
		for t: Vector2i in _bodies:
			var on: bool = lit.has(t)
			if on:
				_bridges[t] = true
			(_bodies[t] as CollisionShape2D).set_deferred("disabled", on)
		queue_redraw()

	func _process(delta: float) -> void:
		_t += delta
		if not _bridges.is_empty():
			queue_redraw()

	func _draw() -> void:
		for t: Vector2i in tiles:
			var r := Rect2(Vector2(t * 32), Vector2(32, 32))
			var up: bool = has(t + Vector2i.UP)
			var left: bool = has(t + Vector2i.LEFT)
			var right: bool = has(t + Vector2i.RIGHT)
			var down: bool = has(t + Vector2i.DOWN)
			# Pared de adentro con bloques que se oscurecen con la hondura, degradé al negro, raíces y piedritas abajo
			# (pulido M4.5). Cada combinación de bordes se arma una vez como textura: una llamada por baldosa.
			draw_texture(_tile_tex(up, down, left, right, absi(hash(t)) % 6), r.position)
			if _bridges.has(t):
				# Base del puente de luz (el brillo lo pone LightPuzzle, aditivo).
				for i: int in 4:
					draw_rect(Rect2(r.position + Vector2(2, 3 + i * 7), Vector2(28, 5)), Color(0.55, 0.5, 0.35))
