class_name Village
extends Node2D
## La región (data/rooms/region.txt y recetas/region.json, que arma tools/mapas/region.js alrededor de la aldea de
## data/rooms/aldea.txt): bosque al norte con el acantilado, la boca de la mazmorra y la cascada; el arroyo que baja
## hasta el Lago Espejo; la colina de Don Elías y los campos del sur. La aldea, en el centro:
## - piso de pasto con caminos de tierra (los bordes del pasto se eligen según los vecinos), la plaza empedrada con
##   cordón, un arroyo de lado a lado con un puente de madera, huerta cercada;
## - casas en 3/4 de LPC Revised (techo con caída y alero, muros, zócalo, chimenea), con variantes espejadas y
##   teñidas; la de la casa, la tienda y la herrería tienen uso;
## - árboles, arbustos, flores, juncos, nenúfares, fardos, bebedero, cajas, barriles, bancos, faroles y la fuente;
## - la tendera, el herrero, el anciano y aldeanos con rutinas (caminar, sentarse, charlar) y frases.
## Todo lo que se para en el piso se ordena por profundidad (Y-sort) desde su base, con su sombra debajo y una
## colisión del tamaño de su base: no se puede quedar a medias detrás de una caja.
## Misma forma de uso que Room para Main (bounds, player_spawn, spawns...), más las señales de cada lugar.

signal rest_requested
signal shop_requested
signal descend_requested
signal elder_requested
signal smith_requested
signal talk_requested(id: String)
## Entrar a un interior por la puerta de una casa (`letter`: la letra de la casa en el plano).
signal enter_requested(place: String, letter: String)
## Golpearon la puerta de un vecino sin interior: su nombre y su frase (claves de i18n).
signal knock_requested(owner: String, line: String)

const TILES_PATH: String = "res://data/art/tiles.json"
const NPCS_PATH: String = "res://data/npcs.json"
## Arte propio de la aldea, con la misma forma que tiles.json (R3.12c).
const OWN_ART: Array[String] = ["res://data/art/cercas.json", "res://data/art/cultivos.json", "res://data/art/ribera.json"]
const WALL_LAYER: int = 1
const PLAYER_LAYER: int = 2
const ENTRANCE_TEX: Texture2D = preload("res://assets/propio/entrada.png")
const ANVIL_TEX: Texture2D = preload("res://assets/propio/yunque.png")
## Dónde apoyan la cerca y la planta dentro de su celda (px debajo del centro).
const FENCE_BASE: float = 12.0
const CROP_BASE: float = 10.0
const WATER: String = "~nbQm"
## Acantilado (cara de roca de 3 filas), boca de la mazmorra y cascada: no se pisan.
const ROCK: String = "#MW"
## Cuadros por segundo de la cascada.
const FALL_FPS: float = 8.0
const DIRT: String = "-gcD"
## Letras de cosas: el piso de su celda sale de sus vecinos (plaza, camino o pasto).
const THINGS: String = "SLxoKYNVBFHTRCEGwhjPUZO1234567890IJ"

@export_file("*.txt") var layout_path: String = "res://data/rooms/region.txt"
@export_file("*.json") var recipe_path: String = "res://data/rooms/recetas/region.json"
@export var seed_override: int = -1

var recipe: Dictionary
var villagers: Array[Villager] = []
var _tile: int = 32
var _rows: PackedStringArray
var _size: Vector2i
var _spawn: Vector2
var _atlas: Dictionary
var _textures: Dictionary = {}
var _rng := RandomNumberGenerator.new()
var _ground: Dictionary = {} # celda -> "pasto" | "tierra" | "plaza" | "agua"
var _shadows: Array = [] # polígonos de sombra en el piso
var _signs: Array[Label] = []
## Carteles de horario de los locales: [Label, lugar]; el texto se apaga cuando el local está cerrado.
var _hour_boards: Array = []
const HOURS_OPEN: Color = Color(1.0, 0.93, 0.75)
const HOURS_CLOSED: Color = Color(0.85, 0.45, 0.38)
var _flicker: Array = [] # [luz, energía base]
var _floor_deco: Node2D
var _doors: Dictionary = {} # letra de la casa -> pie de la puerta
var _t: float = 0.0
var _fall: Sprite2D
## Grietas, salientes, musgo, raíces y enredaderas del acantilado.
var cliff_details: CliffDetails
## La gente con sus rutinas por horario y la grilla por donde caminan.
var townsfolk: Townsfolk
## El día y la noche (color del ambiente, faroles, ventanas, luciérnagas, sonidos).
var day_night: DayNight
## El viento (árboles y pasto que se mecen, hojas que caen).
var wind: Wind
## El agua viva (onditas, peces, la cascada que salpica).
var water_life: WaterLife
## Gallinas, patos y mariposas.
var critters: Critters
## Los secretos y lugares especiales (hito 5).
var secrets: Secrets
## La pesca (hito 6).
var fishing: Fishing
## Lo de las misiones en la región (el "!", el tablero, las cosas para juntar).
var quest_world: QuestWorld
## Un secreto pide mostrar un texto (ya traducido) o dar oro.
signal secret_message(text: String)
## R3.7a: el pedazo de corazón del estanque escondido (Secrets).
signal heart_found(id: String)
var _vida: Dictionary = {}
var _lamps: Array = []
var _window_glows: Array[Node2D] = []
var _grid: AStarGrid2D
## Partes dibujadas de las casas: [nodo, sprite]. El techo se vuelve semitransparente si tapa al jugador.
var _roofs: Array = []
var _images: Dictionary = {} # textura -> Image (para saber qué píxel tapa al jugador)
var _plaza: Vector2 = Vector2.ZERO
var _fall_frames: Array[Rect2] = []


func _ready() -> void:
	y_sort_enabled = true
	_atlas = JSON.parse_string(FileAccess.get_file_as_string(TILES_PATH))
	for path_: String in OWN_ART:
		_atlas.merge(JSON.parse_string(FileAccess.get_file_as_string(path_)) as Dictionary)
	recipe = JSON.parse_string(FileAccess.get_file_as_string(recipe_path))
	_rows = FileAccess.get_file_as_string(layout_path).strip_edges().split("\n")
	_size = Vector2i(_rows[0].length(), _rows.size())
	_rng.seed = seed_override if seed_override >= 0 else int(recipe.get("semilla", 1))
	_floor_deco = Node2D.new()
	_floor_deco.name = "FloorDeco"
	_floor_deco.z_index = -15
	add_child(_floor_deco)
	wind = Wind.new()
	_vida = JSON.parse_string(FileAccess.get_file_as_string(Wind.DATA_PATH))
	_classify_ground()
	_build_ground()
	_build_water()
	for y: int in _size.y:
		for x: int in _size.x:
			var c := Vector2i(x, y)
			var base := _cell_center(c) + Vector2(0, _tile / 2.0)
			match _char(c):
				"S": _spawn = _cell_center(c)
				"A": _tree(base, c)
				"a": _bush(base, c)
				",": _deco("plantas", recipe["flores"][_rng.randi() % recipe["flores"].size()], _cell_center(c) + Vector2(_rng.randi_range(-6, 6), _rng.randi_range(-4, 8)))
				"j": _plant_tall("juncos", base)
				"v": _wildflowers(c)
				"i": _grass_tall(base, c)
				"y": _mushroom(base, c)
				"p": _pebbles(c)
				"r": _rock(base, c)
				"l": _log(base, c)
				"u": _stump(base, c)
				"e": _dead_tree(base, c)
				"q": _cliff_rock(base, c)
				"z": _hedge(base, c)
				"n": _deco("plantas", "nenufar" if _rng.randf() < 0.5 else "nenufar_b", _cell_center(c), -14)
				"f": _fence(c)
				"g": _crop(c)
				"h": _bale(base, c)
				"w": _solid("bebedero_lpc", "agua", base, Vector2(58, 16), 62.0)
				"x": _solid("cajas", "caja_a", base, Vector2(28, 18), 28.0)
				# Fondo del barril: 22 px, para que desde atrás los pies frenen en el borde de su tapa (no adentro).
				"o": _solid("barriles", "barril", base, Vector2(22, 22), 22.0)
				"B": _solid("banco", "banco", base, Vector2(56, 12), 58.0)
				"L": _lamp(base)
				"F":
					_plaza = _cell_center(c) + Vector2(_tile / 2.0, 70)
					_solid("fuente", "fuente", base + Vector2(_tile / 2.0, 0), Vector2(56, 24), 62.0)
				"K": _npc(base, "tendera", "", func() -> void: shop_requested.emit())
				"Y": _npc(base, "herrero", "", func() -> void: smith_requested.emit())
				"N": _anvil(base)
				"V": _npc(base, "anciano", "SIGN_ELDER", func() -> void: elder_requested.emit())
				"D": _entrance(base + Vector2(_tile / 2.0, 0))
				"H", "T", "R", "C", "E", "G", "P", "U", "Z", "O", "1", "2", "3", "4", "5", "6", "7", "8", "9", "0", "I", "J": _house(c, _char(c))
	_build_loose()
	_build_bridge()
	_build_log_bridge()
	_build_dock()
	_build_cliff()
	_spawn_villagers()
	_build_bounds()
	_build_ambient()
	_setup_people.call_deferred()


func bounds() -> Rect2:
	return Rect2(Vector2.ZERO, Vector2(_size * _tile))


func floor_bounds() -> Rect2:
	return bounds()


## R3.12b: por dónde se mueve la cámara: la región y el margen de los botones táctiles a la derecha y abajo, como en la
## mazmorra (el pasto sigue más allá del borde: Ground.BEYOND).
func camera_area(_view: Vector2) -> Rect2:
	var m: Vector2 = DungeonFloor.button_margin()
	return bounds().grow_individual(0, 0, m.x, m.y)


func player_spawn() -> Vector2:
	return _spawn


func spawns() -> Dictionary:
	return {}


func enemy_spawns() -> Array[Vector2]:
	return []


func exits() -> Dictionary:
	return {}


func vignette() -> Dictionary:
	return recipe.get("vineta", {})


## Frente a la puerta de una casa (donde queda el jugador al salir de adentro).
func door_front(letter: String) -> Vector2:
	return (_doors.get(letter, _spawn) as Vector2) + Vector2(0, 14)


