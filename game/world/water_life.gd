class_name WaterLife
extends Node2D
## La vida del agua (hito 4, data/vida.json "agua"): onditas que se abren en el agua honda cerca de la cámara, peces
## que saltan en el lago (arco, salpicadura y onda al entrar y al salir) y la cascada que salpica y echa bruma en su
## pozón. Todo dibujado de a píxel (sin suavizado). El brillo y las olitas los dibuja Ground (ground.gdshader).

const RIPPLE_LIFE: float = 1.4
const FISH_TIME: float = 0.75
const FISH_COLORS: Array[Color] = [Color(0.85, 0.55, 0.3), Color(0.75, 0.8, 0.85), Color(0.6, 0.7, 0.5)]

## Celdas de agua honda (las 8 vecinas también son agua): ahí nacen las onditas y saltan los peces.
var deep: Array[Vector2i] = []
var tile: float = 32.0
var cfg: Dictionary = {}
var _ripples: Array = [] # [centro, edad, radio máximo]
var _drops: Array = [] # [posición, velocidad, edad]
var _fish: Dictionary = {} # salto en curso: desde, hasta, edad, color, alto
var _next_ripple: float = 0.0
var _next_fish: float = 0.0
var _rng := RandomNumberGenerator.new()
var _fall_base: Vector2 = Vector2.INF
var _fall_width: float = 0.0
var _next_foam: float = 0.0
## R3.2: onditas de lluvia por segundo (Weather); 0 sin lluvia.
var rain: float = 0.0
var _next_rain: float = 0.0


func _ready() -> void:
	name = "WaterLife"
	z_index = -16
	_rng.seed = 7171
	_next_fish = _rng.randf_range(1.5, 4.0)


## El agua honda de la región, en celdas.
func setup(cells: Array[Vector2i], tile_size: float, c: Dictionary) -> void:
	deep = cells
	tile = tile_size
	cfg = c


## La cascada: gotas que saltan y bruma al pie (`base` = centro del pie, `width` = ancho de la caída).
func add_waterfall(base: Vector2, width: float) -> void:
	_fall_base = base
	_fall_width = width
	var drops := CPUParticles2D.new()
	drops.name = "FallSplash"
	drops.position = base
	drops.z_index = 18
	drops.amount = int(cfg["gotas_cascada"])
	drops.lifetime = 0.7
	drops.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	drops.emission_rect_extents = Vector2(width * 0.4, 2)
	drops.direction = Vector2(0, -1)
	drops.spread = 55.0
	drops.initial_velocity_min = 25.0
	drops.initial_velocity_max = 55.0
	drops.gravity = Vector2(0, 160)
	drops.color = Color(0.92, 0.97, 1.0, 0.9)
	add_child(drops)
	var mist := CPUParticles2D.new()
	mist.name = "FallMist"
	mist.position = base + Vector2(0, -6)
	mist.z_index = 19
	mist.amount = 10
	mist.lifetime = 2.2
	mist.preprocess = 2.2
	mist.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	mist.emission_rect_extents = Vector2(width * 0.5, 4)
	mist.direction = Vector2(0, -1)
	mist.spread = 70.0
	mist.initial_velocity_min = 4.0
	mist.initial_velocity_max = 10.0
	mist.gravity = Vector2(2, -3)
	mist.scale_amount_min = 4.0
	mist.scale_amount_max = 7.0
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.3, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color(0.9, 0.95, 1, 0.22), Color(1, 1, 1, 0)])
	mist.color_ramp = fade
	add_child(mist)


func ripples() -> int:
	return _ripples.size()


func fish_jumping() -> bool:
	return not _fish.is_empty()


func _process(delta: float) -> void:
	var cam: Camera2D = get_viewport().get_camera_2d()
	var view := Rect2()
	if cam:
		var half: Vector2 = get_viewport_rect().size / cam.zoom / 2.0
		view = Rect2(cam.get_screen_center_position() - half, half * 2.0).grow(16)
	var busy: bool = not _ripples.is_empty() or not _drops.is_empty() or not _fish.is_empty()
	for r: Array in _ripples:
		r[1] += delta
	_ripples = _ripples.filter(func(r: Array) -> bool: return r[1] < RIPPLE_LIFE)
	for d: Array in _drops:
		d[2] += delta
		d[1].y += 220.0 * delta
		d[0] += d[1] * delta
	_drops = _drops.filter(func(d: Array) -> bool: return d[2] < 0.45)
	_next_ripple -= delta
	if _next_ripple <= 0.0 and view.has_area():
		_next_ripple = _rng.randf_range(float(cfg["ondas_cada"][0]), float(cfg["ondas_cada"][1]))
		var c: Vector2 = _deep_in(view)
		if c != Vector2.INF:
			ripple(c, _rng.randf_range(6.0, 11.0))
	# Espuma en el pozón de la cascada, si se ve.
	if _fall_base != Vector2.INF and view.has_point(_fall_base):
		_next_foam -= delta
		if _next_foam <= 0.0:
			_next_foam = 0.22
			ripple(_fall_base + Vector2(_rng.randf_range(-_fall_width * 0.5, _fall_width * 0.5), _rng.randf_range(4, 14)), _rng.randf_range(5.0, 9.0))
	# Gotas de lluvia: onditas chicas por toda el agua que se ve.
	if rain > 0.0 and view.has_area():
		_next_rain -= delta
		while _next_rain <= 0.0:
			_next_rain += 1.0 / rain
			var d: Vector2 = _deep_in(view)
			if d != Vector2.INF:
				ripple(d, _rng.randf_range(2.5, 4.5))
	_update_fish(delta, view)
	if busy or not _ripples.is_empty():
		queue_redraw()


