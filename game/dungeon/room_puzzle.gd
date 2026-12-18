class_name RoomPuzzle
extends Node
## Los puzzles de una sala de la mazmorra (docs/diseno/mazmorra-zona1.md, §6). Arma las piezas desde las letras del
## plano y la configuración de la sala en el JSON del piso, y avisa a DungeonFloor qué colores abrir o cerrar.
##
## Letras: Q placa, K bloque liviano, H bloque pesado, N barril, Z barril explosivo, R reja de adentro, F brasero,
## A antorcha, Y rayo de luz, G cristal, V ojo de piedra, U pozo, L palanca, 2 y 3 lugares de las oleadas.
## M5.1 (piso 2): q placa de baba (solo la aprieta una baba, que queda pegada) y o nido de babas (mientras la sala no
## está resuelta y no queda ninguna baba viva, sale otra: el puzzle nunca se traba).
## M5.2 (piso 3): r roca (tapa el paso; solo la rompe una explosión: Rock).
## Configuración de la sala ("cfg" en el piso):
## - "palancas": [{gema, modo: fija | tiempo | alterna, segundos, alterna: [color, color]}] (o "palanca": color, fija);
## - "rejas": colores de las tiras de R, en orden de lectura;
## - "puzzle": {abre: color al resolverla, placas_abren: color mientras están todas apretadas, apagan: segundos,
##   orden: índices de las antorchas, rayo: N | S | W | E, cristales: ["/", "\\"]}.
## La sala queda resuelta (para siempre) cuando se cumple todo lo que tiene: todas las placas apretadas, todas las
## antorchas prendidas (en orden, si hay orden) y el ojo con luz. Mientras no está resuelta, salir y volver a entrar
## la reinicia (bloques, barriles y antorchas a su lugar).

signal color_changed(color: String, open: bool, save: bool)
signal solved(room_id: String)
signal sound(id: String, pitch: float)
signal message(text: String)
signal explode_at(barrel: ExplosiveBarrel, pos: Vector2)
## Emboscada al prender N antorchas ("emboscada": {antorchas, enemigos}).
signal ambush(letters: Array)
## Una reja con cerrojo pide una llave chica.
signal unlock_requested(gate: InnerGate, index: int)
## El nido larga una baba nueva en esa posición (sin botín).
signal nest_spawn(pos: Vector2)

const LETTERS: String = "QKHNZRFAYGVU23L$^W&qoIr"
const TILE: int = 32
const DIRS: Dictionary = {"N": Vector2i(0, -1), "S": Vector2i(0, 1), "W": Vector2i(-1, 0), "E": Vector2i(1, 0)}

var room: Dictionary
var floor_id: String = ""
var values: Dictionary = {}
var host: Node2D
var player: Node2D
## Enemigos vivos de la sala: Callable() -> Array.
var enemies: Callable
var plates: Array[PressurePlate] = []
var blocks: Array[PushBlock] = []
## R3.8b: las celdas (del piso) pegadas al hueco de cada puerta de la sala: un bloque no entra ahí, así nunca tapa una
## salida (tests/push_stuck_test.gd). Las pone DungeonFloor._build_puzzle.
var door_front: Dictionary = {}
var gates: Array[InnerGate] = []
var torches: Array[FirePiece] = []
var braziers: Array[FirePiece] = []
var levers: Array[DungeonBits.Lever] = []
var light: LightPuzzle
var pits: LightPuzzle.PitField
var wave_points: Dictionary = {} # "2" | "3" -> Array[Vector2]
var nests: Array[SlimeNest] = []
var rocks: Array[Rock] = []
## Ya avisó que la espada no parte la roca (una vez por entrada a la sala).
var _told_rock: bool = false
var _nest_wait: float = 0.0
## Ya avisó que la placa de baba no la aprieta el jugador (una vez por entrada a la sala).
var _told_slime_plate: bool = false
var _pcfg: Dictionary = {}
var _rect: Rect2i
var _text: PackedStringArray
var _plates_all: bool = false
var _order_next: int = 0
var _plates_latched: bool = false
var _ambushed: bool = false


