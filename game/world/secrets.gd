class_name Secrets
extends Node2D
## Los secretos y lugares especiales de la región (hito 5; docs/diseno/mundo.md §7, data/secretos.json). Cada uno con
## una pista que se ve sin guía; el estado se guarda en Progress.secrets. Lo arma Village desde recipe["secretos"]
## (lo genera tools/mapas/region.js). Todo dibujado de a píxel, con contorno oscuro y la luz del estilo LPC.
## - árbol hueco (2): una raíz grande con un hueco oscuro; se entra al escondite de Simón y vos de chicos;
## - piedras rúnicas (3): cinco piedras con un símbolo; tocadas en el orden de la base de la estatua, abren el
##   estanque escondido (el cerco de arbustos se abre);
## - círculo de hongos (7): de noche brillan; quieto en el medio unos segundos, bendición para la próxima bajada;
## - baldosa suelta (10): una baldosa levantada de la plaza; a los golpes suena hueco y aparece un gato; alimentado tres
##   días seguidos, se muda a tu casa (y de noche se oye un "miau" cerca: la pista);
## - claro de entrenamiento: troncos con marcas de espada y el muñeco de práctica; Simón practica a las 17;
## - aserradero de Julián: troncos apilados, caballete, aserrín y el tocón donde corta;
## - promesas (bloqueadas): la grieta detrás de la cascada, la pared agrietada de la bodega de Elías, el poste de la
##   isla y el pozo de la plaza, cada una con una frase que sugiere qué hace falta;
## - estatua de los Diez: diez figuras de piedra en ronda alrededor de una llama, con el orden de las runas en la base.

const OUT: Color = Color(0.13, 0.09, 0.08)
const STONE: Color = Color(0.6, 0.6, 0.6)
const RUNE_LIT: Color = Color(0.55, 0.95, 1.0)
## Los cinco símbolos (5×7): espiral, triángulo, ola, ojo y estrella.
const GLYPHS: Array = [
	["11111", "10001", "10111", "10101", "10001", "11111", "00000"],
	["00100", "01010", "01010", "10001", "10001", "11111", "00000"],
	["00000", "01001", "10110", "00000", "01001", "10110", "00000"],
	["00000", "01110", "10001", "10101", "10001", "01110", "00000"],
	["00100", "10101", "01110", "11111", "01110", "10101", "00100"],
]

var village: Village
var cfg: Dictionary
var runes: Array = [] # [nodo del símbolo, id]
var circle_center: Vector2 = Vector2.INF
## Centro del estanque escondido (ahí pican los peces raros).
var pond_center: Vector2 = Vector2.INF
var tile_at: Vector2 = Vector2.INF
var cat: Node2D
var _list: Array = []
var _seq: Array[int] = []
var _mushroom_lights: Array[PointLight2D] = []
var _still: float = 0.0
var _last_player: Vector2 = Vector2.INF
var _in_circle_done: bool = false
var _player: Node2D
var _tile_hits: int = 0
var _tile_bubble: SpeechBubble
var _tile_node: Node2D
var _meow_t: float = 5.0
var _dummy: Node2D
var _simon_slash: bool = false
var _sparkle: CPUParticles2D
## R3.7a: el pedazo de corazón del estanque (una sola vez: data/progresion.json → corazones.pedazos).
const POND_PIECE: String = "z1_estanque"
var pond_piece: HeartPickup


func setup(v: Village, list: Array) -> void:
	village = v
	_list = list


func _ready() -> void:
	name = "Secrets"
	cfg = Progress.secrets_cfg()
	for e: Dictionary in _list:
		var c := Vector2i(int(e["en"][0]), int(e["en"][1]))
		match str(e["tipo"]):
			"arbol_hueco": _hollow_tree(c)
			"runa": _rune(c, int(e["id"]))
			"estanque": _pond(c)
			"hongos": _mushrooms(c)
			"entrenamiento": _training(c)
			"aserradero": _sawmill(c)
			"estatua": _statue(c)
			"baldosa": _loose_tile(c)
			"pozo": _well(c)
			"grieta": _crack(c, e)
			"poste": _post(c)
			"mirar": _look_spot(village._cell_center(c), str(e["frase"]))