func ripple(center: Vector2, size: float) -> void:
	if _ripples.size() < 28:
		_ripples.append([center.round(), 0.0, size])


func _deep_in(view: Rect2) -> Vector2:
	for i: int in 12:
		var c: Vector2i = deep[_rng.randi() % deep.size()] if not deep.is_empty() else Vector2i(-1, -1)
		var p := (Vector2(c) + Vector2(_rng.randf(), _rng.randf())) * tile
		if c.x >= 0 and view.has_point(p):
			return p
	return Vector2.INF


func _update_fish(delta: float, view: Rect2) -> void:
	if _fish.is_empty():
		_next_fish -= delta
		if _next_fish > 0.0 or not view.has_area():
			return
		_next_fish = _rng.randf_range(float(cfg["peces_cada"][0]), float(cfg["peces_cada"][1]))
		var from: Vector2 = _deep_in(view.grow(-40))
		if from == Vector2.INF:
			return
		var dir: float = 1.0 if _rng.randf() < 0.5 else -1.0
		var to := from + Vector2(dir * _rng.randf_range(18, 28), _rng.randf_range(-4, 4))
		_fish = {"from": from, "to": to, "t": 0.0, "color": FISH_COLORS[_rng.randi() % FISH_COLORS.size()], "alto": _rng.randf_range(14, 22), "dir": dir}
		_splash(from)
		return
	_fish["t"] += delta
	if float(_fish["t"]) >= FISH_TIME:
		_splash(_fish["to"])
		_fish = {}


func _splash(p: Vector2) -> void:
	ripple(p, 10.0)
	for i: int in 6:
		_drops.append([p, Vector2(_rng.randf_range(-30, 30), _rng.randf_range(-70, -35)), 0.0])


func _draw() -> void:
	for r: Array in _ripples:
		var k: float = float(r[1]) / RIPPLE_LIFE
		var rad: float = lerpf(2.0, float(r[2]), 1.0 - pow(1.0 - k, 2.0))
		_ring(r[0], rad, Color(0.9, 0.97, 1.0, 0.55 * (1.0 - k)))
	for d: Array in _drops:
		draw_rect(Rect2((d[0] as Vector2).round(), Vector2.ONE), Color(0.9, 0.97, 1.0, 0.9))
	if not _fish.is_empty():
		var k: float = float(_fish["t"]) / FISH_TIME
		var p: Vector2 = (_fish["from"] as Vector2).lerp(_fish["to"], k) - Vector2(0, sin(k * PI) * float(_fish["alto"]))
		_fish_pixels(p.round(), k, float(_fish["dir"]), _fish["color"])


## Un anillo achatado (el agua se ve de costado), de a píxel.
func _ring(c: Vector2, r: float, col: Color) -> void:
	var seen: Dictionary = {}
	var steps: int = maxi(8, int(r * 5.0))
	for i: int in steps:
		var a: float = TAU * float(i) / float(steps)
		var p := Vector2(c.x + cos(a) * r, c.y + sin(a) * r * 0.45).round()
		if not seen.has(p):
			seen[p] = true
			draw_rect(Rect2(p, Vector2.ONE), col)


## El pez de 6 píxeles: sube con la cabeza arriba, arriba va derecho y baja de cabeza.
func _fish_pixels(p: Vector2, k: float, dir: float, col: Color) -> void:
	var tilt: int = 1 if k < 0.35 else (-1 if k > 0.65 else 0)
	var dark := col.darkened(0.35)
	for i: int in 5:
		var x: float = (i - 2) * dir
		var y: float = -round((i - 2) * tilt * 0.5)
		draw_rect(Rect2(p + Vector2(x, y), Vector2.ONE), col if i > 0 else dark)
	draw_rect(Rect2(p + Vector2(-3 * dir, -1 + tilt), Vector2.ONE), dark)
	draw_rect(Rect2(p + Vector2(-3 * dir, 1 + tilt), Vector2.ONE), dark)
	draw_rect(Rect2(p + Vector2(2 * dir, -round(2 * tilt * 0.5) - 1), Vector2.ONE), col.lightened(0.4))
