class_name KingHall
extends Node2D
## M5.4b, la Sala del Rey (docs/decisiones-m5.md, sección M5.4b). Lo que la sala tiene alrededor de la pelea, armado
## por DungeonFloor desde el JSON del piso ("trono", "tumbas" y "mosaico", en tiles de la sala):
## - el trono al norte (sólido), con la luz del sello detrás: un brillo dorado que respira mientras el sello está entero
##   ("la luz del fondo de la sala", historia.md §11.10);
## - las tumbas de los costados: losas cerradas que se parten en la fase 2 (de ahí salen los esqueletos);
## - el sello: el sol de los Diez del piso (el mosaico). Al caer el Rey se rompe (break_seal): brilla, se raja desde el
##   centro, sube una columna de luz, saltan astillas y la luz del fondo se apaga. Después queda rajado y oscuro para
##   siempre (set_broken, cuando la sala ya está limpia).
## Arte: assets/propio/rey.png (tools/arte/rey.js).

const TEX: Texture2D = preload("res://assets/propio/rey.png")
const THRONE: Rect2 = Rect2(0, 0, 48, 64)
const TOMB: Rect2 = Rect2(48, 0, 32, 48)
const TOMB_OPEN: Rect2 = Rect2(80, 0, 32, 48)
const GLOW: Color = Color(1.0, 0.82, 0.42)
const CRACK: Color = Color(0.06, 0.03, 0.02, 0.9)
const LIGHT: Color = Color(1.0, 0.95, 0.75)

var throne_pos: Vector2


## R3.0: el tope del respaldo del trono (con la luz del sello), para que la cámara lo deje debajo del HUD.
func throne_top() -> float:
	return throne_pos.y - 100.0


var seal_pos: Vector2
## Dónde se abre el portal al vencer al Rey ("portal" en el JSON; si no, el sello).
var portal_pos: Vector2
var tombs: Array[Vector2] = []
var broken: bool = false
var tombs_open: bool = false
var _tomb_sprites: Array[Sprite2D] = []
var _glow: Sprite2D
var _light: PointLight2D
var _seal: Node2D
var _t: float = 0.0
## 0 = sello entero; sube durante la rotura (rajaduras que crecen) y queda en 1.
var _crack: float = 0.0
## Columna de luz de la rotura (1 al empezar, se apaga).
var _pillar: float = 0.0
var _rays: Array = []


## `room_px`: el rectángulo de la sala en px; `cfg`: la configuración de la sala en el JSON del piso.
func setup(room_px: Rect2, cfg: Dictionary) -> void:
	var tile: float = float(FloorPlan.TILE)
	var t: Array = cfg.get("trono", [])
	throne_pos = room_px.position + Vector2(float(t[0]), float(t[1])) * tile
	var m: Array = cfg.get("mosaico", [t[0], float(t[1]) + 3.0])
	seal_pos = room_px.position + Vector2(float(m[0]), float(m[1])) * tile
	var pp: Array = cfg.get("portal", m)
	portal_pos = room_px.position + Vector2(float(pp[0]), float(pp[1])) * tile
	for p: Array in cfg.get("tumbas", []):
		tombs.append(room_px.position + Vector2(float(p[0]), float(p[1])) * tile)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5104
	for i: int in 12:
		var a: float = TAU * i / 12.0 + rng.randf_range(-0.18, 0.18)
		_rays.append([a, rng.randf_range(26.0, 46.0), rng.randf_range(-0.5, 0.5)])


