class_name DungeonFloor
extends Node2D
## Un piso de la mazmorra armado desde su FloorPlan: una Room por sala (cada una en su lugar de la grilla, con los huecos
## de las puertas tallados), las puertas (Door), los cofres, las palancas y las salidas. Responde a Main lo mismo que
## Room (bounds, player_spawn, spawns, exits, vignette).
## - Lleva la sala actual: al cruzar una puerta, la cámara se desliza a la sala nueva en 0,3 s (el jugador no salta).
## - Solo se mueven los enemigos de la sala actual.
## - Rejas de combate: bajan al entrar a una sala con enemigos que nunca se limpió (cuando el jugador ya salió del
##   hueco) y suben al matar a todos. Se cierran solo la primera vez.
## - Lo resuelto se guarda para siempre (DungeonState): puertas abiertas, cerrojos usados, atajos, cofres, salas
##   limpias y visitadas. Las llaves chicas solo sirven en este piso.
## - La brújula de Alma tintinea al entrar a una sala con un secreto (pared agrietada, muro falso o cofre escondido).

signal room_entered(room_id: String)
signal message(text: String)
signal sound(id: String, pitch: float)
signal keys_changed
## Oro de un cofre (Main lo suma como las monedas).
signal gold_found(amount: int)
signal compass_chime(room_id: String)

const SLIDE: float = 0.3
## Cuánto tiene que alejarse el jugador del hueco de la puerta antes de que baje la reja (px).
const GATE_CLEAR: float = 14.0
const TILES_PATH: String = "res://data/art/tiles.json"

var plan_path: String = "res://data/rooms/zona1/prueba.json"
var plan: FloorPlan
var floor_id: String = ""
var recipe: Dictionary = {}
var camera: GameCamera
var current: String = ""
var rooms: Dictionary = {} # id -> Room
var doors: Dictionary = {} # id -> Door
var chests: Dictionary = {} # "sala:n" -> Chest
var levers: Array[DungeonBits.Lever] = []
var _enemies: Dictionary = {} # Enemy -> sala donde apareció
var _alive: Dictionary = {} # sala -> enemigos vivos
var _gate_pending: String = ""
var _player: Node2D
var _t: float = 0.0
var _spawns: Dictionary = {}
var _exits: Dictionary = {}
var _decor: Array[StaticBody2D] = []
var _start_spawn: Vector2


func _ready() -> void:
	name = "DungeonFloor"
	y_sort_enabled = true
	plan = FloorPlan.load_floor(plan_path)
	floor_id = plan.id
	for e: String in plan.errors:
		push_error("%s: %s" % [plan_path, e])
	recipe = JSON.parse_string(FileAccess.get_file_as_string(plan.data["receta"]))
	var ambient := CanvasModulate.new()
	ambient.color = Room.ambient_color(recipe)
	add_child(ambient)
	var faces: Array = _wall_faces()
	for r: Dictionary in plan.rooms:
		_build_room(r)
	for d: Dictionary in plan.doors:
		_build_door(d, faces)
	for r: Dictionary in plan.rooms:
		_build_things(r)


# --- Lo mismo que Room ---

## La sala actual (o la de inicio, antes de empezar).
func bounds() -> Rect2:
	var r: Dictionary = plan.room(current if current != "" else str(plan.data.get("inicio", "")))
	return FloorPlan.px_rect(r) if not r.is_empty() else Rect2()


func player_spawn() -> Vector2:
	return _start_spawn


func spawns() -> Dictionary:
	return _spawns


func exits() -> Dictionary:
	return _exits


func vignette() -> Dictionary:
	return recipe.get("vineta", {})


func solid_decor() -> Array[StaticBody2D]:
	return _decor


func room_rect(room_id: String) -> Rect2:
	return FloorPlan.px_rect(plan.room(room_id))


# --- Armado ---

func _build_room(r: Dictionary) -> void:
	var room := Room.new()
	room.name = "Sala_" + str(r["id"])
	room.layout_text = r["texto"]
	room.recipe_data = recipe
	room.variant = r["variante"]
	room.own_ambient = false
	room.reserved_extra = _door_cells(r)
	room.position = FloorPlan.px_rect(r).position
	add_child(room)
	rooms[r["id"]] = room
	var sp: Dictionary = room.spawns()
	for letter: String in sp:
		if not _spawns.has(letter):
			_spawns[letter] = [] as Array[Vector2]
		for pos: Vector2 in sp[letter]:
			(_spawns[letter] as Array[Vector2]).append(pos + room.position)
	for k: String in room.exits():
		_exits[k] = (room.exits()[k] as Vector2) + room.position
	_decor.append_array(room.solid_decor())
	if r["id"] == str(plan.data.get("inicio", "")):
		_start_spawn = room.player_spawn() + room.position


