class_name Interior
extends Node2D
## Un interior de la aldea (la casa, la tienda, la herrería), armado desde data/rooms/interiores.json:
## - pared de atrás de 3 filas (revoque con moldura y zócalo de madera), paredes de los costados y la de abajo con
##   la puerta al centro, piso de tiles, fondo oscuro alrededor;
## - muebles apoyados en su base, con su sombra, su colisión y luces que titilan (chimenea, fragua);
## - el NPC del lugar (la tendera detrás del mostrador, el herrero junto al yunque) y lo que se usa (la cama).
## Se sale por la puerta con el botón de acción ("Salir"). Misma forma de uso que Room y Village para Main.

signal rest_requested
signal exit_requested
signal talk_requested(id: String)
## Se usó algo de un secreto (la caja del árbol hueco).
signal secret_used(id: String)
## El baúl de guardado (en tu casa): abre el mismo cofre que el de la plaza.
signal storage_requested

const DATA_PATH: String = "res://data/rooms/interiores.json"
const TILES_PATH: String = "res://data/art/tiles.json"
const WALL_LAYER: int = 1
const POTION_TEX: Texture2D = preload("res://assets/propio/pocion.png")
const WALL_ROWS: int = 3
const DARK: Color = Color(0.07, 0.05, 0.08)

var place: String = "casa"
var cfg: Dictionary
var _tile: int = 32
var _size: Vector2i
var _atlas: Dictionary
var _textures: Dictionary = {}
var _rng := RandomNumberGenerator.new()
var _flicker: Array = []
var _t: float = 0.0
## Piezas animadas: [sprite, cuadros, fps] (el fuego de las chimeneas).
var _anims: Array = []
## Los NPCs de este interior (para el "!" de las misiones).
var _npc_bodies: Dictionary = {}
var _mark_t: float = 0.0
## R3.5: la luz 2D de los interiores (Lighting.interior(); vacío si está apagada) y cada cuánto se revisan las luces.
var _l2: Dictionary = {}
var _lights_t: float = 0.0


func _ready() -> void:
	y_sort_enabled = true
	cfg = (JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH)) as Dictionary)[place]
	_atlas = JSON.parse_string(FileAccess.get_file_as_string(TILES_PATH))
	_size = Vector2i(int(cfg["tamano"][0]), int(cfg["tamano"][1]))
	_rng.seed = hash(place)
	_l2 = Lighting.interior()
	_build_backdrop()
	_build_floor()
	_build_walls()
	for m: Dictionary in cfg.get("muebles", []):
		_furniture(m)
	# Quien tiene rutina (data/rutinas.json) está acá solo a las horas que le toca.
	for n: Dictionary in cfg.get("npcs", []):
		var who: String = n["id"]
		if not Townsfolk.has_routine(who) or Townsfolk.where(who, Progress.hour) == place:
			_npc(n)
	for u: Dictionary in cfg.get("usar", []):
		var it := Interactable.new()
		it.name = "Bed"
		it.verb = Interactable.Verb.REST
		it.reach = 34.0
		it.position = _at(u["en"])
		it.bubble_offset = Vector2(0, -56)
		it.used.connect(func() -> void: rest_requested.emit())
		add_child(it)
	for g: Variant in cfg.get("guardar", []):
		var chest := Interactable.new()
		chest.name = "StorageChest"
		chest.verb = Interactable.Verb.OPEN
		chest.reach = 30.0
		chest.position = _at(g)
		chest.bubble_offset = Vector2(0, -44)
		chest.used.connect(func() -> void: storage_requested.emit())
		add_child(chest)
	for s: Dictionary in cfg.get("secretos", []):
		var box := Interactable.new()
		box.name = "Secret_" + str(s["tipo"])
		box.verb = Interactable.Verb.OPEN
		box.reach = 32.0
		box.position = _at(s["en"])
		box.bubble_offset = Vector2(0, -48)
		var sid: String = place + "_" + str(s["tipo"])
		box.used.connect(func() -> void: secret_used.emit(sid))
		add_child(box)
	# El gato de la plaza, si ya se mudó (secreto 10), duerme en tu cama.
	if place == "casa" and str(Progress.secrets.get("gato", "")) == "casa":
		for m: Dictionary in cfg.get("muebles", []):
			if str(m.get("recorte", "")) == "camas":
				var cat := Props.drawing("gato")
				cat.name = "HomeCat"
				cat.position = _at(m["en"]) + Vector2(0, -30)
				cat.z_index = 2
				add_child(cat)
	var door := Interactable.new()
	door.name = "ExitDoor"
	door.verb = Interactable.Verb.EXIT
	door.reach = 34.0
	door.position = door_spot() + Vector2(0, 10)
	door.bubble_offset = Vector2(0, -40)
	door.used.connect(func() -> void: exit_requested.emit())
	add_child(door)
	if cfg.has("polvo"):
		_dust(cfg["polvo"])
	var ambient := CanvasModulate.new()
	ambient.color = Color(cfg.get("ambiente", "#ffffff"))
	# R3.5: con luz 2D, el ambiente un poco más bajo para que las luces (con relieve) armen los charcos.
	if not _l2.is_empty():
		ambient.color = (ambient.color * float(_l2.get("ambiente", 1.0))).clamp()
		ambient.color.a = 1.0
		Lighting.dress(self)
	add_child(ambient)