func _ready() -> void:
	name = "KingHall"
	y_sort_enabled = true # R3.12a: el trono se ordena por su base (antes, siempre detrás del jugador)
	# Detrás del trono, contra la pared: la luz del sello (brillo aditivo y una luz chica que tiñe el piso).
	_glow = Sprite2D.new()
	_glow.texture = FirePiece._glow()
	_glow.position = throne_pos + Vector2(0, -80)
	_glow.scale = Vector2(3.6, 3.0)
	_glow.modulate = Color(GLOW, 0.5)
	_glow.z_index = -18
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = add
	add_child(_glow)
	_light = PointLight2D.new()
	_light.texture = FirePiece._glow()
	_light.color = GLOW
	_light.energy = 0.55
	_light.texture_scale = 3.2
	_light.position = throne_pos + Vector2(0, -50)
	add_child(_light)
	# El trono: sólido, ordenado por profundidad con lo demás (y_sort del piso).
	var body := StaticBody2D.new()
	body.name = "Throne"
	body.position = throne_pos
	body.collision_layer = Room.WALL_LAYER
	body.collision_mask = 0
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(88, 28)
	shape.shape = box
	shape.position = Vector2(0, -14)
	body.add_child(shape)
	var s := Sprite2D.new()
	s.texture = TEX
	s.region_enabled = true
	s.region_rect = THRONE
	# Al doble, como el Rey (escala entera, la misma densidad de píxel que él).
	s.centered = false
	s.scale = Vector2(2, 2)
	s.position = Vector2(-48, -124)
	body.add_child(s)
	var sh := GroundShadow.new()
	sh.size = Vector2(100, 18)
	sh.alpha = 0.35
	sh.moves = false
	sh.show_behind_parent = true
	body.add_child(sh)
	add_child(body)
	# Las tumbas van planas en el piso (debajo de todo lo que está de pie).
	for p: Vector2 in tombs:
		var tomb := Sprite2D.new()
		tomb.texture = TEX
		tomb.region_enabled = true
		tomb.region_rect = TOMB
		tomb.position = p
		tomb.z_index = -17
		add_child(tomb)
		_tomb_sprites.append(tomb)
	# El sello (rajaduras y columna de luz), encima del mosaico.
	_seal = Node2D.new()
	_seal.name = "Seal"
	_seal.position = seal_pos
	_seal.z_index = -16
	_seal.draw.connect(_draw_seal)
	add_child(_seal)


## Dónde se para el Rey al empezar (delante del trono).
func king_spot() -> Vector2:
	return throne_pos + Vector2(0, 64)


## Dónde aparecen los esqueletos (el centro de cada tumba, un poco abajo para que no queden sobre la pared).
func tomb_points() -> Array:
	var out: Array = []
	for p: Vector2 in tombs:
		out.append(p + Vector2(0, 6))
	return out


## Fase 2: las losas se parten (con polvo y un golpe seco, que pone Main).
func open_tombs() -> void:
	tombs_open = true
	for s: Sprite2D in _tomb_sprites:
		if s.region_rect == TOMB_OPEN:
			continue
		s.region_rect = TOMB_OPEN
		var t := s.create_tween()
		s.position.x += 2.0
		t.tween_property(s, "position:x", s.position.x - 2.0, 0.18).set_trans(Tween.TRANS_ELASTIC)
		_mist(s.position)


## Niebla verdosa que sube despacio del pozo de una tumba abierta, con un brillo apenas (se ve de lejos: de ahí salen).
func _mist(at: Vector2) -> void:
	var g := Sprite2D.new()
	g.texture = FirePiece._glow()
	g.position = at + Vector2(0, -2)
	g.scale = Vector2(0.9, 1.1)
	g.modulate = Color(0.55, 1.0, 0.6, 0.35)
	g.z_index = -16
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	g.material = add
	add_child(g)
	var p := CPUParticles2D.new()
	p.position = at + Vector2(0, -6)
	p.amount = 6
	p.lifetime = 2.2
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(9, 12)
	p.direction = Vector2.UP
	p.spread = 20.0
	p.gravity = Vector2(0, -6)
	p.initial_velocity_min = 4.0
	p.initial_velocity_max = 10.0
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.0
	p.color = Color(0.6, 0.9, 0.62, 0.45)
	p.z_index = -15
	add_child(p)


## La rotura del sello (con reloj real: el remate va en cámara lenta). Dura `seconds`.
func break_seal(seconds: float = 2.6) -> void:
	broken = true
	var t := create_tween().set_ignore_time_scale(true)
	# Primero el sello se enciende y la luz del fondo sube.
	t.tween_method(func(v: float) -> void: _glow.modulate.a = v, 0.5, 1.0, seconds * 0.25)
	t.parallel().tween_property(_light, "energy", 1.4, seconds * 0.25)
	# Se raja del centro hacia afuera, con la columna de luz.
	t.tween_callback(func() -> void: _pillar = 1.0)
	t.tween_method(func(v: float) -> void:
		_crack = v
		_seal.queue_redraw(), 0.0, 1.0, seconds * 0.35)
	t.parallel().tween_method(func(v: float) -> void:
		_pillar = v
		_seal.queue_redraw(), 1.0, 0.0, seconds * 0.6)
	# La luz del fondo titila y se apaga.
	t.tween_callback(_shards)
	for k: int in 3:
		t.tween_property(_light, "energy", 0.2, 0.06)
		t.tween_property(_light, "energy", 0.9, 0.08)
	t.tween_property(_light, "energy", 0.0, seconds * 0.2)
	t.parallel().tween_method(func(v: float) -> void: _glow.modulate.a = v, 1.0, 0.0, seconds * 0.2)
	t.tween_callback(func() -> void:
		_light.visible = false
		_light.remove_meta("_luz_oculta") # que Lighting no la vuelva a prender
		_glow.visible = false)


