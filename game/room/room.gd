class_name Room
extends Node2D
## Sala armada desde un plano de texto (data/rooms/*.txt) y una receta (data/rooms/recetas/*.json).
## Plano: # pared, . piso, T antorcha (en una pared), P columna (en el piso: es su base), S jugador, E enemigo.
## La receta dice qué tiles, manchas, decoración, luz, polvo y viñeta usa; la misma receta sirve para otras salas.
## Capas (de abajo hacia arriba): piso, manchas, sombras de pared, caras de pared, cosas colgadas en la pared; después,
## ordenados por Y con los personajes, columnas, barriles y cajas; los topes de pared (TOPS_Z) y lo que cuelga de ellos
## (ON_TOPS_Z); arriba de todo, el polvo.

const WALL_LAYER: int = 1
## R3.12a: los topes de pared (los costados y la pared de abajo) van arriba de los personajes: lo que se arrima a una
## pared nunca queda dibujado encima de ella. Lo que cuelga de un tope (antorchas de costado, marcos de las puertas,
## detalles de pared) va un paso más arriba.
const TOPS_Z: int = 4
const ON_TOPS_Z: int = 5
const TILES_PATH: String = "res://data/art/tiles.json"

@export_file("*.txt") var layout_path: String = "res://data/rooms/piso2.txt"
@export_file("*.json") var recipe_path: String = "res://data/rooms/recetas/mazmorra.json"
## Semilla propia de esta sala (si es -1, la de la receta).
@export var seed_override: int = -1
## Para las salas de un piso de la mazmorra (DungeonFloor): el plano ya armado (con los huecos de las puertas), la
## receta ya leída, la variante de decoración de la plantilla ({"semilla", "sin": piezas que no van}), celdas donde no
## va decoración (delante de las puertas) y si pone su propio ambiente (el piso pone uno solo para todas las salas).
var layout_text: PackedStringArray = []
var recipe_data: Dictionary = {}
var variant: Dictionary = {}
var reserved_extra: Array[Vector2i] = []
## M5.2: rieles de la mina, [x0, y0, x1, y1] en celdas locales (horizontales o verticales, de punta a punta). Se dibujan
## en el piso (recorte "minas", riel_h y riel_v) y la decoración no va encima.
var rails: Array = []
var own_ambient: bool = true
## R3.8b: celdas (de la sala) del hueco de un muro falso o una pared agrietada cerrados. Se dibujan con la pared de la
## sala (mismo ladrillo, tinte, normales, tope y sombra) hasta que se abren (`unseal`). No chocan: choca la puerta.
var sealed: Dictionary = {}
## R3.8c: columnas de la pared norte con una lectura (ahí no va decoración colgada).
var lore_columns: Array[int] = []

var recipe: Dictionary
var _tile: int = 32
var _rows: PackedStringArray
var _size: Vector2i
var _player_spawn: Vector2
var _enemy_spawns: Array[Vector2] = []
var _spawns: Dictionary = {} # letra del plano -> Array[Vector2]
var _exits: Dictionary = {} # X escalera, O portal -> posición
var _reserved: Array[Vector2i] = [] # celdas donde no va decoración que choca (spawns, columnas)
var _occupied: Dictionary = {} # celda -> true (decoración ya puesta)
var _atlas: Dictionary
var _textures: Dictionary = {}
var _rng := RandomNumberGenerator.new()
var _torches: Array[Dictionary] = [] # {sprite, frames, t}
var _solid_decor: Array[StaticBody2D] = []
## M5.1: resplandores de la decoración que brilla (hongos de la gruta): {sprite, base, t}.
var _glows: Array[Dictionary] = []
## M5.1: cuánta luz queda (1 todo prendido, 0 apagón). Lo baja DungeonFloor en la sala del apagón.
var light_level: float = 1.0
var _dark: ColorRect


func _ready() -> void:
	y_sort_enabled = true
	_atlas = JSON.parse_string(FileAccess.get_file_as_string(TILES_PATH))
	recipe = recipe_data.duplicate(true) if not recipe_data.is_empty() else JSON.parse_string(FileAccess.get_file_as_string(recipe_path))
	# M5.1: arte propio que no sale del importador (hongos de pared de la gruta), con la misma forma que tiles.json.
	_atlas.merge(recipe.get("atlas_extra", {}), true)
	if variant.has("sin"):
		var drop: Array = variant["sin"]
		recipe["decoracion"] = (recipe["decoracion"] as Array).filter(func(r: Dictionary) -> bool: return not drop.has(r["pieza"]))
		recipe["manchas"] = (recipe.get("manchas", []) as Array).filter(func(r: Dictionary) -> bool: return not drop.has(r["pieza"]))
	# R2.3: la identidad de cada sala suma decoración propia ("con") y su propio desgaste del piso.
	if variant.has("con"):
		(recipe["decoracion"] as Array).append_array(variant["con"])
	if variant.has("con_manchas"):
		(recipe["manchas"] as Array).append_array(variant["con_manchas"])
	if variant.has("desgaste") and recipe.has("desgaste"):
		(recipe["desgaste"] as Dictionary).merge(variant["desgaste"], true)
	if not layout_text.is_empty():
		_rows = layout_text.duplicate()
	else:
		_rows = FileAccess.get_file_as_string(layout_path).strip_edges().split("\n")
	for i in _rows.size():
		_rows[i] = _rows[i].strip_edges()
	_size = Vector2i(_rows[0].length(), _rows.size())
	_rng.seed = seed_override if seed_override >= 0 else int(variant.get("semilla", recipe.get("semilla", 1)))
	_reserved.append_array(reserved_extra)
	_read_markers()
	_build_floor()
	_build_walls()
	_build_wear()
	_build_decals()
	_build_rails()
	_build_pillars()
	_build_torches()
	_build_decor()
	_build_ambient()


func bounds() -> Rect2:
	return Rect2(Vector2.ZERO, Vector2(_size * _tile))


## Rectángulo del piso caminable (sin paredes): para limitar la cámara y el polvo.
func floor_bounds() -> Rect2:
	var r := Rect2()
	var first := true
	for y: int in _size.y:
		for x: int in _size.x:
			if _is_floor(Vector2i(x, y)):
				var cell := Rect2(Vector2(x, y) * _tile, Vector2(_tile, _tile))
				r = cell if first else r.merge(cell)
				first = false
	return r


func player_spawn() -> Vector2:
	return _player_spawn