## Celdas (locales) del hueco de cada puerta y las dos de adelante, para que la decoración no las tape.
func _door_cells(r: Dictionary) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var rect: Rect2i = r["rect"]
	for d: Dictionary in plan.doors_of(r["id"]):
		var inward: Vector2i = -(FloorPlan.SIDES[FloorPlan.side_from(d, r["id"])] as Vector2i)
		var g: Rect2i = d["gap"]
		for y: int in range(g.position.y, g.end.y):
			for x: int in range(g.position.x, g.end.x):
				var c := Vector2i(x, y)
				if rect.has_point(c):
					for k: int in 3:
						out.append(c + inward * k - rect.position)
	return out


## Las tres caras de la pared de la receta (para que el muro falso y la pared agrietada se vean como la pared).
func _wall_faces() -> Array:
	var atlas: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(TILES_PATH))
	var cfg: Dictionary = recipe["pared"]
	var entry: Dictionary = atlas[cfg["recorte"]]
	var tex: Texture2D = load(entry["png"])
	var out: Array = []
	for row: Array in cfg["cara"]:
		var p: Array = entry["piezas"][row[0]]
		out.append([tex, Rect2(p[0], p[1], p[2], p[3])])
	return out


func _build_door(d: Dictionary, faces: Array) -> void:
	var door := Door.new()
	# La reja de combate arranca levantada: baja al entrar.
	door.setup(d, d["tipo"] == "reja_combate" or DungeonState.is_open(floor_id, d["id"]))
	door.wall_faces = faces
	door.wall_top = Color(recipe["pared"]["tope"])
	door.wall_edge = Color(recipe["pared"]["borde"])
	door.use_requested.connect(_on_door_use)
	add_child(door)
	doors[d["id"]] = door


func _build_things(r: Dictionary) -> void:
	var cfg: Dictionary = r["cfg"]
	var list: Array = cfg.get("cofres", [])
	var spots: Array[Vector2i] = FloorPlan.letters(r, "C")
	for i: int in mini(list.size(), spots.size()):
		if str(list[i].get("aparece", "")) == "limpia" and not DungeonState.is_cleared(floor_id, r["id"]):
			continue
		_make_chest(r["id"], i, false)
	var lspots: Array[Vector2i] = FloorPlan.letters(r, "L")
	if cfg.has("palanca") and not lspots.is_empty():
		var lever := DungeonBits.Lever.new()
		lever.name = "Lever_" + str(r["id"])
		lever.color_id = cfg["palanca"]
		lever.room_id = r["id"]
		lever.is_pulled = DungeonState.is_open(floor_id, "palanca:" + str(r["id"]))
		lever.position = (Vector2(lspots[0]) + Vector2(0.5, 0.75)) * FloorPlan.TILE
		lever.pulled.connect(_on_lever)
		add_child(lever)
		levers.append(lever)


func _make_chest(room_id: String, i: int, dropping: bool) -> Chest:
	var r: Dictionary = plan.room(room_id)
	var c: Dictionary = r["cfg"]["cofres"][i]
	var cid: String = "%s:%d" % [room_id, i]
	var spot: Vector2i = FloorPlan.letters(r, "C")[i]
	var chest := Chest.new()
	chest.name = "Chest_%s_%d" % [room_id, i]
	chest.drop = dropping
	chest.is_open = DungeonState.chest_opened(floor_id, cid)
	chest.shiny = c["contenido"] == "llave_grande"
	match str(c["contenido"]):
		"llave":
			chest.prize_icon = DungeonBits.key_texture(false)
		"llave_grande":
			chest.prize_icon = DungeonBits.key_texture(true)
		_:
			chest.prize_icon = UiKit.COIN_TEX
	chest.position = (Vector2(spot) + Vector2(0.5, 0.75)) * FloorPlan.TILE
	chest.opened.connect(_on_chest.bind(cid, c))
	add_child(chest)
	chests[cid] = chest
	return chest


# --- Juego ---

## Main lo llama con el jugador y la cámara ya puestos.
func start(player: Node2D, cam: GameCamera) -> void:
	_player = player
	camera = cam
	var r: Dictionary = plan.room_at(player.global_position)
	_enter(r["id"] if not r.is_empty() else str(plan.data.get("inicio", "")), false)


## Main avisa de cada enemigo que pone: se anota en su sala y solo se mueve si es la actual.
func register_enemy(e: Enemy) -> void:
	var r: Dictionary = plan.room_at(e.global_position)
	var rid: String = r.get("id", "")
	_enemies[e] = rid
	_alive[rid] = int(_alive.get(rid, 0)) + 1
	e.defeated.connect(_on_enemy_down.bind(e))
	_set_active(e, rid == current)
	if rid == current:
		_arm_gate(rid)