## Qué piso tiene una celda ("pasto", "tierra", "plaza" o "agua").
func ground_at(c: Vector2i) -> String:
	return _ground.get(c, "pasto")


func _process(delta: float) -> void:
	_t += delta
	if _fall:
		_fall.region_rect = _fall_frames[waterfall_frame(_t)]
	for f: Array in _flicker:
		(f[0] as PointLight2D).energy = float(f[1]) * (0.82 + 0.12 * sin(_t * 11.0) + 0.06 * sin(_t * 23.0 + 1.3))
	# Los carteles se desvanecen cuando quedan debajo del HUD.
	for l: Label in _signs:
		Hud.fade_under_ui(l, delta)
	for b: Array in _hour_boards:
		(b[0] as Label).add_theme_color_override("font_color", HOURS_OPEN if Hours.is_open(b[1], Progress.hour) else HOURS_CLOSED)
	_fade_roofs(delta)


# --- Plano y piezas ---

func _char(c: Vector2i) -> String:
	if c.x < 0 or c.y < 0 or c.x >= _size.x or c.y >= _size.y:
		return " "
	return _rows[c.y][c.x]


func _cell_center(c: Vector2i) -> Vector2:
	return (Vector2(c) + Vector2(0.5, 0.5)) * _tile


func _texture(recorte: String) -> Texture2D:
	if not _textures.has(recorte):
		_textures[recorte] = load(_atlas[recorte]["png"])
	return _textures[recorte]


func _region(recorte: String, pieza: String) -> Rect2:
	var p: Array = _atlas[recorte]["piezas"][pieza]
	return Rect2(p[0], p[1], p[2], p[3])


## Filas vacías debajo del dibujo de la pieza: el objeto se apoya donde termina el dibujo, no el recorte.
func _pie(recorte: String, pieza: String) -> int:
	return int((_atlas[recorte].get("pie", {}) as Dictionary).get(pieza, 0))


func _sprite(recorte: String, pieza: String) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = _texture(recorte)
	s.region_enabled = true
	s.region_rect = _region(recorte, pieza)
	s.centered = false
	return s


## Sprite apoyado: su base (donde termina el dibujo) queda en el origen del nodo, centrado en x.
func _standing(recorte: String, pieza: String) -> Sprite2D:
	var s := _sprite(recorte, pieza)
	s.position = Vector2(-s.region_rect.size.x / 2.0, -s.region_rect.size.y + _pie(recorte, pieza))
	return s


func _tile_source(ts: TileSet, recorte: String, flips: bool) -> int:
	var src := TileSetAtlasSource.new()
	src.texture = _texture(recorte)
	src.texture_region_size = Vector2i(_tile, _tile)
	for n: String in _atlas[recorte]["piezas"]:
		var p: Array = _atlas[recorte]["piezas"][n]
		if int(p[2]) != _tile or int(p[3]) != _tile:
			continue
		var coords := Vector2i(int(p[0]) / _tile, int(p[1]) / _tile)
		if not src.has_tile(coords):
			src.create_tile(coords)
			if flips:
				for flip: int in [1, 2, 3]:
					var alt: int = src.create_alternative_tile(coords, flip)
					var data: TileData = src.get_tile_data(coords, alt)
					data.flip_h = flip & 1 != 0
					data.flip_v = flip & 2 != 0
	return ts.add_source(src)


func _coords(recorte: String, pieza: String) -> Vector2i:
	var p: Array = _atlas[recorte]["piezas"][pieza]
	return Vector2i(int(p[0]) / _tile, int(p[1]) / _tile)


func _weighted(list: Array, weights: Array, r: RandomNumberGenerator = null) -> String:
	var total: float = 0.0
	for w: float in weights:
		total += w
	var roll: float = (r if r else _rng).randf() * total
	var i: int = 0
	while i < list.size() - 1 and roll > float(weights[i]):
		roll -= float(weights[i])
		i += 1
	return list[i]


# --- Piso: pasto con bordes, tierra, plaza con cordón y arroyo ---

func _classify_ground() -> void:
	for y: int in _size.y:
		for x: int in _size.x:
			var c := Vector2i(x, y)
			var ch: String = _char(c)
			if WATER.contains(ch):
				_ground[c] = "agua"
			elif ROCK.contains(ch):
				_ground[c] = "roca"
			elif ch == "=":
				_ground[c] = "plaza"
			elif DIRT.contains(ch):
				_ground[c] = "tierra"
			elif _fences_soil(c):
				_ground[c] = "tierra"
			elif THINGS.contains(ch):
				_ground[c] = "" # se decide por los vecinos
			else:
				_ground[c] = "pasto"
	# Caminos empedrados (recipe.empedrado, el del norte a la boca): mismo trazado, piso de plaza.
	for e: Dictionary in recipe.get("empedrado", []):
		var r := Rect2i(int(e["en"][0]), int(e["en"][1]), int(e["en"][2]), int(e["en"][3]))
		for y: int in range(r.position.y, r.end.y):
			for x: int in range(r.position.x, r.end.x):
				if _char(Vector2i(x, y)) == str(e["de"]):
					_ground[Vector2i(x, y)] = "plaza"
	# Las cosas se paran sobre el piso que más las rodea (la plaza gana: los puestos y faroles de la plaza).
	for c: Vector2i in _ground.keys():
		if _ground[c] != "":
			continue
		var count: Dictionary = {"plaza": 0, "tierra": 0, "pasto": 0}
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var k: String = _ground.get(c + d, "pasto")
			if count.has(k):
				count[k] += 1
		_ground[c] = "plaza" if count["plaza"] >= 2 else ("tierra" if count["tierra"] >= 2 else "pasto")


## R3.12c: la cerca de un sembrado se clava en la misma tierra arada (nada sembrado queda del lado del pasto).
func _fences_soil(c: Vector2i) -> bool:
	if not _is_fence(c):
		return false
	for dy: int in range(-1, 2):
		for dx: int in range(-1, 2):
			if "gc".contains(_char(c + Vector2i(dx, dy))):
				return true
	return false


func _is_dirt(c: Vector2i) -> bool:
	return _ground.get(c, "pasto") == "tierra"


## El piso: pasto, tierra, agua y el empedrado de la plaza en una sola pieza (Ground, por píxel desde una máscara).
var ground: Ground


func _build_ground() -> void:
	var terr: Dictionary = recipe["terreno"]
	var paths: Dictionary = {}
	for c: Vector2i in _ground:
		if _char(c) == "-":
			paths[c] = true
	ground = Ground.new()
	for c: Vector2i in _ground:
		if "gc".contains(_char(c)) or _fences_soil(c):
			ground.tilled_cells[c] = true
	var floor_cfg: Dictionary = (_vida.get("piso", {}) as Dictionary).duplicate()
	floor_cfg["tilled_tex"] = _texture("tierra_arada")
	var tp: Array = _atlas["tierra_arada"]["piezas"]["c"]
	floor_cfg["tilled_tile"] = Vector2(tp[0], tp[1])
	ground.setup(_ground, _size, _tile, paths, _texture(terr["recorte"]), terr, _atlas[terr["recorte"]]["piezas"], floor_cfg)
	add_child(ground)


func _layer(layer_name: String, ts: TileSet, z: int) -> TileMapLayer:
	var layer := TileMapLayer.new()
	layer.name = layer_name
	layer.tile_set = ts
	layer.z_index = z
	add_child(layer)
	return layer


## El choque del agua (arroyo y lago; el dibujo es de Ground): menos en la orilla (ahí se ve el labio de tierra) y
## nada en los puentes. Las colisiones se juntan por tramos de una fila (un lago tiene cientos de celdas).
const SHORE: Dictionary = {"n": 14.0, "s": 18.0, "w": 12.0, "e": 12.0}


func _build_water() -> void:
	var body := StaticBody2D.new()
	body.name = "WaterEdge"
	body.collision_layer = WALL_LAYER
	add_child(body)
	for y: int in _size.y:
		var run: Rect2 = Rect2()
		for x: int in _size.x + 1:
			var r: Rect2 = _water_hit(Vector2i(x, y)) if x < _size.x else Rect2()
			if run.has_area() and r.has_area() and is_equal_approx(r.position.y, run.position.y) and is_equal_approx(r.size.y, run.size.y) and is_equal_approx(r.position.x, run.end.x):
				run = run.merge(r)
				continue
			if run.has_area():
				_rect_shape(body, run)
			run = r


## Si en ese punto (píxeles) hay agua honda.
func is_deep(p: Vector2) -> bool:
	return _deep(Vector2i((p / _tile).floor()))


## Agua honda: ella y sus 8 vecinas son agua (lejos de la orilla).
func _deep(c: Vector2i) -> bool:
	for dy: int in range(-1, 2):
		for dx: int in range(-1, 2):
			if _dry(c + Vector2i(dx, dy)):
				return false
	return true


func _dry(c: Vector2i) -> bool:
	return _ground.get(c, "pasto") != "agua"


## Qué pieza de agua va en la celda: centro, borde (w_n, w_s, w_w, w_e), esquina (w_nw...) o esquina de adentro (wi_se:
## pasto solo en la diagonal de abajo a la derecha...).
func water_piece(c: Vector2i) -> String:
	var n: bool = _dry(c + Vector2i.UP)
	var s: bool = _dry(c + Vector2i.DOWN)
	var w: bool = _dry(c + Vector2i.LEFT)
	var e: bool = _dry(c + Vector2i.RIGHT)
	if n and w:
		return "w_nw"
	if n and e:
		return "w_ne"
	if s and w:
		return "w_sw"
	if s and e:
		return "w_se"
	if n:
		return "w_n"
	if s:
		return "w_s"
	if w:
		return "w_w"
	if e:
		return "w_e"
	if _dry(c + Vector2i(1, 1)):
		return "wi_se"
	if _dry(c + Vector2i(-1, 1)):
		return "wi_sw"
	if _dry(c + Vector2i(1, -1)):
		return "wi_ne"
	if _dry(c + Vector2i(-1, -1)):
		return "wi_nw"
	return "w"