func _say(key: String, args: Array = []) -> void:
	var text: String = tr(key)
	if not args.is_empty():
		text = text % args
	village.secret_message.emit(text)


func _base(c: Vector2i) -> Vector2:
	return village._cell_center(c) + Vector2(0, village._tile / 2.0)


func _interact(at: Vector2, verb: Interactable.Verb, used: Callable, reach: float = 32.0, bubble_y: float = -48.0) -> Interactable:
	var it := Interactable.new()
	it.verb = verb
	it.reach = reach
	it.position = at
	it.bubble_offset = Vector2(0, bubble_y)
	it.used.connect(used)
	it.tier = Interactable.Tier.AMBIENT
	village.add_child(it)
	return it


func _look_spot(at: Vector2, key: String) -> void:
	var it := _interact(at, Interactable.Verb.LOOK, func() -> void: _say(key))
	it.name = "Look_" + key


# --- Árbol hueco (secreto 2) ---

func _hollow_tree(c: Vector2i) -> void:
	var base: Vector2 = _base(c)
	var body := StaticBody2D.new()
	body.name = "HollowTree"
	body.collision_layer = Village.WALL_LAYER
	body.position = base - Vector2(0, 14)
	var s: Sprite2D = village._standing("arboles", "oscuro_2")
	body.add_child(s)
	village._sway(s, 0.5)
	village._rect_shape_local(body, Rect2(-22, -10, 44, 10))
	village._shadow(body, Vector2(70, 18), Vector2(6, -2))
	village.add_child(body)
	var root := Drawn.new()
	root.name = "HollowRoot"
	root.position = base - Vector2(0, 12)
	root.painter = func(n: Node2D) -> void:
		# Una raíz grande y nudosa que se abre en arco: el hueco oscuro es la entrada.
		var bark := Color(0.4, 0.26, 0.17)
		var light := bark.lightened(0.25)
		var dark := bark.darkened(0.35)
		for side: float in [-1.0, 1.0]:
			for i: int in 4:
				var x: float = side * (10 + i * 5)
				var h: float = 16 - i * 3.5
				n.draw_rect(Rect2(x - 3, -h, 7, h + 1).abs(), OUT)
				n.draw_rect(Rect2(x - 2, -h + 1, 5, h - 1).abs(), bark)
				n.draw_rect(Rect2(x - 2, -h + 1, 5, 1).abs(), light)
				n.draw_rect(Rect2(x + 1 * side, -h + 2, 1, h - 3).abs(), dark)
		# El arco y el hueco.
		n.draw_rect(Rect2(-11, -22, 22, 23), OUT)
		n.draw_rect(Rect2(-10, -21, 20, 21), bark)
		n.draw_rect(Rect2(-10, -21, 20, 2), light)
		n.draw_rect(Rect2(-7, -15, 14, 16), OUT)
		n.draw_rect(Rect2(-6, -16, 12, 2), OUT)
		n.draw_rect(Rect2(-6, -14, 12, 15), Color(0.05, 0.03, 0.04))
		n.draw_rect(Rect2(-4, -16, 8, 2), Color(0.05, 0.03, 0.04))
		# Musgo arriba del arco.
		for x: int in range(-9, 10, 3):
			n.draw_rect(Rect2(x, -22 - (x % 2), 2, 1), Color(0.32, 0.5, 0.2))
	village.add_child(root)
	village._doors["@"] = base + Vector2(0, 4)
	var it := _interact(base + Vector2(0, 2), Interactable.Verb.ENTER, func() -> void: village.enter_requested.emit("arbol_hueco", "@"), 30.0, -56.0)
	it.name = "Door_arbol_hueco"


# --- Piedras rúnicas (secreto 3) y estanque escondido ---

