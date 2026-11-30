class_name Village
extends Node2D
## La aldea, armada desde un plano (data/rooms/aldea.txt) y una receta (data/rooms/recetas/aldea.json):
## pasto con matas, plaza empedrada con cordón, casa del protagonista y tienda (techo de tejas, fachada de
## ladrillo, ventanas iluminadas y puerta), árboles, fuente, faroles, la tendera con su puesto y la entrada a la
## mazmorra. Luz de día cálida, sombras suaves hacia abajo a la derecha (sol arriba a la izquierda) y polen.
## Misma forma de uso que Room para Main (bounds, player_spawn, spawns...), más tres señales de lugares.

signal rest_requested
signal shop_requested
signal descend_requested
signal elder_requested
signal smith_requested

const TILES_PATH: String = "res://data/art/tiles.json"
const WALL_LAYER: int = 1
const PLAYER_LAYER: int = 2
const DOOR_TEX: Texture2D = preload("res://assets/propio/puerta.png")
const ENTRANCE_TEX: Texture2D = preload("res://assets/propio/entrada.png")
const POTION_TEX: Texture2D = preload("res://assets/propio/pocion.png")
const BONE_TEX: Texture2D = preload("res://assets/propio/hueso.png")
const SWORD_TEX: Texture2D = preload("res://assets/propio/icono_espada.png")
const ANVIL_TEX: Texture2D = preload("res://assets/propio/yunque.png")
## Letras del plano que van sobre empedrado (la plaza y lo que está parado en ella).
const PAVED: Array[String] = ["=", "S", "F", "K", "c", "D", "L", "V", "Y", "N"]

@export_file("*.txt") var layout_path: String = "res://data/rooms/aldea.txt"
@export_file("*.json") var recipe_path: String = "res://data/rooms/recetas/aldea.json"
@export var seed_override: int = -1

var recipe: Dictionary
var _tile: int = 32
var _rows: PackedStringArray
var _size: Vector2i
var _spawn: Vector2
var _atlas: Dictionary
var _textures: Dictionary = {}
var _rng := RandomNumberGenerator.new()
var _shadows: Array = [] # [polígono, alfa]
var _bubbles: Array[Sprite2D] = []
var _signs: Array[Label] = []
var _t: float = 0.0
var _shopkeeper: CharacterVisual
var _flicker: Array = [] # [luz, energía base]


func _ready() -> void:
	y_sort_enabled = true
	_atlas = JSON.parse_string(FileAccess.get_file_as_string(TILES_PATH))
	recipe = JSON.parse_string(FileAccess.get_file_as_string(recipe_path))
	_rows = FileAccess.get_file_as_string(layout_path).strip_edges().split("\n")
	_size = Vector2i(_rows[0].length(), _rows.size())
	_rng.seed = seed_override if seed_override >= 0 else int(recipe.get("semilla", 1))
	_build_ground()
	for y: int in _size.y:
		for x: int in _size.x:
			var c := Vector2i(x, y)
			var base := _cell_center(c) + Vector2(0, _tile / 2.0)
			match _char(c):
				"S": _spawn = _cell_center(c)
				"A": _tree(base)
				"H", "T", "R": _house(c, _char(c))
				"F": _solid("fuente", "fuente", base + Vector2(_tile / 2.0, 0), Vector2(54, 26), 30.0)
				"L": _lamp(base)
				"c": _solid("cajas", "caja_a", base, Vector2(28, 14), 14.0)
				"K": _npc(base, "tendera", POTION_TEX, "SIGN_SHOP", func() -> void: shop_requested.emit(), "ShopZone")
				"Y": _npc(base, "herrero", SWORD_TEX, "SIGN_SMITH", func() -> void: smith_requested.emit(), "SmithZone")
				"N": _anvil(base)
				"V": _npc(base, "anciano", BONE_TEX, "SIGN_ELDER", func() -> void: elder_requested.emit(), "ElderZone")
				"D": _entrance(base + Vector2(_tile / 2.0, 0))
	_build_bounds()
	_build_ambient()


func bounds() -> Rect2:
	return Rect2(Vector2.ZERO, Vector2(_size * _tile))


func floor_bounds() -> Rect2:
	return bounds()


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


func _process(delta: float) -> void:
	_t += delta
	for f: Array in _flicker:
		(f[0] as PointLight2D).energy = float(f[1]) * (0.82 + 0.12 * sin(_t * 11.0) + 0.06 * sin(_t * 23.0 + 1.3))
	for i: int in _bubbles.size():
		_bubbles[i].position.y = -54.0 + round(sin(_t * 3.0 + i * 1.7) * 2.0)
	# Los carteles se desvanecen cuando quedan debajo del HUD.
	for l: Label in _signs:
		Hud.fade_under_ui(l, delta)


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