## Lo que choca del agua en esa celda (vacío si no es agua o es puente).
func _water_hit(c: Vector2i) -> Rect2:
	if _ground.get(c, "") != "agua" or _char(c) in ["b", "Q", "m"]:
		return Rect2()
	var x0: float = c.x * _tile + (float(SHORE["w"]) if _dry(c + Vector2i.LEFT) else 0.0)
	var x1: float = (c.x + 1) * _tile - (float(SHORE["e"]) if _dry(c + Vector2i.RIGHT) else 0.0)
	var y0: float = c.y * _tile + (float(SHORE["n"]) if _dry(c + Vector2i.UP) else 0.0)
	var y1: float = (c.y + 1) * _tile - (float(_tile) - float(SHORE["s"]) if _dry(c + Vector2i.DOWN) else 0.0)
	return Rect2(x0, y0, x1 - x0, y1 - y0)


func _rect_shape(body: Node2D, r: Rect2) -> void:
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = r.size
	shape.shape = rect
	shape.position = r.get_center() - body.position
	body.add_child(shape)


## El puente: el tablero de madera con sus postes, encimado de orilla a orilla sobre las celdas "b".
func _build_bridge() -> void:
	var cells: Array[Vector2i] = []
	for c: Vector2i in _ground:
		if _char(c) == "b":
			cells.append(c)
	if cells.is_empty():
		return
	var r := Rect2(Vector2(cells[0] * _tile), Vector2.ZERO)
	for c: Vector2i in cells:
		r = r.merge(Rect2(Vector2(c * _tile), Vector2(_tile, _tile)))
	var deck := Node2D.new()
	deck.name = "Bridge"
	deck.z_index = -16
	add_child(deck)
	var piece: Rect2 = _region("puente", "tablero")
	var y: float = r.position.y - 10.0
	while y < r.end.y + 10.0 - 4.0:
		var s := _sprite("puente", "tablero")
		s.position = Vector2(r.get_center().x - piece.size.x / 2.0, minf(y, r.end.y + 10.0 - piece.size.y))
		deck.add_child(s)
		y += piece.size.y - 24.0
	# R3.8b: un remate de piedra en cada punta apoya el tablero en la orilla (antes, arriba se veía agua entre las
	# tablas y el camino).
	# Arriba, las tablas del dibujo empiezan unos 11 px más abajo que el recorte (lo de antes son los postes).
	for e: Array in [[r.position.y + 1.0, Vector2.UP], [r.end.y + 10.0, Vector2.DOWN]]:
		var end := BridgeEnd.new().setup(piece.size.x - 8.0, e[1])
		end.name = "BridgeEnd"
		end.position = Vector2(r.get_center().x, e[0]).round()
		deck.add_child(end)
	# Las celdas del puente son más anchas que el tablero: a los costados queda agua, que frena como la del arroyo
	# (con la misma orilla arriba y abajo). Los postes del tablero tampoco se pisan.
	var rail: float = 6.0
	var left: float = r.get_center().x - piece.size.x / 2.0 + rail
	var right: float = r.get_center().x + piece.size.x / 2.0 - rail
	var top: float = r.position.y + 14.0
	var bottom: float = r.end.y - (float(_tile) - 18.0)
	var edge: Node2D = get_node("WaterEdge")
	_rect_shape(edge, Rect2(r.position.x, top, left - r.position.x, bottom - top))
	_rect_shape(edge, Rect2(right, top, r.end.x - right, bottom - top))


## El acantilado del norte: cara de roca en sus filas, la boca de la mazmorra (un arco de 3×3 con la entrada abajo al
## medio) y la cascada animada. Todo choca hasta el pie de la roca.
func _build_cliff() -> void:
	if not recipe.has("acantilado"):
		return
	var cfg: Dictionary = recipe["acantilado"]
	var ts := TileSet.new()
	ts.tile_size = Vector2i(_tile, _tile)
	var src: int = _tile_source(ts, cfg["recorte"], false)
	var layer := _layer("Cliff", ts, -19)
	var mouth := Rect2i()
	var fall := Rect2i()
	var bottom: int = -1
	# Parches de hiedra de 3 columnas, sueltos a lo largo (lejos de la boca y la cascada); el resto, cara lisa.
	var ivy: Dictionary = {}
	var rr := RandomNumberGenerator.new()
	rr.seed = 5150
	var x: int = 1
	while cfg.has("hiedra") and x < _size.x - 3:
		var clear: bool = true
		for k: int in range(-2, 5):
			if _char(Vector2i(x + k, 0)) in ["M", "W"]:
				clear = false
		if clear and rr.randf() < 0.12:
			for k: int in 3:
				ivy[x + k] = k
			x += 3 + rr.randi_range(3, 9)
		else:
			x += 1
	for c: Vector2i in _ground:
		if _ground[c] != "roca":
			continue
		bottom = maxi(bottom, c.y)
		match _char(c):
			"M":
				mouth = Rect2i(c, Vector2i.ONE) if mouth.size == Vector2i.ZERO else mouth.expand(c).expand(c + Vector2i.ONE)
			"W":
				fall = Rect2i(c, Vector2i.ONE) if fall.size == Vector2i.ZERO else fall.expand(c).expand(c + Vector2i.ONE)
		if _char(c) != "M":
			var face: String = ("hiedra_%d_%d" % [ivy[c.x], c.y % 3]) if ivy.has(c.x) else str(cfg["cara"][c.y % (cfg["cara"] as Array).size()])
			layer.set_cell(c, src, _coords(cfg["recorte"], face))
	if bottom < 0:
		return
	var body := StaticBody2D.new()
	body.name = "CliffWall"
	body.collision_layer = WALL_LAYER | Interaction.SIGHT_LAYER
	add_child(body)
	_rect_shape(body, Rect2(0, 0, _size.x * _tile, (bottom + 1) * _tile - 6))
	var cols: Array[int] = []
	for cx: int in _size.x:
		if _char(Vector2i(cx, 0)) == "#":
			cols.append(cx)
	cliff_details = CliffDetails.new()
	cliff_details.name = "CliffDetails"
	cliff_details.z_index = -18
	cliff_details.setup(cols, (bottom + 1) * _tile, _tile)
	add_child(cliff_details)
	if mouth.size != Vector2i.ZERO:
		var arch := _sprite(cfg["recorte"], cfg["boca"])
		arch.name = "DungeonMouth"
		arch.position = Vector2(mouth.position * _tile)
		arch.z_index = -18
		add_child(arch)
		var base := Vector2((mouth.position.x + mouth.size.x / 2.0) * _tile, mouth.end.y * _tile)
		var it := Interactable.new()
		it.name = "DungeonEntrance"
		it.verb = Interactable.Verb.ENTER
		it.reach = 34.0
		it.position = base
		it.bubble_offset = Vector2(0, -40)
		it.used.connect(func() -> void: descend_requested.emit())
		it.tier = Interactable.Tier.STORY
		add_child(it)
		_sign(base - Vector2(0, 70), "SIGN_DUNGEON")
		MouthLandmark.build(self, base)
	if fall.size != Vector2i.ZERO and recipe.has("cascada"):
		var fc: Dictionary = recipe["cascada"]
		for f: String in fc["cuadros"]:
			_fall_frames.append(_region(fc["recorte"], f))
		_fall = _sprite(fc["recorte"], fc["cuadros"][0])
		_fall.name = "Waterfall"
		_fall.position = Vector2(fall.position * _tile)
		_fall.z_index = -17
		add_child(_fall)


## Cuadro de la cascada que toca a los t segundos.
func waterfall_frame(t: float) -> int:
	return int(t * FALL_FPS) % maxi(1, _fall_frames.size())


## Puente de troncos de este a oeste (celdas "Q"): el tablero del puente girado, de orilla a orilla.
func _build_log_bridge() -> void:
	var cells: Array[Vector2i] = []
	for c: Vector2i in _ground:
		if _char(c) == "Q":
			cells.append(c)
	if cells.is_empty():
		return
	var r := Rect2(Vector2(cells[0] * _tile), Vector2.ZERO)
	for c: Vector2i in cells:
		r = r.merge(Rect2(Vector2(c * _tile), Vector2(_tile, _tile)))
	var deck := Node2D.new()
	deck.name = "LogBridge"
	deck.z_index = -16
	add_child(deck)
	var piece: Rect2 = _region("puente", "tablero")
	var x: float = r.position.x - 10.0 + piece.size.y / 2.0
	while x - piece.size.y / 2.0 < r.end.x + 10.0 - 4.0:
		var s := _sprite("puente", "tablero")
		s.centered = true
		s.rotation = PI / 2.0
		s.position = Vector2(minf(x, r.end.x + 10.0 - piece.size.y / 2.0), r.get_center().y).round()
		deck.add_child(s)
		x += piece.size.y - 24.0
	# R3.8b: el mismo remate de piedra en las dos orillas.
	for e: Array in [[r.position.x - 10.0, Vector2.LEFT], [r.end.x + 10.0, Vector2.RIGHT]]:
		var end := BridgeEnd.new().setup(piece.size.x - 8.0, e[1])
		end.name = "BridgeEnd"
		end.position = Vector2(e[0], r.get_center().y).round()
		deck.add_child(end)


## Arma la grilla de caminos (con las colisiones ya registradas) y pone a cada uno donde le toca a esta hora.
func _setup_people() -> void:
	# Si la aldea ya se reemplazó (un go_to enseguida), no hay nada que armar.
	if not is_inside_tree():
		return
	await get_tree().physics_frame
	if not is_inside_tree():
		return
	await get_tree().physics_frame
	if not is_inside_tree():
		return
	_build_grid()
	townsfolk = Townsfolk.new()
	townsfolk.name = "Townsfolk"
	add_child(townsfolk)
	townsfolk.setup(self)


## Si la gente ya está puesta (para los tests).
func people_ready() -> bool:
	return townsfolk != null


