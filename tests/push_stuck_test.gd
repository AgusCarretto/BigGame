extends "res://tests/test_base.gd"
## @lento
## @tiempo 420
## R3.8b: ningún puzzle de bloques deja al jugador encerrado. Para cada sala con bloques que se empujan (K liviano y
## N barril) de los pisos de la zona 1 y del piso de prueba, recorre en un modelo de grilla todos los estados a los que
## se llega empujando (dónde están los bloques y en qué zona está el jugador) y comprueba que en cada uno el jugador
## todavía llega a una puerta de la sala: siempre puede salir, y al volver a entrar una sala sin resolver vuelve a
## armarse (RoomPuzzle.on_enter). El modelo sigue las reglas de RoomPuzzle._can_move: el bloque no entra al borde de la
## sala, a la pared, a un pozo, a una pieza (braseros, antorchas, cristales, rejas, palancas, cofres, rocas), a otro
## bloque ni a la celda pegada a una puerta (RoomPuzzle.door_front).
## Los barriles explosivos (Z) quedan afuera del modelo: el jugador siempre los puede volar, y sin ellos el bloque y el
## jugador tienen más lugar, así que lo que se revisa abarca todo lo que puede pasar con ellos.
##
## R3.12a: ninguna combinación de palancas, rejas, placas y bloques deja al jugador encerrado.
## - Sala por sala (todas las que tienen rejas o puertas de color): recorre todos los estados (bloques, qué colores están
##   abiertos, en qué zona está el jugador) entrando por cada puerta. Las palancas de tiempo y las placas se pueden cerrar
##   en cualquier momento, con el jugador de cualquiera de los dos lados. Desde cada estado tiene que haber algo que el
##   jugador pueda hacer (empujar, tirar una palanca a su alcance, pisar una placa) que lo lleve a una puerta por la que
##   se sale. Una puerta con llave o de un solo lado cuenta solo si ya estaba abierta (entró por ahí).
## - El piso entero: detrás de cada puerta que se vuelve a cerrar (color de una palanca de tiempo o que alterna) siempre
##   queda un camino al comienzo del piso o una palanca que la vuelve a abrir.
## - Los segundos de cada palanca de tiempo alcanzan para llegar caminando de la palanca a lo que abre.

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
	_section("Palancas, rejas, placas y bloques")
	var colored: int = 0
	for f: String in FLOORS:
		var plan := FloorPlan.load_floor("res://data/rooms/zona1/%s.json" % f)
		for r: Dictionary in plan.rooms:
			if _check_colors(plan, r, "%s/%s" % [f, r["id"]]):
				colored += 1
		_check_closing_doors(plan, f)
	_check(colored >= 8, "revisadas %d salas con rejas o puertas de color" % colored)
	_section("El test nota una sala que encierra")
	_check_old_room()
	_finish()


# --- R3.12a: palancas, rejas y placas ---

## El modelo de una sala: celdas, rejas (celdas y color), puertas y palancas, en celdas de la sala.
class Model:
	var w: int
	var h: int
	var walk: Dictionary = {} # celda -> true: se pisa con todas las rejas abiertas
	var front: Dictionary = {}
	var gate_at: Dictionary = {} # celda -> color ("" con cerrojo: cerrada si no se entró con llave)
	var levers: Array = [] # {cell, modo, color, alt, segundos}
	var doors: Array = [] # {tipo, color, cells, desde_aca}
	var plates: Array[Vector2i] = []
	var slime_plates: bool = false
	var blocks: Array[Vector2i] = []
	var plate_color: String = ""
	var fixed: bool = false
	var colors: Array[String] = []