func bounds() -> Rect2:
	return Rect2(Vector2.ZERO, Vector2(_size * _tile))


func floor_bounds() -> Rect2:
	return bounds()


## Donde aparece el jugador al entrar: adentro, frente a la puerta.
func player_spawn() -> Vector2:
	return door_spot() - Vector2(0, 26)


## El centro de la puerta, en la pared de abajo.
func door_spot() -> Vector2:
	return Vector2(_size.x * _tile / 2.0, (_size.y - 1) * _tile + 6)


func spawns() -> Dictionary:
	return {}


func enemy_spawns() -> Array[Vector2]:
	return []


func exits() -> Dictionary:
	return {}


func vignette() -> Dictionary:
	return {"fuerza": 0.3, "suavidad": 0.6}


func _process(delta: float) -> void:
	_t += delta
	_mark_t -= delta
	if _mark_t <= 0.0:
		_mark_t = 0.5
		for id: String in _npc_bodies:
			QuestWorld._mark(_npc_bodies[id], Quests.has_something(id))
	for a: Array in _anims:
		var frames: Array = a[1]
		(a[0] as Sprite2D).region_rect = frames[int(_t * float(a[2])) % frames.size()]
	if not _l2.is_empty():
		_lights_t -= delta
		if _lights_t <= 0.0:
			_lights_t = 0.15
			_show_visible_lights()
	for f: Array in _flicker:
		(f[0] as PointLight2D).energy = float(f[1]) * (0.85 + 0.1 * sin(_t * 9.0) + 0.05 * sin(_t * 21.0 + 0.7))


## R3.5: solo se prenden las luces que tocan lo que muestra la cámara.
func _show_visible_lights() -> void:
	var view: Rect2 = get_viewport().get_canvas_transform().affine_inverse() * get_viewport().get_visible_rect()
	Lighting.show_lights_near(self, view)


func _at(v: Array) -> Vector2:
	return Vector2(float(v[0]), float(v[1])) * _tile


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


## Apoyado: la base del dibujo (sin el aire de abajo del recorte) queda en el origen, centrado en x.
func _standing(recorte: String, pieza: String) -> Sprite2D:
	var s := _sprite(recorte, pieza)
	var pie: int = int((_atlas[recorte].get("pie", {}) as Dictionary).get(pieza, 0))
	s.position = Vector2(-s.region_rect.size.x / 2.0, -s.region_rect.size.y + pie)
	return s


# --- Fondo, piso y paredes ---

func _build_backdrop() -> void:
	var bg := Node2D.new()
	bg.z_index = -30
	var r := Rect2(-800, -500, _size.x * _tile + 1600, _size.y * _tile + 1000)
	bg.draw.connect(func() -> void: bg.draw_rect(r, DARK))
	# R3.5: el fondo casi negro no recibe luces: cubre toda la pantalla y cada luz lo volvía a pintar entero (FPS).
	bg.light_mask = 0
	add_child(bg)


func _build_floor() -> void:
	var f: Dictionary = cfg["piso"]
	var ts := TileSet.new()
	ts.tile_size = Vector2i(_tile, _tile)
	var src := TileSetAtlasSource.new()
	src.texture = _texture(f["recorte"])
	src.texture_region_size = Vector2i(_tile, _tile)
	for n: String in f["piezas"]:
		var p: Array = _atlas[f["recorte"]]["piezas"][n]
		var c := Vector2i(int(p[0]) / _tile, int(p[1]) / _tile)
		if not src.has_tile(c):
			src.create_tile(c)
	var id: int = ts.add_source(src)
	var layer := TileMapLayer.new()
	layer.name = "Floor"
	layer.tile_set = ts
	layer.z_index = -20
	add_child(layer)
	for y: int in range(WALL_ROWS, _size.y):
		for x: int in range(1, _size.x - 1):
			var p: Array = _atlas[f["recorte"]]["piezas"][f["piezas"][_rng.randi() % f["piezas"].size()]]
			layer.set_cell(Vector2i(x, y), id, Vector2i(int(p[0]) / _tile, int(p[1]) / _tile))


