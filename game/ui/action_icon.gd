class_name ActionIcon
## R3.2: el ícono del botón de acción, dibujado con rayitas (pixel art de 1 a 2 px, sin textura): un globo de diálogo
## para hablar, una puerta para entrar y salir, flechas para bajar y subir, un cofre para abrir, una mano para levantar
## y tocar, un anzuelo para pescar (y un carrete mientras se pesca), un libro para leer, una palanca y una Z para
## descansar; R3.8b: una piedra con una flecha para empujar.

const INK: Color = Color(1.0, 0.95, 0.82, 0.95)
const DARK: Color = Color(0.1, 0.07, 0.06, 0.9)


static func draw_icon(n: CanvasItem, c: Vector2, reeling: bool, verb: int) -> void:
	if reeling:
		_reel(n, c)
		return
	match verb:
		Interactable.Verb.TALK, Interactable.Verb.FEED:
			_talk(n, c)
		Interactable.Verb.ENTER, Interactable.Verb.EXIT, Interactable.Verb.KNOCK:
			_door(n, c)
		Interactable.Verb.DOWN:
			_arrow(n, c, 1.0)
		Interactable.Verb.UP, Interactable.Verb.BACK:
			_arrow(n, c, -1.0)
		Interactable.Verb.OPEN:
			_chest(n, c)
		Interactable.Verb.TAKE, Interactable.Verb.TOUCH:
			_hand(n, c)
		Interactable.Verb.FISH:
			_hook(n, c)
		Interactable.Verb.READ, Interactable.Verb.LOOK:
			_book(n, c)
		Interactable.Verb.PULL:
			_lever(n, c)
		Interactable.Verb.REST:
			_rest(n, c)
		Interactable.Verb.PUSH:
			_push(n, c)
		_:
			_hand(n, c)


static func _poly(n: CanvasItem, pts: Array, w: float = 2.0) -> void:
	var arr := PackedVector2Array(pts)
	var shadow := PackedVector2Array()
	for p: Vector2 in arr:
		shadow.append(p + Vector2(1, 1))
	n.draw_polyline(shadow, DARK, w)
	n.draw_polyline(arr, INK, w)


static func _talk(n: CanvasItem, c: Vector2) -> void:
	_poly(n, [c + Vector2(-10, -8), c + Vector2(10, -8), c + Vector2(10, 4), c + Vector2(-2, 4), c + Vector2(-7, 9), c + Vector2(-6, 4), c + Vector2(-10, 4), c + Vector2(-10, -8)])
	for x: float in [-5.0, 0.0, 5.0]:
		n.draw_rect(Rect2(c + Vector2(x - 1, -3), Vector2(2, 2)), INK)


static func _door(n: CanvasItem, c: Vector2) -> void:
	_poly(n, [c + Vector2(-7, 10), c + Vector2(-7, -4), c + Vector2(-4, -9), c + Vector2(4, -9), c + Vector2(7, -4), c + Vector2(7, 10)])
	n.draw_rect(Rect2(c + Vector2(3, 1), Vector2(2, 2)), INK)


static func _arrow(n: CanvasItem, c: Vector2, dir: float) -> void:
	_poly(n, [c + Vector2(0, -9 * dir), c + Vector2(0, 9 * dir)])
	_poly(n, [c + Vector2(-7, 2 * dir), c + Vector2(0, 9 * dir), c + Vector2(7, 2 * dir)])


static func _chest(n: CanvasItem, c: Vector2) -> void:
	_poly(n, [c + Vector2(-10, -2), c + Vector2(10, -2), c + Vector2(10, 9), c + Vector2(-10, 9), c + Vector2(-10, -2)])
	_poly(n, [c + Vector2(-10, -2), c + Vector2(-8, -8), c + Vector2(8, -8), c + Vector2(10, -2)])
	n.draw_rect(Rect2(c + Vector2(-1, 0), Vector2(3, 4)), INK)


static func _hand(n: CanvasItem, c: Vector2) -> void:
	for x: float in [-6.0, -2.0, 2.0, 6.0]:
		_poly(n, [c + Vector2(x, 2), c + Vector2(x, -7 if absf(x) < 4.0 else -4)])
	_poly(n, [c + Vector2(-8, 1), c + Vector2(-8, 6), c + Vector2(-4, 10), c + Vector2(5, 10), c + Vector2(8, 5), c + Vector2(8, 1)])


static func _hook(n: CanvasItem, c: Vector2) -> void:
	_poly(n, [c + Vector2(2, -10), c + Vector2(2, 5), c + Vector2(0, 9), c + Vector2(-4, 9), c + Vector2(-6, 6), c + Vector2(-6, 2)])
	_poly(n, [c + Vector2(-6, 2), c + Vector2(-3, 4)])
	n.draw_rect(Rect2(c + Vector2(0, -11), Vector2(4, 3)), INK)


## El carrete: un tambor con su eje, la manivela con la perilla y la línea que sale hacia arriba.
static func _reel(n: CanvasItem, c: Vector2) -> void:
	var o: Vector2 = c + Vector2(-2, 2)
	var pts: Array = []
	for i: int in 17:
		pts.append(o + Vector2.from_angle(TAU * i / 16.0) * 7.0)
	_poly(n, pts)
	n.draw_rect(Rect2(o - Vector2(1, 1), Vector2(3, 3)), INK)
	_poly(n, [o, o + Vector2(8, 5)])
	n.draw_rect(Rect2(o + Vector2(7, 4), Vector2(4, 4)), INK)
	_poly(n, [o + Vector2(-5, -5), o + Vector2(-9, -10), o + Vector2(-6, -12)], 1.0)


static func _book(n: CanvasItem, c: Vector2) -> void:
	_poly(n, [c + Vector2(0, -6), c + Vector2(-10, -8), c + Vector2(-10, 7), c + Vector2(0, 9), c + Vector2(10, 7), c + Vector2(10, -8), c + Vector2(0, -6), c + Vector2(0, 9)])


static func _lever(n: CanvasItem, c: Vector2) -> void:
	_poly(n, [c + Vector2(-9, 9), c + Vector2(9, 9)])
	_poly(n, [c + Vector2(0, 8), c + Vector2(6, -6)])
	n.draw_rect(Rect2(c + Vector2(4, -10), Vector2(5, 5)), INK)


static func _rest(n: CanvasItem, c: Vector2) -> void:
	_poly(n, [c + Vector2(-6, -7), c + Vector2(6, -7), c + Vector2(-6, 8), c + Vector2(6, 8)])


## Empujar: una piedra con una flecha que la empuja desde la izquierda.
static func _push(n: CanvasItem, c: Vector2) -> void:
	_poly(n, [c + Vector2(-1, -7), c + Vector2(10, -7), c + Vector2(10, 8), c + Vector2(-1, 8), c + Vector2(-1, -7)])
	n.draw_rect(Rect2(c + Vector2(2, -4), Vector2(5, 2)), INK)
	_poly(n, [c + Vector2(-12, 1), c + Vector2(-4, 1)])
	_poly(n, [c + Vector2(-7, -3), c + Vector2(-3, 1), c + Vector2(-7, 5)])