func _model(plan: FloorPlan, r: Dictionary) -> Model:
	var m := Model.new()
	var rect: Rect2i = r["rect"]
	var text: PackedStringArray = r["texto"]
	var cfg: Dictionary = r["cfg"]
	m.w = rect.size.x
	m.h = rect.size.y
	for y: int in m.h:
		for x: int in m.w:
			var ch: String = text[y][x]
			if x > 0 and x < m.w - 1 and y > 2 and y < m.h - 1 and (ch == "R" or not (SOLID.contains(ch) or PIT.contains(ch))):
				m.walk[Vector2i(x, y)] = true
	for letter: String in MOVABLE:
		for t: Vector2i in FloorPlan.letters(r, letter):
			m.blocks.append(t - rect.position)
	for t: Vector2i in FloorPlan.letters(r, "Q"):
		m.plates.append(t - rect.position)
	m.slime_plates = not FloorPlan.letters(r, "q").is_empty()
	for c: Vector2i in DungeonFloor.door_front_cells(plan, r):
		m.front[c - rect.position] = true
	# Las rejas, como las arma RoomPuzzle._build_gates.
	var spots: Array[Vector2i] = FloorPlan.letters(r, "R")
	var names: Array = cfg.get("rejas", [])
	var seen: Dictionary = {}
	var gi: int = 0
	for t: Vector2i in spots:
		if seen.has(t):
			continue
		var vertical: bool = spots.has(t + Vector2i.DOWN) and not spots.has(t + Vector2i.RIGHT)
		var step: Vector2i = Vector2i.DOWN if vertical else Vector2i.RIGHT
		var v: Variant = names[gi] if gi < names.size() else "azul"
		var color: String = str(v.get("gema", "azul")) if v is Dictionary else str(v)
		if v is Dictionary and bool(v.get("cerrojo", false)):
			color = ""
		var n: Vector2i = t
		while spots.has(n):
			seen[n] = true
			m.gate_at[n - rect.position] = color
			n += step
		gi += 1
	var lv: Array = cfg.get("palancas", [])
	if lv.is_empty() and cfg.has("palanca"):
		lv = [{"gema": cfg["palanca"], "modo": "fija"}]
	var lspots: Array[Vector2i] = FloorPlan.letters(r, "L")
	for i: int in mini(lv.size(), lspots.size()):
		m.levers.append({"cell": lspots[i] - rect.position, "modo": str(lv[i].get("modo", "fija")), "color": str(lv[i].get("gema", "azul")),
			"alt": lv[i].get("alterna", ["azul", "rojo"]), "segundos": float(lv[i].get("segundos", 8.0))})
	var puzzle: Dictionary = cfg.get("puzzle", {})
	m.plate_color = str(puzzle.get("placas_abren", ""))
	m.fixed = bool(puzzle.get("placas_fijas", false))
	for d: Dictionary in plan.doors_of(r["id"]):
		var cells: Array[Vector2i] = []
		var g: Rect2i = d["gap"]
		var inward: Vector2i = -(FloorPlan.SIDES[FloorPlan.side_from(d, r["id"])] as Vector2i)
		for y: int in range(g.position.y, g.end.y):
			for x: int in range(g.position.x, g.end.x):
				var l: Vector2i = Vector2i(x, y) + inward - rect.position
				if m.walk.has(l):
					cells.append(l)
		m.doors.append({"tipo": d["tipo"], "color": str(d["cfg"].get("gema", "azul")) if d["tipo"] == "reja_puzzle" else "", "cells": cells,
			"desde_aca": d["tipo"] == "un_lado" and str(d["cfg"].get("abre_desde", "")) == str(r["id"]), "id": d["id"]})
	for c: Variant in m.gate_at.values() + m.doors.map(func(x: Dictionary) -> String: return x["color"]) + m.levers.map(func(x: Dictionary) -> String: return x["color"]):
		if str(c) != "" and not m.colors.has(str(c)):
			m.colors.append(str(c))
	for l: Dictionary in m.levers:
		if l["modo"] == "alterna":
			for c: String in l["alt"]:
				if not m.colors.has(c):
					m.colors.append(c)
	return m


## Los colores que se pueden volver a cerrar con el jugador adentro: los de palancas de tiempo o que alternan, y los de
## placas que no quedan fijas.
func _closable(m: Model) -> Array[String]:
	var out: Array[String] = []
	for l: Dictionary in m.levers:
		if l["modo"] == "tiempo" and not out.has(l["color"]):
			out.append(l["color"])
		elif l["modo"] == "alterna":
			for c: String in l["alt"]:
				if not out.has(c):
					out.append(c)
	if m.plate_color != "" and not m.fixed and not out.has(m.plate_color):
		out.append(m.plate_color)
	return out


