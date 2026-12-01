class_name WorkTool
extends Node2D
## La herramienta que un aldeano tiene en la mano mientras trabaja (dibujada de a píxel, con contorno oscuro, y puesta
## en la mano según hacia dónde mira):
## - martillar y cortar leña: el martillo o el hacha suben y bajan con cada golpe (strike); al cortar saltan astillas;
## - regar: la regadera inclinada y gotas que caen delante;
## - barrer: la escoba va y viene y levanta polvo;
## - pescar: la caña, la línea y la boya que flota y a veces se hunde (con su onda en el agua);
## - leer: un libro abierto que pasa de página;
## - tejer: dos agujas que se cruzan y un ovillo a los pies.
## Las animaciones del cuerpo (slash, sit, idle) las elige Villager; esto solo dibuja la herramienta y sus partículas.

signal ripple_requested(at: Vector2)

const OUT: Color = Color(0.13, 0.09, 0.08)
const WOOD: Color = Color(0.55, 0.36, 0.2)
const IRON: Color = Color(0.62, 0.64, 0.68)
const KINDS: Array[String] = ["martillar", "cortar", "regar", "barrer", "pescar", "leer", "tejer"]

var kind: String = ""
var look: Vector2 = Vector2.DOWN
var _t: float = 0.0
var _swing: float = 1.0 # 0 = recién golpea, 1 = quieto
var _bites: float = 3.0
var _dip: float = 0.0
var _bits: Array = [] # [pos, vel, vida, color]


static func uses(activity: String) -> bool:
	return KINDS.has(activity)


func set_kind(what: String, dir: Vector2) -> void:
	kind = what if uses(what) else ""
	look = dir if dir != Vector2.ZERO else Vector2.DOWN
	visible = kind != ""
	# Mirando para arriba la herramienta queda detrás del cuerpo.
	z_index = -1 if look.y < -0.5 else 1
	queue_redraw()


## Un golpe (martillar, cortar): la herramienta baja y, al cortar, saltan astillas.
func strike() -> void:
	_swing = 0.0
	if kind == "cortar":
		for i: int in 6:
			_bits.append([_hand() + Vector2(_side() * 10, 2), Vector2(randf_range(-30, 30), randf_range(-50, -20)), 0.5, Color(0.78, 0.6, 0.38)])


func _side() -> float:
	return -1.0 if look.x < -0.5 else 1.0


func _hand() -> Vector2:
	if absf(look.x) > 0.5:
		return Vector2(9 * _side(), -20)
	return Vector2(7, -20) if look.y > 0 else Vector2(-7, -22)


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	_swing = minf(1.0, _swing + delta / 0.35)
	match kind:
		"regar":
			if fmod(_t, 2.4) < 1.4 and randf() < 0.5:
				_bits.append([_hand() + Vector2(14 * _side(), -2), Vector2(randf_range(-6, 6) + 10 * _side(), randf_range(-4, 6)), 0.45, Color(0.6, 0.8, 1.0)])
		"barrer":
			if absf(sin(_t * 3.0)) > 0.95 and randf() < 0.4:
				_bits.append([Vector2(6 * _side() + sin(_t * 3.0) * 8, -2), Vector2(randf_range(-12, 12), randf_range(-14, -4)), 0.6, Color(0.75, 0.68, 0.55, 0.7)])
		"pescar":
			_bites -= delta
			if _bites <= 0.0:
				_bites = randf_range(4.0, 9.0)
				_dip = 0.6
				ripple_requested.emit(global_position + _bobber())
			_dip = maxf(0.0, _dip - delta)
	for b: Array in _bits:
		b[2] -= delta
		b[1].y += 160.0 * delta
		b[0] += b[1] * delta
	_bits = _bits.filter(func(b: Array) -> bool: return b[2] > 0.0)
	queue_redraw()


func _bobber() -> Vector2:
	# Lejos de la orilla o del muelle: de costado, a un tile y medio; de frente, más abajo.
	var out: Vector2 = Vector2(46 * _side(), 22) if absf(look.x) > 0.5 else Vector2(4, 44 if look.y > 0 else -30)
	return _hand() + out + Vector2(0, 3.0 if _dip > 0.0 else round(sin(_t * 2.2)))


func _px(p: Vector2, c: Color) -> void:
	draw_rect(Rect2(p.round(), Vector2.ONE), c)


## Una línea de píxeles (Bresenham), para mangos y la línea de pesca.
func _line(a: Vector2, b: Vector2, c: Color) -> void:
	var n: int = int(maxf(absf(b.x - a.x), absf(b.y - a.y)))
	for i: int in n + 1:
		_px(a.lerp(b, float(i) / maxf(1.0, float(n))), c)