func _rune(c: Vector2i, id: int) -> void:
	var base: Vector2 = _base(c)
	var body: StaticBody2D = village._solid("rocas", "alta_g", base, Vector2(36, 14), 40.0)
	body.name = "RuneStone%d" % id
	var glyph := Drawn.new()
	glyph.position = Vector2(-5, -38)
	glyph.set_meta("lit", false)
	glyph.painter = func(n: Node2D) -> void:
		var lit: bool = bool(n.get_meta("lit")) or bool(Progress.secrets.get("runas", false))
		var col: Color = RUNE_LIT if lit else Color(0.22, 0.22, 0.25)
		var rows: Array = GLYPHS[id]
		for y: int in rows.size():
			for x: int in 5:
				if str(rows[y])[x] == "1":
					n.draw_rect(Rect2(x * 2, y * 2, 2, 2), col)
					if not lit:
						n.draw_rect(Rect2(x * 2, y * 2, 2, 1), Color(0.5, 0.5, 0.52))
	body.add_child(glyph)
	var light := PointLight2D.new()
	light.texture = village._light_texture()
	light.color = RUNE_LIT
	light.energy = 0.0
	light.texture_scale = 0.5
	light.position = Vector2(0, -30)
	body.add_child(light)
	runes.append([glyph, id, light])
	_set_rune_lit(runes.size() - 1, bool(Progress.secrets.get("runas", false)))
	var it := _interact(base + Vector2(0, 8), Interactable.Verb.TOUCH, touch_rune.bind(id), 32.0, -60.0)
	it.name = "Rune%d" % id


func _set_rune_lit(i: int, on: bool) -> void:
	var r: Array = runes[i]
	(r[0] as Node2D).set_meta("lit", on)
	(r[0] as Node2D).queue_redraw()
	(r[2] as PointLight2D).energy = 0.7 if on else 0.0


## Toca una piedra: si es la que sigue en el orden de la estatua se prende; si no, se apagan todas.
func touch_rune(id: int) -> void:
	if bool(Progress.secrets.get("runas", false)):
		_say("RUNE_DONE")
		return
	var order: Array = cfg["runas_orden"]
	if int(order[_seq.size()]) != id:
		_seq.clear()
		for i: int in runes.size():
			_set_rune_lit(i, false)
		_say("RUNE_WRONG")
		return
	_seq.append(id)
	for i: int in runes.size():
		if int(runes[i][1]) == id:
			_set_rune_lit(i, true)
	if _seq.size() == order.size():
		Progress.secrets["runas"] = true
		_open_pond()
		_say("RUNE_SOLVED")


func runes_lit() -> int:
	return runes.filter(func(r: Array) -> bool: return bool((r[0] as Node2D).get_meta("lit"))).size()


func _pond(c: Vector2i) -> void:
	pond_center = village._cell_center(c)
	_sparkle = CPUParticles2D.new()
	_sparkle.name = "PondSparkle"
	_sparkle.position = village._cell_center(c)
	_sparkle.z_index = 20
	_sparkle.amount = 14
	_sparkle.lifetime = 2.0
	_sparkle.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	_sparkle.emission_sphere_radius = 70.0
	_sparkle.gravity = Vector2(0, -8)
	_sparkle.color = Color(0.7, 1.0, 0.95, 0.8)
	_sparkle.emitting = bool(Progress.secrets.get("runas", false))
	village.add_child(_sparkle)
	if bool(Progress.secrets.get("runas", false)):
		_pond_heart.call_deferred()


## El cerco se abre: los arbustos se van con un brillo y queda el estanque escondido.
func _open_pond() -> void:
	for h: Node2D in village.hedges:
		if is_instance_valid(h):
			var t := h.create_tween()
			t.tween_property(h, "modulate:a", 0.0, 0.6)
			t.tween_callback(h.queue_free)
	village.hedges.clear()
	if _sparkle:
		_sparkle.emitting = true
	_pond_heart()


## Con el cerco abierto, el pedazo de corazón brilla en la orilla (donde estaba el arbusto de más al sur) hasta que se
## levanta.
func _pond_heart() -> void:
	if Progress.heart_pieces.has(POND_PIECE) or village.hedge_spots.is_empty() or is_instance_valid(pond_piece):
		return
	var at: Vector2 = village.hedge_spots[0]
	for spot: Vector2 in village.hedge_spots:
		if spot.y > at.y:
			at = spot
	at -= Vector2(0, 8)
	pond_piece = HeartPickup.new()
	pond_piece.name = "PondHeart"
	pond_piece.position = at
	village.add_child(pond_piece)
	var it: Interactable = _interact(at, Interactable.Verb.TAKE, func() -> void: pass, 30.0, -34.0)
	it.name = "TakePondHeart"
	it.tier = Interactable.Tier.NORMAL
	it.used.connect(func() -> void:
		if is_instance_valid(pond_piece):
			pond_piece.queue_free()
		it.queue_free()
		village.heart_found.emit(POND_PIECE))