## Devuelve si la sala tenía algo de color para revisar.
func _check_colors(plan: FloorPlan, r: Dictionary, label: String) -> bool:
	var m: Model = _model(plan, r)
	if m.gate_at.is_empty() and not m.doors.any(func(d: Dictionary) -> bool: return d["color"] != ""):
		return false
	var res: Dictionary = _explore(m)
	_check(res["trapped"] == "", "%s: ninguna combinación encierra (%d estados)%s" % [label, res["states"], "" if res["trapped"] == "" else ": " + str(res["trapped"])])
	_check(int(res["states"]) < MAX_STATES, "%s: el recorrido termina" % label)
	for l: Dictionary in m.levers:
		if l["modo"] == "tiempo":
			_check_time(m, l, label)
	return true


## Una zona: las celdas a las que llega el jugador desde `from` con esos bloques y esos colores abiertos.
func _zone(m: Model, from: Vector2i, blocks: Array, open: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	if not _passable(m, from, blocks, open):
		return out
	out[from] = true
	var todo: Array[Vector2i] = [from]
	while not todo.is_empty():
		var c: Vector2i = todo.pop_back()
		for d: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]:
			if not out.has(c + d) and _passable(m, c + d, blocks, open):
				out[c + d] = true
				todo.append(c + d)
	return out


func _passable(m: Model, c: Vector2i, blocks: Array, open: Dictionary) -> bool:
	if not m.walk.has(c) or blocks.has(c):
		return false
	return not m.gate_at.has(c) or open.has(m.gate_at[c])


func _state_key(zone: Dictionary, blocks: Array, open: Dictionary) -> String:
	var low := Vector2i(999, 999)
	for c: Vector2i in zone:
		if c.y < low.y or (c.y == low.y and c.x < low.x):
			low = c
	var names: Array = open.keys()
	names.sort()
	var b: Array = blocks.duplicate()
	b.sort()
	return "%s|%s|%s" % [low, b, names]