## Celdas locales con letras de puzzle: la decoración no va encima.
static func reserved_cells(r: Dictionary) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var text: PackedStringArray = r["texto"]
	for y: int in text.size():
		for x: int in text[y].length():
			if LETTERS.contains(text[y][x]):
				for dy: int in range(-1, 2):
					for dx: int in range(-1, 2):
						out.append(Vector2i(x + dx, y + dy))
	return out


func id() -> String:
	return str(room["id"])


func is_solved() -> bool:
	return DungeonState.is_open(floor_id, "resuelta:" + id())


func has_conditions() -> bool:
	return not plates.is_empty() or not torches.is_empty() or (light != null and light.eye != null)


func build() -> void:
	name = "Puzzle_" + id()
	_rect = room["rect"]
	_text = room["texto"]
	var cfg: Dictionary = room["cfg"]
	_pcfg = cfg.get("puzzle", {})
	var sfx := func(sid: String, pitch: float) -> void: sound.emit(sid, pitch)
	for t: Vector2i in FloorPlan.letters(room, "Q"):
		var p := PressurePlate.new()
		p.tile = t
		p.position = Vector2(t * TILE) + Vector2(16, 16)
		p.sfx = sfx
		host.add_child(p)
		plates.append(p)
	for t: Vector2i in FloorPlan.letters(room, "q"):
		var p := PressurePlate.new()
		p.tile = t
		p.slime_only = true
		p.position = Vector2(t * TILE) + Vector2(16, 16)
		p.sfx = sfx
		host.add_child(p)
		plates.append(p)
	for t: Vector2i in FloorPlan.letters(room, "o"):
		var n := SlimeNest.new()
		n.position = Vector2(t * TILE) + Vector2(16, 22)
		host.add_child(n)
		nests.append(n)
	for t: Vector2i in FloorPlan.letters(room, "r"):
		var rk := Rock.new()
		rk.tile = t
		rk.key = "roca:%s:%d,%d" % [id(), t.x, t.y]
		rk.broken = DungeonState.is_open(floor_id, rk.key)
		rk.position = Vector2(t * TILE) + Vector2(16, 16)
		rk.struck.connect(func(_r: Rock) -> void:
			sound.emit("hit", 0.55)
			if not _told_rock:
				_told_rock = true
				message.emit(tr("DUNGEON_ROCK")))
		host.add_child(rk)
		rocks.append(rk)
	for pair: Array in [["K", "liviano"], ["H", "pesado"], ["N", "barril"], ["Z", "explosivo"]]:
		for t: Vector2i in FloorPlan.letters(room, pair[0]):
			var b: PushBlock = ExplosiveBarrel.new() if pair[1] == "explosivo" else PushBlock.new()
			b.kind = pair[1]
			b.tile = t
			b.start_tile = t
			b.cfg = values.get("bloque", {}).merged(values.get("barril", {}))
			b.sfx = sfx
			b.can_move = _can_move
			b.player = player
			b.moved.connect(func(_b: PushBlock) -> void: _on_moved())
			b.heavy_pushed.connect(func(_b: PushBlock) -> void: message.emit(tr("DUNGEON_HEAVY")))
			if b is ExplosiveBarrel:
				(b as ExplosiveBarrel).exploded.connect(func(eb: ExplosiveBarrel) -> void:
					explode_at.emit(eb, eb.global_position + Vector2(0, -10))
					_on_moved())
			host.add_child(b)
			blocks.append(b)
	_build_gates(cfg)
	for t: Vector2i in FloorPlan.letters(room, "F"):
		var f := _fire("brasero", t, sfx)
		f.lit = true
		f.touched.connect(func(_f: FirePiece) -> void: _ignite_player())
		braziers.append(f)
	var order: Array = _pcfg.get("orden", [])
	var ti: int = 0
	for t: Vector2i in FloorPlan.letters(room, "A"):
		var f := _fire("antorcha", t, sfx)
		f.symbol = ti if not order.is_empty() else -1
		f.lit = is_solved()
		f.set_meta("index", ti)
		f.lit_changed.connect(_on_torch)
		torches.append(f)
		ti += 1
	if not order.is_empty():
		_build_mural(order)
	_build_light(sfx)
	_build_levers(cfg, sfx)
	for k: String in ["2", "3"]:
		var pts: Array[Vector2] = []
		for t: Vector2i in FloorPlan.letters(room, k):
			pts.append(Vector2(t * TILE) + Vector2(16, 16))
		wave_points[k] = pts
	if light:
		light.trace()