# --- Círculo de hongos (secreto 7) ---

func _mushrooms(c: Vector2i) -> void:
	circle_center = village._cell_center(c) + Vector2(0, 8)
	var kinds: Array = ["azul", "perla", "chato_lila", "ocre", "azul", "chato_naranja", "perla", "pizarra", "chato_lila"]
	for i: int in kinds.size():
		var a: float = TAU * float(i) / float(kinds.size())
		var node := Node2D.new()
		node.name = "GlowShroom"
		node.position = (circle_center + Vector2(cos(a) * 52.0, sin(a) * 34.0)).round()
		node.add_child(village._standing("hongos", kinds[i]))
		var light := PointLight2D.new()
		light.texture = village._light_texture()
		light.color = Color(0.5, 1.0, 0.85)
		light.energy = 0.0
		light.texture_scale = 0.45
		light.position = Vector2(0, -12)
		node.add_child(light)
		_mushroom_lights.append(light)
		village.add_child(node)


func _mushroom_tick(delta: float) -> void:
	var night: float = Clock.night(Progress.hour, Clock.seals())
	for l: PointLight2D in _mushroom_lights:
		l.energy = night * (0.6 + 0.15 * sin(Time.get_ticks_msec() * 0.002 + l.get_instance_id()))
	if _player == null:
		return
	var p: Vector2 = _player.global_position
	var inside: bool = p.distance_to(circle_center) < 18.0
	if not inside:
		_still = 0.0
		_in_circle_done = false
	elif night > 0.5 and not _in_circle_done:
		_still = _still + delta if _last_player != Vector2.INF and p.distance_to(_last_player) < 0.5 else 0.0
		if _still >= float(cfg["bendicion"]["segundos_quieto"]):
			_in_circle_done = true
			if str(Progress.secrets.get("bendicion", "")) == "":
				Progress.secrets["bendicion"] = "lista"
				_say("SECRET_BLESSING")
			else:
				_say("SECRET_BLESSING_HAVE")
	_last_player = p


# --- Baldosa suelta y el gato (secreto 10) ---

func _loose_tile(c: Vector2i) -> void:
	tile_at = village._cell_center(c)
	_tile_node = Drawn.new()
	_tile_node.name = "LooseTile"
	_tile_node.position = tile_at
	_tile_node.z_index = -14
	_tile_node.painter = func(n: Node2D) -> void:
		var lifted: bool = bool(Progress.secrets.get("baldosa", false))
		var slab := Rect2(-10, -7, 20, 14)
		if lifted:
			n.draw_rect(Rect2(-9, -6, 18, 12), Color(0.06, 0.05, 0.05))
			slab.position += Vector2(13, -6)
		n.draw_rect(slab.grow(1), OUT)
		n.draw_rect(slab, Color(0.63, 0.6, 0.55))
		n.draw_rect(Rect2(slab.position, Vector2(slab.size.x, 1)), Color(0.8, 0.77, 0.72))
		n.draw_rect(Rect2(slab.position + Vector2(5, 4), Vector2(1, 5)), Color(0.4, 0.38, 0.35))
		n.draw_rect(Rect2(slab.position + Vector2(6, 8), Vector2(4, 1)), Color(0.4, 0.38, 0.35))
	village.add_child(_tile_node)
	_tile_bubble = SpeechBubble.new()
	_tile_bubble.position = tile_at + Vector2(0, -24)
	village.add_child(_tile_bubble)
	if bool(Progress.secrets.get("baldosa", false)) and str(Progress.secrets.get("gato", "")) != "casa":
		_spawn_cat()