## La grilla: una celda es sólida si algo que no se mueve ocupa su centro (casas, árboles, agua, cercas...).
func _build_grid() -> void:
	_grid = AStarGrid2D.new()
	_grid.region = Rect2i(Vector2i.ZERO, _size)
	_grid.cell_size = Vector2(_tile, _tile)
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.update()
	var space: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state
	var q := PhysicsShapeQueryParameters2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(18, 10)
	q.shape = r
	q.collision_mask = WALL_LAYER
	for y: int in _size.y:
		for x: int in _size.x:
			q.transform = Transform2D(0.0, Vector2((x + 0.5) * _tile, (y + 0.5) * _tile + 6.0))
			# La gente también camina por los pasillos (no pisa las plantas).
			var solid: bool = _char(Vector2i(x, y)) == "g" or space.intersect_shape(q, 4).any(func(h: Dictionary) -> bool: return h["collider"] is StaticBody2D)
			_grid.set_point_solid(Vector2i(x, y), solid)


func walkable(p: Vector2) -> bool:
	var c := Vector2i((p / _tile).floor())
	return _grid != null and _grid.is_in_boundsv(c) and not _grid.is_point_solid(c)


## Camino a pie de un punto a otro (los pies), esquivando lo sólido. Vacío si no hay camino.
func path(from: Vector2, to: Vector2) -> PackedVector2Array:
	var a: Vector2i = _free_cell(Vector2i((from / _tile).floor()))
	var b: Vector2i = _free_cell(Vector2i((to / _tile).floor()))
	var cells: Array[Vector2i] = _grid.get_id_path(a, b)
	var out := PackedVector2Array()
	for c: Vector2i in cells.slice(1):
		out.append(Vector2((c.x + 0.5) * _tile, (c.y + 0.5) * _tile + 10.0))
	if not cells.is_empty():
		out.append(to)
	return out


## La celda libre más cercana (las puertas y algunos puntos caen pegados a una pared).
func _free_cell(c: Vector2i) -> Vector2i:
	if _grid.is_in_boundsv(c) and not _grid.is_point_solid(c):
		return c
	for r: int in range(1, 4):
		for dy: int in range(-r, r + 1):
			for dx: int in range(-r, r + 1):
				var n: Vector2i = c + Vector2i(dx, dy)
				if _grid.is_in_boundsv(n) and not _grid.is_point_solid(n):
					return n
	return c


## Frente a la puerta de un lugar: un interior (por su uso en la receta) o "puerta:<letra>".
func place_door(place: String) -> Vector2:
	if place.begins_with("puerta:"):
		return door_front(place.get_slice(":", 1))
	for letter: String in recipe["casas"]:
		if str((recipe["casas"][letter] as Dictionary).get("uso", "")) == place:
			return door_front(letter)
	return _spawn


## La celda del plano de la región en un punto del mundo (el "estás acá" del mapa del menú).
func cell_of(at: Vector2) -> Vector2i:
	return Vector2i((to_local(at) / float(_tile)).floor())


## Dónde aparece el jugador al volver de la mazmorra: la plaza, frente a la fuente.
func plaza_spawn() -> Vector2:
	return _plaza if _plaza != Vector2.ZERO else _spawn


## Lo que rodea a un edificio (tools/mapas/edificios.json → receta): objetos que se paran en su base y efectos
## dibujados por código (alero, chispas, vapor, carteles colgantes, frascos, tendedero, farol grande, torre).
## Las posiciones ("en") son en píxeles desde el pie de la puerta.
func _decorate(door: Vector2, cfg: Dictionary) -> void:
	for d: Dictionary in cfg.get("decor", []):
		var at: Vector2 = door + Vector2(d["en"][0], d["en"][1])
		var node: Node2D
		if d.has("choca"):
			node = _solid(d["recorte"], d["pieza"], at + Vector2(0, 4), Vector2(d["choca"][0], d["choca"][1]), float(d["choca"][0]))
		else:
			node = Node2D.new()
			node.position = at
			node.add_child(_standing(d["recorte"], d["pieza"]))
			add_child(node)
		node.name = "Decor_" + str(d["pieza"])
		if d.has("z"):
			node.z_index = int(d["z"])
		if bool(d.get("luz", false)):
			_add_lamp_light(node, Vector2(0, -70))
	for e: Dictionary in cfg.get("efectos", []):
		var at: Vector2 = door + Vector2(e["en"][0], e["en"][1])
		match str(e["tipo"]):
			"alero":
				var shed := Props.Shed.new()
				shed.name = "Shed"
				shed.width = float(e.get("ancho", 140))
				shed.position = at
				add_child(shed)
			"chispas":
				var sp := Props.Sparks.new()
				sp.name = "AnvilSparks"
				sp.every = float(e.get("cada", 0.9))
				sp.sound = _sfx_stream("anvil")
				sp.position = at
				add_child(sp)
				if e.has("herrero"):
					var smith: StaticBody2D = _npc(door + Vector2(e["herrero"][0], e["herrero"][1]), "herrero", "", func() -> void: smith_requested.emit())
					smith.name = "SmithAtForge"
					var vis: CharacterVisual = smith.get_child(0)
					vis.play("idle", Vector2.RIGHT)
					sp.hit.connect(func() -> void:
						if vis.has_anim("slash"):
							vis.play("slash", Vector2.RIGHT, 1.0, false))
					vis.anim_finished.connect(func(_a: String) -> void: vis.play("idle", Vector2.RIGHT))
			"vapor":
				var st := Props.Steam.new()
				st.name = "Steam"
				st.position = at
				add_child(st)
			"cartel_colgante":
				var hs := Props.HangingSign.new()
				hs.name = "HangingSign" + str(e["icono"]).capitalize()
				hs.back = _sprite("cartel_fondo", "fondo")
				hs.icon = _sprite("cartel_icono", str(e["icono"]))
				hs.position = at
				hs.z_index = 2
				add_child(hs)
			"frascos":
				var fl := Props.FlaskShelf.new()
				fl.name = "FlaskShelf"
				fl.position = at + Vector2(0, 1)
				add_child(fl)
			"tendedero":
				var cl := Props.Clothesline.new()
				cl.name = "Clothesline"
				cl.width = float(e.get("ancho", 90))
				cl.position = at
				add_child(cl)
			"farol_grande":
				var bl := Props.BigLantern.new()
				bl.name = "BigLantern"
				bl.position = at
				bl.z_index = 3
				add_child(bl)
				bl.light = _add_lamp_light(bl, Vector2(0, 14))
			"toldo":
				var aw := Props.Awning.new()
				aw.name = "Awning"
				aw.width = float(e.get("ancho", 64))
				aw.position = at
				aw.z_index = 2
				add_child(aw)
			"secadero":
				# R3.12c: los pescados y la red de Ramiro, colgados de un palo entre dos caballetes.
				var rack := _solid("ribera", "secadero", at, Vector2(104, 10), 104.0)
				rack.name = "FishRack"
				# Es un marco, no un bulto: su sombra es una franja finita al pie.
				for sh: Node in rack.get_children():
					if sh is GroundShadow:
						(sh as GroundShadow).size = Vector2(112, 9)
			"torre":
				var body := StaticBody2D.new()
				body.name = "Tower"
				body.collision_layer = WALL_LAYER
				body.position = at
				var tw := Props.Tower.new()
				tw.width = float(e.get("ancho", 72))
				tw.height = float(e.get("alto", 176))
				body.add_child(tw)
				_rect_shape_local(body, Rect2(-tw.width / 2.0, -26, tw.width, 26))
				_shadow(body, Vector2(tw.width + 10, 16), Vector2(6, -2))
				add_child(body)


## Luz cálida de farol (la misma de los faroles de la calle).
func _add_lamp_light(parent: Node2D, offset: Vector2) -> PointLight2D:
	var cfg: Dictionary = recipe["luz"]["farol"]
	var light := PointLight2D.new()
	light.texture = _light_texture()
	light.color = Color(cfg["color"])
	light.energy = float(cfg["energia"])
	light.texture_scale = float(cfg["escala"])
	light.position = offset
	parent.add_child(light)
	_lamps.append([light, light.energy])
	return light


## El sonido de un efecto del catálogo (data/sounds.json), para reproducirlo con posición.
func _sfx_stream(id: String) -> AudioStream:
	var cat: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/sounds.json"))
	var files: Array = cat.get("sfx", {}).get(id, {}).get("files", [])
	return load(files[0]) if not files.is_empty() else null


## El muelle (celdas "m" sobre el agua): tablones de este a oeste, la punta, un farol al final y el bote atado.
func _build_dock() -> void:
	var cells: Array[Vector2i] = []
	for c: Vector2i in _ground:
		if _char(c) == "m":
			cells.append(c)
	if cells.is_empty():
		return
	var r := Rect2(Vector2(cells[0] * _tile), Vector2.ZERO)
	for c: Vector2i in cells:
		r = r.merge(Rect2(Vector2(c * _tile), Vector2(_tile, _tile)))
	var deck := Node2D.new()
	deck.name = "Dock"
	deck.z_index = -16
	add_child(deck)
	# Piso de tablones compuesto por código (Craft.dock): veta, juntas, clavos, alguno roto.
	var planks := Sprite2D.new()
	planks.name = "DockPlanks"
	planks.texture = ImageTexture.create_from_image(Craft.dock(int(r.size.x) + 12, int(r.size.y), 4242))
	planks.centered = false
	planks.position = r.position - Vector2(6, 0)
	deck.add_child(planks)
	# Pilotes en el agua, con su reflejo y onditas alrededor.
	var x: float = r.position.x + 4
	while x < r.end.x - 4:
		var post := Props.DockPost.new()
		post.position = Vector2(x, r.end.y + 8)
		post.z_index = -1
		deck.add_child(post)
		x += 44.0
	var lamp := _solid("farol", "farol", Vector2(r.position.x + 24, r.position.y + 40), Vector2(10, 6), 10.0)
	lamp.name = "DockLamp"
	_add_lamp_light(lamp, Vector2(0, -70))
	var boat := Props.Boat.new()
	boat.name = "Boat"
	boat.position = Vector2(r.position.x + 70, r.end.y + 22)
	boat.z_index = -15
	add_child(boat)


## El techo que tapa al jugador por completo (cuando pasa por detrás de una casa) se vuelve semitransparente.
func _fade_roofs(delta: float) -> void:
	var p: Node2D = get_tree().get_first_node_in_group(&"player") as Node2D
	if p == null:
		return
	for pair: Array in _roofs:
		var node: Node2D = pair[0]
		var s: Sprite2D = pair[1]
		var hidden: bool = p.global_position.y < node.global_position.y - 2.0 and covers(s, p.global_position + Vector2(0, -18))
		s.modulate.a = move_toward(s.modulate.a, 0.45 if hidden else 1.0, delta * 4.0)