## Ya roto (la sala limpia, al volver): rajado y apagado.
func set_broken() -> void:
	broken = true
	_crack = 1.0
	_pillar = 0.0
	_light.visible = false
	_light.remove_meta("_luz_oculta")
	_glow.visible = false
	open_tombs()
	_seal.queue_redraw()


## El color de la luz del fondo según la fase: dorada (1), verdosa de tumba (2), roja (3).
func set_mood(n: int) -> void:
	var c: Color = [GLOW, Color(0.7, 1.0, 0.6), Color(1.0, 0.42, 0.3)][clampi(n - 1, 0, 2)]
	var t := create_tween()
	t.tween_property(_light, "color", c, 0.6)
	t.parallel().tween_property(_glow, "self_modulate", Color(c.r, c.g, c.b), 0.6)


## Para que la cámara mire el sello durante el remate.
func seal_node() -> Node2D:
	return _seal


## (Con la luz 2D, Lighting la oculta mientras no se ve la sala: eso no cuenta como apagada.)
func light_on() -> bool:
	return (_light.visible or _light.has_meta("_luz_oculta")) and _light.energy > 0.05


func _process(delta: float) -> void:
	_t += delta
	if not broken:
		# Respira despacio mientras el sello está entero.
		_glow.modulate.a = 0.42 + 0.1 * sin(_t * 1.6)
		_light.energy = 0.5 + 0.08 * sin(_t * 1.6)


func _shards() -> void:
	for k: int in 2:
		var p := CPUParticles2D.new()
		p.one_shot = true
		p.explosiveness = 0.9
		p.amount = 22 if k == 0 else 10
		p.lifetime = 0.9
		p.direction = Vector2.UP
		p.spread = 180.0
		p.gravity = Vector2(0, 240)
		p.initial_velocity_min = 60.0
		p.initial_velocity_max = 150.0
		p.scale_amount_min = 1.0
		p.scale_amount_max = 2.5
		p.color = Color(1.0, 0.86, 0.45) if k == 0 else Color(0.55, 0.46, 0.38)
		p.position = seal_pos
		p.z_index = 3
		p.emitting = true
		add_child(p)
		get_tree().create_timer(1.4, true, false, true).timeout.connect(p.queue_free)


## Las rajaduras (en el piso: aplastadas en Y) y la columna de luz.
func _draw_seal() -> void:
	if _pillar > 0.0:
		var w: float = 10.0 + 26.0 * _pillar
		var h: float = 220.0
		for i: int in 3:
			var k: float = 1.0 - i * 0.3
			_seal.draw_rect(Rect2(Vector2(-w * k / 2.0, -h), Vector2(w * k, h)).abs(), Color(LIGHT, 0.18 * _pillar))
		_seal.draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.5))
		_seal.draw_circle(Vector2.ZERO, 30.0 + 30.0 * (1.0 - _pillar), Color(LIGHT, 0.35 * _pillar))
		_seal.draw_set_transform(Vector2.ZERO)
	if _crack <= 0.0:
		return
	# Cada rayo: una línea quebrada del centro hacia afuera, que crece con _crack.
	for r: Array in _rays:
		var a: float = float(r[0])
		var len: float = float(r[1]) * _crack
		var bend: float = float(r[2])
		var pts := PackedVector2Array([Vector2.ZERO])
		for j: int in 4:
			var d: float = len * (j + 1) / 4.0
			var aa: float = a + bend * (0.3 if j % 2 == 0 else -0.25)
			pts.append((Vector2(cos(aa), sin(aa) * 0.5) * d).round())
		_seal.draw_polyline(pts, CRACK, 1.0)
	_seal.draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.5))
	_seal.draw_circle(Vector2.ZERO, 7.0 * _crack, Color(0.04, 0.02, 0.02, 0.85))
	_seal.draw_set_transform(Vector2.ZERO)