func alive_in(room_id: String) -> int:
	return int(_alive.get(room_id, 0))


func _physics_process(delta: float) -> void:
	if _player == null or not is_instance_valid(_player):
		return
	var r: Dictionary = plan.room_at(_player.global_position)
	if not r.is_empty() and r["id"] != current:
		_enter(r["id"], true)
	if _gate_pending != "":
		if _gate_pending != current:
			_gate_pending = ""
		elif not _in_gap(_player.global_position):
			_close_gates(_gate_pending)
	_t += delta
	if _t >= 0.25:
		_t = 0.0
		_refresh_active()


func _enter(room_id: String, slide: bool) -> void:
	current = room_id
	DungeonState.visit(floor_id, room_id)
	if camera:
		if slide:
			camera.slide_to(room_rect(room_id), SLIDE)
		else:
			camera.area = room_rect(room_id)
			camera.snap()
	_refresh_active()
	_arm_gate(room_id)
	if DungeonState.has_compass() and has_secret(room_id):
		compass_chime.emit(room_id)
		sound.emit("coin", 1.8)
	room_entered.emit(room_id)


## Si la sala tiene enemigos, nunca se limpió y tiene rejas de combate, las rejas bajan cuando el jugador sale del hueco.
func _arm_gate(room_id: String) -> void:
	if alive_in(room_id) <= 0 or DungeonState.is_cleared(floor_id, room_id):
		return
	for d: Dictionary in plan.doors_of(room_id):
		if d["tipo"] == "reja_combate" and (doors[d["id"]] as Door).is_open:
			_gate_pending = room_id
			return


func _in_gap(pos: Vector2) -> bool:
	for d: Dictionary in plan.doors:
		if FloorPlan.gap_px(d).grow(GATE_CLEAR).has_point(pos):
			return true
	return false


func _close_gates(room_id: String) -> void:
	_gate_pending = ""
	for d: Dictionary in plan.doors_of(room_id):
		if d["tipo"] == "reja_combate":
			(doors[d["id"]] as Door).close()
	sound.emit("anvil", 0.7)


func _set_active(e: Node, on: bool) -> void:
	e.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED


## Solo se mueven los enemigos que están en la sala actual.
func _refresh_active() -> void:
	for e: Variant in _enemies.keys():
		if not is_instance_valid(e):
			_enemies.erase(e)
			continue
		var r: Dictionary = plan.room_at((e as Node2D).global_position)
		_set_active(e, r.get("id", "") == current)


func _on_enemy_down(e: Enemy) -> void:
	var rid: String = _enemies.get(e, "")
	_enemies.erase(e)
	_alive[rid] = maxi(0, alive_in(rid) - 1)
	if alive_in(rid) == 0:
		_room_clear(rid)


func _room_clear(room_id: String) -> void:
	var first: bool = not DungeonState.is_cleared(floor_id, room_id)
	DungeonState.set_cleared(floor_id, room_id)
	if _gate_pending == room_id:
		_gate_pending = ""
	var raised: bool = false
	for d: Dictionary in plan.doors_of(room_id):
		var door: Door = doors[d["id"]]
		if d["tipo"] == "reja_combate" and not door.is_open:
			door.open()
			raised = true
	if raised:
		sound.emit("door", 0.8)
	if first:
		var list: Array = plan.room(room_id)["cfg"].get("cofres", [])
		for i: int in list.size():
			if str(list[i].get("aparece", "")) == "limpia" and not chests.has("%s:%d" % [room_id, i]):
				_make_chest(room_id, i, true)
		message.emit(tr("ROOM_CLEAR"))


func _on_door_use(door: Door) -> void:
	match door.tipo:
		"cerrojo":
			if DungeonState.use_key(floor_id):
				_open_door(door)
				keys_changed.emit()
			else:
				message.emit(tr("DUNGEON_NEED_KEY"))
				sound.emit("talk", 0.8)
		"grande":
			if DungeonState.has_big_key(floor_id):
				_open_door(door)
			else:
				message.emit(tr("DUNGEON_NEED_BIG_KEY"))
				sound.emit("talk", 0.8)
		"un_lado":
			_open_door(door)
			message.emit(tr("DUNGEON_SHORTCUT"))


func _open_door(door: Door) -> void:
	door.open()
	if door.tipo != "reja_combate":
		DungeonState.set_open(floor_id, door.info["id"])
	sound.emit("door", 1.0)