## Si el dibujo del sprite tapa ese punto del mundo (mira el píxel, no el rectángulo: al costado de una casa no se
## aclara nada).
func covers(s: Sprite2D, world: Vector2) -> bool:
	var local: Vector2 = world - s.global_position
	if local.x < 0 or local.y < 0 or local.x >= s.region_rect.size.x or local.y >= s.region_rect.size.y:
		return false
	if s.flip_h:
		local.x = s.region_rect.size.x - 1 - local.x
	var img: Image = _images.get(s.texture)
	if img == null:
		img = s.texture.get_image()
		_images[s.texture] = img
	return img.get_pixelv(Vector2i(s.region_rect.position + local)).a > 0.5


## Si el techo de alguna casa está semitransparente (para los tests).
func roof_faded() -> bool:
	return _roofs.any(func(pair: Array) -> bool: return (pair[1] as Sprite2D).modulate.a < 0.99)


# --- Casas ---

## Casa del modelo de la receta con la puerta en la celda `door`. Cada parte del dibujo se ordena por profundidad
## desde su línea de apoyo (la casa grande en L tiene el ala de la derecha más atrás); choca con la huella de sus
## muros. Las de la casa, la tienda y la herrería tienen cartel y uso.
## Casas armadas por partes (HouseGen): se compone la imagen una vez y se registra como un recorte más.
var _house_gen: HouseGen


func _gen_model(letter: String, g: Dictionary) -> Dictionary:
	if _house_gen == null:
		_house_gen = HouseGen.new(_atlas)
	var out: Dictionary = _house_gen.build(g)
	var img: Image = out["image"]
	var id: String = "gen_casa_" + letter
	_textures[id] = ImageTexture.create_from_image(img)
	_atlas[id] = {"png": "", "piezas": {"casa": [0, 0, img.get_width(), img.get_height()]}}
	var m: Dictionary = out["model"]
	m["recorte"] = id
	return m


func _house(door: Vector2i, letter: String) -> void:
	var cfg: Dictionary = recipe["casas"][letter]
	var m: Dictionary = _gen_model(letter, cfg["gen"]) if cfg.has("gen") else recipe["modelos"][cfg["modelo"]]
	var full: Rect2 = _region(m["recorte"], "casa")
	var w: float = full.size.x
	var flip: bool = bool(cfg.get("espejo", false))
	var dx: float = float(m["puerta"][0])
	if flip:
		dx = w - dx
	var door_world := Vector2((door.x + 0.5) * _tile, (door.y + 1) * _tile)
	var origin: Vector2 = door_world - Vector2(dx, float(m["puerta"][1]))
	var tint: Color = Color(cfg.get("tinte", "#ffffff"))
	for part: Array in m["partes"]:
		var x0: float = float(part[0])
		var x1: float = float(part[1])
		var base_y: float = float(part[2])
		var node := Node2D.new()
		node.name = "House%s_%d" % [letter, int(x0)]
		var s := Sprite2D.new()
		s.texture = _texture(m["recorte"])
		s.region_enabled = true
		s.centered = false
		s.modulate = tint
		if flip:
			s.region_rect = Rect2(full.position.x + x0, full.position.y, x1 - x0, full.size.y)
			s.flip_h = true
			x0 = w - float(part[1])
		else:
			s.region_rect = Rect2(full.position.x + x0, full.position.y, x1 - x0, full.size.y)
		node.position = origin + Vector2(x0, base_y)
		s.position = Vector2(0, -base_y)
		node.add_child(s)
		add_child(node)
		_roofs.append([node, s])
		var glow := DayNight.WindowGlow.new()
		for wr: Array in m.get("ventanas", []):
			var wx: float = w - float(wr[0]) - float(wr[2]) if flip else float(wr[0])
			if wx + float(wr[2]) / 2.0 >= x0 and wx + float(wr[2]) / 2.0 < x0 + (float(part[1]) - float(part[0])):
				glow.rects.append(Rect2(wx - x0, float(wr[1]) - base_y, float(wr[2]), float(wr[3])))
		if not glow.rects.is_empty():
			node.add_child(glow)
			_window_glows.append(glow)
	var body := StaticBody2D.new()
	body.name = "House" + letter
	body.collision_layer = WALL_LAYER
	body.collision_mask = 0
	add_child(body)
	for h: Array in m["huellas"]:
		var hx0: float = w - float(h[2]) if flip else float(h[0])
		var hx1: float = w - float(h[0]) if flip else float(h[2])
		_rect_shape(body, Rect2(origin + Vector2(hx0, float(h[1])), Vector2(hx1 - hx0, float(h[3]) - float(h[1]))))
		# Sombra de contacto al pie de los muros, corrida hacia el sol (abajo a la derecha).
		var y: float = origin.y + float(h[3])
		_shadows.append(PackedVector2Array([Vector2(origin.x + hx0 + 4, y), Vector2(origin.x + hx1 + 6, y), Vector2(origin.x + hx1 + 6, y + 7), Vector2(origin.x + hx0 + 10, y + 7)]))
	if cfg.has("cartel"):
		_sign(door_world - Vector2(0, 84), cfg["cartel"])
	_decorate(door_world, cfg)
	_doors[letter] = door_world
	var place: String = str(cfg.get("uso", ""))
	if place != "":
		var it := Interactable.new()
		it.name = {"casa": "HomeDoor", "tienda": "ShopDoor", "herreria": "SmithDoor"}.get(place, "Door_" + place)
		it.verb = Interactable.Verb.ENTER
		it.reach = 30.0
		it.position = door_world - Vector2(0, 6)
		it.bubble_offset = Vector2(0, -62)
		it.used.connect(func() -> void: enter_requested.emit(place, letter))
		it.tier = Interactable.Tier.SERVICE
		add_child(it)
		if Hours.has_hours(place):
			_hours_board(door_world, place)
	elif cfg.has("dueno"):
		# Vecino sin interior: la puerta está cerrada y al golpear contesta el dueño.
		var knock := Interactable.new()
		knock.name = "Knock_" + letter
		knock.verb = Interactable.Verb.KNOCK
		knock.reach = 30.0
		knock.tier = Interactable.Tier.AMBIENT
		knock.position = door_world - Vector2(0, 6)
		knock.bubble_offset = Vector2(0, -62)
		var owner: Dictionary = cfg["dueno"]
		knock.used.connect(func() -> void: knock_requested.emit(str(owner["nombre"]), str(owner["frase"])))
		add_child(knock)
	if cfg.has("gen") and m.has("chimenea"):
		_smoke_at(origin + Vector2(float(m["chimenea"][0]), float(m["chimenea"][1])), 0.6)
	if place == "herreria":
		_forge(door_world, origin, m, flip, w)


## La herrería: luz de fragua que titila saliendo por la puerta y humo de la chimenea.
func _forge(door_world: Vector2, origin: Vector2, m: Dictionary, flip: bool, w: float) -> void:
	var cfg: Dictionary = recipe["luz"]["fragua"]
	var light := PointLight2D.new()
	light.texture = _light_texture()
	light.color = Color(cfg["color"])
	light.energy = float(cfg["energia"])
	light.texture_scale = float(cfg["escala"])
	light.position = door_world - Vector2(0, 20)
	add_child(light)
	_flicker.append([light, float(cfg["energia"])])
	if not m.has("chimenea"):
		return
	var cx: float = float(m["chimenea"][0])
	if flip:
		cx = w - cx
	_smoke_at(origin + Vector2(cx, float(m["chimenea"][1])))


## Humo que sale de una chimenea (recipe["humo"]): sube, se ensancha y se desvanece.
func _smoke_at(at: Vector2, amount_scale: float = 1.0) -> void:
	var h: Dictionary = recipe["humo"]
	var p := CPUParticles2D.new()
	p.name = "Smoke"
	p.position = at
	p.z_index = 30
	p.amount = maxi(2, int(float(h["cantidad"]) * amount_scale))
	p.lifetime = float(h["vida"])
	p.preprocess = float(h["vida"])
	p.direction = Vector2(0.3, -1)
	p.spread = 12.0
	p.gravity = Vector2(4, -6)
	p.initial_velocity_min = 8.0
	p.initial_velocity_max = 14.0
	p.scale_amount_min = 2.0
	p.scale_amount_max = 4.0
	var sc := Curve.new()
	sc.add_point(Vector2(0, 0.5))
	sc.add_point(Vector2(1, 1.6))
	p.scale_amount_curve = sc
	var base := Color(h["color"])
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
	ramp.colors = PackedColorArray([Color(base, 0.0), Color(base, float(h["alfa"])), Color(base, 0.0)])
	p.color_ramp = ramp
	add_child(p)


# --- Cerca, huerta y decoración del piso ---

func _is_fence(c: Vector2i) -> bool:
	return _char(c) == "f"


## R3.12c: la entrada de un cercado: un hueco de una celda en un tramo horizontal.
func _is_gate(c: Vector2i) -> bool:
	return not _is_fence(c) and _is_fence(c + Vector2i.LEFT) and _is_fence(c + Vector2i.RIGHT) and not _is_fence(c + Vector2i.UP) and not _is_fence(c + Vector2i.DOWN)