func _on_player_swing(_step: Dictionary, _aim: Vector2) -> void:
	if _player == null or bool(Progress.secrets.get("baldosa", false)) or tile_at == Vector2.INF:
		return
	if _player.global_position.distance_to(tile_at) > 34.0:
		return
	_tile_hits += 1
	var shake := _tile_node.create_tween()
	shake.tween_property(_tile_node, "position", tile_at + Vector2(1, 0), 0.04)
	shake.tween_property(_tile_node, "position", tile_at, 0.04)
	if _tile_hits >= int(cfg["gato"]["golpes"]):
		Progress.secrets["baldosa"] = true
		_tile_node.queue_redraw()
		_spawn_cat()
		_say("TILE_CAT")
	else:
		_tile_bubble.say(tr("TILE_HOLLOW"))


func _spawn_cat() -> void:
	cat = Props.drawing("gato")
	cat.name = "PlazaCat"
	cat.position = tile_at + Vector2(-2, 2)
	village.add_child(cat)
	var it := _interact(tile_at + Vector2(0, 8), Interactable.Verb.FEED, feed_cat, 30.0, -36.0)
	it.name = "FeedCat"


## Darle de comer: una vez por día; tres días seguidos y se muda a tu casa.
func feed_cat() -> void:
	var last: int = int(Progress.secrets.get("gato_ultimo", -99))
	if last == Progress.day:
		_say("CAT_FED_TODAY")
		return
	# Desde que hay pesca, el gato pide un pescado (el más barato que tengas).
	if not Progress.take_cheapest_fish():
		_say("CAT_WANTS_FISH")
		return
	var count: int = int(Progress.secrets.get("gato_dias", 0)) + 1 if last == Progress.day - 1 else 1
	Progress.secrets["gato_dias"] = count
	Progress.secrets["gato_ultimo"] = Progress.day
	var need: int = int(cfg["gato"]["dias"])
	if count >= need:
		Progress.secrets["gato"] = "casa"
		_say("CAT_MOVES")
		if is_instance_valid(cat):
			cat.queue_free()
		var feed: Node = village.get_node_or_null("FeedCat")
		if feed:
			feed.queue_free()
	else:
		_say("CAT_FED", [count, need])


# --- Claro de entrenamiento y aserradero ---

func _training(c: Vector2i) -> void:
	var center: Vector2 = village._cell_center(c) + Vector2(0, 10)
	_dummy = StaticBody2D.new()
	_dummy.name = "TrainingDummy"
	(_dummy as StaticBody2D).collision_layer = Village.WALL_LAYER
	_dummy.position = center + Vector2(34, 0)
	var s := Sprite2D.new()
	s.texture = preload("res://assets/propio/muneco.png")
	s.centered = false
	s.position = Vector2(-16, -46)
	_dummy.add_child(s)
	village._rect_shape_local(_dummy, Rect2(-8, -6, 16, 6))
	village._shadow(_dummy, Vector2(20, 6), Vector2(2, -1))
	village.add_child(_dummy)
	# Troncos con marcas de espada alrededor del claro.
	for off: Vector2 in [Vector2(-70, -36), Vector2(-64, 44), Vector2(70, 46)]:
		_marked_log(center + off)


func _marked_log(at: Vector2) -> void:
	var body := StaticBody2D.new()
	body.name = "MarkedLog"
	body.collision_layer = Village.WALL_LAYER
	body.position = at
	var s: Sprite2D = village._sprite("troncos", "tronco")
	s.centered = true
	s.rotation = PI / 2.0
	s.position = Vector2(0, -16)
	body.add_child(s)
	var marks := Drawn.new()
	marks.painter = func(n: Node2D) -> void:
		for i: int in 5:
			var x: float = -22 + i * 9
			n.draw_rect(Rect2(x, -24 + (i % 2) * 3, 1, 6), Color(0.85, 0.75, 0.6))
			n.draw_rect(Rect2(x + 1, -24 + (i % 2) * 3, 1, 6), Color(0.2, 0.12, 0.08))
	body.add_child(marks)
	village._rect_shape_local(body, Rect2(-30, -14, 60, 14))
	village._shadow(body, Vector2(64, 10), Vector2(3, 0))
	village.add_child(body)