func _fire(kind: String, t: Vector2i, sfx: Callable) -> FirePiece:
	var f := FirePiece.new()
	f.kind = kind
	f.tile = t
	f.sfx = sfx
	f.position = Vector2(t * TILE) + Vector2(16, 30)
	host.add_child(f)
	return f


## Tiras de R (horizontales o verticales), en orden de lectura, con el color de "rejas".
func _build_gates(cfg: Dictionary) -> void:
	var colors: Array = cfg.get("rejas", [])
	var seen: Dictionary = {}
	var spots: Array[Vector2i] = FloorPlan.letters(room, "R")
	for t: Vector2i in spots:
		if seen.has(t):
			continue
		var run: Array[Vector2i] = [t]
		var vertical: bool = spots.has(t + Vector2i.DOWN) and not spots.has(t + Vector2i.RIGHT)
		var step: Vector2i = Vector2i.DOWN if vertical else Vector2i.RIGHT
		var n: Vector2i = t + step
		while spots.has(n):
			run.append(n)
			n += step
		for c: Vector2i in run:
			seen[c] = true
		var g := InnerGate.new()
		var i: int = gates.size()
		g.name = "Gate_%s_%d" % [id(), i]
		var c: Variant = colors[i] if i < colors.size() else "azul"
		g.color_id = str(c.get("gema", "azul")) if c is Dictionary else str(c)
		g.locked = c is Dictionary and bool(c.get("cerrojo", false))
		g.changed.connect(func() -> void:
			if light:
				light.trace.call_deferred())
		g.unlock.connect(func(gate: InnerGate) -> void: unlock_requested.emit(gate, gates.find(gate)))
		g.tiles = run.size()
		g.vertical = vertical
		g.set_meta("cells", run)
		g.is_open = DungeonState.is_open(floor_id, "reja:%s:%d" % [id(), i])
		var last: Vector2i = run[run.size() - 1]
		g.position = Vector2(t.x * TILE, (last.y + 1) * TILE)
		host.add_child(g)
		gates.append(g)


func _build_levers(cfg: Dictionary, sfx: Callable) -> void:
	var list: Array = cfg.get("palancas", [])
	if list.is_empty() and cfg.has("palanca"):
		list = [{"gema": cfg["palanca"], "modo": "fija"}]
	var spots: Array[Vector2i] = FloorPlan.letters(room, "L")
	for i: int in mini(list.size(), spots.size()):
		var c: Dictionary = list[i]
		var lever := DungeonBits.Lever.new()
		lever.name = "Lever_%s_%d" % [id(), i]
		lever.room_id = id()
		lever.index = i
		lever.color_id = str(c.get("gema", "azul"))
		lever.mode = str(c.get("modo", "fija"))
		lever.seconds = float(c.get("segundos", values.get("palanca", {}).get("segundos", 8.0)))
		lever.alt = c.get("alterna", ["azul", "rojo"])
		lever.sfx = sfx
		lever.is_pulled = lever.mode != "tiempo" and DungeonState.is_open(floor_id, lever_key(i))
		lever.position = Vector2(spots[i] * TILE) + Vector2(16, 24)
		lever.pulled.connect(_on_lever)
		lever.released.connect(_on_lever_released)
		host.add_child(lever)
		levers.append(lever)


func lever_key(i: int) -> String:
	return "palanca:" + id() if i == 0 else "palanca:%s:%d" % [id(), i]