## Cerca (R3.12c, tools/arte/cercas.js): una pieza por celda según sus vecinas, con su poste, así los rieles siguen de
## una a otra sin huecos. Se ordena por la base del poste y choca en toda su línea. Los dos postes de la entrada son más
## altos y la tranquera queda abierta contra la cerca: un hueco siempre se lee como entrada.
func _fence(c: Vector2i) -> void:
	var sides: Dictionary = {"l": _is_fence(c + Vector2i.LEFT), "r": _is_fence(c + Vector2i.RIGHT), "u": _is_fence(c + Vector2i.UP), "d": _is_fence(c + Vector2i.DOWN)}
	var key: String = ""
	for k: String in sides:
		if sides[k]:
			key += k
	var node := StaticBody2D.new()
	node.name = "Fence"
	node.add_to_group(&"fences")
	node.collision_layer = WALL_LAYER
	node.position = _cell_center(c) + Vector2(0, FENCE_BASE)
	node.add_child(_standing("cercas", "cerca_%s%s" % [key if key != "" else "sola", "_b" if posmod(c.x * 7 + c.y * 3, 3) == 0 else ""]))
	var half: float = _tile / 2.0
	_rect_shape_local(node, Rect2(-half if sides["l"] else -5.0, -8, (half if sides["l"] else 5.0) + (half if sides["r"] else 6.0), 8))
	if sides["u"]:
		_rect_shape_local(node, Rect2(-5, -_tile, 11, _tile))
	var gate_left: bool = _is_gate(c + Vector2i.LEFT)
	if gate_left or _is_gate(c + Vector2i.RIGHT):
		node.add_child(_standing("cercas", "poste_tranquera"))
	add_child(node)
	if gate_left:
		var leaf := Node2D.new()
		leaf.name = "GateLeaf"
		leaf.add_to_group(&"gate_leaves")
		leaf.position = node.position + Vector2(_tile / 2.0 + 5, 1)
		leaf.add_child(_standing("cercas", "hoja"))
		add_child(leaf)


func _rect_shape_local(body: Node2D, r: Rect2) -> void:
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = r.size
	shape.shape = rect
	shape.position = r.get_center()
	body.add_child(shape)


## Cultivo de una celda sembrada (R3.12c, tools/arte/cultivos.js): el camellón de tierra, que sigue de una celda a otra,
## y encima la planta, con su sombra, metida en la tierra. Qué se siembra: lo de su parcela (recipe.campos) o, en las
## huertas, una hilera de cada cosa. Las plantas chocan (se camina por los pasillos) y se mecen apenas. La tierra arada
## de abajo la dibuja Ground.
func _crop(c: Vector2i) -> void:
	var r := _cell_rng(c)
	var kind: String = ""
	for f: Dictionary in recipe.get("campos", []):
		var e: Array = f["en"]
		if Rect2i(int(e[0]), int(e[1]), int(e[2]), int(e[3])).has_point(c):
			kind = f["cultivo"]
	if kind == "":
		var garden: Array = recipe.get("cultivos_huerta", ["repollo"])
		kind = garden[posmod(c.y / 2 + c.x / 9, garden.size())]
	var left: bool = _char(c + Vector2i.LEFT) == "g"
	var right: bool = _char(c + Vector2i.RIGHT) == "g"
	var ridge: String = ["a", "b", "c"][r.randi() % 3] if left and right else ("der" if left else ("izq" if right else "solo"))
	var foot: Vector2 = _cell_center(c) + Vector2(0, CROP_BASE)
	var mound := _sprite("cultivos", "surco_" + ridge)
	mound.name = "CropMound"
	mound.add_to_group(&"crop_mounds")
	mound.position = foot + Vector2(-_tile / 2.0, -8)
	_floor_deco.add_child(mound)
	var body := StaticBody2D.new()
	body.name = "Crop"
	body.add_to_group(&"crops")
	body.collision_layer = WALL_LAYER
	body.position = foot
	var plant := _standing("cultivos", "%s_%s" % [kind, "a" if posmod(c.x + c.y, 2) == 0 else "b"])
	_tone(plant, r, 0.5)
	body.add_child(plant)
	_rect_shape_local(body, Rect2(-_tile / 2.0 + (0 if left else 4), -9, _tile - (0 if left else 4) - (0 if right else 4), 11))
	add_child(body)
	_sway(plant, 0.35)


## Decoración chata del piso (flores, fardos, nenúfares): no choca y queda debajo de todo lo que se para.
func _deco(recorte: String, pieza: String, center: Vector2, z: int = 0) -> void:
	var s := _sprite(recorte, pieza)
	s.position = (center - s.region_rect.size / 2.0).round()
	s.z_index = z
	_floor_deco.add_child(s)


## Planta alta (juncos) parada en su base: se ordena por profundidad pero no choca.
func _plant_tall(pieza: String, base: Vector2) -> void:
	var node := Node2D.new()
	node.position = base - Vector2(0, 4)
	var s := _standing("plantas", pieza)
	node.add_child(s)
	add_child(node)
	_sway(s, 0.9)


# --- Árboles, arbustos, cosas sólidas, faroles ---

## Árbol: especie según la zona, pieza distinta de las vecinas, espejado y con su tono. Los abedules son el árbol alto
## recoloreado; las "copas" (árboles jóvenes sin tronco a la vista) chocan con su base ancha.
func _tree(base: Vector2, c: Vector2i) -> void:
	var r := _cell_rng(c)
	var kind: String = _tree_kind(c, r) if recipe.has("arboles_zonas") else ""
	var pieza: String
	if kind != "":
		var opts: Array = (recipe["arboles_especies"][kind] as Array).map(func(p: String) -> String: return kind + "/" + p)
		pieza = _varied(c, opts, r).get_slice("/", 1)
	else:
		var kinds: Array = recipe["arboles"]
		pieza = kinds[r.randi() % kinds.size()]
	var body := StaticBody2D.new()
	body.name = "Tree"
	body.collision_layer = WALL_LAYER
	body.position = base - Vector2(0, 6) + Vector2(r.randi_range(-4, 4), r.randi_range(-3, 3))
	var s := _standing("arboles", pieza)
	s.flip_h = r.randf() < 0.5
	_tone(s, r)
	body.add_child(s)
	var stiff: float = 0.6 if kind == "pino" else (0.8 if kind == "copa" else (1.1 if pieza.contains("alto") else 1.0))
	_sway(s, stiff, kind == "abedul")
	wind.trees.append(body.position)
	if kind == "copa":
		_rect_shape_local(body, Rect2(-16, -10, 32, 10))
		_shadow(body, Vector2(60, 16), Vector2(4, -2))
	else:
		_rect_shape_local(body, Rect2(-9, -10, 18, 10))
		_shadow(body, Vector2(44 if kind == "pino" else 52, 14), Vector2(6, -2))
	add_child(body)


func _bush(base: Vector2, c: Vector2i) -> void:
	var r := _cell_rng(c)
	var pieza: String = _varied(c, recipe["arbustos"], r)
	var hit: Array = (recipe.get("arbustos_choque", {}) as Dictionary).get(pieza, [20, 8])
	var body := _solid("plantas", pieza, base + Vector2(r.randi_range(-5, 5), r.randi_range(-3, 3)), Vector2(hit[0], hit[1]), float(hit[0]) + 8.0)
	body.name = "Bush"
	var s := body.get_child(0) as Sprite2D
	s.flip_h = r.randf() < 0.5
	_tone(s, r)
	_sway(s, 0.5)


## Lo mueve el viento (pasto alto, árboles, arbustos, juncos, cultivos): el alto del dibujo dice qué parte es la base.
func _sway(s: Sprite2D, strength: float, birch: bool = false) -> void:
	s.material = Wind.sway_material(s.region_rect.size.y, strength, birch)


## Nunca dos iguales juntos: elige de `options` una pieza que no esté en las celdas de alrededor (radio 2) y la anota.
## Las celdas se arman de arriba a la izquierda, así que cada una mira a las que ya tienen algo.
var _used: Dictionary = {}


func _varied(c: Vector2i, options: Array, r: RandomNumberGenerator) -> String:
	var near: Dictionary = {}
	var touching: Dictionary = {}
	for dy: int in range(-2, 3):
		for dx: int in range(-2, 3):
			var k: Vector2i = c + Vector2i(dx, dy)
			if k != c and _used.has(k):
				near[_used[k]] = true
				if absi(dx) <= 1 and absi(dy) <= 1:
					touching[_used[k]] = true
	var pool: Array = options.filter(func(o: String) -> bool: return not near.has(o))
	# En lo tupido se agotan: por lo menos distinta de las que la tocan.
	if pool.is_empty():
		pool = options.filter(func(o: String) -> bool: return not touching.has(o))
	if pool.is_empty():
		pool = options
	var pick: String = str(pool[r.randi() % pool.size()])
	_used[c] = pick
	return pick


## Un tono propio por planta o roca (más claro, más oscuro, más cálido), para que tampoco se vean copiadas.
func _tone(s: CanvasItem, r: RandomNumberGenerator, amount: float = 1.0) -> void:
	var v: float = 1.0 + r.randf_range(-0.1, 0.06) * amount
	s.modulate = Color(v * (1.0 + r.randf_range(-0.05, 0.03) * amount), v, v * (1.0 - r.randf_range(0.0, 0.12) * amount))


## Especie de árbol según la zona (recipe["arboles_zonas"]: la primera que corresponde, con sus pesos).
func _tree_kind(c: Vector2i, r: RandomNumberGenerator) -> String:
	for z: Dictionary in recipe["arboles_zonas"]:
		if z.has("cerca_agua") and not _water_within(c, int(z["cerca_agua"])):
			continue
		if z.has("hasta_y") and c.y > int(z["hasta_y"]):
			continue
		var w: Dictionary = z["pesos"]
		return _weighted(w.keys(), w.values(), r)
	return "claro"


func _water_within(c: Vector2i, radius: int) -> bool:
	for dy: int in range(-radius, radius + 1):
		for dx: int in range(-radius, radius + 1):
			if _ground.get(c + Vector2i(dx, dy), "") == "agua":
				return true
	return false


# --- Flora del hito 4 (recipe["flora"]): cada celda sortea con su propio generador, así agregar flora no cambia
# los árboles ni las flores de antes ---

func _cell_rng(c: Vector2i) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash(c) ^ 0x5eed
	return r


func _pick(r: RandomNumberGenerator, list: Array) -> String:
	return str(list[r.randi() % list.size()])