func _training_tick() -> void:
	var simon: Villager = village.townsfolk.person("simon") if village.townsfolk else null
	if simon == null or _dummy == null:
		return
	# El muñeco se sacude con cada golpe de Simón.
	var slashing: bool = simon.get_visual().anim == "slash"
	if slashing and not _simon_slash and simon.global_position.distance_to(_dummy.global_position) < 70.0:
		var t := _dummy.create_tween()
		t.tween_property(_dummy, "rotation", 0.12, 0.06)
		t.tween_property(_dummy, "rotation", -0.06, 0.08)
		t.tween_property(_dummy, "rotation", 0.0, 0.1)
	_simon_slash = slashing
	# Si llegás a la hora de práctica, te saluda y entrenan juntos un rato.
	var hours: Array = cfg["simon_horas"]
	if _player and Progress.hour >= float(hours[0]) and Progress.hour < float(hours[1]) and int(Progress.secrets.get("simon_dia", -1)) != Progress.day:
		if _player.global_position.distance_to(simon.global_position) < 90.0 and not simon.is_traveling():
			Progress.secrets["simon_dia"] = Progress.day
			simon.bubble().say(tr("SIMON_TRAIN") % Progress.display_name())


func _sawmill(c: Vector2i) -> void:
	var center: Vector2 = village._cell_center(c) + Vector2(0, 10)
	village._solid("maderas", "pila", center + Vector2(-62, -30), Vector2(56, 14), 60.0).name = "SawLogs"
	village._solid("caballete", "caballete", center + Vector2(56, -20), Vector2(24, 8), 28.0).name = "SawHorse"
	var planks := Node2D.new()
	planks.position = center + Vector2(56, -19)
	var p: Sprite2D = village._standing("maderas", "tablas")
	p.position.y -= 12
	planks.add_child(p)
	village.add_child(planks)
	village._deco("aserrin", "aserrin", center + Vector2(26, 10), -14)
	village._deco("aserrin", "aserrin", center + Vector2(62, -8), -14)
	var stump: StaticBody2D = village._solid("troncos", "tocon", center + Vector2(30, 4), Vector2(30, 12), 40.0)
	stump.name = "ChoppingStump"
	for k: int in 2:
		var log := StaticBody2D.new()
		log.collision_layer = Village.WALL_LAYER
		log.position = center + Vector2(-58, 40 + k * 14)
		var s: Sprite2D = village._sprite("troncos", "tronco")
		s.centered = true
		s.rotation = PI / 2.0
		s.position = Vector2(0, -16)
		log.add_child(s)
		village._rect_shape_local(log, Rect2(-30, -14, 60, 14))
		village._shadow(log, Vector2(64, 10), Vector2(3, 0))
		village.add_child(log)


# --- Estatua de los Diez ---