## Estado inicial de los colores de las palancas que alternan (las fijas ya quedaron guardadas).
func apply_initial() -> void:
	for lever: DungeonBits.Lever in levers:
		if lever.mode == "alterna":
			color_changed.emit(lever.open_color(), true, false)
			color_changed.emit(str(lever.alt[0] if lever.is_pulled else lever.alt[1]), false, false)
		elif lever.mode == "fija" and lever.is_pulled:
			color_changed.emit(lever.color_id, true, true)
	if is_solved() and _pcfg.has("abre"):
		color_changed.emit(str(_pcfg["abre"]), true, true)


func _on_lever(lever: DungeonBits.Lever) -> void:
	match lever.mode:
		"reinicio":
			if not is_solved():
				on_enter()
				message.emit(tr("DUNGEON_RESET"))
			return
		"fija":
			DungeonState.set_open(floor_id, lever_key(lever.index))
			color_changed.emit(lever.color_id, true, true)
			message.emit(tr("DUNGEON_LEVER"))
		"tiempo":
			color_changed.emit(lever.color_id, true, false)
		_:
			# Las palancas que alternan los mismos colores quedan todas iguales.
			for other: DungeonBits.Lever in levers:
				if other.mode == "alterna" and other.alt == lever.alt:
					if other != lever:
						other.sync(lever.is_pulled)
					var key: String = lever_key(other.index)
					if lever.is_pulled:
						DungeonState.set_open(floor_id, key)
					else:
						(DungeonState.floor_state(floor_id)["abiertas"] as Array).erase(key)
			color_changed.emit(lever.open_color(), true, false)
			color_changed.emit(str(lever.alt[0] if lever.is_pulled else lever.alt[1]), false, false)
	_on_moved()


func _on_lever_released(lever: DungeonBits.Lever) -> void:
	# R3.12a: con dos palancas de tiempo del mismo color, se cierra cuando se acaba la última.
	for other: DungeonBits.Lever in levers:
		if other != lever and other.mode == "tiempo" and other.color_id == lever.color_id and other.is_pulled:
			return
	color_changed.emit(lever.color_id, false, false)
	_on_moved()


func _build_light(sfx: Callable) -> void:
	var pit_tiles: Array[Vector2i] = FloorPlan.letters(room, "U")
	if not pit_tiles.is_empty():
		pits = LightPuzzle.PitField.new()
		pits.name = "Pits_" + id()
		pits.tiles = pit_tiles
		host.add_child(pits)
	var src: Array[Vector2i] = FloorPlan.letters(room, "Y")
	var eyes: Array[Vector2i] = FloorPlan.letters(room, "V")
	if src.is_empty() and eyes.is_empty() and pits == null:
		return
	light = LightPuzzle.new()
	light.name = "Light_" + id()
	light.pits = pits
	light.blocked = _beam_blocked
	if not src.is_empty():
		light.source = src[0]
		light.dir = DIRS.get(str(_pcfg.get("rayo", "E")), Vector2i.RIGHT)
	var faces: Array = _pcfg.get("cristales", [])
	var ci: int = 0
	for t: Vector2i in FloorPlan.letters(room, "G"):
		var c := LightPuzzle.Crystal.new()
		c.tile = t
		c.facing = str(faces[ci]) if ci < faces.size() else "/"
		c.sfx = sfx
		c.turned.connect(func(_c: LightPuzzle.Crystal) -> void: _on_moved())
		host.add_child(c)
		light.crystals[t] = c
		ci += 1
	if not eyes.is_empty():
		var e := LightPuzzle.Eye.new()
		e.tile = eyes[0]
		e.sfx = sfx
		e.is_lit = is_solved()
		host.add_child(e)
		light.eye = e
	host.add_child(light)