## Todos los estados a los que se llega entrando por cualquier puerta, y cuáles no tienen salida. Los movimientos del
## jugador (empujar, palancas a un tile, placas) van con flecha de vuelta, para saber desde dónde se puede llegar a una
## salida; los cierres (tiempo, placa suelta) solo suman estados.
func _explore(m: Model) -> Dictionary:
	var closable: Array[String] = _closable(m)
	var states: Dictionary = {} # clave -> [zona, bloques, abiertos, puerta por la que entró]
	var back: Dictionary = {} # clave -> claves desde las que el jugador llega a ella
	var good: Array[String] = []
	var queue: Array[String] = []
	for di: int in m.doors.size():
		var d: Dictionary = m.doors[di]
		if (d["cells"] as Array).is_empty():
			continue
		# Los colores al entrar: cualquiera de los de la sala puede estar abierto o cerrado; si entra por una puerta de
		# color, el suyo está abierto.
		for mask: int in 1 << m.colors.size():
			var open: Dictionary = {}
			for i: int in m.colors.size():
				if mask & (1 << i):
					open[m.colors[i]] = true
			if d["color"] != "" and not open.has(d["color"]):
				continue
			if not _alternating_ok(m, open):
				continue
			_push_state(m, states, queue, d["cells"][0], m.blocks.duplicate(), open, di, "", back)
	while not queue.is_empty() and states.size() < MAX_STATES:
		var key: String = queue.pop_back()
		var st: Array = states[key]
		var zone: Dictionary = st[0]
		var blocks: Array = st[1]
		var open: Dictionary = st[2]
		if _can_leave(m, zone, open, int(st[3])):
			good.append(key)
		var at: Vector2i = zone.keys()[0]
		# Empujar un bloque.
		for i: int in blocks.size():
			for d: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]:
				var b: Vector2i = blocks[i]
				var to: Vector2i = b + d
				if not zone.has(b - d) or not m.walk.has(to) or m.gate_at.has(to) or m.front.has(to) or blocks.has(to):
					continue
				var nb: Array = blocks.duplicate()
				nb[i] = to
				_push_state(m, states, queue, b, nb, open, int(st[3]), key, back)
		# Tirar una palanca que tiene al lado.
		for l: Dictionary in m.levers:
			if not _near(zone, l["cell"]):
				continue
			var now: Dictionary = open.duplicate()
			match str(l["modo"]):
				"reinicio":
					_push_state(m, states, queue, at, m.blocks.duplicate(), _without(open, [m.plate_color]), int(st[3]), key, back)
					continue
				"alterna":
					for c: String in l["alt"]:
						if open.has(c):
							now.erase(c)
						else:
							now[c] = true
					for p: Vector2i in _split(m, zone, blocks, now):
						if _near(_zone(m, p, blocks, now), l["cell"]):
							_push_state(m, states, queue, p, blocks, now, int(st[3]), key, back)
					continue
				_:
					now[l["color"]] = true
			_push_state(m, states, queue, at, blocks, now, int(st[3]), key, back)
		# Las placas: las que no tienen un bloque encima las pisa el jugador (una sola).
		if m.plate_color != "" and not m.slime_plates:
			var loose: Array = m.plates.filter(func(p: Vector2i) -> bool: return not blocks.has(p))
			if loose.size() == 0 or (loose.size() == 1 and zone.has(loose[0])):
				var now: Dictionary = open.duplicate()
				now[m.plate_color] = true
				_push_state(m, states, queue, at, blocks, now, int(st[3]), key, back)
		# Lo que se cierra solo, con el jugador de cualquiera de los dos lados.
		for c: String in closable:
			if not open.has(c) or m.levers.any(func(l: Dictionary) -> bool: return l["modo"] == "alterna" and (l["alt"] as Array).has(c)):
				continue
			var now: Dictionary = _without(open, [c])
			for p: Vector2i in _split(m, zone, blocks, now):
				_push_state(m, states, queue, p, blocks, now, int(st[3]), "", back)
	# Desde qué estados se llega a una salida.
	var safe: Dictionary = {}
	var todo: Array[String] = good.duplicate()
	while not todo.is_empty():
		var k: String = todo.pop_back()
		if safe.has(k):
			continue
		safe[k] = true
		for p: String in back.get(k, {}):
			todo.append(p)
	for k: String in states:
		if not safe.has(k):
			return {"states": states.size(), "trapped": "%s (entró por %s)" % [k, m.doors[int(states[k][3])]["id"]]}
	return {"states": states.size(), "trapped": ""}


## Anota el estado (si es nuevo) y la flecha de vuelta desde `from_key`.
func _push_state(m: Model, states: Dictionary, queue: Array[String], at: Vector2i, blocks: Array, open: Dictionary, door: int, from_key: String, back: Dictionary) -> void:
	var zone: Dictionary = _zone(m, at, blocks, open)
	if zone.is_empty():
		return
	var key: String = "%d:%s" % [door, _state_key(zone, blocks, open)]
	if from_key != "":
		if not back.has(key):
			back[key] = {}
		back[key][from_key] = true
	if not states.has(key):
		states[key] = [zone, blocks, open, door]
		queue.append(key)


## Una celda de cada pedazo en que queda partida la zona con esos colores.
func _split(m: Model, zone: Dictionary, blocks: Array, open: Dictionary) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var seen: Dictionary = {}
	for c: Vector2i in zone:
		if seen.has(c) or not _passable(m, c, blocks, open):
			continue
		out.append(c)
		seen.merge(_zone(m, c, blocks, open))
	return out


func _without(open: Dictionary, names: Array) -> Dictionary:
	var out: Dictionary = open.duplicate()
	for n: String in names:
		out.erase(n)
	return out


func _near(zone: Dictionary, cell: Vector2i) -> bool:
	for d: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]:
		if zone.has(cell + d):
			return true
	return false


## Las palancas que alternan: siempre uno solo de los dos colores abierto.
func _alternating_ok(m: Model, open: Dictionary) -> bool:
	for l: Dictionary in m.levers:
		if l["modo"] == "alterna" and open.has(l["alt"][0]) == open.has(l["alt"][1]):
			return false
	return true