func _draw() -> void:
	var h: Vector2 = _hand()
	var s: float = _side()
	match kind:
		"martillar", "cortar":
			# Ángulo del golpe: arriba atrás -> abajo adelante.
			var k: float = _swing
			var ang: float = lerpf(-1.9, 0.5, ease(clampf(k * 3.0, 0.0, 1.0), 0.4)) if k < 0.34 else lerpf(0.5, -0.9, (k - 0.34) / 0.66)
			var dir := Vector2(cos(ang) * s, sin(ang))
			var tip: Vector2 = h + dir * 12.0
			_line(h, tip, WOOD)
			var perp := Vector2(-dir.y, dir.x)
			if kind == "martillar":
				for i: int in range(-3, 4):
					_px(tip + perp * i, IRON.darkened(0.2) if absi(i) == 3 else IRON)
					_px(tip + perp * i + dir, IRON.darkened(0.35))
			else:
				for i: int in range(0, 5):
					_px(tip + perp * i * s, IRON.lightened(0.15) if i == 4 else IRON)
					_px(tip + perp * i * s - dir, IRON.darkened(0.25))
		"regar":
			var tilt: float = 0.25 if fmod(_t, 2.4) < 1.4 else 0.0
			var c := Color(0.35, 0.55, 0.42)
			draw_set_transform(h, tilt * s)
			draw_rect(Rect2(Vector2(-4, -3), Vector2(9, 7)), OUT)
			draw_rect(Rect2(Vector2(-3, -2), Vector2(7, 5)), c)
			draw_rect(Rect2(Vector2(-3, -2), Vector2(7, 1)), c.lightened(0.3))
			for i: int in 6:
				_px(Vector2((4 + i) * s, -1 - i * 0.5), c.darkened(0.2))
			draw_set_transform(Vector2.ZERO)
		"barrer":
			var sweep: float = sin(_t * 3.0) * 8.0
			var foot := Vector2(6 * s + sweep, 0)
			_line(h, foot + Vector2(0, -4), WOOD)
			for i: int in range(-3, 4):
				_line(foot + Vector2(i, -4), foot + Vector2(i * 1.4, 0), Color(0.8, 0.7, 0.4) if absi(i) < 3 else Color(0.6, 0.5, 0.28))
		"pescar":
			var tip: Vector2 = h + (Vector2(18 * s, -14) if absf(look.x) > 0.5 else Vector2(3, 10 if look.y > 0 else -20))
			_line(h, tip, WOOD)
			var bob: Vector2 = _bobber()
			_line(tip, bob + Vector2(0, -2), Color(0.9, 0.9, 0.85, 0.7))
			_px(bob + Vector2(0, -1), Color(0.95, 0.95, 0.95))
			_px(bob, Color(0.85, 0.2, 0.2))
			_px(bob + Vector2(1, 0), Color(0.85, 0.2, 0.2))
		"leer":
			var at: Vector2 = Vector2(0, -16) if absf(look.x) < 0.5 else h + Vector2(2 * s, 2)
			draw_rect(Rect2(at + Vector2(-5, -1), Vector2(11, 7)), OUT)
			draw_rect(Rect2(at + Vector2(-4, 0), Vector2(4, 5)), Color(0.95, 0.92, 0.82))
			draw_rect(Rect2(at + Vector2(1, 0), Vector2(4, 5)), Color(0.9, 0.86, 0.75))
			var flip: bool = fmod(_t, 4.0) < 0.3
			if flip:
				draw_rect(Rect2(at + Vector2(-1, -2), Vector2(2, 6)), Color(1, 1, 1))
			for y: int in [1, 3]:
				draw_rect(Rect2(at + Vector2(-3, y), Vector2(2, 1)), Color(0.5, 0.45, 0.4))
				draw_rect(Rect2(at + Vector2(2, y), Vector2(2, 1)), Color(0.5, 0.45, 0.4))
		"tejer":
			var at := Vector2(0, -15)
			var w: float = sin(_t * 6.0) * 2.0
			_line(at + Vector2(-5, 2 + w), at + Vector2(3, -4), Color(0.85, 0.85, 0.9))
			_line(at + Vector2(5, 2 - w), at + Vector2(-3, -4), Color(0.85, 0.85, 0.9))
			draw_rect(Rect2(at + Vector2(-3, 0), Vector2(6, 3)), Color(0.75, 0.35, 0.4))
			var ball := Vector2(9 * s, -2)
			draw_rect(Rect2(ball + Vector2(-3, -3), Vector2(6, 5)), OUT)
			draw_rect(Rect2(ball + Vector2(-2, -2), Vector2(4, 3)), Color(0.8, 0.4, 0.45))
			_px(ball + Vector2(-1, -2), Color(0.95, 0.6, 0.65))
	for b: Array in _bits:
		_px(b[0], b[3])