## El mural del orden de las antorchas: los símbolos en la pared de arriba, con flechas, en tiza.
func _build_mural(order: Array) -> void:
	var m := Mural.new()
	m.order = order
	var cols: int = (_rect.size.x - 6) / 2
	m.position = Vector2((_rect.position.x + cols + 6) * TILE, (_rect.position.y + 1) * TILE + 16)
	# M5.3: "mural_x" (columna del centro, en la sala) lo saca de debajo de los botones de arriba a la derecha.
	if _pcfg.has("mural_x"):
		m.position.x = (_rect.position.x + float(_pcfg["mural_x"])) * TILE
	host.add_child(m)


# --- Cada cuadro (solo la sala actual) ---

func update(delta: float) -> void:
	_update_plates()
	_touch_braziers()
	_update_nests(delta)


## Babas vivas de la sala (para las placas de baba y el nido).
func _slimes() -> Array[Slime]:
	var out: Array[Slime] = []
	if enemies.is_valid():
		for e: Variant in enemies.call():
			if is_instance_valid(e) and e is Slime and not (e as Enemy).is_dead():
				out.append(e)
	return out


## Sin ninguna baba viva y con la sala sin resolver, el nido burbujea y larga una nueva ("nido": {cada} de puzzles.json).
func _update_nests(delta: float) -> void:
	if nests.is_empty() or is_solved() or _plates_latched:
		return
	if not _slimes().is_empty():
		_nest_wait = 0.0
		for n: SlimeNest in nests:
			n.busy = false
		return
	_nest_wait += delta
	var every: float = float(values.get("nido", {}).get("cada", 2.5))
	for n: SlimeNest in nests:
		n.busy = _nest_wait > every * 0.4
	if _nest_wait >= every:
		_nest_wait = -999.0 # hasta que la baba nueva esté anotada
		var n: SlimeNest = nests[0]
		n.pop()
		nest_spawn.emit(n.global_position + Vector2(0, 4))


func _update_plates() -> void:
	if plates.is_empty():
		return
	var margin: float = float(values.get("placa", {}).get("margen", 6))
	var feet: Array[Vector2] = []
	if player and is_instance_valid(player):
		feet.append(player.global_position)
	if enemies.is_valid():
		for e: Variant in enemies.call():
			if is_instance_valid(e) and not e is Bat and not (e as Enemy).is_dead():
				feet.append((e as Node2D).global_position)
	var all: bool = true
	var slimes: Array[Slime] = _slimes()
	var pull: float = float(values.get("placa", {}).get("baba_atrae", 20))
	for p: PressurePlate in plates:
		var down: bool = false
		if p.slime_only:
			if not _told_slime_plate and player and is_instance_valid(player) and p.covers(player.global_position, margin):
				_told_slime_plate = true
				message.emit(tr("DUNGEON_SLIME_PLATE"))
				sound.emit("hollow", 1.1)
			# Solo una baba: si está apoyada cerca, se pega encima y la sostiene.
			for sl: Slime in slimes:
				if sl.is_stuck() and sl.global_position.distance_to(p.global_position) < 6.0:
					down = true
				elif not down and sl.grounded() and sl.global_position.distance_to(p.global_position) <= pull:
					sl.stick(p.global_position)
					sound.emit("pebble", 0.55)
					down = true
			p.set_down(down)
			all = all and down
			continue
		for b: PushBlock in blocks:
			if not b.gone and b.tile == p.tile:
				down = true
		for f: Vector2 in feet:
			if p.covers(f, margin):
				down = true
		p.set_down(down)
		all = all and down
	if all != _plates_all:
		_plates_all = all
		if _pcfg.has("placas_abren"):
			# Con placas_fijas, una vez todas apretadas queda abierto hasta reiniciar la sala.
			if bool(_pcfg.get("placas_fijas", false)):
				if all and not _plates_latched:
					_plates_latched = true
					color_changed.emit(str(_pcfg["placas_abren"]), true, false)
			else:
				color_changed.emit(str(_pcfg["placas_abren"]), all, false)
		_check()


func _touch_braziers() -> void:
	if player == null or not is_instance_valid(player):
		return
	var reach: float = float(values.get("fuego", {}).get("tocar_brasero", 24))
	for b: FirePiece in braziers:
		if player.global_position.distance_to(b.global_position) <= reach:
			_ignite_player()