## Si en esa zona hay una puerta por la que se sale.
func _can_leave(m: Model, zone: Dictionary, open: Dictionary, entered: int) -> bool:
	for i: int in m.doors.size():
		var d: Dictionary = m.doors[i]
		var usable: bool = d["tipo"] in ["abierta", "reja_combate"] or bool(d["desde_aca"])
		if d["color"] != "":
			usable = open.has(d["color"])
		elif i == entered:
			usable = true
		if usable and (d["cells"] as Array).any(func(c: Vector2i) -> bool: return zone.has(c)):
			return true
	return false


## De la palanca de tiempo a la reja o puerta de su color, caminando, con un 25 % de aire.
func _check_time(m: Model, l: Dictionary, label: String) -> void:
	var speed: float = float(CombatData.player()["player"]["speed"])
	var open: Dictionary = {}
	for c: String in m.colors:
		open[c] = true
	var dist: Dictionary = {}
	var todo: Array[Vector2i] = []
	for d: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]:
		if _passable(m, l["cell"] + d, m.blocks, open):
			dist[l["cell"] + d] = 0
			todo.append(l["cell"] + d)
	while not todo.is_empty():
		var c: Vector2i = todo.pop_front()
		for d: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]:
			if not dist.has(c + d) and _passable(m, c + d, m.blocks, open):
				dist[c + d] = int(dist[c]) + 1
				todo.append(c + d)
	var far: int = 0
	for d: Dictionary in m.doors:
		if d["color"] == l["color"]:
			var best: int = 9999
			for c: Vector2i in d["cells"]:
				best = mini(best, int(dist.get(c, 9999)))
			far = maxi(far, best + 1)
	var need: float = far * 32.0 / speed
	_check(need * 1.25 <= float(l["segundos"]), "%s: los %d s de la palanca %s alcanzan (la puerta está a %.1f s)" % [label, int(l["segundos"]), l["color"], need])


## Las puertas que se vuelven a cerrar: del otro lado siempre queda un camino al comienzo o una palanca que la abre.
func _check_closing_doors(plan: FloorPlan, f: String) -> void:
	for d: Dictionary in plan.doors:
		if d["tipo"] != "reja_puzzle":
			continue
		var color: String = str(d["cfg"].get("gema", "azul"))
		if not [d["a"], d["b"]].any(func(rid: String) -> bool: return _closable(_model(plan, plan.room(rid))).has(color)):
			continue
		for rid: String in [d["a"], d["b"]]:
			var other: String = str(d["b"]) if rid == d["a"] else str(d["a"])
			var ok: bool = _closable(_model(plan, plan.room(rid))).has(color)
			var seen: Dictionary = {rid: true}
			var todo: Array[String] = [rid]
			while not todo.is_empty() and not ok:
				var at: String = todo.pop_back()
				ok = at == str(plan.data.get("inicio", "")) or at == other
				for e: Dictionary in plan.doors_of(at):
					var free: bool = e["tipo"] in ["abierta", "reja_combate"] or (e["tipo"] == "un_lado" and str(e["cfg"].get("abre_desde", "")) == at)
					var to: String = str(e["b"]) if e["a"] == at else str(e["a"])
					if free and not seen.has(to):
						seen[to] = true
						todo.append(to)
			_check(ok, "%s: si la puerta %s se cierra con vos en %s, hay por dónde volver" % [f, color, rid])


## La sala de las dos palancas como era hasta la 0.23.1 (la azul, de un solo lado): el recorrido la marca.
func _check_old_room() -> void:
	var plan := FloorPlan.load_floor("res://data/rooms/zona1/piso1.json")
	var m: Model = _model(plan, plan.room("palancas"))
	m.levers = m.levers.filter(func(l: Dictionary) -> bool: return (l["cell"] as Vector2i).y > 5)
	_check(m.levers.size() == 2 and str(_explore(m)["trapped"]) != "", "sin la palanca azul de adentro, encierra")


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