func _sprite(recorte: String, pieza: String) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = _texture(recorte)
	s.region_enabled = true
	var p: Array = _atlas[recorte]["piezas"][pieza]
	s.region_rect = Rect2(p[0], p[1], p[2], p[3])
	s.centered = false
	return s


func _tile_source(ts: TileSet, recorte: String) -> int:
	var src := TileSetAtlasSource.new()
	src.texture = _texture(recorte)
	src.texture_region_size = Vector2i(_tile, _tile)
	for n: String in _atlas[recorte]["piezas"]:
		var p: Array = _atlas[recorte]["piezas"][n]
		var coords := Vector2i(int(p[0]) / _tile, int(p[1]) / _tile)
		if not src.has_tile(coords):
			src.create_tile(coords)
			for flip: int in [1, 2, 3]:
				var alt: int = src.create_alternative_tile(coords, flip)
				var data: TileData = src.get_tile_data(coords, alt)
				data.flip_h = flip & 1 != 0
				data.flip_v = flip & 2 != 0
	return ts.add_source(src)


func _coords(recorte: String, pieza: String) -> Vector2i:
	var p: Array = _atlas[recorte]["piezas"][pieza]
	return Vector2i(int(p[0]) / _tile, int(p[1]) / _tile)


# --- Piso: pasto y plaza con cordón ---

func _build_ground() -> void:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(_tile, _tile)
	var grass: Dictionary = recipe["pasto"]
	var plaza: Dictionary = recipe["plaza"]
	var g_src: int = _tile_source(ts, grass["recorte"])
	var p_src: int = _tile_source(ts, plaza["recorte"])
	var layer := TileMapLayer.new()
	layer.name = "Ground"
	layer.tile_set = ts
	layer.z_index = -20
	add_child(layer)
	var weights: Array = grass["pesos"]
	var total: float = 0.0
	for w: float in weights:
		total += w
	var paved: Array[Vector2i] = []
	for y: int in _size.y:
		for x: int in _size.x:
			var c := Vector2i(x, y)
			if _char(c) in PAVED:
				layer.set_cell(c, p_src, _coords(plaza["recorte"], plaza["tile"]), _rng.randi() % 4)
				paved.append(c)
				continue
			var roll: float = _rng.randf() * total
			var pick: int = 0
			while pick < weights.size() - 1 and roll > float(weights[pick]):
				roll -= float(weights[pick])
				pick += 1
			layer.set_cell(c, g_src, _coords(grass["recorte"], grass["tiles"][pick]), _rng.randi() % 4)
	var curb := PlazaCurb.new()
	curb.z_index = -19
	curb.setup(paved, _tile, Color(plaza["borde"]), Color(plaza["borde_luz"]))
	add_child(curb)


# --- Casas ---