func _ignite_player() -> void:
	var secs: float = float(values.get("fuego", {}).get("espada", 4.0))
	if player and player.has_method("ignite") and float(player.get("fire_left")) < secs - 0.2:
		player.call("ignite", secs)


func _on_torch(t: FirePiece, on: bool) -> void:
	if is_solved():
		return
	var order: Array = _pcfg.get("orden", [])
	if not on:
		# Con orden, si una se apaga se pierde la secuencia: se apagan todas y se vuelve a empezar.
		if not order.is_empty() and _order_next > 0:
			_order_next = 0
			for o: FirePiece in torches:
				o.burn_left = 0.0
				o.set_lit.call_deferred(false)
		return
	if not order.is_empty():
		var idx: int = int(t.get_meta("index"))
		if _order_next < order.size() and int(order[_order_next]) == idx:
			_order_next += 1
		else:
			# Orden equivocado: se apagan todas.
			_order_next = 0
			for o: FirePiece in torches:
				o.burn_left = 0.0
				o.set_lit.call_deferred(false)
			message.emit(tr("DUNGEON_WRONG_ORDER"))
			sound.emit("hollow", 0.8)
			return
	if _pcfg.has("apagan"):
		t.burn_left = float(_pcfg["apagan"])
	var amb: Dictionary = _pcfg.get("emboscada", {})
	if not amb.is_empty() and not _ambushed and torches.filter(func(o: FirePiece) -> bool: return o.lit).size() >= int(amb.get("antorchas", 2)):
		_ambushed = true
		ambush.emit(amb.get("enemigos", ["E"]))
	_check()


func _on_moved() -> void:
	if light:
		light.trace()
	_check()


## Si se cumple todo lo que pide la sala, queda resuelta para siempre.
func _check() -> void:
	if is_solved() or not has_conditions():
		return
	if not plates.is_empty() and not (_plates_all or _plates_latched):
		return
	for t: FirePiece in torches:
		if not t.lit:
			return
	if light and light.eye and not light.eye.is_lit:
		return
	DungeonState.set_open(floor_id, "resuelta:" + id())
	for t: FirePiece in torches:
		t.burn_left = 0.0
	if _pcfg.has("abre"):
		color_changed.emit(str(_pcfg["abre"]), true, true)
	solved.emit(id())


## Al entrar: si no está resuelta, todo vuelve a su lugar; los barriles que explotaron vuelven siempre.
func on_enter() -> void:
	_told_slime_plate = false
	_told_rock = false
	var solved_now: bool = is_solved()
	for b: PushBlock in blocks:
		if not solved_now or b.gone:
			b.reset()
	if not solved_now:
		_ambushed = false
		if _plates_latched:
			_plates_latched = false
			_plates_all = false
			if _pcfg.has("placas_abren"):
				color_changed.emit(str(_pcfg["placas_abren"]), false, false)
		_order_next = 0
		for t: FirePiece in torches:
			t.burn_left = 0.0
			t.set_lit(false)
	_on_moved()


# --- Grilla ---

func _char(t: Vector2i) -> String:
	if not _rect.has_point(t):
		return "#"
	var l: Vector2i = t - _rect.position
	return _text[l.y][l.x]


## Borde de la sala (pared y huecos de las puertas), donde no va nada.
func _edge(t: Vector2i) -> bool:
	var l: Vector2i = t - _rect.position
	return l.x <= 0 or l.x >= _rect.size.x - 1 or l.y <= 2 or l.y >= _rect.size.y - 1


func _static_solid(t: Vector2i) -> bool:
	return _char(t) in ["#", "T", "P"] or _edge(t)


func _piece_at(t: Vector2i) -> bool:
	for f: FirePiece in torches + braziers:
		if f.tile == t:
			return true
	for g: InnerGate in gates:
		if (g.get_meta("cells") as Array).has(t) and not g.is_open:
			return true
	if light:
		if light.crystals.has(t) or (light.eye and light.eye.tile == t):
			return true
	return false


