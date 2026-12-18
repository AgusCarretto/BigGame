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
## Lo que trae un cofre común además del oro: {"pocion": bool, "pergamino": bool, "material": id o ""} (va a la bolsa).
signal loot_found(loot: Dictionary)
## Una pieza de equipo única (el cofre del élite): Main la suma a lo que tenés, fuera de la bolsa.
signal item_found(id: String)
## R3.1: cofres de élite y del jefe: "material" (material de élite), "corazon" (fragmento) o "tier" (la espada sube).
signal reward_found(kind: String, id: String)
signal compass_chime(room_id: String)
## Una oleada nueva: Main pone el enemigo (con la letra del plano) y lo anota con register_enemy.
signal spawn_requested(letter: String, pos: Vector2)
## Una explosión (barril): Main sacude la cámara y lastima al jugador si está cerca.
signal exploded(pos: Vector2, kind: String)
## Un cofre grande con un objeto de la zona ("bombas": la bolsa de bombas; "bolsa_grande": más lugar). M5.2.
signal special_found(id: String)
## La fuente del descanso: Main cura toda la vida.
signal fountain_used
## Se tocó el altar de bendiciones (Main abre la pantalla de elegir).
signal altar_touched(a: Altar)
## Cambiar la música (el easter egg del eco pide la caja de música).
signal music_requested(id: String)
## M5.3: se rompió una vasija: el botín chico que suelta ({oro, bombas, pocion}).
signal pot_broken(pos: Vector2, loot: Dictionary)
## M5.3: la Encapuchada levantó la mano (Main lo anota para la historia).
signal hooded_seen(room_id: String)
## M5.3: se tocó el pozo de los deseos.
signal well_used(w: WishingWell)
## M5.4a: se leyó algo del piso 5 (la nota de Simón o la piedra de la firma).
signal read_requested(kind: String)
## R3.8c: se leyó una inscripción o una nota de la mazmorra (data/lecturas.json).
signal lore_read(entry: Dictionary)

const SLIDE: float = 0.3
const PUZZLES_PATH: String = "res://data/puzzles.json"
## Cuánto tiene que alejarse el jugador del hueco de la puerta antes de que baje la reja (px).
const GATE_CLEAR: float = 14.0
const WALL_DOORS: Array[String] = ["muro_falso", "agrietada"]
const OSARIO_TEX: Texture2D = preload("res://assets/propio/osario.png")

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
const HEART_ICON: Texture2D = preload("res://assets/propio/icono_fragmento_corazon.png")
var _gate_pending: String = ""
## R3.0: enemigos recién anotados; su lugar se revisa en el próximo cuadro de física (ya con todo lo sólido puesto).
var _to_check: Array[Enemy] = []
## R3.0: grilla de caminos por sala, armada a pedido: sala -> [AStarGrid2D, momento].
var _grids: Dictionary = {}
var _player: Node2D
var _t: float = 0.0
var _spawns: Dictionary = {}
var _exits: Dictionary = {}
var _decor: Array[StaticBody2D] = []
var _start_spawn: Vector2
## Puzzles de cada sala (RoomPuzzle) y sus valores (data/puzzles.json).
var puzzles: Dictionary = {}
var eco: EcoEgg
var values: Dictionary = {}
## Oleadas que ya salieron por sala (la primera son las letras del plano).
var _waves: Dictionary = {}
var _wave_pending: Dictionary = {}
## Puertas que tienen que cerrarse cuando el jugador salga del hueco.
var _close_pending: Array[Door] = []
## M5.1, sala del apagón ("apagon" en la sala): los hongos se apagan y vuelven mientras hay pelea.
var _blackout_t: float = 0.0
var _blackout_on: bool = false
var _blackout_k: float = 1.0
var _brng := RandomNumberGenerator.new()
## M5.3: las vasijas del piso.
var pots: Array[Pot] = []
## M5.3: la Encapuchada (si sigue en el piso).
var hooded: Array[HoodedFigure] = []
var _ambush_closed: Dictionary = {} # sala -> rejas de puzzle que bajó la Encapuchada
## M5.4b: la Sala del Rey (trono, tumbas y sello), si el piso la tiene.
var king_hall: KingHall


func _ready() -> void:
	name = "DungeonFloor"
	y_sort_enabled = true
	plan = FloorPlan.load_floor(plan_path)
	floor_id = plan.id
	for e: String in plan.errors:
		push_error("%s: %s" % [plan_path, e])
	# R3.4a: con la luz 2D, la receta trae su ambiente y sus antorchas propios ("luz2d").
	recipe = Lighting.recipe(JSON.parse_string(FileAccess.get_file_as_string(plan.data["receta"])))
	values = JSON.parse_string(FileAccess.get_file_as_string(PUZZLES_PATH))
	var ambient := CanvasModulate.new()
	ambient.color = Room.ambient_color(recipe)
	add_child(ambient)
	for r: Dictionary in plan.rooms:
		_build_room(r)
	for d: Dictionary in plan.doors:
		_build_door(d)
	for r: Dictionary in plan.rooms:
		_build_things(r)
		_build_puzzle(r)
		_build_fountain(r)
		_build_altar(r)
		_build_eco(r)
		_build_pots(r)
		_build_hooded(r)
		_build_well(r)
		_build_reading(r)
		_build_lore(r)
		_build_mosaic(r)
		_build_carpet(r)
		_build_king_hall(r)
		_build_niches(r)
		_build_window(r)
		# M5.1: en la gruta la pista de un muro falso es el polvo que cae de la grieta.
		var dust: String = str((r["cfg"].get("pista", {}) as Dictionary).get("polvo", ""))
		if dust != "":
			_dust_hint(r, dust)
		_wall_decoys(r)
	if light_2d():
		Lighting.dress(self)


## R3.4a: si este piso usa la luz 2D (normales, ambiente oscuro y solo las luces de la sala que se ve).
func light_2d() -> bool:
	return bool(recipe.get("_luz2d", false))


## Solo las luces de las salas que se ven: la actual y, mientras la cámara se desliza, la que queda atrás.
func _show_room_lights(rooms_seen: Array[String]) -> void:
	var areas: Array[Rect2] = []
	var seen: Array[Node] = []
	for id: String in rooms_seen:
		if id != "":
			areas.append(room_rect(id))
			seen.append(rooms[id])
	var all: Array[Node] = []
	all.assign(rooms.values())
	Lighting.show_lights_in(self, all, seen, areas)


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


## R3.0: lo que puede mostrar la cámara en la sala. En la del trono sube THRONE_ROOM_TOP px sobre la pared: arriba de
## todo queda la franja del HUD y la barra del jefe, y el trono se ve entero debajo.
## R3.11b: además, el margen de los botones táctiles a la derecha y abajo (data/combat.json → feel →
## camera_button_margin), para que lo que está contra la pared este o la sur no quede debajo de ellos cuando el jugador
## va hacia allá.
func camera_rect(room_id: String) -> Rect2:
	return camera_area(plan.room(room_id), button_margin())


static func button_margin() -> Vector2:
	var m: Array = CombatData.player()["feel"]["camera_button_margin"]
	return Vector2(float(m[0]), float(m[1]))


## Lo mismo, sin un piso armado (para tests/buttons_clear_test.gd): la sala r de FloorPlan y el margen (derecha, abajo).
static func camera_area(r: Dictionary, margin: Vector2) -> Rect2:
	var top: float = THRONE_ROOM_TOP if (r.get("cfg", {}) as Dictionary).has("trono") else 0.0
	return FloorPlan.px_rect(r).grow_individual(0, top, margin.x, margin.y)


const THRONE_ROOM_TOP: float = 72.0


# --- Armado ---

func _build_room(r: Dictionary) -> void:
	var room := Room.new()
	room.name = "Sala_" + str(r["id"])
	room.layout_text = r["texto"]
	room.recipe_data = recipe
	room.variant = r["variante"]
	room.own_ambient = false
	room.reserved_extra = _door_cells(r) + RoomPuzzle.reserved_cells(r) + _eco_cells(r)
	room.position = FloorPlan.px_rect(r).position
	room.rails = r["cfg"].get("rieles", [])
	room.sealed = _sealed_cells(r)
	room.lore_columns = _lore_columns(str(r["id"]))
	add_child(room)
	rooms[r["id"]] = room
	# Pista de un muro falso: la llama de la antorcha más cercana se inclina hacia él.
	var hint: String = str((r["cfg"].get("pista", {}) as Dictionary).get("llama", ""))
	if hint != "":
		room.lean_torch(-1 if hint == "oeste" else 1)
	# M5.1: sala en penumbra (luz fija más baja).
	if r["cfg"].has("penumbra"):
		room.set_light_level(float(r["cfg"]["penumbra"]))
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