## Todos los lugares de aparición de enemigos (de cualquier tipo).
func enemy_spawns() -> Array[Vector2]:
	return _enemy_spawns


## Lugares por letra del plano: E esqueleto, M murciélago, B baba, D muñeco de práctica.
func spawns() -> Dictionary:
	return _spawns


## Salidas del plano: "X" escalera para bajar, "O" portal a la aldea.
func exits() -> Dictionary:
	return _exits


## Barriles, cajas y demás decoración que choca.
func solid_decor() -> Array[StaticBody2D]:
	return _solid_decor


func vignette() -> Dictionary:
	return recipe.get("vineta", {})


func _process(delta: float) -> void:
	for t: Dictionary in _torches:
		t["t"] += delta
		var frames: Array = t["frames"]
		var f: int = int(t["t"] * float(recipe["antorcha"]["fps"])) % frames.size()
		(t["sprite"] as Sprite2D).region_rect = frames[f]
		var noise: FastNoiseLite = t["noise"]
		var cfg: Dictionary = recipe["antorcha"]["luz"]
		var k: float = 1.0 + noise.get_noise_1d(t["t"] * 9.0) * float(cfg["titileo"]) * 2.0
		if t.has("glow"):
			(t["glow"] as Sprite2D).modulate.a = float(t["base"]) * k * light_level
			(t["wall_glow"] as Sprite2D).modulate.a = float(t["base"]) * k * light_level
		if t.has("light"):
			(t["light"] as PointLight2D).energy = float(t.get("light_base", cfg["energia"])) * k * light_level
	# Los hongos laten despacio, cada uno a su ritmo.
	for g: Dictionary in _glows:
		g["t"] += delta
		(g["sprite"] as Sprite2D).modulate.a = float(g["base"]) * (0.85 + 0.15 * sin(float(g["t"]) * 1.7)) * light_level
	if _dark:
		_dark.color.a = (1.0 - light_level) * float(recipe.get("apagon_sombra", 0.55))
		# Los topes están arriba de la sombra: se oscurecen igual.
		var k: float = 1.0 - _dark.color.a
		(get_node("WallTops") as Node2D).modulate = Color(k, k, k)


## M5.1, sala del apagón: oscurece el piso y las paredes (los personajes y los avisos quedan claros, arriba de la
## sombra) y baja las luces. 1 todo prendido, 0 apagado.
func set_light_level(k: float) -> void:
	light_level = clampf(k, 0.0, 1.0)
	if _dark == null and light_level < 1.0:
		_dark = ColorRect.new()
		_dark.name = "Blackout"
		_dark.color = Color(0, 0, 0, 0)
		_dark.size = Vector2(_size * _tile)
		_dark.z_index = -14
		_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_dark)


# --- Plano ---

func _char(c: Vector2i) -> String:
	if c.x < 0 or c.y < 0 or c.x >= _size.x or c.y >= _size.y:
		return "#"
	return _rows[c.y][c.x]


func _is_wall(c: Vector2i) -> bool:
	var ch: String = _char(c)
	return ch == "#" or ch == "T"


func _is_floor(c: Vector2i) -> bool:
	return not _is_wall(c)


## 0, 1 o 2 si la celda es cara de pared (fila de arriba, del medio o de abajo); -1 si no.
func _face_row(c: Vector2i) -> int:
	if not _is_wall(c):
		return -1
	for k in 3:
		var below := c + Vector2i(0, k + 1)
		var all_wall := true
		for j in k:
			all_wall = all_wall and _is_wall(c + Vector2i(0, j + 1))
		if all_wall and _is_floor(below):
			return 2 - k
	return -1


func _cell_center(c: Vector2i) -> Vector2:
	return (Vector2(c) + Vector2(0.5, 0.5)) * _tile


func _read_markers() -> void:
	for y: int in _size.y:
		for x: int in _size.x:
			var c := Vector2i(x, y)
			match _char(c):
				"S":
					_player_spawn = _cell_center(c)
					_reserved.append(c)
				"E", "M", "B", "D", "J", "W", "I", "g", "w", "c", "a", "t", "j", "k":
					_enemy_spawns.append(_cell_center(c))
					if not _spawns.has(_char(c)):
						_spawns[_char(c)] = [] as Array[Vector2]
					(_spawns[_char(c)] as Array[Vector2]).append(_cell_center(c))
					_reserved.append(c)
				"P", "C", "L", "q", "o", "r", "v", "h", "d", "m", "f":
					_reserved.append(c)
				"X", "O", "^":
					_exits[_char(c)] = _cell_center(c)
					_reserved.append(c)


# --- Texturas y piezas ---

func _texture(recorte: String) -> Texture2D:
	if not _textures.has(recorte):
		_textures[recorte] = load(_atlas[recorte]["png"])
	return _textures[recorte]


func _rect(recorte: String, pieza: String) -> Rect2:
	var p: Array = _atlas[recorte]["piezas"][pieza]
	return Rect2(p[0], p[1], p[2], p[3])


func _sprite(recorte: String, pieza: String) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = _texture(recorte)
	s.region_enabled = true
	s.region_rect = _rect(recorte, pieza)
	return s


# --- Piso ---

func _build_floor() -> void:
	var cfg: Dictionary = recipe["piso"]
	var ts := TileSet.new()
	ts.tile_size = Vector2i(_tile, _tile)
	var sources: Dictionary = {}
	for rec: String in [cfg["recorte"], cfg["rotas"]["recorte"]]:
		if not sources.has(rec):
			sources[rec] = _add_source(ts, rec)
	var layer := TileMapLayer.new()
	layer.name = "Floor"
	layer.tile_set = ts
	layer.z_index = -20
	# M5.4a: "tinte" oscurece o tiñe el piso entero (el piso tallado de la Cámara es claro de origen).
	layer.modulate = Color(str(cfg.get("tinte", "#ffffff")))
	add_child(layer)
	var tiles: Array = cfg["tiles"]
	var weights: Array = cfg["pesos"]
	var total: float = 0.0
	for w: float in weights:
		total += w
	var broken: Dictionary = cfg["rotas"]
	var shade: Dictionary = cfg.get("tonos", {})
	var shade_noise := FastNoiseLite.new()
	if shade:
		shade_noise.seed = _rng.randi()
	shade_noise.frequency = float(shade.get("frecuencia", 0.1))
	for y: int in _size.y:
		for x: int in _size.x:
			var c := Vector2i(x, y)
			if not _is_floor(c):
				continue
			if _rng.randf() < float(broken["prob"]) and not c in _reserved:
				var b: String = broken["tiles"][_rng.randi() % broken["tiles"].size()]
				layer.set_cell(c, sources[broken["recorte"]], _atlas_coords(broken["recorte"], b))
				continue
			var roll: float = _rng.randf() * total
			var pick: int = 0
			while pick < weights.size() - 1 and roll > float(weights[pick]):
				roll -= float(weights[pick])
				pick += 1
			var tile_name: String = tiles[pick]
			# R2.3: zonas más gastadas (claras) y más sucias (oscuras) que siguen un ruido suave, no losa por losa.
			if shade:
				var n: float = shade_noise.get_noise_2d(x, y) + _rng.randf_range(-0.08, 0.08)
				tile_name = str(shade["claro"]) if n > float(shade["umbral_claro"]) else str(shade["oscuro"]) if n < float(shade["umbral_oscuro"]) else tile_name
			# Con "voltear", cada losa sale espejada al azar: variedad sin cambiar el tono.
			var alt: int = _rng.randi() % 4 if cfg.get("voltear", false) else 0
			layer.set_cell(c, sources[cfg["recorte"]], _atlas_coords(cfg["recorte"], tile_name), alt)


