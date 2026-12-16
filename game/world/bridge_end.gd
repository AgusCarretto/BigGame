class_name BridgeEnd
extends Node2D
## R3.8b: el remate de piedra de un puente. Una losa de piedras talladas que apoya el tablero sobre la orilla, para que
## entre el camino y las tablas nunca se vea agua. Dibujado por código, con la luz de arriba a la izquierda (biblia de arte).
## El origen es el centro del borde donde termina el tablero; `along` es hacia dónde sigue la tierra firme.

const STONE := Color("8d867a")
const LIGHT := Color("aaa397")
const MORTAR := Color("5b544a")
const OUTLINE := Color("33302b")
const SHADOW := Color(0.08, 0.06, 0.05, 0.35)

## Ancho de la losa (a lo ancho del puente) y cuánto entra en la orilla y sobre el tablero.
var width: float = 80.0
var into_land: float = 12.0
var over_deck: float = 5.0
## Dirección hacia la tierra: (0, -1) arriba, (0, 1) abajo, (-1, 0) izquierda, (1, 0) derecha.
var along: Vector2 = Vector2.UP


func setup(w: float, dir: Vector2) -> BridgeEnd:
	width = w
	along = dir
	queue_redraw()
	return self


## El rectángulo de la losa, en coordenadas del nodo.
func slab_rect() -> Rect2:
	var depth: float = into_land + over_deck
	if along.y != 0.0:
		var y0: float = -into_land if along.y < 0.0 else -over_deck
		return Rect2(-width / 2.0, y0, width, depth)
	var x0: float = -into_land if along.x < 0.0 else -over_deck
	return Rect2(x0, -width / 2.0, depth, width)


func _draw() -> void:
	var r: Rect2 = slab_rect()
	# Sombra que la losa tira sobre el tablero (del lado del agua).
	var sh: Rect2
	if along.y < 0.0:
		sh = Rect2(r.position.x, r.end.y, r.size.x, 2.0)
	elif along.y > 0.0:
		sh = Rect2(r.position.x, r.position.y - 2.0, r.size.x, 2.0)
	elif along.x < 0.0:
		sh = Rect2(r.end.x, r.position.y, 2.0, r.size.y)
	else:
		sh = Rect2(r.position.x - 2.0, r.position.y, 2.0, r.size.y)
	draw_rect(sh, SHADOW)
	draw_rect(r, OUTLINE)
	var inner := r.grow(-1.0)
	draw_rect(inner, MORTAR)
	# Piedras: dos hileras trabadas a lo largo del ancho del puente.
	var across: float = inner.size.x if along.y != 0.0 else inner.size.y
	var deep: float = inner.size.y if along.y != 0.0 else inner.size.x
	var rows: int = 2
	var row_h: float = floorf((deep - (rows - 1)) / rows)
	for row: int in rows:
		var start: float = 0.0 if row % 2 == 0 else -7.0
		var t: float = start
		var k: int = row * 3
		while t < across:
			var len: float = 13.0 + float((k * 5) % 4) * 2.0
			var a: float = maxf(t, 0.0)
			var b: float = minf(t + len, across)
			if b - a >= 3.0:
				_stone(inner, a, b - 1.0, row * (row_h + 1.0), row_h, k)
			t += len
			k += 1


## Una piedra entre `a` y `b` a lo ancho y desde `d` con `h` de profundidad, con su borde de luz arriba e izquierda.
func _stone(inner: Rect2, a: float, b: float, d: float, h: float, k: int) -> void:
	var s: Rect2
	if along.y != 0.0:
		s = Rect2(inner.position.x + a, inner.position.y + d, b - a, h)
	else:
		s = Rect2(inner.position.x + d, inner.position.y + a, h, b - a)
	var tone: float = [0.0, 0.04, -0.05, 0.02][k % 4]
	draw_rect(s, STONE.lightened(tone) if tone >= 0.0 else STONE.darkened(-tone))
	draw_rect(Rect2(s.position, Vector2(s.size.x, 1.0)), LIGHT)
	draw_rect(Rect2(s.position, Vector2(1.0, s.size.y)), LIGHT)