## R3.8b: las celdas del piso de la sala (en tiles del piso) pegadas al hueco de cada puerta, incluidas las paredes
## secretas: ahí no entra un bloque empujado (RoomPuzzle.door_front).
static func door_front_cells(fp: FloorPlan, r: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	var rect: Rect2i = r["rect"]
	for d: Dictionary in fp.doors_of(r["id"]):
		var g: Rect2i = d["gap"]
		var inward: Vector2i = -(FloorPlan.SIDES[FloorPlan.side_from(d, r["id"])] as Vector2i)
		for y: int in range(g.position.y, g.end.y):
			for x: int in range(g.position.x, g.end.x):
				var c: Vector2i = Vector2i(x, y) + inward
				if rect.has_point(c) and not g.has_point(c):
					out[c] = true
	return out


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


func _build_door(d: Dictionary) -> void:
	var door := Door.new()
	# La reja de combate arranca levantada: baja al entrar.
	door.setup(d, d["tipo"] == "reja_combate" or DungeonState.is_open(floor_id, d["id"]))
	door.use_requested.connect(_on_door_use)
	door.struck.connect(_on_door_struck)
	if d["tipo"] in WALL_DOORS:
		door.opened.connect(_on_wall_opened.bind(d))
	add_child(door)
	doors[d["id"]] = door
	_door_emblem(door, d)


## M5.4a: en el piso 5 ("emblema_puertas" en la receta), el emblema de los Diez arriba del arco de cada puerta de arriba
## y abajo, con un brillo dorado (la grande ya trae el suyo; las paredes secretas tienen que parecer pared).
func _door_emblem(door: Door, d: Dictionary) -> void:
	var cfg: Dictionary = recipe.get("emblema_puertas", {})
	if cfg.is_empty() or d["eje"] != "N" or d["tipo"] in ["grande", "muro_falso", "agrietada", "bloqueada"]:
		return
	var region: Array = cfg.get("region", [32, 32, 16, 16])
	var at := Vector2(cfg.get("pos", [24, 34])[0], cfg.get("pos", [24, 34])[1])
	var half := Vector2(float(region[2]), float(region[3])) / 2.0
	var glow := Sprite2D.new()
	glow.name = "EmblemGlow"
	glow.texture = FirePiece._glow()
	glow.modulate = Color(cfg.get("brillo", "#ffc860"), float(cfg.get("alfa", 0.35)))
	glow.scale = Vector2.ONE * float(cfg.get("escala", 0.35))
	glow.position = at + half
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow.material = add
	door.add_child(glow)
	# El brillo respira despacio (biblia §3.8: las luces respiran; nada parpadea fuerte).
	var a: float = glow.modulate.a
	var tw := glow.create_tween().set_loops()
	tw.tween_property(glow, "modulate:a", a * 0.55, 1.8).set_trans(Tween.TRANS_SINE)
	tw.tween_property(glow, "modulate:a", a, 1.8).set_trans(Tween.TRANS_SINE)
	var s := Sprite2D.new()
	s.name = "Emblem"
	s.texture = ReadingSpot.TEX
	s.region_enabled = true
	s.region_rect = Rect2(region[0], region[1], region[2], region[3])
	s.centered = false
	s.position = at
	door.add_child(s)


func _build_things(r: Dictionary) -> void:
	var cfg: Dictionary = r["cfg"]
	var list: Array = cfg.get("cofres", [])
	var spots: Array[Vector2i] = FloorPlan.letters(r, "C")
	for i: int in mini(list.size(), spots.size()):
		var when: String = str(list[i].get("aparece", ""))
		if when == "limpia" and not DungeonState.is_cleared(floor_id, r["id"]):
			continue
		if when == "resuelta" and not DungeonState.is_open(floor_id, "resuelta:" + str(r["id"])):
			continue
		_make_chest(r["id"], i, false)


## M5.3: vasijas. Las de la letra v del plano y, en las salas sin puzzle de piezas (placas, bloques, barriles, luz,
## pozos, nidos), unas pocas sorteadas contra la pared ("vasija" → "por_sala" en data/economia.json). El sorteo es por
## bajada: cada vez están en otro lado. Rotas, quedan rotas hasta la próxima bajada.
const POT_FREE_LETTERS: String = "QqKHNZYGVUo"

func _build_pots(r: Dictionary) -> void:
	var cfg: Dictionary = Progress.econ().get("vasija", {})
	var cells: Array[Vector2i] = FloorPlan.letters(r, "v")
	var rid: String = str(r["id"])
	var text: PackedStringArray = r["texto"]
	var puzzle: bool = false
	for line: String in text:
		for ch: String in POT_FREE_LETTERS:
			puzzle = puzzle or line.contains(ch)
	var range_: Array = r["cfg"].get("vasijas", cfg.get("por_sala", [0, 0]))
	if not puzzle and not (r.get("etiquetas", []) as Array).has("elite"):
		var rng := Incursion.rng(floor_id, "vasijas:" + rid) if Incursion.active() else RandomNumberGenerator.new()
		if not Incursion.active():
			rng.seed = hash([floor_id, rid])
		var room: Room = rooms[rid]
		var rect: Rect2i = r["rect"]
		for c: Vector2i in room.free_wall_cells(rng, rng.randi_range(int(range_[0]), int(range_[1]))):
			cells.append(c + rect.position)
	for t: Vector2i in cells:
		var pot := Pot.new()
		pot.tile = t
		pot.key = "vasija:%s:%d,%d" % [rid, t.x, t.y]
		pot.broken = Incursion.chest_taken(floor_id, pot.key)
		pot.position = Vector2(t * 32) + Vector2(16, 16)
		pot.broke.connect(_on_pot)
		add_child(pot)
		pots.append(pot)


## Botín de una vasija rota: se sortea con la bajada (la misma vasija da lo mismo si se vuelve a armar el piso).
func _on_pot(pot: Pot) -> void:
	Incursion.take_chest(floor_id, pot.key)
	sound.emit("crumble", 1.6)
	var cfg: Dictionary = Progress.econ().get("vasija", {})
	var rng := Incursion.rng(floor_id, pot.key) if Incursion.active() else RandomNumberGenerator.new()
	var gold_r: Array = cfg.get("oro", [1, 3])
	var floor_n: int = int(plan.data.get("piso", 1))
	var gold: int = 0
	if rng.randf() < float(cfg.get("oro_prob", 0.6)):
		gold = roundi(rng.randi_range(int(gold_r[0]), int(gold_r[1])) * (1.0 + float(Progress.econ()["oro_extra_por_piso"]) * maxi(0, floor_n - 1)))
	var bomb: bool = rng.randf() < float(cfg.get("bomba_prob", 0.0)) and Progress.has_bombs()
	var potion: bool = rng.randf() < float(cfg.get("pocion_prob", 0.0))
	pot_broken.emit(pot.global_position, {"oro": gold, "bombas": 1 if bomb else 0, "pocion": potion})

## Fuente del descanso ($): cura una vez por entrada al piso (el piso se arma de nuevo cada vez que se entra).
func _build_fountain(r: Dictionary) -> void:
	for t: Vector2i in FloorPlan.letters(r, "$"):
		var f := DungeonBits.Fountain.new()
		f.name = "Fountain_" + str(r["id"])
		f.position = Vector2(t * FloorPlan.TILE) + Vector2(16, 30)
		f.used.connect(func(ff: DungeonBits.Fountain) -> void:
			ff.spend()
			sound.emit("potion", 0.9)
			message.emit(tr("DUNGEON_FOUNTAIN"))
			fountain_used.emit())
		add_child(f)


## M5.3, la Encapuchada (h): está mientras la sala no se limpió. Al levantar la mano bajan las rejas de combate y salen
## las oleadas de la sala ("oleadas" en el JSON del piso), desde los lugares 2 (los nichos).
func _build_hooded(r: Dictionary) -> void:
	var rid: String = str(r["id"])
	if DungeonState.is_cleared(floor_id, rid):
		return
	for t: Vector2i in FloorPlan.letters(r, "h"):
		var h := HoodedFigure.new()
		h.name = "Hooded_" + rid
		h.cfg = values.get("encapuchada", {})
		h.position = Vector2(t * FloorPlan.TILE) + Vector2(16, 28)
		h.triggered.connect(func(_h: HoodedFigure) -> void: _hooded_ambush(rid))
		add_child(h)
		hooded.append(h)


func _hooded_ambush(rid: String) -> void:
	hooded_seen.emit(rid)
	sound.emit("portal", 0.45)
	_close_gates(rid)
	# También baja las rejas de puzzle abiertas (la de la entrada): no hay por dónde salir.
	var closed: Array = []
	for d: Dictionary in plan.doors_of(rid):
		var door: Door = doors[d["id"]]
		if d["tipo"] == "reja_puzzle" and door.is_open:
			door.close()
			closed.append(door)
	_ambush_closed[rid] = closed
	if _waves_left(rid) > 0:
		_next_wave(rid)
	elif alive_in(rid) == 0:
		# Nada que pelear: la sala se da por limpia y las rejas suben (nunca deja trabado al jugador).
		_room_clear(rid)


## M5.3, el pozo de los deseos (d).
func _build_well(r: Dictionary) -> void:
	for t: Vector2i in FloorPlan.letters(r, "d"):
		var w := WishingWell.new()
		w.name = "Well_" + str(r["id"])
		w.position = Vector2(t * FloorPlan.TILE) + Vector2(16, 28)
		w.used.connect(func(ww: WishingWell) -> void: well_used.emit(ww))
		add_child(w)


## M5.4a, pulido: una alfombra roja con bordes de oro marca el eje de la sala ("alfombra": [columna, fila de arriba,
## fila de abajo], en tiles de la sala; dos tiles de ancho). Las puntas llevan flecos.
## Pulido M5.4a, ronda 2: el sol de los Diez embutido en el piso (camara.png, 96 x 96), centrado en "mosaico":
## [x, y] en tiles de la sala (acepta medios). Va debajo de la alfombra.
func _build_mosaic(r: Dictionary) -> void:
	var cfg: Array = r["cfg"].get("mosaico", [])
	if cfg.size() < 2:
		return
	var s := Sprite2D.new()
	s.name = "Mosaic_%s" % r["id"]
	s.texture = ReadingSpot.TEX
	s.region_enabled = true
	s.region_rect = Rect2(0, 128, 96, 96)
	s.position = FloorPlan.px_rect(r).position + Vector2(float(cfg[0]), float(cfg[1])) * FloorPlan.TILE
	s.z_index = -19
	add_child(s)


func _build_carpet(r: Dictionary) -> void:
	var cfg: Array = r["cfg"].get("alfombra", [])
	if cfg.size() < 3:
		return
	var origin: Vector2 = FloorPlan.px_rect(r).position
	var y0: int = int(cfg[1])
	var y1: int = int(cfg[2])
	for y: int in range(y0, y1 + 1):
		var s := Sprite2D.new()
		s.name = "Carpet_%s_%d" % [r["id"], y]
		s.texture = ReadingSpot.TEX
		s.region_enabled = true
		var end: bool = y == y0 or y == y1
		s.region_rect = Rect2(64 if end else 0, 64, 64, 32)
		s.flip_v = y == y1 and y != y0
		s.centered = false
		s.position = origin + Vector2(int(cfg[0]), y) * FloorPlan.TILE
		s.z_index = -19
		add_child(s)


## M5.4a: la mochila de Simón (m) y la piedra de la firma (f).
func _build_reading(r: Dictionary) -> void:
	for k: String in ["m", "f"]:
		for t: Vector2i in FloorPlan.letters(r, k):
			var spot := ReadingSpot.new()
			spot.kind = "nota" if k == "m" else "firma"
			spot.name = "Read_%s_%s" % [spot.kind, r["id"]]
			spot.position = Vector2(t * FloorPlan.TILE) + Vector2(16, 26)
			spot.read.connect(func(kind: String) -> void: read_requested.emit(kind))
			add_child(spot)


## R3.8c: las lecturas de este piso en esa sala (data/lecturas.json).
func _lore_of(room_id: String) -> Array:
	return Lore.of_floor(int(plan.data.get("piso", 0))).filter(func(e: Dictionary) -> bool: return str(e["sala"]) == room_id)


func _lore_columns(room_id: String) -> Array[int]:
	var out: Array[int] = []
	for e: Dictionary in _lore_of(room_id):
		out.append(int(e["x"]))
	# Ajuste de R3.8: la columna de la mochila del aventurero y la de su nota, libres de decoración.
	var x: int = int((plan.room(room_id).get("cfg", {}) as Dictionary).get("mochila", -1))
	if x >= 0:
		out.append_array([x, x + 1])
	return out


## Ajuste de R3.8: dónde queda la mochila del aventurero al vencer al Gusano ("mochila": columna en la sala del JSON
## del piso): {"mochila": su pie, en el piso pegado a la pared norte; "nota": la baldosa de pared de al lado (origen de
## LoreSpot)}. Vacío si la sala no tiene.
func pack_spot(room_id: String) -> Dictionary:
	if room_id == "" or plan.room(room_id).is_empty():
		return {}
	var r: Dictionary = plan.room(room_id)
	var x: int = int((r.get("cfg", {}) as Dictionary).get("mochila", -1))
	if x < 0:
		return {}
	var o: Vector2 = FloorPlan.px_rect(r).position
	var t: float = FloorPlan.TILE
	return {"mochila": o + Vector2(x * t + 12.0, 3.0 * t + 12.0), "nota": o + Vector2((x + 1) * t, 2.0 * t)}


## R3.8c: cada lectura va en la fila de abajo de la pared norte de su sala, en su columna; se lee desde el piso, con el
## botón de acción, nunca con la sala en pelea.
func _build_lore(r: Dictionary) -> void:
	var rid: String = str(r["id"])
	for e: Dictionary in _lore_of(rid):
		var spot := LoreSpot.new()
		spot.entry = e
		spot.position = FloorPlan.px_rect(r).position + Vector2(int(e["x"]) * FloorPlan.TILE, 2 * FloorPlan.TILE)
		spot.busy = func() -> bool: return alive_in(rid) > 0
		spot.read.connect(func(entry: Dictionary) -> void: lore_read.emit(entry))
		add_child(spot)


## M5.3: en las salas con "nichos", cada lugar de oleada pegado a la pared norte tiene su nicho de huesos encima (de ahí
## salen los esqueletos).
func _build_niches(r: Dictionary) -> void:
	if not bool(r["cfg"].get("nichos", false)):
		return
	var top: int = int(FloorPlan.px_rect(r).position.y) / FloorPlan.TILE
	for k: String in ["2", "3"]:
		for t: Vector2i in FloorPlan.letters(r, k):
			if posmod(t.y - top, FloorPlan.CELL.y) != 3:
				continue
			var s := Sprite2D.new()
			s.name = "Niche_%s_%d_%d" % [r["id"], t.x, t.y]
			s.texture = _osario_piece(Rect2(0, 0, 32, 64))
			s.centered = false
			s.position = Vector2(t.x * FloorPlan.TILE, (t.y - 2) * FloorPlan.TILE)
			s.z_index = -15
			add_child(s)


## M5.3: el rayo de luz de la sala entra por un vitral roto ("vitral": true en el puzzle): el vitral en la pared, arriba
## de la fuente (Y), y un haz pálido hasta el piso.
func _build_window(r: Dictionary) -> void:
	if not bool((r["cfg"].get("puzzle", {}) as Dictionary).get("vitral", false)):
		return
	for t: Vector2i in FloorPlan.letters(r, "Y"):
		var s := Sprite2D.new()
		s.name = "Window_%s" % r["id"]
		s.texture = _osario_piece(Rect2(32, 0, 32, 64))
		s.centered = false
		s.position = Vector2(t.x * FloorPlan.TILE, (t.y - 3) * FloorPlan.TILE)
		s.z_index = -15
		add_child(s)
		var beam := Polygon2D.new()
		beam.name = "Shaft"
		var x0: float = t.x * FloorPlan.TILE
		var y0: float = (t.y - 2) * FloorPlan.TILE + 8
		var y1: float = (t.y + 1) * FloorPlan.TILE
		beam.polygon = PackedVector2Array([Vector2(x0 + 9, y0), Vector2(x0 + 23, y0), Vector2(x0 + 30, y1), Vector2(x0 + 2, y1)])
		beam.vertex_colors = PackedColorArray([Color(1, 0.93, 0.75, 0.22), Color(1, 0.93, 0.75, 0.22), Color(1, 0.93, 0.75, 0.0), Color(1, 0.93, 0.75, 0.0)])
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		beam.material = mat
		beam.z_index = -14
		add_child(beam)


## M5.3: una pieza de assets/propio/osario.png.
func _osario_piece(region: Rect2) -> AtlasTexture:
	var a := AtlasTexture.new()
	a.atlas = OSARIO_TEX
	a.region = region
	return a


## Altar de bendiciones (&): uno por piso por incursión.
func _build_altar(r: Dictionary) -> void:
	for t: Vector2i in FloorPlan.letters(r, "&"):
		var a := Altar.new()
		a.name = "Altar_" + str(r["id"])
		a.position = Vector2(t * FloorPlan.TILE) + Vector2(16, 30)
		a.spent = Blessings.altar_used(floor_id) or not Incursion.active()
		a.used.connect(func(aa: Altar) -> void: altar_touched.emit(aa))
		add_child(a)


## Celdas que el eco necesita libres de decoración (el charco y los hongos, con aire alrededor).
func _eco_cells(r: Dictionary) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var cfg: Dictionary = r["cfg"].get("eco", {})
	for key: String in ["charco", "hongo"]:
		if not cfg.has(key):
			continue
		var c := Vector2i(int(cfg[key][0]), int(cfg[key][1]))
		for dy: int in range(-2, 3):
			for dx: int in range(-3, 4):
				out.append(c + Vector2i(dx, dy))
	return out


## Easter egg del eco ("eco" en la sala: charco, hongo y segundos quieto, en tiles de la sala).
func _build_eco(r: Dictionary) -> void:
	var cfg: Dictionary = r["cfg"].get("eco", {})
	if cfg.is_empty():
		return
	var origin: Vector2 = FloorPlan.px_rect(r).position
	var e := EcoEgg.new()
	e.name = "Eco_" + str(r["id"])
	e.room_rect = FloorPlan.px_rect(r)
	e.puddle = origin + Vector2(cfg["charco"][0], cfg["charco"][1]) * FloorPlan.TILE
	e.shroom = origin + Vector2(cfg["hongo"][0], cfg["hongo"][1]) * FloorPlan.TILE
	e.still_needed = float(cfg.get("quieto", 20.0))
	e.music_requested.connect(func(id: String) -> void: music_requested.emit(id))
	add_child(e)
	eco = e


## Emboscada (por ejemplo, al prender la segunda antorcha): humo en los lugares 2 y salen los enemigos.
func _ambush(room_id: String, letters: Array) -> void:
	var p: RoomPuzzle = puzzles[room_id]
	var pts: Array = p.wave_points.get("2", [])
	if pts.is_empty():
		pts = [room_rect(room_id).get_center()]
	var warn: float = float(values.get("oleadas", {}).get("humo", 1.2))
	for k: int in letters.size():
		DungeonFx.smoke(self, pts[k % pts.size()], warn)
	sound.emit("portal", 0.6)
	await get_tree().create_timer(warn, false).timeout
	if not is_inside_tree():
		return
	for k: int in letters.size():
		spawn_requested.emit(str(letters[k]), pts[k % pts.size()])


func _build_puzzle(r: Dictionary) -> void:
	var p := RoomPuzzle.new()
	p.room = r
	p.floor_id = floor_id
	p.values = values
	p.host = self
	p.enemies = enemies_in.bind(str(r["id"]))
	p.door_front = door_front_cells(plan, r)
	add_child(p)
	p.build()
	puzzles[r["id"]] = p
	levers.append_array(p.levers)
	p.color_changed.connect(set_color.bind(str(r["id"])))
	p.sound.connect(func(id: String, pitch: float) -> void: sound.emit(id, pitch))
	p.message.connect(func(text: String) -> void: message.emit(text))
	p.solved.connect(_on_solved)
	p.explode_at.connect(func(_b: ExplosiveBarrel, pos: Vector2) -> void: explode(pos))
	p.ambush.connect(func(letters: Array) -> void: _ambush(str(r["id"]), letters))
	# El nido: "n" es una baba sin botín (no se puede juntar oro con el nido).
	p.nest_spawn.connect(func(pos: Vector2) -> void: spawn_requested.emit("n", pos))
	p.unlock_requested.connect(func(g: InnerGate, i: int) -> void:
		if DungeonState.use_key(floor_id):
			g.set_open(true)
			DungeonState.set_open(floor_id, "reja:%s:%d" % [r["id"], i])
			sound.emit("door", 1.0)
			keys_changed.emit()
		else:
			message.emit(tr("DUNGEON_NEED_KEY"))
			sound.emit("talk", 0.8))
	p.apply_initial()


func _make_chest(room_id: String, i: int, dropping: bool) -> Chest:
	var r: Dictionary = plan.room(room_id)
	var c: Dictionary = r["cfg"]["cofres"][i]
	var cid: String = "%s:%d" % [room_id, i]
	var spot: Vector2i = FloorPlan.letters(r, "C")[i]
	var chest := Chest.new()
	chest.name = "Chest_%s_%d" % [room_id, i]
	chest.drop = dropping
	chest.is_open = chest_open(room_id, i)
	chest.shiny = c["contenido"] in ["llave_grande", "equipo", "material", "corazon", "tier", "llave", "bombas", "bolsa_grande"]
	if c["contenido"] in ["llave", "llave_grande"]:
		chest.hint_icon = DungeonBits.key_texture(c["contenido"] == "llave_grande")
	match str(c["contenido"]):
		"equipo", "tier":
			chest.prize_icon = load(str(Progress.item_def(str(c["objeto"])).get("icono", "")))
		"material":
			chest.prize_icon = load(str(Progress.prog()["materiales"][str(c["objeto"])]["icono"]))
		"corazon":
			chest.prize_icon = HEART_ICON
		"llave":
			chest.prize_icon = DungeonBits.key_texture(false)
		"llave_grande":
			chest.prize_icon = DungeonBits.key_texture(true)
		"bombas", "bolsa_grande":
			chest.prize_icon = ShopPanel._bomb_icon()
		_:
			chest.prize_icon = UiKit.COIN_TEX
	chest.position = (Vector2(spot) + Vector2(0.5, 0.75)) * FloorPlan.TILE
	chest.opened.connect(_on_chest.bind(cid, c))
	add_child(chest)
	# M5.4a, pulido: el cofre del otro lado del pozo tiene al lado el poste donde se va a enganchar el gancho (zona 2).
	if bool(c.get("gancho", false)):
		var post := Sprite2D.new()
		post.name = "HookPost_" + room_id
		post.texture = ReadingSpot.TEX
		post.region_enabled = true
		post.region_rect = Rect2(128, 64, 32, 64)
		post.centered = false
		post.position = chest.position + Vector2(-56, -58)
		add_child(post)
	chests[cid] = chest
	return chest


# --- Juego ---

## Main lo llama con el jugador y la cámara ya puestos.
func start(player: Node2D, cam: GameCamera) -> void:
	_player = player
	camera = cam
	if eco:
		eco.player = player
	for h: HoodedFigure in hooded:
		if is_instance_valid(h):
			h.player = player
	for p: RoomPuzzle in puzzles.values():
		p.player = player
		for b: PushBlock in p.blocks:
			b.player = player
	var r: Dictionary = plan.room_at(player.global_position)
	_enter(r["id"] if not r.is_empty() else str(plan.data.get("inicio", "")), false)


## Main avisa de cada enemigo que pone: se anota en su sala y solo se mueve si es la actual.
## Medio ancho de un enemigo común (px): hasta dónde se arrima a las paredes de los costados.
const ENEMY_SIDE: float = 13.0

func register_enemy(e: Enemy) -> void:
	var r: Dictionary = plan.room_at(e.global_position)
	var rid: String = r.get("id", "")
	_enemies[e] = rid
	_alive[rid] = int(_alive.get(rid, 0)) + 1
	if not r.is_empty():
		# R3.12a: el cuerpo entero queda adentro (los topes de pared tapan lo que se pasa del borde).
		var side: float = maxf(ENEMY_SIDE, float(feet_of(e)[0]) + 8.0)
		e.home_rect = inner_rect(rid).grow_individual(-side, 0.0, -side, -4.0)
		e.global_position = e.global_position.clamp(e.home_rect.position, e.home_rect.end)
		e.path_finder = path_between.bind(rid)
	e.reset_physics_interpolation()
	e.home_pos = e.global_position
	_to_check.append(e)
	e.defeated.connect(_on_enemy_down.bind(e))
	_set_active(e, rid == current)
	if rid == current:
		_arm_gate(rid)


func alive_in(room_id: String) -> int:
	return int(_alive.get(room_id, 0))


func _physics_process(delta: float) -> void:
	if not _to_check.is_empty():
		_check_spawns()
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
	if puzzles.has(current):
		(puzzles[current] as RoomPuzzle).update(delta)
	_update_blackout(delta)
	for door: Door in _close_pending.duplicate():
		if not FloorPlan.gap_px(door.info).grow(GATE_CLEAR).has_point(_player.global_position):
			_close_pending.erase(door)
			door.close()
			sound.emit("anvil", 0.9)
	_t += delta
	if _t >= 0.25:
		_t = 0.0
		_refresh_active()


func _enter(room_id: String, slide: bool) -> void:
	# R3.0: los de la sala que queda atrás vuelven a su lugar (estilo Zelda) con la vida que tenían.
	if current != "" and current != room_id:
		for e: Enemy in enemies_in(current):
			e.return_home()
	var before: String = current
	current = room_id
	if light_2d():
		_show_room_lights([before, room_id] as Array[String])
		if slide and before != room_id:
			get_tree().create_timer(SLIDE + 0.05).timeout.connect(func() -> void:
				if current == room_id:
					_show_room_lights([room_id] as Array[String]))
	DungeonState.visit(floor_id, room_id)
	if camera:
		camera.keep_below_hud = king_hall.throne_top() if king_hall and (plan.room(room_id).get("cfg", {}) as Dictionary).has("trono") else INF
		if slide:
			camera.slide_to(camera_rect(room_id), SLIDE)
		else:
			camera.area = camera_rect(room_id)
			camera.snap()
	_refresh_active()
	_arm_gate(room_id)
	if puzzles.has(room_id):
		(puzzles[room_id] as RoomPuzzle).on_enter()
	if DungeonState.has_compass() and has_secret(room_id):
		compass_chime.emit(room_id)
		sound.emit("coin", 1.8)
	elif key_waiting(room_id):
		# R2.2: la sala guarda una llave sin sacar: un tintineo al entrar (además del brillo del cofre y el mapa).
		sound.emit("coin", 1.4)
	room_entered.emit(room_id)


## Si el piso tiene llave grande (para el lugar de la llave grande en el HUD).
func has_big_key_chest() -> bool:
	for r: Dictionary in plan.rooms:
		for c: Dictionary in r["cfg"].get("cofres", []):
			if str(c["contenido"]) == "llave_grande":
				return true
	return false


## Si la sala tiene un cofre cerrado con una llave adentro.
func key_waiting(room_id: String) -> bool:
	var r: Dictionary = plan.room(room_id)
	var list: Array = r["cfg"].get("cofres", []) if not r.is_empty() else []
	for i: int in list.size():
		if str(list[i]["contenido"]) in ["llave", "llave_grande"] and not chest_open(room_id, i):
			return true
	return false


## Si la sala tiene enemigos, nunca se limpió y tiene rejas de combate, las rejas bajan cuando el jugador sale del hueco.
func _arm_gate(room_id: String) -> void:
	if alive_in(room_id) <= 0 or DungeonState.is_cleared(floor_id, room_id):
		return
	for d: Dictionary in plan.doors_of(room_id):
		if (d["tipo"] == "reja_combate" or _boss_door(room_id, d)) and (doors[d["id"]] as Door).is_open:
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
		if d["tipo"] == "reja_combate" or _boss_door(room_id, d):
			(doors[d["id"]] as Door).close()
	sound.emit("anvil", 0.7)


## M5.4b: la puerta grande de la sala del jefe se cierra detrás mientras dura la pelea (como una reja de combate).
func _boss_door(room_id: String, d: Dictionary) -> bool:
	return d["tipo"] == "grande" and (plan.room(room_id).get("etiquetas", []) as Array).has("jefe")


## M5.4b: la Sala del Rey ("trono" en el JSON del piso). Con la sala ya limpia, el sello queda roto.
func _build_king_hall(r: Dictionary) -> void:
	if not r["cfg"].has("trono"):
		return
	king_hall = KingHall.new()
	king_hall.setup(FloorPlan.px_rect(r), r["cfg"])
	if rooms.has(str(r["id"])):
		king_hall.set_meta("luz_sala", rooms[str(r["id"])]) # R3.4a: su luz es de esa sala
	add_child(king_hall)
	if DungeonState.is_cleared(floor_id, str(r["id"])):
		king_hall.set_broken()


func _set_active(e: Node, on: bool) -> void:
	e.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED


## Solo se mueven los enemigos que están en la sala actual.
func _refresh_active() -> void:
	for e: Variant in _enemies.keys():
		if not is_instance_valid(e):
			_enemies.erase(e)
			continue
		# R3.0: cuenta la sala donde apareció, no dónde está (nunca sale de ella).
		_set_active(e, _enemies[e] == current)


# --- R3.0: cada enemigo en su sala ---

## Donde puede andar un enemigo de la sala: el rectángulo sin las paredes (3 filas arriba, 1 tile a los costados y abajo).
func inner_rect(room_id: String) -> Rect2:
	var r: Rect2 = room_rect(room_id)
	var t: float = FloorPlan.TILE
	return Rect2(r.position + Vector2(t, t * 3.0), r.size - Vector2(t * 2.0, t * 4.0))


## Radio del pie de un enemigo (su forma Feet) y dónde está ese pie.
static func feet_of(e: Enemy) -> Array:
	var feet: CollisionShape2D = e.get_node_or_null("Feet")
	if feet and feet.shape is CircleShape2D:
		return [(feet.shape as CircleShape2D).radius, feet.position]
	return [7.0, Vector2.ZERO]


## Si un círculo en ese lugar no toca nada sólido (paredes, muebles, vasijas, bloques, rocas, rejas).
func is_free(at: Vector2, radius: float, exclude: Array[RID] = []) -> bool:
	var q := PhysicsShapeQueryParameters2D.new()
	var c := CircleShape2D.new()
	c.radius = radius
	q.shape = c
	q.transform = Transform2D(0.0, at)
	q.collision_mask = Room.WALL_LAYER
	q.exclude = exclude
	return get_world_2d().direct_space_state.intersect_shape(q, 1).is_empty()


## El lugar libre más cercano a `at` dentro de la sala, con `radius` de aire. Si no hay ninguno, `at`.
func free_point(room_id: String, at: Vector2, radius: float, offset: Vector2 = Vector2.ZERO, exclude: Array[RID] = []) -> Vector2:
	var area: Rect2 = inner_rect(room_id)
	var start: Vector2 = at.clamp(area.position, area.end)
	if is_free(start + offset, radius, exclude):
		return start
	var reach: float = float(Enemy.room_cfg().get("busqueda", 160))
	var step: float = 4.0
	var ring: float = step
	while ring <= reach:
		var n: int = maxi(8, int(TAU * ring / step))
		var best: Vector2 = Vector2.INF
		for i: int in n:
			var p: Vector2 = start + Vector2.from_angle(TAU * i / n) * ring
			if not area.has_point(p) or not is_free(p + offset, radius, exclude):
				continue
			if best == Vector2.INF or p.distance_squared_to(at) < best.distance_squared_to(at):
				best = p
		if best != Vector2.INF:
			return best
		ring += step
	return start


## Revisa el lugar de cada enemigo nuevo: si está en algo sólido o pegado, lo pasa al lugar libre más cercano.
func _check_spawns() -> void:
	var margin: float = float(Enemy.room_cfg().get("margen", 4))
	for e: Enemy in _to_check:
		if not is_instance_valid(e) or e.is_dead() or not _enemies.has(e):
			continue
		var f: Array = feet_of(e)
		var ex: Array[RID] = [e.get_rid()]
		var p: Vector2 = free_point(_enemies[e], e.global_position, float(f[0]) + margin, f[1], ex)
		if p != e.global_position:
			e.global_position = p
			e.reset_physics_interpolation()
		e.home_pos = p
	_to_check.clear()


## Camino por la sala entre dos puntos (centros de celdas de medio tile), para el enemigo trabado. Vacío si no hay.
func path_between(from: Vector2, to: Vector2, room_id: String) -> PackedVector2Array:
	var grid: AStarGrid2D = _grid(room_id)
	var area: Rect2 = inner_rect(room_id)
	var a := Vector2i(((from - area.position) / GRID_CELL).floor())
	var b := Vector2i(((to.clamp(area.position, area.end) - area.position) / GRID_CELL).floor())
	if not grid.is_in_boundsv(a) or not grid.is_in_boundsv(b):
		return PackedVector2Array()
	var was_solid: bool = grid.is_point_solid(a)
	grid.set_point_solid(a, false)
	var path: PackedVector2Array = grid.get_point_path(a, b, true)
	grid.set_point_solid(a, was_solid)
	if path.size() > 0:
		path.remove_at(0)
	return path


const GRID_CELL: float = 16.0

func _grid(room_id: String) -> AStarGrid2D:
	var now: float = Time.get_ticks_msec() / 1000.0
	var hit: Array = _grids.get(room_id, [])
	if not hit.is_empty() and now - float(hit[1]) < 1.0:
		return hit[0]
	var area: Rect2 = inner_rect(room_id)
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(0, 0, int(ceil(area.size.x / GRID_CELL)), int(ceil(area.size.y / GRID_CELL)))
	grid.cell_size = Vector2(GRID_CELL, GRID_CELL)
	grid.offset = area.position + Vector2(GRID_CELL, GRID_CELL) * 0.5
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for x: int in grid.region.size.x:
		for y: int in grid.region.size.y:
			var c := Vector2i(x, y)
			grid.set_point_solid(c, not is_free(grid.get_point_position(c), 7.0))
	_grids[room_id] = [grid, now]
	return grid


func _on_enemy_down(e: Enemy) -> void:
	var rid: String = _enemies.get(e, "")
	_enemies.erase(e)
	_alive[rid] = maxi(0, alive_in(rid) - 1)
	if alive_in(rid) == 0 and not _wave_pending.get(rid, false):
		if not DungeonState.is_cleared(floor_id, rid) and _waves_left(rid) > 0:
			_next_wave(rid)
		else:
			_room_clear(rid)


## Enemigos vivos de esa sala (para las placas).
func enemies_in(room_id: String) -> Array:
	var out: Array = []
	for e: Variant in _enemies.keys():
		if is_instance_valid(e) and _enemies[e] == room_id:
			out.append(e)
	return out


# --- Oleadas ---

## Oleadas que faltan (la primera son las letras del plano; las siguientes, "oleadas" en el JSON del piso).
func _waves_left(room_id: String) -> int:
	var list: Array = plan.room(room_id)["cfg"].get("oleadas", [])
	return list.size() - int(_waves.get(room_id, 0))


## La oleada siguiente avisa con humo donde va a aparecer y sale después del aviso. Las rejas siguen bajadas.
func _next_wave(room_id: String) -> void:
	var i: int = int(_waves.get(room_id, 0))
	_waves[room_id] = i + 1
	_wave_pending[room_id] = true
	var letters: Array = plan.room(room_id)["cfg"]["oleadas"][i]
	var p: RoomPuzzle = puzzles[room_id]
	var pts: Array = p.wave_points.get(str(i + 2), [])
	if pts.is_empty():
		pts = p.wave_points.get("2", [])
	if pts.is_empty():
		pts = [room_rect(room_id).get_center()]
	var cfg: Dictionary = values.get("oleadas", {})
	var warn: float = float(cfg.get("humo", 1.2))
	# Un respiro después del último golpe, y el humo avisa dónde van a salir.
	await get_tree().create_timer(float(cfg.get("pausa", 0.5)), false).timeout
	if not is_inside_tree():
		return
	var spots: Array[Vector2] = []
	for k: int in letters.size():
		# Si hay más enemigos que lugares, se reparten alrededor.
		var at: Vector2 = pts[k % pts.size()] + Vector2.from_angle(k * 2.4) * (14.0 * floorf(float(k) / pts.size()))
		spots.append(at)
		DungeonFx.smoke(self, at, warn)
	sound.emit("portal", 0.6)
	message.emit(tr("DUNGEON_WAVE"))
	await get_tree().create_timer(warn, false).timeout
	if not is_inside_tree():
		return
	_wave_pending[room_id] = false
	for k: int in letters.size():
		spawn_requested.emit(str(letters[k]), spots[k])
	if alive_in(room_id) == 0:
		_room_clear(room_id)


func _room_clear(room_id: String) -> void:
	var first: bool = not DungeonState.is_cleared(floor_id, room_id)
	DungeonState.set_cleared(floor_id, room_id)
	if _gate_pending == room_id:
		_gate_pending = ""
	var raised: bool = false
	for d: Dictionary in plan.doors_of(room_id):
		var door: Door = doors[d["id"]]
		if (d["tipo"] == "reja_combate" or _boss_door(room_id, d)) and not door.is_open:
			door.open()
			raised = true
	# M5.3: las rejas de puzzle que bajó la Encapuchada vuelven a subir.
	for door: Door in _ambush_closed.get(room_id, []):
		if is_instance_valid(door) and not door.is_open:
			door.open()
			raised = true
	_ambush_closed.erase(room_id)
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


## Abre o cierra lo de ese color en la sala: las rejas de puzzle de sus puertas y sus rejas de adentro. `save`: queda
## así para siempre (palanca fija, sala resuelta); si no, dura lo que dure (palanca de tiempo, placas, alternas).
func set_color(color: String, open: bool, save: bool, room_id: String) -> void:
	var changed: bool = false
	for d: Dictionary in plan.doors_of(room_id):
		if d["tipo"] != "reja_puzzle" or str(d["cfg"].get("gema", "azul")) != color:
			continue
		var door: Door = doors[d["id"]]
		if open:
			_close_pending.erase(door)
			if not door.is_open:
				door.open()
				changed = true
			if save:
				DungeonState.set_open(floor_id, d["id"])
		elif door.is_open and not DungeonState.is_open(floor_id, d["id"]):
			# No se cierra con el jugador en el hueco: espera a que salga.
			if not _close_pending.has(door):
				_close_pending.append(door)
	var p: RoomPuzzle = puzzles.get(room_id)
	if p:
		for i: int in p.gates.size():
			var g: InnerGate = p.gates[i]
			if g.color_id != color or g.locked:
				continue
			var key: String = "reja:%s:%d" % [room_id, i]
			if not open and DungeonState.is_open(floor_id, key):
				continue
			if g.is_open != open:
				g.set_open(open)
				changed = true
			if open and save:
				DungeonState.set_open(floor_id, key)
		if changed:
			p._on_moved()
	if changed:
		sound.emit("door", 1.1 if open else 0.8)


func _on_solved(room_id: String) -> void:
	sound.emit("levelup", 1.0)
	message.emit(tr("DUNGEON_SOLVED"))
	var list: Array = plan.room(room_id)["cfg"].get("cofres", [])
	for i: int in list.size():
		if str(list[i].get("aparece", "")) == "resuelta" and not chests.has("%s:%d" % [room_id, i]):
			_make_chest(room_id, i, true)


# --- Explosiones y paredes ---

## Explota un barril o una bomba (kind: "barril" o "bomba", sus números en data/puzzles.json): rompe paredes
## agrietadas y rocas, prende antorchas, lastima a los enemigos (a la bomba, el Capitán no la frena con el escudo: se lo
## baja) y prende los otros barriles y bombas.
func explode(pos: Vector2, kind: String = "barril") -> void:
	var cfg: Dictionary = (values.get("barril", {}) as Dictionary).duplicate()
	cfg.merge(values.get(kind, {}), true)
	var radius: float = float(cfg.get("radio", 56))
	var fx := DungeonFx.Explosion.new()
	fx.position = pos
	add_child(fx)
	DungeonFx.blast_marks(self, pos, radius)
	sound.emit("boom", 1.0)
	exploded.emit(pos, kind)
	for e: Variant in _enemies.keys():
		if is_instance_valid(e) and not (e as Enemy).is_dead() and (e as Node2D).global_position.distance_to(pos) <= radius:
			if e.has_method("bombed"):
				e.call("bombed", pos)
			(e as Enemy).apply_hit(int(cfg.get("dano_enemigo", 60)), pos, float(cfg.get("empuje", 160)))
	for b: Node in get_tree().get_nodes_in_group(&"bombs"):
		if (b as Node2D).global_position.distance_to(pos) <= radius:
			(b as Bomb).chain(float(cfg.get("cadena", 0.15)))
	for d: Dictionary in plan.doors:
		var door: Door = doors[d["id"]]
		if d["tipo"] == "agrietada" and not door.is_open:
			var gap: Rect2 = FloorPlan.gap_px(d).grow(float(cfg.get("rompe", 40)))
			if gap.has_point(pos):
				_open_door(door)
				sound.emit("crumble", 0.9)
				DungeonFx.dust(self, FloorPlan.gap_px(d), 40)
				message.emit(tr("DUNGEON_WALL_BROKEN"))
	var rock_reach: float = radius + float(values.get("roca", {}).get("rompe", 20))
	var crumbled: bool = false
	for p: RoomPuzzle in puzzles.values():
		for rk: Rock in p.rocks:
			if not rk.broken and rk.global_position.distance_to(pos) <= rock_reach:
				rk.set_broken(true)
				DungeonState.set_open(floor_id, rk.key)
				crumbled = true
		for t: FirePiece in p.torches:
			if not t.lit and t.global_position.distance_to(pos) <= float(cfg.get("prende", 72)):
				t.set_lit(true)
		for b: PushBlock in p.blocks:
			if b is ExplosiveBarrel and not b.gone and b.global_position.distance_to(pos) <= radius:
				(b as ExplosiveBarrel).light_fuse(float(cfg.get("cadena", 0.15)))
	if crumbled:
		sound.emit("crumble", 0.8)
	for pot: Pot in pots:
		if not pot.broken and pot.global_position.distance_to(pos) <= radius:
			pot.shatter()


## Un golpe de espada a un muro falso (suena hueco y cae polvo; a los tres golpes se rompe) o a una pared agrietada
## (solo cae un poco de polvo: la espada no alcanza).
func _on_door_struck(door: Door) -> void:
	var face: Rect2 = door.struck_face()
	if door.tipo == "agrietada":
		# R3.8b: suena hueca y cae polvo, como el muro falso, pero la espada no la rompe (hace falta una explosión).
		sound.emit("hollow", 0.9)
		DungeonFx.dust(self, face, 12)
		door.wobble()
		return
	door.hits += 1
	var need: int = int(values.get("muro_falso", {}).get("golpes", 3))
	if door.hits < need:
		sound.emit("hollow", 1.0 - door.hits * 0.08)
		DungeonFx.dust(self, face, 10 + door.hits * 8)
		door.wobble()
		return
	sound.emit("crumble", 1.0)
	DungeonFx.dust(self, face, 40)
	_open_door(door)
	message.emit(tr("DUNGEON_FALSE_WALL"))


## Los cofres comunes ("comun": true) se sortean en cada incursión: abiertos solo en esta. Los demás (llaves, llave
## grande, los del élite y los de historia) quedan abiertos para siempre.
func chest_open(room_id: String, i: int) -> bool:
	var c: Dictionary = plan.room(room_id)["cfg"]["cofres"][i]
	var cid: String = "%s:%d" % [room_id, i]
	if bool(c.get("comun", false)):
		return Incursion.chest_taken(floor_id, cid)
	return DungeonState.chest_opened(floor_id, cid)


func _on_chest(cid: String, c: Dictionary) -> void:
	sound.emit("levelup", 1.0)
	if bool(c.get("comun", false)):
		Incursion.take_chest(floor_id, cid)
		var loot: Dictionary = Incursion.chest_loot(floor_id, cid, int(c.get("cantidad", 10)), int(plan.data.get("piso", 1)))
		gold_found.emit(int(loot["oro"]))
		loot_found.emit(loot)
		return
	DungeonState.open_chest(floor_id, cid)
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
		"bombas", "bolsa_grande":
			special_found.emit(str(c["contenido"]))
		"equipo":
			item_found.emit(str(c["objeto"]))
			if int(c.get("cantidad", 0)) > 0:
				gold_found.emit(int(c["cantidad"]))
		"material", "corazon", "tier":
			reward_found.emit(str(c["contenido"]), str(c.get("objeto", "")))
			if int(c.get("cantidad", 0)) > 0:
				gold_found.emit(int(c["cantidad"]))


## Tabla de sorteo de enemigos del piso ("sorteo" en su JSON) para un lugar. La sala del élite no sortea, ni la que
## enseña un enemigo nuevo ("sin_sorteo": true en la sala; M5.2).
func enemy_table(pos: Vector2) -> Dictionary:
	var r: Dictionary = plan.room_at(pos)
	if r.is_empty() or (r.get("etiquetas", []) as Array).has("elite") or bool(r["cfg"].get("sin_sorteo", false)):
		return {}
	return plan.data.get("sorteo", {})


## Si la sala de ese lugar ya se limpió alguna vez (sus enemigos vencidos en esta incursión no vuelven; en una sala
## que nunca se limpió vuelven todos, así sus oleadas y su cofre siguen funcionando).
func cleared_at(pos: Vector2) -> bool:
	var r: Dictionary = plan.room_at(pos)
	return not r.is_empty() and DungeonState.is_cleared(floor_id, str(r["id"]))


## El élite vencido no vuelve nunca (su sala quedó limpia para siempre).
func elite_beaten(pos: Vector2) -> bool:
	var r: Dictionary = plan.room_at(pos)
	var tags: Array = r.get("etiquetas", []) if not r.is_empty() else []
	return (tags.has("elite") or tags.has("jefe")) and DungeonState.is_cleared(floor_id, str(r["id"]))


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


## Si la sala tiene un secreto sin descubrir: etiqueta "secreto" o un cofre escondido sin abrir. R3.8b: las paredes
## secretas no cuentan (la brújula no las delata: solo se ven por su detalle fuera de lugar).
func has_secret(room_id: String) -> bool:
	var r: Dictionary = plan.room(room_id)
	if r.is_empty():
		return false
	if (r["etiquetas"] as Array).has("secreto"):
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
	var hidden: Dictionary = hidden_rooms()
	for r: Dictionary in plan.rooms:
		var list: Array = r["cfg"].get("cofres", [])
		var spots: Array[Vector2i] = FloorPlan.letters(r, "C")
		for i: int in mini(list.size(), spots.size()):
			var cid: String = "%s:%d" % [r["id"], i]
			var at: Vector2 = (Vector2(spots[i]) + Vector2(0.5, 0.5)) / Vector2(FloorPlan.CELL)
			var opened: bool = chest_open(str(r["id"]), i)
			if opened:
				out_chests.append({"celda": at, "contenido": list[i]["contenido"]})
			elif DungeonState.has_compass() and not hidden.has(r["id"]):
				var kind: String = str(list[i]["contenido"])
				marks.append({"celda": at, "sala": r["id"], "tipo": kind if kind in ["llave", "llave_grande"] else "cofre"})
		if DungeonState.has_compass() and (r["etiquetas"] as Array).has("elite") and not hidden.has(r["id"]):
			var beaten: bool = DungeonState.is_cleared(floor_id, str(r["id"]))
			marks.append({"celda": Vector2(r["celda"]) + Vector2(r["tam"]) / 2.0, "sala": r["id"], "tipo": "elite_vencido" if beaten else "elite"})
	var size := Vector2i.ZERO
	for r: Dictionary in plan.rooms:
		size = size.max((r["celda"] as Vector2i) + (r["tam"] as Vector2i))
	return {"salas": out_rooms, "puertas": out_doors, "cofres": out_chests, "brujula": marks, "tam": size, "llaves": DungeonState.keys(floor_id), "llave_grande": DungeonState.has_big_key(floor_id), "jugador": _player.global_position / (Vector2(FloorPlan.CELL) * FloorPlan.TILE) if _player and is_instance_valid(_player) else Vector2(-1, -1)}


## R3.8b: las salas que todavía no se pueden ver sin descubrir un secreto: las que no se alcanzan desde la entrada sin
## pasar por un muro falso o una pared agrietada secretos y cerrados (las demás puertas cuentan como pasables, aunque
## tengan llave). Las visitadas nunca están escondidas. La brújula no marca nada en ellas.
func hidden_rooms() -> Dictionary:
	var seen: Dictionary = {}
	var todo: Array = [str(plan.data.get("inicio", ""))]
	for r: Dictionary in plan.rooms:
		if DungeonState.visited(floor_id, r["id"]):
			todo.append(str(r["id"]))
	while not todo.is_empty():
		var rid: String = todo.pop_back()
		if seen.has(rid) or plan.room(rid).is_empty():
			continue
		seen[rid] = true
		for d: Dictionary in plan.doors_of(rid):
			var secret: bool = d["tipo"] in WALL_DOORS and str((d["cfg"] as Dictionary).get("pared", "secreta")) == "secreta"
			if secret and not (doors[d["id"]] as Door).is_open:
				continue
			todo.append(FloorPlan.other(d, rid))
	var out: Dictionary = {}
	for r: Dictionary in plan.rooms:
		if not seen.has(r["id"]):
			out[r["id"]] = true
	return out


## R3.8b: las celdas (de la sala) que tapa un muro falso o una pared agrietada cerrados. La sala las dibuja con su pared
## (mismo ladrillo, tinte, luz, tope y sombra) hasta que se abren (_on_wall_opened).
func _sealed_cells(r: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for d: Dictionary in plan.doors_of(r["id"]):
		if d["tipo"] in WALL_DOORS and not DungeonState.is_open(floor_id, d["id"]):
			for c: Vector2i in _gap_cells_in(d, r):
				out[c] = true
	return out


## Las celdas del hueco de esa puerta que caen en esa sala (locales a la sala).
func _gap_cells_in(d: Dictionary, r: Dictionary) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var rect: Rect2i = r["rect"]
	var g: Rect2i = d["gap"]
	for y: int in range(g.position.y, g.end.y):
		for x: int in range(g.position.x, g.end.x):
			if rect.has_point(Vector2i(x, y)):
				out.append(Vector2i(x, y) - rect.position)
	return out


func _on_wall_opened(_door: Door, d: Dictionary) -> void:
	for rid: String in [d["a"], d["b"]]:
		if rooms.has(rid):
			(rooms[rid] as Room).unseal(_gap_cells_in(d, plan.room(rid)))


## R3.8b: unos pocos detalles fuera de lugar también en paredes macizas (`"pared": {"senuelos"}` en puzzles.json: cuántos
## por sala, en promedio), para que "detalle = secreto" no sea una regla fija. Sorteados con la semilla del piso, lejos de
## las puertas y de la pared norte con lecturas.
func _wall_decoys(r: Dictionary) -> void:
	var per_room: float = float((values.get("pared", {}) as Dictionary).get("senuelos", 0.0))
	var room: Room = rooms[r["id"]]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s:%s:senuelo" % [floor_id, r["id"]])
	var count: int = int(per_room) + (1 if rng.randf() < per_room - floorf(per_room) else 0)
	var spots: Array = room.decoy_spots()
	for i: int in count:
		if spots.is_empty():
			return
		var s: Array = spots.pop_at(rng.randi_range(0, spots.size() - 1))
		var wd := WallDetail.new().setup(WallDetail.kind_for(rng.randi()), s[0], s[1], rng.randi())
		wd.name = "Senuelo%d" % i
		wd.z_index = -15 if s[1] else Room.ON_TOPS_Z
		room.add_child(wd)


# --- Gruta (M5.1) ---

## Pista de un muro falso sin antorcha: un hilo de polvo que cae de la junta y un montoncito al pie.
## "oeste", "este" o "norte": el muro falso de ese lado de la sala.
func _dust_hint(r: Dictionary, side: String) -> void:
	var want: String = {"oeste": "W", "este": "E", "norte": "N", "sur": "S"}.get(side, "")
	for d: Dictionary in plan.doors_of(r["id"]):
		if d["tipo"] != "muro_falso" or FloorPlan.side_from(d, r["id"]) != want:
			continue
		var gap: Rect2 = FloorPlan.gap_px(d)
		var top: Vector2
		var pile_at: Vector2
		match want:
			"W":
				top = Vector2(gap.end.x + 3.0, gap.position.y + 4.0)
				pile_at = Vector2(gap.end.x + 6.0, gap.end.y - 6.0)
			"E":
				top = Vector2(gap.position.x - 3.0, gap.position.y + 4.0)
				pile_at = Vector2(gap.position.x - 6.0, gap.end.y - 6.0)
			_:
				top = Vector2(gap.get_center().x, gap.end.y - 6.0)
				pile_at = Vector2(gap.get_center().x, gap.end.y + 8.0)
		var fall := CPUParticles2D.new()
		fall.name = "DustHint_" + str(r["id"])
		fall.position = top
		fall.z_index = -13
		fall.amount = 28
		fall.lifetime = 1.4
		fall.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		fall.emission_rect_extents = Vector2(2, 10) if want in ["W", "E"] else Vector2(12, 1)
		fall.direction = Vector2.DOWN
		fall.spread = 6.0
		fall.gravity = Vector2(0, 50)
		fall.initial_velocity_min = 2.0
		fall.initial_velocity_max = 8.0
		fall.scale_amount_min = 1.0
		fall.scale_amount_max = 2.0
		var ramp := Gradient.new()
		ramp.colors = PackedColorArray([Color(0.95, 0.88, 0.72, 0.95), Color(0.85, 0.78, 0.62, 0.0)])
		fall.color_ramp = ramp
		add_child(fall)
		var pile := DustPile.new()
		pile.name = "DustPile_" + str(r["id"])
		pile.position = pile_at
		add_child(pile)


## La sala del apagón: con enemigos vivos, cada tanto los hongos se apagan un rato y vuelven (titilan al volver).
## Sin pelea, todo prendido.
func _update_blackout(delta: float) -> void:
	var r: Dictionary = plan.room(current) if current != "" else {}
	if r.is_empty() or not r["cfg"].has("apagon"):
		return
	var cfg: Dictionary = r["cfg"]["apagon"]
	var room: Room = rooms[current]
	var fight: bool = alive_in(current) > 0
	_blackout_t -= delta
	if not fight:
		_blackout_on = false
	elif _blackout_t <= 0.0:
		_blackout_on = not _blackout_on
		var span: Array = cfg.get("dura" if _blackout_on else "cada", [1.5, 2.0])
		_blackout_t = _brng.randf_range(float(span[0]), float(span[1]))
		sound.emit("hollow", 0.6 if _blackout_on else 0.9)
	var want: float = float(cfg.get("nivel", 0.15)) if _blackout_on else 1.0
	# Se apaga rápido; al volver titila un poco.
	_blackout_k = move_toward(_blackout_k, want, delta * (6.0 if _blackout_on else 3.0))
	var flicker: float = 0.0
	if not _blackout_on and _blackout_k < 0.95:
		flicker = 0.15 * sin(Time.get_ticks_msec() * 0.05)
	room.set_light_level(_blackout_k + flicker)


func blackout_on() -> bool:
	return _blackout_on


## Montoncito de polvo al pie del muro falso.
class DustPile extends Node2D:
	func _ready() -> void:
		z_index = -18

	func _draw() -> void:
		var c := Color(0.82, 0.76, 0.62, 0.85)
		var d := Color(0.58, 0.52, 0.44, 0.85)
		draw_rect(Rect2(-5, -1, 10, 2), d)
		draw_rect(Rect2(-3, -2, 6, 1), c)
		draw_rect(Rect2(-1, -3, 3, 1), c)
		draw_rect(Rect2(6, 0, 1, 1), c)
		draw_rect(Rect2(-8, 1, 1, 1), d)