## Casa con la puerta en `door` (abajo al centro): techo de tejas arriba y fachada de 3 filas abajo.
func _house(door: Vector2i, kind: String) -> void:
	var cfg: Dictionary = recipe["casas"][kind]
	var w: int = int(cfg["ancho"])
	var roof_h: int = int(cfg["alto_techo"])
	var left: int = door.x - w / 2
	var top: int = door.y - 2 - roof_h
	var body := StaticBody2D.new()
	body.name = "House" + kind
	body.collision_layer = WALL_LAYER
	body.collision_mask = 0
	body.position = Vector2((left + w / 2.0) * _tile, (door.y + 1) * _tile) # base de la fachada (orden por Y)
	add_child(body)
	var origin := Vector2(-w / 2.0 * _tile, -(roof_h + 3) * _tile)
	for ry in roof_h:
		var row: String = "a" if ry == 0 else ("c" if ry == roof_h - 1 else "b")
		for rx in w:
			var col: String = "0" if rx == 0 else ("2" if rx == w - 1 else "1")
			var s := _sprite(cfg["techo"], row + col)
			s.position = origin + Vector2(rx * _tile, ry * _tile)
			body.add_child(s)
	for fy in 3:
		var piece: String = ["sup", "med", "inf"][fy]
		for fx in w:
			var s := _sprite(cfg["fachada"], piece)
			s.position = origin + Vector2(fx * _tile, (roof_h + fy) * _tile)
			body.add_child(s)
	for wx: int in [0, w - 1]:
		var win := _sprite("ventana", "ventana")
		win.position = origin + Vector2(wx * _tile, roof_h * _tile + 6)
		body.add_child(win)
	var door_s := Sprite2D.new()
	door_s.texture = DOOR_TEX
	door_s.centered = false
	door_s.position = Vector2(-_tile / 2.0, -48)
	body.add_child(door_s)
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(w * _tile, (roof_h + 3) * _tile - 6)
	shape.shape = rect
	shape.position = Vector2(0, -rect.size.y / 2.0 - 3)
	body.add_child(shape)
	# Sombra de la casa en el piso, hacia abajo a la derecha.
	var o: Vector2 = body.position + Vector2(w / 2.0 * _tile, 0)
	var d: Array = recipe["sombras"]["desplazamiento"]
	_shadows.append(PackedVector2Array([o + Vector2(0, -(roof_h + 3) * _tile + 6), o + Vector2(d[0] + 8, -(roof_h + 3) * _tile + 14), o + Vector2(d[0] + 8, d[1] + 6), o + Vector2(-w * _tile + 10, d[1] + 6), o + Vector2(-w * _tile + 10, 0)]))
	if cfg["puerta"] == "herreria":
		_forge(body, w, roof_h)
	if cfg["puerta"] == "casa":
		_trigger(body.position + Vector2(0, 14), Vector2(28, 18), func() -> void: rest_requested.emit(), "HomeDoor")
		_sign(body.position + Vector2(0, -56), "SIGN_HOME")


## La herrería: luz de fragua que titila saliendo por la puerta y humo que sube del techo.
func _forge(body: StaticBody2D, w: int, roof_h: int) -> void:
	var cfg: Dictionary = recipe["luz"]["fragua"]
	var light := PointLight2D.new()
	light.texture = _light_texture()
	light.color = Color(cfg["color"])
	light.energy = float(cfg["energia"])
	light.texture_scale = float(cfg["escala"])
	light.position = Vector2(0, -16)
	body.add_child(light)
	_flicker.append([light, float(cfg["energia"])])
	var h: Dictionary = recipe["humo"]
	var p := CPUParticles2D.new()
	p.name = "Smoke"
	p.position = Vector2((w / 2.0 - 1.0) * _tile, -(roof_h + 3) * _tile + 6)
	p.z_index = 30
	p.amount = int(h["cantidad"])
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
	body.add_child(p)


func _anvil(base: Vector2) -> void:
	var body := StaticBody2D.new()
	body.name = "Anvil"
	body.collision_layer = WALL_LAYER
	body.position = base - Vector2(0, 2)
	var s := Sprite2D.new()
	s.texture = ANVIL_TEX
	s.centered = false
	s.position = Vector2(-16, -26)
	body.add_child(s)
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(20, 8)
	shape.shape = rect
	shape.position = Vector2(0, -4)
	body.add_child(shape)
	var sh := GroundShadow.new()
	sh.size = Vector2(22, 6)
	sh.alpha = float(recipe["sombras"]["alfa"])
	sh.position = Vector2(3, 0)
	body.add_child(sh)
	add_child(body)


# --- Árboles, cosas sólidas, faroles ---

func _tree(base: Vector2) -> void:
	var kinds: Array = recipe["arboles"]
	var body := StaticBody2D.new()
	body.name = "Tree"
	body.collision_layer = WALL_LAYER
	body.position = base - Vector2(0, 6)
	var s := _sprite("arboles", kinds[_rng.randi() % kinds.size()])
	s.position = Vector2(-48, -122)
	s.flip_h = _rng.randf() < 0.5
	body.add_child(s)
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(18, 10)
	shape.shape = rect
	shape.position = Vector2(0, -4)
	body.add_child(shape)
	var sh := GroundShadow.new()
	sh.size = Vector2(56, 16)
	sh.alpha = float(recipe["sombras"]["alfa"])
	sh.position = Vector2(8, 0)
	body.add_child(sh)
	add_child(body)


func _solid(recorte: String, pieza: String, base: Vector2, hit: Vector2, shadow_w: float) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.collision_layer = WALL_LAYER
	body.position = base - Vector2(0, 2)
	var s := _sprite(recorte, pieza)
	s.position = Vector2(-s.region_rect.size.x / 2.0, -s.region_rect.size.y + 2)
	body.add_child(s)
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = hit
	shape.shape = rect
	shape.position = Vector2(0, -hit.y / 2.0)
	body.add_child(shape)
	var sh := GroundShadow.new()
	sh.size = Vector2(shadow_w, shadow_w / 3.5)
	sh.alpha = float(recipe["sombras"]["alfa"])
	sh.position = Vector2(4, 0)
	body.add_child(sh)
	add_child(body)
	return body