## Manchón de flores silvestres: todas del color de su manchón (recipe["flora_manchones"]: el más cercano), más tupidas
## en el centro y ralas en el borde, así se leen como manchones con pasto limpio entre medio.
func _wildflowers(c: Vector2i) -> void:
	var r := _cell_rng(c)
	var color: String = "amarilla"
	var near: float = 99.0
	var radius: float = 2.0
	for m: Dictionary in recipe.get("flora_manchones", []):
		var d: float = Vector2(c).distance_to(Vector2(m["en"][0], m["en"][1]))
		if d < near:
			near = d
			color = m["color"]
			radius = float(m["r"])
	var density: float = clampf(1.0 - near / maxf(radius, 1.0), 0.2, 1.0)
	var kinds: Array = ["a", "b", "c", "d"]
	for i: int in 1 + int(density * 5.0):
		_deco("silvestres", color + "_" + _pick(r, kinds), _cell_center(c) + Vector2(r.randi_range(-13, 13), r.randi_range(-12, 12)))


## Pasto alto: se para y se ordena por profundidad, no choca y lo mueve el viento.
func _grass_tall(base: Vector2, c: Vector2i) -> void:
	var r := _cell_rng(c)
	var node := Node2D.new()
	node.position = base + Vector2(r.randi_range(-12, 12), -2 - r.randi_range(0, 12))
	var s := _standing("pasto_alto", _pick(r, recipe["flora"]["pasto_alto"]))
	s.flip_h = r.randf() < 0.5
	node.add_child(s)
	add_child(node)
	_sway(s, 0.8)


## Hongos al pie de los árboles: chicos y en ramo casi siempre, alguno grande de color.
func _mushroom(base: Vector2, c: Vector2i) -> void:
	var r := _cell_rng(c)
	var kinds: Dictionary = recipe["flora"]["hongos"]
	var node := Node2D.new()
	node.position = base + Vector2(r.randi_range(-8, 8), -6 - r.randi_range(0, 10))
	node.add_child(_standing("hongos", _pick(r, kinds["grandes"] if r.randf() < 0.25 else kinds["chicos"])))
	add_child(node)


func _pebbles(c: Vector2i) -> void:
	var r := _cell_rng(c)
	_deco("rocas", _pick(r, recipe["flora"]["piedritas"]), _cell_center(c) + Vector2(r.randi_range(-8, 8), r.randi_range(-6, 6)))


## Roca que choca con su base (el ancho y el fondo de cada una están en la receta).
func _rock(base: Vector2, c: Vector2i) -> void:
	var r := _cell_rng(c)
	var rocks: Dictionary = recipe["flora"]["rocas"]
	var pieza: String = _varied(c, rocks.keys(), r)
	var hit: Array = rocks[pieza]
	var body := _solid("rocas", pieza, base, Vector2(hit[0], hit[1]), float(hit[0]) + 4.0)
	body.name = "Rock"
	(body.get_child(0) as Sprite2D).flip_h = r.randf() < 0.5
	_tone(body.get_child(0) as Sprite2D, r, 0.6)


## Tronco caído: el tronco suelto de la hoja de árboles, acostado (girado justo 90°, sigue nítido).
func _log(base: Vector2, c: Vector2i) -> void:
	var r := _cell_rng(c)
	var body := StaticBody2D.new()
	body.name = "Log"
	body.collision_layer = WALL_LAYER
	body.position = base + Vector2(_tile / 2.0, -6)
	var s := _sprite("troncos", "tronco")
	s.centered = true
	s.rotation = PI / 2.0 if r.randf() < 0.5 else -PI / 2.0
	# La pieza tiene 4 px de aire a cada lado: el tronco apoya en su sombra.
	s.position = Vector2(0, -s.region_rect.size.x / 2.0 + 4.0)
	body.add_child(s)
	var len_: float = s.region_rect.size.y
	_rect_shape_local(body, Rect2(-len_ / 2.0 + 4, -14, len_ - 8, 14))
	_shadow(body, Vector2(len_ - 4, 9), Vector2(3, -1))
	add_child(body)


## Fardo de heno con volumen (Craft.bale): cara de arriba con luz, frente en sombra, hilos y paja suelta; choca.
func _bale(base: Vector2, c: Vector2i) -> void:
	var r := _cell_rng(c)
	var body := StaticBody2D.new()
	body.name = "HayBale"
	body.collision_layer = WALL_LAYER
	body.position = base + Vector2(r.randi_range(-6, 6), -6)
	var s := Sprite2D.new()
	s.texture = ImageTexture.create_from_image(Craft.bale(hash(c)))
	s.centered = false
	s.position = Vector2(-16, -26)
	s.flip_h = r.randf() < 0.5
	body.add_child(s)
	_rect_shape_local(body, Rect2(-13, -9, 26, 9))
	_shadow(body, Vector2(34, 9), Vector2(3, -1))
	add_child(body)


## Cerco de arbustos tupidos alrededor del estanque escondido: choca con toda la celda (no hay huecos para pasar) y
## no se arma si las piedras rúnicas ya se resolvieron.
var hedges: Array[Node2D] = []
## Dónde va cada arbusto del cerco (también si ya se abrió): ahí queda el pedazo de corazón del estanque.
var hedge_spots: Array[Vector2] = []


func _hedge(base: Vector2, c: Vector2i) -> void:
	hedge_spots.append(base)
	if bool(Progress.secrets.get("runas", false)):
		return
	var r := _cell_rng(c)
	var body := _solid("plantas", _pick(r, ["arbusto_a", "redondo", "matas", "matas_b"]), base, Vector2(32, 30), 34.0)
	body.name = "Hedge"
	var s := body.get_child(0) as Sprite2D
	s.flip_h = r.randf() < 0.5
	_tone(s, r, 0.5)
	_sway(s, 0.4)
	hedges.append(body)


## Roca marrón al pie del acantilado (Rocks, Cliffs de LPC Revised), distinta de sus vecinas.
func _cliff_rock(base: Vector2, c: Vector2i) -> void:
	var r := _cell_rng(c)
	var rocks: Dictionary = recipe["acantilado"]["rocas"]
	var pieza: String = _varied(c, rocks.keys(), r)
	var hit: Array = rocks[pieza]
	var body := _solid("rocas_acantilado", pieza, base + Vector2(r.randi_range(-6, 6), r.randi_range(-8, 0)), Vector2(hit[0], hit[1]), float(hit[0]) + 4.0)
	body.name = "CliffRock"
	(body.get_child(0) as Sprite2D).flip_h = r.randf() < 0.5
	_tone(body.get_child(0) as Sprite2D, r, 0.5)


func _stump(base: Vector2, c: Vector2i) -> void:
	var body := _solid("troncos", "tocon", base, Vector2(38, 12), 40.0)
	body.name = "Stump"
	(body.get_child(0) as Sprite2D).flip_h = _cell_rng(c).randf() < 0.5


func _dead_tree(base: Vector2, c: Vector2i) -> void:
	var body := StaticBody2D.new()
	body.name = "DeadTree"
	body.collision_layer = WALL_LAYER
	body.position = base - Vector2(0, 6)
	var s := _standing("troncos", "seco")
	s.flip_h = _cell_rng(c).randf() < 0.5
	body.add_child(s)
	_sway(s, 0.4)
	_rect_shape_local(body, Rect2(-9, -10, 18, 10))
	_shadow(body, Vector2(40, 12), Vector2(6, -2))
	add_child(body)


## Algo que se para en el piso y choca con toda su base (`hit`: ancho y fondo), con su sombra debajo.
func _solid(recorte: String, pieza: String, base: Vector2, hit: Vector2, shadow_w: float) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.collision_layer = WALL_LAYER
	body.position = base - Vector2(0, 4)
	body.add_child(_standing(recorte, pieza))
	_rect_shape_local(body, Rect2(-hit.x / 2.0, -hit.y, hit.x, hit.y))
	_shadow(body, Vector2(shadow_w, maxf(6.0, shadow_w / 3.5)), Vector2(3, -1))
	add_child(body)
	return body


## R3.5: piezas sueltas de la receta ("sueltos": recorte, pieza, "en" con la base en celdas y "choca"): macetas,
## canastas y baldes que dan la capa chica a la plaza y la plazoleta, sin una letra propia en el plano.
func _build_loose() -> void:
	for d: Dictionary in recipe.get("sueltos", []):
		var hit := Vector2(float(d["choca"][0]), float(d["choca"][1]))
		var body := _solid(str(d["recorte"]), str(d["pieza"]), Vector2(float(d["en"][0]), float(d["en"][1])) * _tile, hit, hit.x + 4.0)
		body.name = "Loose_" + str(d["pieza"])


func _shadow(parent: Node2D, size: Vector2, offset: Vector2) -> void:
	var sh := GroundShadow.new()
	sh.size = size
	sh.alpha = float(recipe["sombras"]["alfa"])
	sh.moves = false
	sh.position = offset
	parent.add_child(sh)


func _lamp(base: Vector2) -> void:
	var body := _solid("farol", "farol", base, Vector2(10, 8), 16.0)
	body.name = "Lamp"
	var cfg: Dictionary = recipe["luz"]["farol"]
	var light := PointLight2D.new()
	light.texture = _light_texture()
	light.color = Color(cfg["color"])
	light.energy = float(cfg["energia"])
	light.texture_scale = float(cfg["escala"])
	light.position = Vector2(0, -70)
	body.add_child(light)
	_lamps.append([light, light.energy])


## Una luz chica de noche sobre algo que se agrega después de armar la aldea (el cofre de la plaza), con los valores
## de `recipe.luz[key]` (`alto`: cuánto más arriba del pie). Se prende y se apaga con los faroles.
func add_night_light(on: Node2D, key: String) -> PointLight2D:
	var cfg: Dictionary = recipe["luz"].get(key, recipe["luz"]["farol"])
	var light := PointLight2D.new()
	light.name = "NightLight"
	light.texture = _light_texture()
	light.color = Color(cfg["color"])
	light.energy = float(cfg["energia"])
	light.texture_scale = float(cfg["escala"])
	light.position = Vector2(0, -float(cfg.get("alto", 0)))
	on.add_child(light)
	_lamps.append([light, light.energy])
	light.visible = false
	return light


func _anvil(base: Vector2) -> void:
	var body := StaticBody2D.new()
	body.name = "Anvil"
	body.collision_layer = WALL_LAYER
	body.position = base - Vector2(0, 4)
	var s := Sprite2D.new()
	s.texture = ANVIL_TEX
	s.centered = false
	s.position = Vector2(-16, -24)
	body.add_child(s)
	_rect_shape_local(body, Rect2(-10, -8, 20, 8))
	_shadow(body, Vector2(22, 6), Vector2(3, -1))
	add_child(body)