func _statue(c: Vector2i) -> void:
	var at: Vector2 = _base(c) + Vector2(16, 0)
	var body := StaticBody2D.new()
	body.name = "StatueOfTen"
	body.collision_layer = Village.WALL_LAYER
	body.position = at
	village._rect_shape_local(body, Rect2(-38, -18, 76, 18))
	village._shadow(body, Vector2(84, 14), Vector2(4, -1))
	var art := Drawn.new()
	art.animated = true
	var order: Array = cfg["runas_orden"]
	art.painter = func(n: Node2D) -> void:
		# Base de piedra con el orden de las runas grabado.
		n.draw_rect(Rect2(-39, -19, 78, 19), OUT)
		n.draw_rect(Rect2(-38, -18, 76, 17), STONE.darkened(0.1))
		n.draw_rect(Rect2(-38, -18, 76, 2), STONE.lightened(0.2))
		for i: int in order.size():
			var rows: Array = GLYPHS[int(order[i])]
			for y: int in rows.size():
				for x: int in 5:
					if str(rows[y])[x] == "1":
						n.draw_rect(Rect2(-32 + i * 14 + x, -14 + y, 1, 1), Color(0.25, 0.25, 0.27))
		# Diez figuras en ronda alrededor de una llama (las de atrás primero).
		var figs: Array = []
		for i: int in 10:
			var a: float = TAU * float(i) / 10.0
			figs.append(Vector2(cos(a) * 26.0, -34.0 + sin(a) * 8.0))
		figs.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.y < b.y)
		# Las manos unidas: un aro de piedra a la altura de los brazos.
		for k: int in 64:
			var a2: float = TAU * float(k) / 64.0
			n.draw_rect(Rect2(Vector2(cos(a2) * 26.0, -42.0 + sin(a2) * 8.0).round(), Vector2(1, 1)), Color(0.42, 0.41, 0.4))
		var flame_drawn: bool = false
		for f: Vector2 in figs:
			if not flame_drawn and f.y > -34.0:
				_flame(n, Vector2(0, -36))
				flame_drawn = true
			# Piedra gris: las de adelante más claras, las de atrás en sombra.
			var shade: float = 0.62 + (f.y + 42.0) / 55.0
			var col := Color(0.62 * shade, 0.61 * shade, 0.6 * shade)
			var p: Vector2 = f.round()
			n.draw_rect(Rect2(p + Vector2(-4, -13), Vector2(8, 14)), OUT)
			n.draw_rect(Rect2(p + Vector2(-3, -12), Vector2(6, 12)), col)
			n.draw_rect(Rect2(p + Vector2(-3, -4), Vector2(6, 4)), col.darkened(0.2))
			n.draw_rect(Rect2(p + Vector2(-3, -18), Vector2(6, 6)), OUT)
			n.draw_rect(Rect2(p + Vector2(-2, -17), Vector2(4, 4)), col.lightened(0.08))
			n.draw_rect(Rect2(p + Vector2(-3, -12), Vector2(1, 8)), col.lightened(0.18))
		if not flame_drawn:
			_flame(n, Vector2(0, -36))
	body.add_child(art)
	var light := PointLight2D.new()
	light.texture = village._light_texture()
	light.color = Color(1.0, 0.7, 0.35)
	light.energy = 0.6
	light.texture_scale = 0.7
	light.position = Vector2(0, -40)
	body.add_child(light)
	village.add_child(body)
	_interact(at + Vector2(0, 10), Interactable.Verb.LOOK, func() -> void: _say("STATUE_LOOK"), 36.0, -76.0).name = "LookStatue"


func _flame(n: Node2D, at: Vector2) -> void:
	var t: float = Time.get_ticks_msec() * 0.001
	var h: int = 7 + int(round(sin(t * 9.0) * 1.5))
	n.draw_rect(Rect2(at + Vector2(-3, -2), Vector2(6, 3)), Color(0.35, 0.33, 0.33))
	for y: int in h:
		var w: int = maxi(1, 4 - int(y * 4 / h))
		var col: Color = Color(1.0, 0.85, 0.4) if y < h / 2 else Color(1.0, 0.5, 0.2)
		n.draw_rect(Rect2(at + Vector2(-w / 2.0 + round(sin(t * 7.0 + y) * 0.6), -3 - y), Vector2(w, 1)), col)


# --- Promesas: pozo, grietas, poste ---

func _well(c: Vector2i) -> void:
	var at: Vector2 = _base(c) - Vector2(0, 4)
	var body := StaticBody2D.new()
	body.name = "PlazaWell"
	body.collision_layer = Village.WALL_LAYER
	body.position = at
	village._rect_shape_local(body, Rect2(-17, -14, 34, 14))
	village._shadow(body, Vector2(40, 10), Vector2(3, -1))
	var art := Drawn.new()
	art.painter = func(n: Node2D) -> void:
		var wood := Color(0.45, 0.3, 0.18)
		for x: int in [-15, 12]:
			n.draw_rect(Rect2(x, -40, 3, 30), OUT)
			n.draw_rect(Rect2(x + 1, -39, 1, 28), wood)
		n.draw_rect(Rect2(-19, -46, 38, 7), OUT)
		n.draw_rect(Rect2(-18, -45, 36, 5), Color(0.55, 0.28, 0.2))
		n.draw_rect(Rect2(-18, -45, 36, 1), Color(0.7, 0.4, 0.3))
		n.draw_rect(Rect2(-1, -39, 1, 14), Color(0.3, 0.25, 0.2))
		n.draw_rect(Rect2(-3, -26, 6, 5), wood.darkened(0.2))
		n.draw_rect(Rect2(-17, -16, 34, 14), OUT)
		n.draw_rect(Rect2(-16, -15, 32, 12), STONE)
		n.draw_rect(Rect2(-12, -14, 24, 5), Color(0.03, 0.03, 0.04))
		for x: int in range(-16, 16, 6):
			n.draw_rect(Rect2(x, -8, 1, 5), STONE.darkened(0.35))
		n.draw_rect(Rect2(-16, -15, 32, 1), STONE.lightened(0.25))
	body.add_child(art)
	village.add_child(body)
	_interact(at + Vector2(0, 10), Interactable.Verb.LOOK, func() -> void: _say("PROMISE_WELL"), 32.0, -60.0).name = "LookWell"