## Desgaste del piso por sala (FloorWear): manchas, musgo y baldosas rotas de borde irregular.
func _build_wear() -> void:
	if not recipe.has("desgaste"):
		return
	var wear := FloorWear.new()
	wear.build(recipe["desgaste"], _size * _tile, _tile, _rng.randi(), _is_floor, _next_to_wall, _reserved)
	add_child(wear)


func _add_source(ts: TileSet, recorte: String) -> int:
	var src := TileSetAtlasSource.new()
	src.texture = _texture(recorte)
	src.texture_region_size = Vector2i(_tile, _tile)
	for n: String in _atlas[recorte]["piezas"]:
		var coords := _atlas_coords(recorte, n)
		var p: Array = _atlas[recorte]["piezas"][n]
		if int(p[2]) == _tile and int(p[3]) == _tile and not src.has_tile(coords):
			src.create_tile(coords)
			# Alternativas 1, 2 y 3: espejada horizontal, vertical y las dos.
			for flip: int in [1, 2, 3]:
				var alt: int = src.create_alternative_tile(coords, flip)
				var data: TileData = src.get_tile_data(coords, alt)
				data.flip_h = flip & 1 != 0
				data.flip_v = flip & 2 != 0
	return ts.add_source(src)


func _atlas_coords(recorte: String, pieza: String) -> Vector2i:
	var p: Array = _atlas[recorte]["piezas"][pieza]
	return Vector2i(int(p[0]) / _tile, int(p[1]) / _tile)


# --- Paredes ---

func _build_walls() -> void:
	var cfg: Dictionary = recipe["pared"]
	var ts := TileSet.new()
	ts.tile_size = Vector2i(_tile, _tile)
	_wall_src = _add_source(ts, cfg["recorte"])
	var faces := TileMapLayer.new()
	faces.name = "WallFaces"
	faces.tile_set = ts
	faces.z_index = -17
	# Pulido M5.2: la receta puede teñir la piedra (en las minas, la de las galerías queda más oscura y terrosa).
	faces.modulate = Color(str(cfg.get("tinte", "#ffffff")))
	add_child(faces)
	var top_node := WallTops.new()
	top_node.name = "WallTops"
	top_node.z_index = TOPS_Z
	add_child(top_node)
	var shadows := WallShadows.new()
	shadows.name = "WallShadows"
	shadows.z_index = -18
	add_child(shadows)
	_paint_walls()
	_build_wall_collision()
	if _light_shadows():
		_build_wall_occluders()


var _wall_src: int = 0
## R3.8b: el esqueleto colgado de decoración (ver _hang_broken).
const HANGING_CUT: float = 40.0
const HANGING_LIFT: float = 8.0
const HANGING_TONE: Color = Color(0.4, 0.37, 0.36)


## Caras, topes y sombras de la pared (también las celdas selladas). Se vuelve a pintar al abrir un muro falso.
func _paint_walls() -> void:
	var cfg: Dictionary = recipe["pared"]
	var faces: TileMapLayer = get_node("WallFaces")
	faces.clear()
	var tops: Array[Vector2i] = []
	for y: int in _size.y:
		for x: int in _size.x:
			var c := Vector2i(x, y)
			var row: int = _drawn_face_row(c)
			if row >= 0:
				var variants: Array = cfg["cara"][row]
				faces.set_cell(c, _wall_src, _atlas_coords(cfg["recorte"], variants[x % variants.size()]))
			elif _wall_drawn(c):
				tops.append(c)
	(get_node("WallTops") as WallTops).setup(tops, _tile, Color(cfg["tope"]), Color(cfg["borde"]), int(cfg["borde_ancho"]), _wall_drawn)
	(get_node("WallShadows") as WallShadows).setup(_shadow_quads(cfg["sombra"]))


## R3.8b: deja de dibujar como pared esas celdas (el muro falso o la pared agrietada se abrió).
func unseal(cells: Array) -> void:
	var changed: bool = false
	for c: Vector2i in cells:
		changed = sealed.erase(c) or changed
	if changed and is_inside_tree():
		_paint_walls()


## Lo que se dibuja como pared: la pared y las celdas selladas.
func _wall_drawn(c: Vector2i) -> bool:
	return _is_wall(c) or sealed.has(c)


## Como _face_row, pero contando las celdas selladas como pared.
func _drawn_face_row(c: Vector2i) -> int:
	if not _wall_drawn(c):
		return -1
	for k in 3:
		var all_wall := true
		for j in k:
			all_wall = all_wall and _wall_drawn(c + Vector2i(0, j + 1))
		if all_wall and not _wall_drawn(c + Vector2i(0, k + 1)):
			return 2 - k
	return -1


## Si las antorchas proyectan sombras de luz (receta → antorcha → luz → sombras). Apagadas por defecto: en 2D se
## estiran hasta el borde de la luz y con dos antorchas se cruzan en franjas negras. Sin ellas, los oclusores sobran.
func _light_shadows() -> bool:
	return bool((recipe.get("antorcha", {}) as Dictionary).get("luz", {}).get("sombras", false))