func _light_texture() -> GradientTexture2D:
	var grad := Gradient.new()
	grad.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 128
	tex.height = 128
	return tex


# --- Gente ---

## Un NPC parado, con su cartel (si tiene; los de la tienda y la herrería ya están sobre sus casas). Se usa de cerca con el botón de acción (hablar): nada se abre solo.
func _npc(base: Vector2, character: String, sign_key: String, action: Callable) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.name = character.capitalize()
	body.collision_layer = WALL_LAYER
	body.position = base - Vector2(0, 4)
	var visual := CharacterVisual.new()
	body.add_child(visual)
	visual.build(character)
	visual.play("idle", Vector2.DOWN)
	_rect_shape_local(body, Rect2(-8, -8, 16, 8))
	var it := Interactable.new()
	it.name = "Talk_" + character
	it.verb = Interactable.Verb.TALK
	it.reach = 40.0
	it.position = Vector2(0, 4)
	it.used.connect(action)
	body.add_child(it)
	add_child(body)
	if sign_key != "":
		_sign(body.position + Vector2(0, -84), sign_key)
	return body


## Los aldeanos de la receta, con su rutina, sus frases (data/npcs.json) y sus compañeros de charla.
func _spawn_villagers() -> void:
	var npcs: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(NPCS_PATH))
	var by_id: Dictionary = {}
	for cfg: Dictionary in recipe.get("aldeanos", []):
		var v := Villager.new()
		v.id = cfg["id"]
		v.name = "Villager_" + v.id
		v.character = (npcs.get(v.id, {}) as Dictionary).get("personaje", v.id)
		v.routine = cfg["rutina"]
		v.phrases = (npcs.get(v.id, {}) as Dictionary).get("frases", [])
		v.pause = float(cfg.get("pausa", 2.5))
		if cfg.has("mira"):
			v.look = Vector2(cfg["mira"][0], cfg["mira"][1])
		var pts: Array[Vector2] = []
		for p: Array in cfg.get("puntos", []):
			pts.append(_feet(Vector2i(int(p[0]), int(p[1]))))
		v.points = pts
		var at: Vector2i = Vector2i(int(cfg["lugar"][0]), int(cfg["lugar"][1])) if cfg.has("lugar") else Vector2i(int(cfg["puntos"][0][0]), int(cfg["puntos"][0][1]))
		v.position = _feet(at)
		if v.routine == "sentarse":
			# Sentado en el banco: un poco más abajo que su base, para quedar delante del banco.
			v.position = _cell_center(at) + Vector2(0, _tile / 2.0 - 2)
		v.talk_requested.connect(func(id: String) -> void: talk_requested.emit(id))
		add_child(v)
		villagers.append(v)
		by_id[v.id] = v
	for cfg: Dictionary in recipe.get("aldeanos", []):
		if cfg.has("con") and by_id.has(cfg["con"]):
			(by_id[cfg["id"]] as Villager).partner = by_id[cfg["con"]]


func _feet(c: Vector2i) -> Vector2:
	return _cell_center(c) + Vector2(0, 10)


func _entrance(base: Vector2) -> void:
	var s := Sprite2D.new()
	s.texture = ENTRANCE_TEX
	s.centered = false
	s.position = base - Vector2(32, 48)
	s.z_index = -18
	add_child(s)
	var it := Interactable.new()
	it.name = "DungeonEntrance"
	it.verb = Interactable.Verb.ENTER
	it.reach = 30.0
	it.position = base - Vector2(0, 14)
	it.bubble_offset = Vector2(0, -44)
	it.used.connect(func() -> void: descend_requested.emit())
	it.tier = Interactable.Tier.STORY
	add_child(it)
	_sign(base - Vector2(0, 58), "SIGN_DUNGEON")


## Tablita clavada al lado de la puerta de un local con su horario ("8 a 19"). Cerrado, el texto se apaga a rojo.
## Se ordena 1 px debajo del pie de la puerta: queda sobre la pared y quien pasa por delante la tapa.
func _hours_board(door_world: Vector2, place: String) -> void:
	var board := Node2D.new()
	board.name = "HoursSign_" + place
	board.position = door_world + Vector2(0, 1)
	var text: String = Hours.text(place)
	var w: float = ceilf(UiText.font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiText.SIZE).x) + 10.0
	var at: Array = Hours.data()[place]["cartel"]
	var r := Rect2(float(at[0]) - w / 2.0, float(at[1]), w, 18)
	r.position = r.position.round()
	board.draw.connect(func() -> void:
		board.draw_rect(r.grow(1), Color(0.18, 0.11, 0.07))
		board.draw_rect(r, Color(0.52, 0.34, 0.2))
		board.draw_rect(Rect2(r.position, Vector2(r.size.x, 2)), Color(0.64, 0.45, 0.28))
		board.draw_rect(Rect2(r.position + Vector2(3, r.size.y - 2), Vector2(r.size.x - 6, 1)), Color(0.36, 0.22, 0.13)))
	var l := UiText.label(text, UiText.SIZE, HOURS_OPEN, 0)
	l.name = "Text"
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.size = r.size
	l.position = r.position
	board.add_child(l)
	add_child(board)
	_hour_boards.append([l, place])


## Cartel flotante con el nombre del lugar (texto claro con contorno oscuro, siempre arriba de todo).
## Color de cartel por jerarquía (R2.1): la historia en dorado, los servicios en blanco cálido y el resto apagado.
const SIGN_STORY: Array[String] = ["SIGN_DUNGEON", "SIGN_ELDER_HOME", "SIGN_HOME", "SIGN_SIMON"]
const SIGN_SERVICE: Array[String] = ["SIGN_SHOP", "SIGN_SMITH", "SIGN_INN", "SIGN_INES"]


static func sign_color(key: String) -> Color:
	if key in SIGN_STORY:
		return Color(1.0, 0.82, 0.36)
	if key in SIGN_SERVICE:
		return Color(1.0, 0.95, 0.82)
	return Color(0.78, 0.76, 0.72)


func _sign(center: Vector2, key: String) -> Label:
	var l := UiText.label(tr(key), UiText.SIZE, sign_color(key))
	l.name = "Sign_" + key
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(140, 16)
	l.position = (center - Vector2(70, 8)).round()
	l.z_index = 40
	l.z_as_relative = false
	add_child(l)
	_signs.append(l)
	return l


# --- Bordes y ambiente ---

func _build_bounds() -> void:
	var body := StaticBody2D.new()
	body.name = "Bounds"
	body.collision_layer = WALL_LAYER
	add_child(body)
	var b: Rect2 = bounds()
	for r: Rect2 in [Rect2(b.position.x - 32, b.position.y - 32, b.size.x + 64, 32 + 40), Rect2(b.position.x - 32, b.end.y - 8, b.size.x + 64, 40), Rect2(b.position.x - 32, b.position.y, 40, b.size.y), Rect2(b.end.x - 8, b.position.y, 40, b.size.y)]:
		_rect_shape(body, r)


func _build_ambient() -> void:
	var ambient := CanvasModulate.new()
	ambient.color = Color(recipe["luz"]["ambiente"])
	add_child(ambient)
	add_child(wind)
	water_life = WaterLife.new()
	var deep: Array[Vector2i] = []
	for c: Vector2i in _ground:
		if _ground[c] == "agua" and _deep(c):
			deep.append(c)
	water_life.setup(deep, _tile, _vida["agua"])
	add_child(water_life)
	if _fall:
		var fw: float = _fall.region_rect.size.x
		water_life.add_waterfall(_fall.position + Vector2(fw / 2.0, _fall.region_rect.size.y), fw)
	var animals: Dictionary = _vida["animales"]
	var flowers: Array[Vector2i] = []
	var lake: Array[Vector2i] = []
	for y: int in _size.y:
		for x: int in _size.x:
			if ",v".contains(_rows[y][x]):
				flowers.append(Vector2i(x, y))
	for c: Vector2i in deep:
		if c.x < int(animals["lago_hasta_x"]):
			lake.append(c)
	critters = Critters.new()
	critters.setup(self, animals, flowers, lake)
	add_child(critters)
	secrets = Secrets.new()
	secrets.setup(self, recipe.get("secretos", []))
	add_child(secrets)
	fishing = Fishing.new()
	fishing.setup(self)
	add_child(fishing)
	# R3.2: el clima del día (lluvia y nublado se ven; cambian qué peces pican).
	var weather := Weather.new()
	weather.name = "Weather"
	weather.water = water_life
	add_child(weather)
	quest_world = QuestWorld.new()
	quest_world.setup(self)
	add_child(quest_world)
	day_night = DayNight.new()
	day_night.name = "DayNight"
	day_night.ambient = ambient
	day_night.lamps = _lamps
	day_night.windows = _window_glows
	var shadows := Node2D.new()
	shadows.name = "BuildingShadows"
	shadows.z_index = -18
	var alpha: float = float(recipe["sombras"]["alfa"])
	shadows.draw.connect(func() -> void:
		for poly: PackedVector2Array in _shadows:
			shadows.draw_colored_polygon(poly, Color(0.05, 0.03, 0.08, alpha)))
	add_child(shadows)
	var cfg: Dictionary = recipe["polen"]
	var p := CPUParticles2D.new()
	p.name = "Pollen"
	p.z_index = 50
	var area: Rect2 = bounds()
	p.position = area.get_center()
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = area.size / 2.0
	p.amount = int(cfg["cantidad"])
	p.lifetime = float(cfg["vida"])
	p.preprocess = float(cfg["vida"])
	p.direction = Vector2(1, -0.3)
	p.spread = 60.0
	p.gravity = Vector2(0, 1.5)
	p.initial_velocity_min = float(cfg["velocidad"]) * 0.4
	p.initial_velocity_max = float(cfg["velocidad"])
	var base := Color(cfg["color"])
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.3, 0.7, 1.0])
	ramp.colors = PackedColorArray([Color(base, 0.0), Color(base, float(cfg["alfa"])), Color(base, float(cfg["alfa"])), Color(base, 0.0)])
	p.color_ramp = ramp
	add_child(p)
	day_night.pollen = p
	add_child(day_night)