## Pared de atrás (revoque con moldura arriba, zócalo de madera abajo y una sombra al pie), paredes de los costados
## y la de abajo (con el hueco de la puerta), todas con colisión.
func _build_walls() -> void:
	var w: float = _size.x * _tile
	var h: float = _size.y * _tile
	var back := Node2D.new()
	back.name = "BackWall"
	back.z_index = -19
	var plaster := Color(cfg.get("pared", "#e6d7bd"))
	back.draw.connect(func() -> void:
		var top := Rect2(_tile, 0, w - _tile * 2, (WALL_ROWS - 1) * _tile)
		back.draw_rect(top, plaster)
		back.draw_rect(Rect2(top.position, Vector2(top.size.x, 10)), plaster.darkened(0.35))
		back.draw_rect(Rect2(top.position + Vector2(0, 10), Vector2(top.size.x, 3)), plaster.lightened(0.25))
		back.draw_rect(Rect2(_tile, WALL_ROWS * _tile, w - _tile * 2, 6), Color(0, 0, 0, 0.22)))
	add_child(back)
	var y: float = (WALL_ROWS - 1) * _tile
	for x: int in range(1, _size.x - 1):
		var piece: String = "izq" if x == 1 else ("der" if x == _size.x - 2 else "med")
		var s := _sprite("zocalo", piece)
		s.position = Vector2(x * _tile, y)
		s.z_index = -19
		add_child(s)
	var frame := Node2D.new()
	frame.name = "SideWalls"
	frame.z_index = 40
	var door: Vector2 = door_spot()
	frame.draw.connect(func() -> void:
		var edge := Color(0.36, 0.28, 0.26)
		frame.draw_rect(Rect2(0, 0, _tile, h), DARK.lightened(0.08))
		frame.draw_rect(Rect2(w - _tile, 0, _tile, h), DARK.lightened(0.08))
		frame.draw_rect(Rect2(_tile - 3, WALL_ROWS * _tile - 20, 3, h - WALL_ROWS * _tile + 20), edge)
		frame.draw_rect(Rect2(w - _tile, WALL_ROWS * _tile - 20, 3, h - WALL_ROWS * _tile + 20), edge)
		frame.draw_rect(Rect2(0, h - _tile + 12, door.x - 26, _tile - 12), DARK.lightened(0.08))
		frame.draw_rect(Rect2(door.x + 26, h - _tile + 12, w - door.x - 26, _tile - 12), DARK.lightened(0.08))
		frame.draw_rect(Rect2(_tile, h - _tile + 12, door.x - 26 - _tile, 3), edge)
		frame.draw_rect(Rect2(door.x + 26, h - _tile + 12, w - door.x - 26 - _tile, 3), edge)
		# Felpudo de la puerta, con la luz de afuera.
		frame.draw_rect(Rect2(door.x - 24, h - _tile + 12, 48, _tile - 12), Color(0.95, 0.85, 0.55, 0.35)))
	add_child(frame)
	var body := StaticBody2D.new()
	body.name = "Walls"
	body.collision_layer = WALL_LAYER
	add_child(body)
	for r: Rect2 in [
		Rect2(0, -40, w, WALL_ROWS * _tile + 40 - 4),
		Rect2(-40, 0, _tile + 40 - 2, h),
		Rect2(w - _tile + 2, 0, _tile + 40, h),
		Rect2(0, h - _tile + 14, door.x - 22, _tile + 40),
		Rect2(door.x + 22, h - _tile + 14, w, _tile + 40),
		Rect2(door.x - 30, h + 10, 60, 40),
	]:
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = r.size
		shape.shape = rect
		shape.position = r.get_center()
		body.add_child(shape)


# --- Muebles y gente ---