func _lamp(base: Vector2) -> void:
	var body := _solid("farol", "farol", base, Vector2(10, 8), 16.0)
	var cfg: Dictionary = recipe["luz"]["farol"]
	var light := PointLight2D.new()
	light.texture = _light_texture()
	light.color = Color(cfg["color"])
	light.energy = float(cfg["energia"])
	light.texture_scale = float(cfg["escala"])
	light.position = Vector2(0, -78)
	body.add_child(light)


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


# --- Tendera y entrada ---

## Un vecino de pie en la plaza (cuadro "de pie" de caminar), con un ícono flotando arriba de lo que ofrece, su
## cartel y una zona adelante que abre su cartel al pisarla.
func _npc(base: Vector2, character: String, bubble: Texture2D, sign_key: String, action: Callable, zone: String) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.name = character.capitalize()
	body.collision_layer = WALL_LAYER
	body.position = base - Vector2(0, 4)
	var visual := CharacterVisual.new()
	body.add_child(visual)
	visual.build(character)
	visual.play("walk", Vector2.DOWN, 0.0) # cuadro 0 de caminar: de pie
	if character == "tendera":
		_shopkeeper = visual
	var b := Sprite2D.new()
	b.texture = bubble
	b.position = Vector2(0, -54)
	body.add_child(b)
	_bubbles.append(b)
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 8
	shape.shape = circle
	shape.position = Vector2(0, -3)
	body.add_child(shape)
	add_child(body)
	_trigger(body.position + Vector2(0, 30), Vector2(80 if character == "tendera" else 40, 26), action, zone)
	_sign(body.position + Vector2(0, -80), sign_key)
	return body

func _entrance(base: Vector2) -> void:
	var s := Sprite2D.new()
	s.texture = ENTRANCE_TEX
	s.centered = false
	s.position = base - Vector2(32, 48)
	s.z_index = -18
	add_child(s)
	_trigger(base - Vector2(0, 18), Vector2(30, 20), func() -> void: descend_requested.emit(), "DungeonEntrance")
	_sign(base - Vector2(0, 58), "SIGN_DUNGEON")


## Cartel flotante con el nombre del lugar (texto claro con contorno oscuro, siempre arriba de todo).
func _sign(center: Vector2, key: String) -> Label:
	var l := Label.new()
	l.name = "Sign_" + key
	l.text = tr(key)
	l.add_theme_font_size_override("font_size", UiText.SIZE)
	l.add_theme_color_override("font_color", Color(1.0, 0.95, 0.82))
	l.add_theme_color_override("font_outline_color", Color(0.12, 0.07, 0.1))
	l.add_theme_constant_override("outline_size", 4)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(120, 14)
	l.position = (center - Vector2(60, 7)).round()
	l.z_index = 40
	l.z_as_relative = false
	add_child(l)
	_signs.append(l)
	return l


## Zona que dispara una acción cuando el jugador entra (una vez por entrada).
func _trigger(center: Vector2, size: Vector2, action: Callable, node_name: String) -> Area2D:
	var area := Area2D.new()
	area.name = node_name
	area.collision_layer = 0
	area.collision_mask = PLAYER_LAYER
	area.monitorable = false
	area.position = center
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	shape.shape = rect
	area.add_child(shape)
	area.body_entered.connect(func(b: Node) -> void:
		if b is Player:
			action.call())
	add_child(area)
	return area


# --- Bordes y ambiente ---

func _build_bounds() -> void:
	var body := StaticBody2D.new()
	body.collision_layer = WALL_LAYER
	add_child(body)
	var b: Rect2 = bounds()
	for r: Rect2 in [Rect2(b.position.x - 32, b.position.y - 32, b.size.x + 64, 32 + 64), Rect2(b.position.x - 32, b.end.y - 8, b.size.x + 64, 40), Rect2(b.position.x - 32, b.position.y, 40, b.size.y), Rect2(b.end.x - 8, b.position.y, 40, b.size.y)]:
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = r.size
		shape.shape = rect
		shape.position = r.get_center()
		body.add_child(shape)


func _build_ambient() -> void:
	var ambient := CanvasModulate.new()
	ambient.color = Color(recipe["luz"]["ambiente"])
	add_child(ambient)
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