func _on_lever(lever: DungeonBits.Lever) -> void:
	DungeonState.set_open(floor_id, "palanca:" + lever.room_id)
	sound.emit("anvil", 1.3)
	for d: Dictionary in plan.doors:
		if d["tipo"] == "reja_puzzle" and str(d["cfg"].get("gema", "azul")) == lever.color_id:
			_open_door(doors[d["id"]])
	message.emit(tr("DUNGEON_LEVER"))


func _on_chest(cid: String, c: Dictionary) -> void:
	DungeonState.open_chest(floor_id, cid)
	sound.emit("levelup", 1.0)
	match str(c["contenido"]):
		"llave":
			DungeonState.add_key(floor_id)
			message.emit(tr("DUNGEON_GOT_KEY"))
			keys_changed.emit()
		"llave_grande":
			DungeonState.give_big_key(floor_id)
			message.emit(tr("DUNGEON_GOT_BIG_KEY"))
			keys_changed.emit()
		"oro":
			gold_found.emit(int(c.get("cantidad", 10)))


## Disparador de prueba (menú): abre todas las puertas cerradas de la sala actual, de cualquier tipo.
func debug_open_room() -> int:
	var n: int = 0
	for d: Dictionary in plan.doors_of(current):
		var door: Door = doors[d["id"]]
		if not door.is_open:
			_open_door(door)
			n += 1
	if _gate_pending == current:
		_gate_pending = ""
	return n


## Si la sala tiene un secreto sin descubrir: etiqueta "secreto", una pared agrietada o un muro falso cerrados, o un
## cofre escondido sin abrir.
func has_secret(room_id: String) -> bool:
	var r: Dictionary = plan.room(room_id)
	if r.is_empty():
		return false
	if (r["etiquetas"] as Array).has("secreto"):
		return true
	for d: Dictionary in plan.doors_of(room_id):
		if d["tipo"] in ["agrietada", "muro_falso"] and not (doors[d["id"]] as Door).is_open:
			return true
	var list: Array = r["cfg"].get("cofres", [])
	for i: int in list.size():
		if bool(list[i].get("oculto", false)) and not DungeonState.chest_opened(floor_id, "%s:%d" % [room_id, i]):
			return true
	return false


# --- Mapa ---

## Lo que dibuja el mapa: salas (visitadas o no), puertas, cofres y las marcas de la brújula. Las posiciones van en
## celdas (con decimales para los cofres).
func map_info() -> Dictionary:
	var out_rooms: Array = []
	for r: Dictionary in plan.rooms:
		out_rooms.append({"id": r["id"], "celda": r["celda"], "tam": r["tam"], "visitada": DungeonState.visited(floor_id, r["id"]), "actual": r["id"] == current, "etiquetas": r["etiquetas"]})
	var out_doors: Array = []
	for d: Dictionary in plan.doors:
		var door: Door = doors[d["id"]]
		var seen: bool = DungeonState.visited(floor_id, d["a"]) or DungeonState.visited(floor_id, d["b"])
		# Los muros falsos y las paredes agrietadas no se ven en el mapa hasta abrirlos.
		if d["tipo"] in ["agrietada", "muro_falso"] and not door.is_open:
			seen = false
		out_doors.append({"id": d["id"], "eje": d["eje"], "celda": d["celda"], "tipo": d["tipo"], "abierta": door.is_open, "vista": seen})
	var out_chests: Array = []
	var marks: Array = []
	for r: Dictionary in plan.rooms:
		var list: Array = r["cfg"].get("cofres", [])
		var spots: Array[Vector2i] = FloorPlan.letters(r, "C")
		for i: int in mini(list.size(), spots.size()):
			var cid: String = "%s:%d" % [r["id"], i]
			var at: Vector2 = (Vector2(spots[i]) + Vector2(0.5, 0.5)) / Vector2(FloorPlan.CELL)
			var opened: bool = DungeonState.chest_opened(floor_id, cid)
			if opened:
				out_chests.append({"celda": at, "contenido": list[i]["contenido"]})
			elif DungeonState.has_compass():
				marks.append({"celda": at, "tipo": "llave_grande" if list[i]["contenido"] == "llave_grande" else "cofre"})
		if DungeonState.has_compass() and (r["etiquetas"] as Array).has("elite"):
			marks.append({"celda": Vector2(r["celda"]) + Vector2(r["tam"]) / 2.0, "tipo": "elite"})
	var size := Vector2i.ZERO
	for r: Dictionary in plan.rooms:
		size = size.max((r["celda"] as Vector2i) + (r["tam"] as Vector2i))
	return {"salas": out_rooms, "puertas": out_doors, "cofres": out_chests, "brujula": marks, "tam": size, "jugador": _player.global_position / (Vector2(FloorPlan.CELL) * FloorPlan.TILE) if _player and is_instance_valid(_player) else Vector2(-1, -1)}