func _crack(c: Vector2i, e: Dictionary) -> void:
	var at: Vector2 = village._cell_center(c)
	var art := Drawn.new()
	art.name = "Crack"
	art.position = at
	art.z_index = 2 if bool(e.get("pared", false)) else -17
	art.painter = func(n: Node2D) -> void:
		var pts: Array[Vector2] = [Vector2(0, -14), Vector2(-2, -9), Vector2(1, -4), Vector2(-1, 1), Vector2(2, 6), Vector2(0, 12)]
		for i: int in pts.size() - 1:
			var a: Vector2 = pts[i]
			var b: Vector2 = pts[i + 1]
			for k: int in 6:
				var p: Vector2 = a.lerp(b, k / 5.0).round()
				n.draw_rect(Rect2(p, Vector2(2, 1)), Color(0.08, 0.05, 0.05))
				n.draw_rect(Rect2(p + Vector2(-1, 0), Vector2(1, 1)), Color(0.75, 0.62, 0.5))
		for b: Vector2 in [Vector2(-5, -6), Vector2(3, 2), Vector2(-4, 8)]:
			n.draw_rect(Rect2(b, Vector2(3, 1)), Color(0.08, 0.05, 0.05))
		n.draw_rect(Rect2(-6, 13, 4, 3), Color(0.45, 0.35, 0.28))
		n.draw_rect(Rect2(3, 14, 3, 2), Color(0.45, 0.35, 0.28))
	village.add_child(art)
	var look: Array = e.get("mirar", e["en"])
	_look_spot(village._cell_center(Vector2i(int(look[0]), int(look[1]))), str(e["frase"]))


func _post(c: Vector2i) -> void:
	var art := Drawn.new()
	art.name = "IslandPost"
	art.position = _base(c) - Vector2(0, 6)
	art.painter = func(n: Node2D) -> void:
		n.draw_rect(Rect2(-3, -26, 6, 26), OUT)
		n.draw_rect(Rect2(-2, -25, 4, 24), Color(0.45, 0.3, 0.18))
		n.draw_rect(Rect2(-2, -25, 1, 24), Color(0.6, 0.42, 0.26))
		n.draw_rect(Rect2(-5, -29, 10, 5), OUT)
		n.draw_rect(Rect2(-4, -28, 8, 3), Color(0.55, 0.57, 0.62))
		n.draw_rect(Rect2(-2, -27, 4, 1), Color(0.15, 0.15, 0.18))
	village.add_child(art)


# --- Cada cuadro ---

func _process(delta: float) -> void:
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group(&"player") as Node2D
		if _player and _player.has_signal("swing") and not _player.is_connected("swing", _on_player_swing):
			_player.connect("swing", _on_player_swing)
	if circle_center != Vector2.INF:
		_mushroom_tick(delta)
	_training_tick()
	# La pista de la baldosa: de noche, cerca, a veces se oye un "miau".
	if tile_at != Vector2.INF and not bool(Progress.secrets.get("baldosa", false)) and _player:
		_meow_t -= delta
		if _meow_t <= 0.0:
			_meow_t = randf_range(7.0, 12.0)
			if Clock.night(Progress.hour, Clock.seals()) > 0.4 and _player.global_position.distance_to(tile_at) < 160.0:
				_tile_bubble.say(tr("TILE_MEOW"))


## Un dibujo hecho por código (con una función que pinta); `animated` lo redibuja cada cuadro.
class Drawn extends Node2D:
	var painter: Callable
	var animated: bool = false

	func _process(_delta: float) -> void:
		if animated:
			queue_redraw()

	func _draw() -> void:
		if painter.is_valid():
			painter.call(self)