## Sombra en el piso al pie de la pared norte (alta) y, más corta, al costado de las paredes laterales.
func _shadow_quads(cfg: Dictionary) -> Array:
	var quads: Array = []
	var dark := Color(0, 0, 0, float(cfg["alfa"]))
	var side_dark := Color(0, 0, 0, float(cfg["alfa_lateral"]))
	var clear := Color(0, 0, 0, 0)
	var h: float = float(cfg["alto"])
	var w: float = float(cfg["lateral"])
	for y: int in _size.y:
		for x: int in _size.x:
			var c := Vector2i(x, y)
			if not _is_floor(c) or sealed.has(c):
				continue
			var o := Vector2(c * _tile)
			if _drawn_face_row(c + Vector2i.UP) == 2:
				quads.append([PackedVector2Array([o, o + Vector2(_tile, 0), o + Vector2(_tile, h), o + Vector2(0, h)]), PackedColorArray([dark, dark, clear, clear])])
			if _wall_drawn(c + Vector2i.LEFT):
				quads.append([PackedVector2Array([o, o + Vector2(w, 0), o + Vector2(w, _tile), o + Vector2(0, _tile)]), PackedColorArray([side_dark, clear, clear, side_dark])])
			if _wall_drawn(c + Vector2i.RIGHT):
				var r := o + Vector2(_tile, 0)
				quads.append([PackedVector2Array([r - Vector2(w, 0), r, r + Vector2(0, _tile), r + Vector2(-w, _tile)]), PackedColorArray([clear, side_dark, side_dark, clear])])
	return quads


## Una caja de colisión por cada tramo horizontal de pared.
func _build_wall_collision() -> void:
	var body := StaticBody2D.new()
	body.name = "WallBody"
	# R3.8a: las paredes también cortan la vista para usar algo (Interaction).
	body.collision_layer = WALL_LAYER | Interaction.SIGHT_LAYER
	body.collision_mask = 0
	add_child(body)
	for y: int in _size.y:
		var x: int = 0
		while x < _size.x:
			if not _is_wall(Vector2i(x, y)):
				x += 1
				continue
			var start: int = x
			while x < _size.x and _is_wall(Vector2i(x, y)):
				x += 1
			var shape := CollisionShape2D.new()
			var rect := RectangleShape2D.new()
			rect.size = Vector2((x - start) * _tile, _tile)
			shape.shape = rect
			shape.position = Vector2((start + x) * _tile / 2.0, (y + 0.5) * _tile)
			body.add_child(shape)


## Las paredes que no son caras proyectan sombra (las caras tienen antorchas encima).
func _build_wall_occluders() -> void:
	for y: int in _size.y:
		var x: int = 0
		while x < _size.x:
			var c := Vector2i(x, y)
			if not (_is_wall(c) and _face_row(c) == -1 and _touches_floor(c)):
				x += 1
				continue
			var start: int = x
			while x < _size.x and _is_wall(Vector2i(x, y)) and _face_row(Vector2i(x, y)) == -1 and _touches_floor(Vector2i(x, y)):
				x += 1
			_add_occluder(Vector2((start + x) * _tile / 2.0, (y + 0.5) * _tile), Vector2((x - start) * _tile, _tile), self)


func _touches_floor(c: Vector2i) -> bool:
	for d: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		if _is_floor(c + d):
			return true
	return false


func _add_occluder(center: Vector2, size: Vector2, parent: Node) -> LightOccluder2D:
	var occ := LightOccluder2D.new()
	var poly := OccluderPolygon2D.new()
	var h := size / 2.0
	poly.polygon = PackedVector2Array([Vector2(-h.x, -h.y), Vector2(h.x, -h.y), Vector2(h.x, h.y), Vector2(-h.x, h.y)])
	occ.occluder = poly
	occ.position = center
	parent.add_child(occ)
	return occ


# --- Manchas en el piso ---

func _build_decals() -> void:
	var layer := Node2D.new()
	layer.name = "Decals"
	layer.z_index = -19
	add_child(layer)
	var taken: Dictionary = {}
	for y: int in _size.y:
		for x: int in _size.x:
			var c := Vector2i(x, y)
			if not _is_floor(c) or taken.has(c):
				continue
			for rule: Dictionary in recipe["manchas"]:
				if rule.get("donde", "") == "junto_pared" and not _next_to_wall(c):
					continue
				if _rng.randf() < float(rule["prob"]):
					var s: Sprite2D = _sprite(rule["recorte"], rule["pieza"])
					# "centrado": en el medio justo de la losa (los grabados de oro del piso 5 siguen la grilla).
					var off := Vector2(_rng.randi_range(-4, 4), _rng.randi_range(-4, 4))
					var flip: bool = _rng.randf() < 0.5
					s.position = _cell_center(c) + (Vector2.ZERO if rule.get("centrado", false) else off)
					s.flip_h = flip and not rule.get("centrado", false)
					# Tinte y transparencia opcionales, para que la mancha no grite más que el piso.
					s.modulate = Color(rule.get("color", "#ffffff"), float(rule.get("alfa", 1.0)))
					layer.add_child(s)
					taken[c] = true
					break


func _next_to_wall(c: Vector2i) -> bool:
	for d: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		if _is_wall(c + d):
			return true
	return false


# --- Columnas ---

func _build_pillars() -> void:
	var cfg: Dictionary = recipe["columna"]
	for y: int in _size.y:
		for x: int in _size.x:
			var c := Vector2i(x, y)
			if _char(c) == "P":
				_occupied[c] = true
				# M5.1: "piezas" sortea entre varias (las estalagmitas de la gruta no son todas iguales; biblia, regla 4).
				var pieces: Array = cfg.get("piezas", [cfg["pieza"]])
				var piece: String = str(pieces[_rng.randi() % pieces.size()])
				var body := _add_solid(cfg["recorte"], piece, _cell_center(c) + Vector2(0, _tile / 2.0 - 2), cfg["choca"], cfg["sombra"], "Pillar")
				if pieces.size() > 1 and _rng.randf() < 0.5:
					(body.get_child(0) as Sprite2D).flip_h = true
				# M5.3: "color" tiñe la columna (el mármol blanco de las galerías encandilaba en el osario).
				if cfg.has("color"):
					(body.get_child(0) as Sprite2D).modulate = Color(str(cfg["color"]))