func _furniture(m: Dictionary) -> void:
	var at: Vector2 = _at(m["en"])
	if bool(m.get("piso", false)):
		var s := _sprite(m["recorte"], m["pieza"])
		s.position = (at - s.region_rect.size / 2.0).round()
		s.z_index = -15
		add_child(s)
		return
	var node: Node2D
	if m.has("hit"):
		var body := StaticBody2D.new()
		body.collision_layer = WALL_LAYER
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(float(m["hit"][0]), float(m["hit"][1]))
		shape.shape = rect
		shape.position = Vector2(0, -rect.size.y / 2.0)
		body.add_child(shape)
		var sh := GroundShadow.new()
		sh.size = Vector2(rect.size.x + 4, maxf(6.0, rect.size.x / 3.5))
		sh.alpha = 0.3
		sh.position = Vector2(3, -1)
		body.add_child(sh)
		node = body
	else:
		node = Node2D.new()
	node.name = String(m.get("pieza", m.get("dibujo", "Mueble"))).capitalize()
	node.position = at
	if bool(m.get("pared", false)):
		node.z_index = -18
	if m.has("z"):
		node.z_index = int(m["z"])
	if m.has("dibujo"):
		var drawn: Node2D = Props.drawing(str(m["dibujo"]))
		# R3.5: lo dibujado recibe la luz 2D como el piso (Lighting.dress).
		drawn.set_meta("normal_plana", true)
		node.add_child(drawn)
	else:
		var spr := _standing(m["recorte"], m["pieza"])
		spr.flip_h = bool(m.get("espejo", false))
		node.add_child(spr)
		if m.has("cuadros"):
			var frames: Array[Rect2] = []
			for f: String in m["cuadros"]:
				var fp: Array = _atlas[m["recorte"]]["piezas"][f]
				frames.append(Rect2(fp[0], fp[1], fp[2], fp[3]))
			_anims.append([spr, frames, float(m.get("fps", 8))])
	for e: Dictionary in m.get("encima", []):
		var top := _standing(m["recorte"], e["pieza"])
		top.position.y += float(e["dy"])
		node.add_child(top)
	for i: int in int(m.get("pociones", 0)):
		var p := Sprite2D.new()
		p.texture = POTION_TEX
		p.position = Vector2(-30 + i * 24, -34)
		node.add_child(p)
	if m.has("luz"):
		var l: Dictionary = m["luz"]
		var light := PointLight2D.new()
		light.texture = _light_texture()
		light.color = Color(l["color"])
		light.energy = float(l["energia"])
		light.texture_scale = float(l["escala"])
		light.position = Vector2(0, float(l.get("dy", 0)))
		var energy: float = float(l["energia"])
		# R3.5: con luz 2D, la luz tiene altura (relieve con los mapas de normales) y más energía, que la altura reparte.
		if not _l2.is_empty():
			light.height = float(_l2.get("altura", 0.0))
			energy *= float(_l2.get("energia", 1.0))
			light.energy = energy
		node.add_child(light)
		_flicker.append([light, energy])
	# Apoyado sobre otro mueble: se ordena desde más abajo (la base del de abajo) y se dibuja donde estaba.
	var lift: float = float(m.get("alzado", 0))
	if lift != 0.0:
		node.position.y += lift
		for c: Node in node.get_children():
			if c is Node2D:
				(c as Node2D).position.y -= lift
	add_child(node)


func _npc(n: Dictionary) -> void:
	var npcs: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/npcs.json"))
	var id: String = n["id"]
	var body := StaticBody2D.new()
	body.name = id.capitalize()
	body.collision_layer = WALL_LAYER
	body.position = _at(n["en"])
	var visual := CharacterVisual.new()
	body.add_child(visual)
	visual.build(str((npcs.get(id, {}) as Dictionary).get("personaje", id)))
	var look: Vector2 = Vector2(n["mira"][0], n["mira"][1]) if n.has("mira") else Vector2.DOWN
	visual.play(str(n.get("pose", "idle")) if visual.has_anim(str(n.get("pose", "idle"))) else "idle", look)
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(16, 8)
	shape.shape = rect
	shape.position = Vector2(0, -4)
	body.add_child(shape)
	# Se la alcanza desde adelante del mostrador: el punto de uso va `frente` px más abajo, el globito sobre su cabeza.
	var front: float = float(n.get("frente", 0))
	var it := Interactable.new()
	it.name = "Talk_" + id
	it.verb = Interactable.Verb.TALK
	it.reach = 40.0
	it.position = Vector2(0, 4 + front)
	it.bubble_offset = Vector2(0, -66 - front)
	it.used.connect(func() -> void: talk_requested.emit(id))
	body.add_child(it)
	add_child(body)
	_npc_bodies[id] = body


## Motas de polvo que flotan en la luz (dan aire y calidez a la habitación).
func _dust(amount: int) -> void:
	var p := CPUParticles2D.new()
	p.name = "Dust"
	p.z_index = 40
	var area := Rect2(Vector2(_tile, WALL_ROWS * _tile - 40), Vector2((_size.x - 2) * _tile, (_size.y - WALL_ROWS) * _tile))
	p.position = area.get_center()
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = area.size / 2.0
	p.amount = amount
	p.lifetime = 8.0
	p.preprocess = 8.0
	p.direction = Vector2(1, -0.4)
	p.spread = 80.0
	p.gravity = Vector2(0, -1.0)
	p.initial_velocity_min = 1.5
	p.initial_velocity_max = 5.0
	var c := Color(1.0, 0.92, 0.7)
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.3, 0.7, 1.0])
	ramp.colors = PackedColorArray([Color(c, 0), Color(c, 0.45), Color(c, 0.45), Color(c, 0)])
	p.color_ramp = ramp
	add_child(p)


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