func _can_move(block: PushBlock, to: Vector2i) -> bool:
	if _static_solid(to) or _piece_at(to) or door_front.has(to):
		return false
	if pits and pits.has(to):
		return false
	for g: InnerGate in gates:
		if (g.get_meta("cells") as Array).has(to):
			return false
	for b: PushBlock in blocks:
		if b != block and not b.gone and b.tile == to:
			return false
	# Decoración, jugador o enemigos en el tile de destino.
	var q := PhysicsShapeQueryParameters2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(26, 26)
	q.shape = r
	q.transform = Transform2D(0.0, Vector2(to * TILE) + Vector2(16, 16))
	q.collision_mask = Room.WALL_LAYER | Player.PLAYER_LAYER | Player.ENEMY_LAYER
	q.exclude = [block.get_rid()]
	return host.get_world_2d().direct_space_state.intersect_shape(q, 1).is_empty()


func _beam_blocked(t: Vector2i) -> bool:
	if _char(t) in ["#", "T", "P"] or not _rect.has_point(t):
		return true
	var l: Vector2i = t - _rect.position
	if l.x <= 0 or l.x >= _rect.size.x - 1 or l.y <= 2 or l.y >= _rect.size.y - 1:
		return true
	for b: PushBlock in blocks:
		if not b.gone and b.tile == t:
			return true
	for f: FirePiece in torches + braziers:
		if f.tile == t:
			return true
	for g: InnerGate in gates:
		if (g.get_meta("cells") as Array).has(t) and not g.is_open:
			return true
	return false


## El orden de las antorchas dibujado con tiza en la pared de arriba: símbolo, flecha, símbolo...
class Mural extends Node2D:
	var order: Array = []

	func _ready() -> void:
		z_index = -15

	func _draw() -> void:
		var chalk := Color(0.92, 0.88, 0.78, 0.9)
		var n: int = order.size()
		var w: float = n * 14.0 + (n - 1) * 8.0
		var x: float = -w / 2.0 + 7.0
		for i: int in n:
			FirePiece.draw_symbol(self, int(order[i]), Vector2(x, 0), chalk)
			if i < n - 1:
				var a := Vector2(x + 9, 0).floor()
				draw_rect(Rect2(a, Vector2(5, 1)), chalk)
				draw_rect(Rect2(a + Vector2(3, -1), Vector2(1, 3)), chalk)
			x += 22.0


## M5.1: nido de babas (letra o). Un montículo de baba con burbujas; tiembla y burbujea más cuando va a salir una.
class SlimeNest extends Node2D:
	var busy: bool = false
	var _t: float = 0.0
	var _pop: float = 0.0

	func _ready() -> void:
		z_index = -12

	func pop() -> void:
		_pop = 1.0

	func _process(delta: float) -> void:
		_t += delta * (3.0 if busy else 1.0)
		_pop = maxf(0.0, _pop - delta * 2.0)
		queue_redraw()

	func _draw() -> void:
		var dark := Color(0.14, 0.3, 0.17)
		var mid := Color(0.29, 0.56, 0.3)
		var light := Color(0.55, 0.82, 0.42)
		var squash: float = 1.0 + 0.08 * sin(_t * 5.0) * (1.0 if busy else 0.4) + _pop * 0.25
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(squash, 2.0 - squash))
		draw_circle(Vector2(0, -2), 13.0, Color(0.06, 0.1, 0.07))
		draw_circle(Vector2(0, -3), 12.0, dark)
		draw_circle(Vector2(-1, -5), 9.0, mid)
		draw_circle(Vector2(-4, -8), 3.0, light)
		draw_set_transform(Vector2.ZERO)
		# Burbujas que suben y revientan.
		for i: int in 3:
			var k: float = fmod(_t * 0.6 + i * 0.37, 1.0)
			var p := Vector2(-6 + i * 6, -8 - k * 10).floor()
			if k < 0.85:
				draw_rect(Rect2(p, Vector2(2, 2)), Color(light, 1.0 - k))