## Algo que choca y se ordena por Y con los personajes: el origen es la base (los pies).
func _add_solid(recorte: String, pieza: String, base: Vector2, hit: Array, occluder: Array, node_name: String) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.name = node_name
	body.collision_layer = WALL_LAYER
	body.collision_mask = 0
	body.position = base
	var s: Sprite2D = _sprite(recorte, pieza)
	var r: Rect2 = s.region_rect
	# Se apoya donde termina el dibujo, no el recorte (las filas vacías de abajo son el "pie" que mide el importador).
	var pie: int = int((_atlas[recorte].get("pie", {}) as Dictionary).get(pieza, 0))
	s.position = Vector2(0, -r.size.y / 2.0 + 2 + pie)
	body.add_child(s)
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(hit[0], hit[1])
	shape.shape = rect
	shape.position = Vector2(0, -float(hit[1]) / 2.0)
	body.add_child(shape)
	if _light_shadows():
		_add_occluder(Vector2(0, -float(occluder[1]) / 2.0), Vector2(occluder[0], occluder[1]), body)
	# Sombra ovalada al pie, del ancho de lo que tapa (la misma que usan las cosas de la aldea).
	var sh := GroundShadow.new()
	sh.size = Vector2(float(occluder[0]) + 6.0, maxf(6.0, (float(occluder[0]) + 6.0) / 3.5))
	sh.position = Vector2(2, -1)
	sh.moves = false
	body.add_child(sh)
	add_child(body)
	return body


# --- Antorchas ---

func _build_torches() -> void:
	var cfg: Dictionary = recipe["antorcha"]
	var light_cfg: Dictionary = cfg["luz"]
	var frames: Array = []
	for f: String in cfg["cuadros"]:
		frames.append(_rect(cfg["recorte"], f))
	var tex := _light_texture()
	for y: int in _size.y:
		for x: int in _size.x:
			var c := Vector2i(x, y)
			if _char(c) != "T":
				continue
			_occupied[c] = true
			var s := Sprite2D.new()
			s.texture = _texture(cfg["recorte"])
			s.region_enabled = true
			s.region_rect = frames[0]
			s.centered = false
			s.position = Vector2(c * _tile)
			s.z_index = -15
			s.name = "Torch"
			add_child(s)
			var light := PointLight2D.new()
			light.name = "TorchLight"
			light.texture = tex
			light.color = Color(light_cfg["color"])
			light.energy = float(light_cfg["energia"])
			light.texture_scale = float(light_cfg["escala"])
			light.shadow_enabled = bool(light_cfg["sombras"])
			light.shadow_filter = Light2D.SHADOW_FILTER_PCF5
			light.shadow_filter_smooth = 2.0
			light.shadow_color = Color(0, 0, 0, 0.75)
			light.position = Vector2(c * _tile) + Vector2(_tile / 2.0, float(light_cfg["alto"]))
			# R3.4a: la altura de la luz sobre el piso (solo cuenta con normales): más baja, más relieve.
			light.height = float(light_cfg.get("altura", 0.0))
			add_child(light)
			var noise := FastNoiseLite.new()
			noise.seed = _rng.randi()
			noise.frequency = 1.5
			_torches.append({"sprite": s, "frames": frames, "t": _rng.randf() * 10.0, "light": light, "noise": noise})
	if cfg.has("laterales"):
		_build_side_torches(cfg, frames, tex)


## R2.3: antorchas en las paredes de los costados (una por lado, en una fila que no sea de puerta), con la luz más
## baja que las de la pared norte. El soporte se apoya en el borde de adentro de la pared.
func _build_side_torches(cfg: Dictionary, frames: Array, tex: Texture2D) -> void:
	var side: Dictionary = cfg["laterales"]
	var light_cfg: Dictionary = cfg["luz"]
	for dir: int in [-1, 1]:
		# Del lado este, abajo quedan los botones táctiles: ahí se usa "filas_este" si está.
		var rows: Array = side.get("filas_este", side.get("filas", [4, 9])) if dir > 0 else side.get("filas", [4, 9])
		var options: Array[Vector2i] = []
		for r: Variant in rows:
			var y: int = int(r)
			# La pared de ese costado: la última celda de pared antes del piso.
			var x: int = 0 if dir < 0 else _size.x - 1
			var inward: Vector2i = Vector2i(1 if dir < 0 else -1, 0)
			var c := Vector2i(x, y)
			if _is_wall(c) and _is_floor(c + inward) and not (c + inward) in _reserved and not _is_floor(c + Vector2i(0, 1)) and not _is_floor(c + Vector2i(0, -1)):
				options.append(c)
		if options.is_empty():
			continue
		var c: Vector2i = options[_rng.randi() % options.size()]
		var s := Sprite2D.new()
		s.texture = _texture(cfg["recorte"])
		s.region_enabled = true
		s.region_rect = frames[0]
		s.centered = false
		s.flip_h = dir > 0
		s.position = Vector2(c * _tile) + Vector2(-float(dir) * float(side.get("adentro", 12)), -10.0)
		s.z_index = ON_TOPS_Z
		s.name = "SideTorch"
		add_child(s)
		# Sin PointLight2D: cada luz 2D vuelve a pintar el piso entero de la sala (con estas, la entrada bajaba de 398
		# a 214 FPS). Un resplandor aditivo que no recibe luz se ve parecido y no cuesta casi nada.
		var glow := Sprite2D.new()
		glow.name = "SideGlow"
		glow.texture = tex
		glow.scale = Vector2.ONE * float(light_cfg["escala"]) * float(side.get("escala", 0.45))
		glow.position = s.position + Vector2(_tile / 2.0, float(light_cfg["alto"]))
		glow.z_index = -13
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		glow.material = mat
		var base: float = float(side.get("energia", 0.35))
		glow.modulate = Color(Color(light_cfg["color"]), base)
		add_child(glow)
		# R3.12a: el resplandor va partido en el borde de la pared: la mitad del piso, debajo de los personajes; la de la
		# pared, arriba de los topes.
		var wall_glow: Sprite2D = glow.duplicate()
		wall_glow.name = "SideGlowWall"
		wall_glow.z_index = ON_TOPS_Z
		add_child(wall_glow)
		var edge: float = float((c.x + 1) * _tile) if dir < 0 else float(c.x * _tile)
		var cut: float = clampf((edge - glow.position.x) / glow.scale.x + tex.get_width() / 2.0, 0.0, tex.get_width())
		for half: Sprite2D in [glow, wall_glow]:
			var left: bool = (half == wall_glow) == (dir < 0)
			half.centered = false
			half.region_enabled = true
			half.region_rect = Rect2(0, 0, cut, tex.get_height()) if left else Rect2(cut, 0, tex.get_width() - cut, tex.get_height())
			half.offset = Vector2(half.region_rect.position.x, 0) - tex.get_size() / 2.0
		var noise := FastNoiseLite.new()
		noise.seed = _rng.randi()
		noise.frequency = 1.5
		var torch: Dictionary = {"sprite": s, "frames": frames, "t": _rng.randf() * 10.0, "glow": glow, "wall_glow": wall_glow, "base": base, "noise": noise}
		# R3.4a: con la luz 2D, las de costado también iluminan (solo se prenden las luces de la sala que se ve).
		var side_light: Dictionary = side.get("luz", {})
		if bool(recipe.get("_luz2d", false)) and not side_light.is_empty():
			var light := PointLight2D.new()
			light.name = "SideTorchLight"
			light.texture = tex
			light.color = Color(light_cfg["color"])
			light.energy = float(side_light["energia"])
			light.texture_scale = float(side_light["escala"])
			light.height = float(light_cfg.get("altura", 0.0))
			light.position = glow.position + Vector2(float(dir) * -6.0, 0)
			add_child(light)
			torch["light"] = light
			torch["light_base"] = float(side_light["energia"])
		_torches.append(torch)


