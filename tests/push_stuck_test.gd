extends "res://tests/test_base.gd"
## R3.8b: ningún puzzle de bloques deja al jugador encerrado. Para cada sala con bloques que se empujan (K liviano y
## N barril) de los pisos de la zona 1 y del piso de prueba, recorre en un modelo de grilla todos los estados a los que
## se llega empujando (dónde están los bloques y en qué zona está el jugador) y comprueba que en cada uno el jugador
## todavía llega a una puerta de la sala: siempre puede salir, y al volver a entrar una sala sin resolver vuelve a
## armarse (RoomPuzzle.on_enter). El modelo sigue las reglas de RoomPuzzle._can_move: el bloque no entra al borde de la
## sala, a la pared, a un pozo, a una pieza (braseros, antorchas, cristales, rejas, palancas, cofres, rocas), a otro
## bloque ni a la celda pegada a una puerta (RoomPuzzle.door_front).
## Los barriles explosivos (Z) quedan afuera del modelo: el jugador siempre los puede volar, y sin ellos el bloque y el
## jugador tienen más lugar, así que lo que se revisa abarca todo lo que puede pasar con ellos.

const FLOORS: Array[String] = ["prueba", "piso1", "piso2", "piso3", "piso4", "piso5"]
const MOVABLE: String = "KN"
## Lo que no se pisa ni deja pasar un bloque (además del borde, la pared, "T" y "P").
const SOLID: String = "HRFAYGVLCr#TPd&$"
const PIT: String = "U"
const MAX_STATES: int = 200000

var _w: int
var _h: int
var _walk := PackedByteArray()
var _front := PackedByteArray()
var _mark := PackedInt32Array()
var _gen: int = 0
var _offs: Array[int] = []


func _initialize() -> void:
	var rooms: int = 0
	for f: String in FLOORS:
		var plan := FloorPlan.load_floor("res://data/rooms/zona1/%s.json" % f)
		_check(plan.errors.is_empty(), "%s sin errores" % f)
		for r: Dictionary in plan.rooms:
			var rect: Rect2i = r["rect"]
			var blocks: Array[Vector2i] = []
			for letter: String in MOVABLE:
				for t: Vector2i in FloorPlan.letters(r, letter):
					blocks.append(t - rect.position)
			if blocks.is_empty():
				continue
			rooms += 1
			_check_room(plan, r, blocks, "%s/%s" % [f, r["id"]])
	_check(rooms >= 6, "revisadas %d salas con bloques" % rooms)
	_finish()


func _check_room(plan: FloorPlan, r: Dictionary, cells: Array[Vector2i], label: String) -> void:
	var rect: Rect2i = r["rect"]
	_w = rect.size.x
	_h = rect.size.y
	_offs = [1, -1, _w, -_w]
	var text: PackedStringArray = r["texto"]
	_walk.resize(_w * _h)
	_front.resize(_w * _h)
	_mark.resize(_w * _h)
	_front.fill(0)
	_mark.fill(0)
	_gen = 0
	for y: int in _h:
		for x: int in _w:
			var ch: String = text[y][x] if y < text.size() and x < text[y].length() else "#"
			var inside: bool = x > 0 and x < _w - 1 and y > 2 and y < _h - 1
			_walk[y * _w + x] = 1 if inside and not SOLID.contains(ch) and not PIT.contains(ch) else 0
	for c: Vector2i in DungeonFloor.door_front_cells(plan, r):
		var l: Vector2i = c - rect.position
		_front[l.y * _w + l.x] = 1
	# Las salidas: las celdas pisables pegadas al hueco de una puerta por la que se sale (no las paredes secretas).
	var exits := PackedInt32Array()
	for d: Dictionary in plan.doors_of(r["id"]):
		if d["tipo"] in ["muro_falso", "agrietada", "bloqueada"]:
			continue
		var g: Rect2i = d["gap"]
		var inward: Vector2i = -(FloorPlan.SIDES[FloorPlan.side_from(d, r["id"])] as Vector2i)
		for y: int in range(g.position.y, g.end.y):
			for x: int in range(g.position.x, g.end.x):
				var l: Vector2i = Vector2i(x, y) + inward - rect.position
				if l.x >= 0 and l.y >= 0 and l.x < _w and l.y < _h and _walk[l.y * _w + l.x] == 1:
					exits.append(l.y * _w + l.x)
	if exits.is_empty():
		_check(false, "%s: tiene una puerta por la que salir" % label)
		return
	var start := PackedInt32Array()
	for c: Vector2i in cells:
		start.append(c.y * _w + c.x)
	start.sort()
	var seen: Dictionary = {}
	var raw: Dictionary = {}
	var queue: Array = []
	for e: int in exits:
		queue.append([start, e])
	var trapped: String = ""
	var t0: int = Time.get_ticks_msec()
	while not queue.is_empty() and seen.size() < MAX_STATES:
		var st: Array = queue.pop_back()
		var bl: PackedInt32Array = st[0]
		var p: int = st[1]
		var bkey: int = _key(bl)
		if raw.has(bkey * 256 + p):
			continue
		raw[bkey * 256 + p] = true
		var low: int = _flood(p, bl)
		if low < 0:
			continue
		if seen.has(bkey * 256 + low):
			continue
		seen[bkey * 256 + low] = true
		var out: bool = false
		for e: int in exits:
			if _mark[e] == _gen:
				out = true
				break
		if not out:
			trapped = "bloques en %s, jugador en %s" % [_cells_text(bl), _cells_text(PackedInt32Array([p]))]
			break
		for i: int in bl.size():
			var b: int = bl[i]
			for d: int in _offs:
				if _mark[b - d] != _gen:
					continue
				var to: int = b + d
				if _walk[to] == 0 or _front[to] == 1 or bl.has(to):
					continue
				var nb: PackedInt32Array = bl.duplicate()
				nb[i] = to
				nb.sort()
				queue.append([nb, b])
	_check(trapped == "", "%s: el jugador nunca queda encerrado (%d estados, %d ms)%s" % [label, seen.size(), Time.get_ticks_msec() - t0, "" if trapped == "" else ": " + trapped])
	_check(seen.size() < MAX_STATES, "%s: el recorrido termina (%d estados)" % [label, seen.size()])


## Marca con _gen la zona a la que llega el jugador desde `from` sin atravesar bloques; devuelve su celda más baja (o
## -1 si `from` no se pisa).
func _flood(from: int, blocks: PackedInt32Array) -> int:
	if _walk[from] == 0 or blocks.has(from):
		return -1
	_gen += 1
	_mark[from] = _gen
	var todo := PackedInt32Array([from])
	var low: int = from
	while not todo.is_empty():
		var c: int = todo[todo.size() - 1]
		todo.resize(todo.size() - 1)
		for d: int in _offs:
			var n: int = c + d
			if _mark[n] != _gen and _walk[n] == 1 and not blocks.has(n):
				_mark[n] = _gen
				todo.append(n)
				low = mini(low, n)
	return low


func _key(bl: PackedInt32Array) -> int:
	var k: int = 0
	for c: int in bl:
		k = k * 256 + c
	return k


func _cells_text(bl: PackedInt32Array) -> String:
	var parts: Array[String] = []
	for c: int in bl:
		parts.append("(%d, %d)" % [c % _w, c / _w])
	return ", ".join(parts)