## Pista de un muro falso (mazmorra-zona1.md §8): la antorcha más cercana a ese costado (`dir` -1 oeste, 1 este)
## inclina la llama hacia la pared por una corriente de aire, con un hilo de humo que se va para ese lado y la luz
## corrida. El soporte queda firme: se inclina desde abajo. Devuelve la antorcha o null.
func lean_torch(dir: int) -> Sprite2D:
	if _torches.is_empty():
		return null
	var pick: Dictionary = _torches[0]
	for t: Dictionary in _torches:
		if (t["sprite"] as Sprite2D).position.x * dir > (pick["sprite"] as Sprite2D).position.x * dir:
			pick = t
	var s: Sprite2D = pick["sprite"]
	var h: float = s.region_rect.size.y
	s.offset = Vector2(0, -h)
	s.position.y += h
	s.skew = -0.3 * dir
	s.name = "TorchLeaning"
	var glow: Node2D = pick["light"] if pick.has("light") else pick["glow"]
	glow.position.x += 5.0 * dir
	var smoke := CPUParticles2D.new()
	smoke.name = "DraftSmoke"
	smoke.position = s.position + Vector2(_tile / 2.0 + 4.0 * dir, -h + 6.0)
	smoke.amount = 10
	smoke.lifetime = 1.8
	smoke.direction = Vector2(dir, -0.5)
	smoke.spread = 12.0
	smoke.gravity = Vector2(10.0 * dir, -4.0)
	smoke.initial_velocity_min = 8.0
	smoke.initial_velocity_max = 14.0
	smoke.scale_amount_min = 1.0
	smoke.scale_amount_max = 2.0
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Color(0.75, 0.7, 0.65, 0.5), Color(0.6, 0.58, 0.55, 0.0)])
	smoke.color_ramp = ramp
	smoke.z_index = maxi(-14, s.z_index)
	add_child(smoke)
	return s


static var _light_tex: GradientTexture2D


func _light_texture() -> GradientTexture2D:
	if _light_tex:
		return _light_tex
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	grad.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0)])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 256
	tex.height = 256
	_light_tex = tex
	return tex


# --- Rieles (M5.2) ---

## Pulido M5.2: cada celda de vía sabe hacia dónde sigue (norte, este, sur, oeste) y se dibuja según eso: recta,
## curva (dos lados perpendiculares; la pieza va de norte a este y se voltea), cruce (tres o cuatro) o tope de madera
## donde la vía termina en medio del piso. Una vía que termina pegada a otra perpendicular dobla hacia ella, y la que
## llega a una puerta sigue por el hueco (sin tope). Antes eran rectas sueltas: cortes en seco y huecos en las esquinas.
const RAIL_BITS: Dictionary = {Vector2i.UP: 1, Vector2i.RIGHT: 2, Vector2i.DOWN: 4, Vector2i.LEFT: 8}

func _build_rails() -> void:
	if rails.is_empty() or not _atlas.has("minas"):
		return
	var layer := Node2D.new()
	layer.name = "Rails"
	layer.z_index = -18
	add_child(layer)
	var links: Dictionary = {}
	for seg: Array in rails:
		var a := Vector2i(int(seg[0]), int(seg[1]))
		var b := Vector2i(int(seg[2]), int(seg[3]))
		var step := Vector2i(signi(b.x - a.x), signi(b.y - a.y))
		var c: Vector2i = a
		if not links.has(c):
			links[c] = 0
		while c != b and step != Vector2i.ZERO:
			links[c] = int(links[c]) | int(RAIL_BITS[step])
			c += step
			links[c] = int(links.get(c, 0)) | int(RAIL_BITS[-step])
	# Puntas pegadas a una vía perpendicular (que no sigue por nuestro eje): doblan hacia ella.
	for c: Vector2i in links.keys():
		var m: int = int(links[c])
		if m not in [1, 2, 4, 8]:
			continue
		var vertical: bool = m in [1, 4]
		var sides: Array = [Vector2i.LEFT, Vector2i.RIGHT] if vertical else [Vector2i.UP, Vector2i.DOWN]
		for d: Vector2i in sides:
			if links.has(c + d) and (int(links[c + d]) & (5 if vertical else 10)) == 0:
				links[c] = int(links[c]) | int(RAIL_BITS[d])
				links[c + d] = int(links[c + d]) | int(RAIL_BITS[-d])
				break
	var pieces: Dictionary = _atlas["minas"]["piezas"]
	for c: Vector2i in links.keys():
		if not (_is_floor(c) or _char(c) in ["P", "r"]):
			continue
		var m: int = int(links[c])
		var n: int = (m & 1) + (m >> 1 & 1) + (m >> 2 & 1) + (m >> 3 & 1)
		var piece: String = "riel_h"
		var flip := Vector2i.ZERO
		if n >= 3:
			piece = "riel_x"
		elif n == 2:
			if m == 5:
				piece = "riel_v"
			elif m == 10:
				piece = "riel_h"
			else:
				piece = "curva"
				flip = Vector2i(1 if m & 8 else 0, 1 if m & 4 else 0)
		elif n == 1:
			# Punta: la vía viene de `m` y sigue (o no) hacia `into`.
			var into := Vector2i.ZERO
			for d: Vector2i in RAIL_BITS:
				if m & int(RAIL_BITS[d]):
					into = -d
			piece = "riel_v" if into.x == 0 else "riel_h"
			var beyond: Vector2i = c + into
			if _is_floor(beyond) and not links.has(beyond):
				if _at_edge(beyond):
					# Llega a una puerta: sigue por el hueco hasta el borde de la sala.
					var g: Vector2i = beyond
					while _is_floor(g) and g.x >= 0 and g.y >= 0 and g.x < _size.x and g.y < _size.y:
						_add_rail_sprite(layer, piece, g, Vector2i.ZERO)
						g += into
				else:
					piece = "tope_v" if into.x == 0 else "tope_h"
					flip = Vector2i(1 if into.x < 0 else 0, 1 if into.y < 0 else 0)
		if not pieces.has(piece):
			piece = "riel_v" if piece == "tope_v" else "riel_h"
		_add_rail_sprite(layer, piece, c, flip)
		_occupied[c] = true


func _add_rail_sprite(layer: Node2D, piece: String, c: Vector2i, flip: Vector2i) -> void:
	var s: Sprite2D = _sprite("minas", piece)
	s.flip_h = flip.x == 1
	s.flip_v = flip.y == 1
	s.position = _cell_center(c)
	layer.add_child(s)


## Si la celda está en el borde de la sala (el hueco de una puerta); arriba, la pared norte es de tres de alto.
func _at_edge(c: Vector2i) -> bool:
	return c.x <= 0 or c.y <= 2 or c.x >= _size.x - 1 or c.y >= _size.y - 1


# --- Decoración ---

func _build_decor() -> void:
	var wall_layer := Node2D.new()
	wall_layer.name = "WallDecor"
	wall_layer.z_index = -15
	add_child(wall_layer)
	var floor_layer := Node2D.new()
	floor_layer.name = "FloorDecor"
	floor_layer.z_index = -19
	add_child(floor_layer)
	# Qué pieza quedó en cada celda: nunca dos iguales pegadas (biblia de arte, regla 4; pulido M4.5).
	var piece_at: Dictionary = {}
	for rule: Dictionary in recipe["decoracion"]:
		var piece: String = "%s:%s" % [rule["recorte"], rule["pieza"]]
		var amount: Array = rule["cantidad"]
		var n: int = _rng.randi_range(int(amount[0]), int(amount[1]))
		var cells: Array[Vector2i] = _candidates(rule)
		var r: Rect2 = _rect(rule["recorte"], rule["pieza"])
		var wide: int = ceili(r.size.x / _tile)
		for i in n:
			if cells.is_empty():
				break
			var c: Vector2i = cells.pop_at(_rng.randi() % cells.size())
			if wide > 1 and (_occupied.has(c + Vector2i.RIGHT) or not _is_floor(c + Vector2i.RIGHT) and rule["donde"] != "pared_norte"):
				continue
			if _same_piece_near(piece_at, c, wide, piece):
				continue
			if (rule.has("choca") or rule.has("brillo") or bool(rule.get("lejos_de_botones", false))) and _under_buttons(c):
				continue
			for k in wide:
				_occupied[c + Vector2i(k, 0)] = true
				piece_at[c + Vector2i(k, 0)] = piece
			var center := _cell_center(c) + Vector2((wide - 1) * _tile / 2.0, 0)
			match str(rule["donde"]):
				"pared_norte", "esquina":
					var s: Sprite2D = _sprite(rule["recorte"], rule["pieza"])
					s.centered = false
					s.position = Vector2(c * _tile)
					s.flip_h = rule["donde"] == "esquina" and c.x < _size.x / 2
					if str(rule["pieza"]) == "colgado":
						_hang_broken(s)
					wall_layer.add_child(s)
				_:
					if rule.has("choca"):
						_solid_decor.append(_add_solid(rule["recorte"], rule["pieza"], center + Vector2(0, _tile / 2.0 - 2), rule["choca"], [float(rule["choca"][0]) * 0.8, float(rule["choca"][1]) * 0.8], "Decor"))
					else:
						var s: Sprite2D = _sprite(rule["recorte"], rule["pieza"])
						s.position = center + Vector2(_rng.randi_range(-3, 3), _rng.randi_range(-3, 3))
						s.flip_h = _rng.randf() < 0.5
						s.modulate = Color(rule.get("color", "#ffffff"), float(rule.get("alfa", 1.0)))
						floor_layer.add_child(s)
						if rule.has("brillo"):
							_add_glow(s.position + Vector2(0, -6), rule["brillo"])


## R3.8b: el esqueleto colgado de decoración no tiene que parecer un enemigo: roto (sin piernas), más oscuro y más
## arriba, pegado a la pared (los pies ya no llegan al piso).
func _hang_broken(s: Sprite2D) -> void:
	s.region_rect = Rect2(s.region_rect.position, Vector2(s.region_rect.size.x, HANGING_CUT))
	s.position.y -= HANGING_LIFT
	s.modulate = HANGING_TONE


## R3.8c: si esa columna de la pared norte (o una pegada) tiene una lectura.
func _near_lore(x: int) -> bool:
	for lx: int in lore_columns:
		if absi(lx - x) <= 1:
			return true
	return false


## R3.8b: lugares de pared maciza para un detalle de señuelo (DungeonFloor._wall_decoys): [área en píxeles de la sala,
## si es cara]. Caras de la pared norte (fila del medio y de abajo) libres de decoración, antorchas y lecturas, y topes de
## las paredes de los costados con piso adelante; nunca cerca de una puerta.
func decoy_spots() -> Array:
	var out: Array = []
	for y: int in _size.y:
		for x: int in _size.x:
			var c := Vector2i(x, y)
			if _face_row(c) == 1 and _face_row(c + Vector2i.LEFT) >= 0 and _face_row(c + Vector2i.RIGHT) >= 0 \
					and not _occupied.has(c) and not _near_lore(x) and not (c + Vector2i(0, 2)) in _reserved \
					and _char(c) != "T" and _char(c + Vector2i.LEFT) != "T" and _char(c + Vector2i.RIGHT) != "T":
				out.append([Rect2(Vector2(c * _tile), Vector2(_tile, _tile * 2)), true])
			for dx: int in [-1, 1]:
				var inward := Vector2i(-dx, 0)
				if (x == 0 and dx < 0 or x == _size.x - 1 and dx > 0) and _is_wall(c) and _is_floor(c + inward) \
						and _is_wall(c + Vector2i.UP) and _is_wall(c + Vector2i.DOWN) and _face_row(c) < 0 \
						and not (c + inward) in _reserved and not (c + inward + Vector2i.UP) in _reserved and not (c + inward + Vector2i.DOWN) in _reserved:
					out.append([Rect2(Vector2(c * _tile), Vector2(_tile, _tile)), false])
	return out


## M5.1: resplandor aditivo de algo que brilla en el piso (hongos): {color, energia, escala}. Sin PointLight2D (cada luz
## 2D vuelve a pintar la sala entera; ver _build_side_torches).
func _add_glow(at: Vector2, cfg: Dictionary) -> void:
	var glow := Sprite2D.new()
	glow.name = "Glow"
	glow.texture = _light_texture()
	glow.scale = Vector2.ONE * float(cfg.get("escala", 0.5))
	glow.position = at
	glow.z_index = -13
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	glow.material = mat
	var base: float = float(cfg.get("energia", 0.3))
	glow.modulate = Color(Color(cfg.get("color", "#d8f070")), base)
	add_child(glow)
	_glows.append({"sprite": glow, "base": base, "t": _rng.randf() * 10.0})


## Si cerca de esas celdas (a dos de distancia) ya hay una pieza igual.
func _same_piece_near(piece_at: Dictionary, c: Vector2i, wide: int, piece: String) -> bool:
	for dy: int in range(-2, 3):
		for dx: int in range(-2, wide + 2):
			if str(piece_at.get(c + Vector2i(dx, dy), "")) == piece:
				return true
	return false


func _candidates(rule: Dictionary) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var margin: int = int(recipe.get("lejos_de_spawn", 3))
	var torch_cols: Dictionary = {}
	for y: int in _size.y:
		for x: int in _size.x:
			if _char(Vector2i(x, y)) == "T":
				for dx in [-1, 0, 1]:
					torch_cols[x + dx] = true
	for y: int in _size.y:
		for x: int in _size.x:
			var c := Vector2i(x, y)
			if _occupied.has(c):
				continue
			match str(rule["donde"]):
				"pared_norte":
					if _face_row(c) == 1 and not torch_cols.has(x) and not _near_lore(x) and _face_row(c + Vector2i.LEFT) >= 0 and _face_row(c + Vector2i.RIGHT) >= 0:
						out.append(c)
				"esquina":
					if _face_row(c) == 2 and (_is_wall(c + Vector2i(-1, 1)) or _is_wall(c + Vector2i(1, 1))) and not _near_lore(x):
						out.append(c)
				"junto_pared":
					if _is_floor(c) and _next_to_wall(c) and _far_from_reserved(c, margin):
						out.append(c)
				"libre":
					if _is_floor(c) and not _next_to_wall(c) and _far_from_reserved(c, margin):
						out.append(c)
	return out


## Pulido del piso 1, ronda 2: los objetos sólidos no van debajo de los botones táctiles (abajo a la derecha de cada
## pantalla de la sala): un barril ahí parecía estar adentro del botón de ataque. Rectángulos de la receta
## ("sin_solidos", [x0, y0, x1, y1] en celdas de una pantalla de 20 × 12).
func _under_buttons(c: Vector2i) -> bool:
	var local := Vector2i(posmod(c.x, 20), posmod(c.y, 12))
	for r: Array in recipe.get("sin_solidos", []):
		if local.x >= int(r[0]) and local.y >= int(r[1]) and local.x <= int(r[2]) and local.y <= int(r[3]):
			return true
	return false


## M5.3: celdas libres contra la pared, sorteadas con `rng` (para las vasijas): piso sin letra, sin decoración, lejos
## de las marcas y de las puertas, y no debajo de los botones táctiles.
func free_wall_cells(rng: RandomNumberGenerator, n: int) -> Array[Vector2i]:
	var cand: Array[Vector2i] = []
	for y: int in _size.y:
		for x: int in _size.x:
			var c := Vector2i(x, y)
			if _char(c) == "." and not _occupied.has(c) and _next_to_wall(c) and _far_from_reserved(c, 2) and not _under_buttons(c):
				cand.append(c)
	var out: Array[Vector2i] = []
	while out.size() < n and not cand.is_empty():
		var c: Vector2i = cand.pop_at(rng.randi() % cand.size())
		if out.any(func(o: Vector2i) -> bool: return absi(o.x - c.x) + absi(o.y - c.y) <= 2):
			continue
		out.append(c)
		_occupied[c] = true
	return out

func _far_from_reserved(c: Vector2i, margin: int) -> bool:
	for r: Vector2i in _reserved:
		if absi(r.x - c.x) < margin and absi(r.y - c.y) < margin:
			return false
	return true


# --- Ambiente ---

## El color del CanvasModulate de la receta. "brillo" > 1 aclara además de teñir: el piso de piedra es oscuro y
## multiplicarlo solo lo apagaba (pilar Luminoso).
static func ambient_color(rec: Dictionary) -> Color:
	var amb := Color(rec["luz"]["ambiente"]) * float(rec["luz"].get("brillo", 1.0))
	amb.a = 1.0
	return amb


func _build_ambient() -> void:
	if own_ambient:
		var ambient := CanvasModulate.new()
		ambient.color = ambient_color(recipe)
		add_child(ambient)
	var cfg: Dictionary = recipe["polvo"]
	var dust := CPUParticles2D.new()
	dust.name = "Dust"
	dust.z_index = 50
	var area: Rect2 = floor_bounds()
	dust.position = area.get_center()
	dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	dust.emission_rect_extents = area.size / 2.0
	dust.amount = int(cfg["cantidad"])
	dust.lifetime = float(cfg["vida"])
	dust.preprocess = float(cfg["vida"])
	dust.direction = Vector2(0.3, -1)
	dust.spread = 180.0
	dust.gravity = Vector2(0, -0.6)
	dust.initial_velocity_min = float(cfg["velocidad"]) * 0.3
	dust.initial_velocity_max = float(cfg["velocidad"])
	dust.scale_amount_min = 1.0
	dust.scale_amount_max = 1.0
	var base := Color(cfg["color"])
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.3, 0.7, 1.0])
	ramp.colors = PackedColorArray([Color(base, 0.0), Color(base, float(cfg["alfa"])), Color(base, float(cfg["alfa"])), Color(base, 0.0)])
	dust.color_ramp = ramp
	add_child(dust)
