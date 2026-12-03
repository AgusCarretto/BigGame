class_name QuestWorld
extends Node2D
## Lo de las misiones que está en la región (game/quests.gd):
## - el "!" sobre los NPCs que tienen algo para vos;
## - el tablero de pedidos de la plaza (encargos cortos que rotan cada día);
## - las cosas para juntar: las gallinas escapadas de Doña Inés (si llegás corriendo se espantan, hasta dos veces) y la
##   flor de luna (solo de noche, brilla apenas entre los juncos);
## - las marcas de tiza de Simón en los troncos (mientras dura su misión);
## - los pasos "ir": si llegás al lugar (a la hora pedida).

signal board_used
## Una misión avanzó o terminó por algo que pasó acá (llegar, juntar).
signal quest_moved(id: String, finished: bool)

const OUT: Color = Color(0.13, 0.09, 0.08)
const SHEET: Texture2D = preload("res://assets/propio/animales.png")

var village: Village
var board_at: Vector2 = Vector2.INF
var _things: Dictionary = {} # "id:i" -> nodo
var _marks: Array[Node2D] = []
var _t: float = 0.0
var _player: Player
var _board_it: Interactable
var _board_art: Node2D
var _board_open: bool = false


func setup(v: Village) -> void:
	village = v


func _ready() -> void:
	name = "QuestWorld"
	_build_board(Vector2i(66, 47))
	for c: Array in Quests.data().get("marcas_tiza", []):
		var m := ChalkMark.new()
		m.position = Vector2((float(c[0]) + 0.5) * 32.0, (float(c[1]) + 0.5) * 32.0 - 20.0)
		m.z_index = 2
		village.add_child(m)
		_marks.append(m)
	refresh()


func _process(delta: float) -> void:
	_t += delta
	if _t < 0.3:
		return
	_t = 0.0
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group(&"player") as Player
	refresh()
	for id: String in Quests.check_all():
		quest_moved.emit(id, Quests.is_done(id))
	if _player:
		for id: String in Quests.on_position(Vector2i((_player.global_position / 32.0).floor())):
			quest_moved.emit(id, Quests.is_done(id))


## Pone al día el "!", las cosas para juntar y las marcas de tiza.
func refresh() -> void:
	if village.townsfolk:
		var story_npc: String = Story.marked_npc()
		for id: String in village.townsfolk.people:
			var who: Node2D = village.townsfolk.people[id]
			# Jerarquía: el "!" de la historia (dorado, grande) le gana al de una misión (claro, chico).
			_mark(who, Quests.has_something(id) and id != story_npc)
			_mark(who, id == story_npc, true)
	# El tablero se usa recién con el juego abierto (presentación gradual, Story).
	if _board_it and _board_open != Story.side_open():
		_board_open = Story.side_open()
		_board_it.enabled = _board_open
		if _board_art:
			_board_art.queue_redraw()
	var chalk: bool = Quests.is_active("tiza")
	for m: Node2D in _marks:
		m.visible = chalk
	var night: bool = Clock.night(Progress.hour, Clock.seals()) > 0.5
	var want: Dictionary = {}
	for id: String in Quests.active():
		var s: Dictionary = Quests.step(id)
		if s.get("tipo", "") != "juntar":
			continue
		var got: Array = Quests.state(id).get("juntadas", [])
		var list: Array = s["cosas"]
		for i: int in list.size():
			if got.has(i) or (bool(list[i].get("noche", false)) and not night):
				continue
			want["%s:%d" % [id, i]] = list[i]
	for k: String in _things.keys():
		if not want.has(k):
			if is_instance_valid(_things[k]):
				_things[k].queue_free()
			_things.erase(k)
	for k: String in want:
		if not _things.has(k):
			_things[k] = _spawn_thing(k, want[k])


static func _mark(n: Node2D, on: bool, story: bool = false) -> void:
	var mark_name: String = "StoryMark" if story else "QuestMark"
	var m: Node = n.get_node_or_null(mark_name)
	if story:
		for c: Node in n.get_children():
			if c is Interactable:
				(c as Interactable).tier = Interactable.Tier.STORY if on else Interactable.Tier.NORMAL
	if on and m == null:
		var qm := QuestMark.new()
		qm.name = mark_name
		qm.story = story
		qm.position = Vector2(0, -74 if story else -70)
		n.add_child(qm)
	elif not on and m != null:
		m.queue_free()


func _spawn_thing(key: String, cfg: Dictionary) -> Node2D:
	var at := Vector2((float(cfg["en"][0]) + 0.5) * 32.0, (float(cfg["en"][1]) + 0.5) * 32.0 + 8.0)
	var thing: Node2D = MoonFlower.new() if bool(cfg.get("flor", false)) else LostHen.new()
	thing.name = "Collect_" + key.replace(":", "_")
	thing.position = at
	village.add_child(thing)
	var it := Interactable.new()
	it.verb = Interactable.Verb.TAKE
	it.reach = 26.0
	it.bubble_offset = Vector2(0, -40)
	it.used.connect(_collect.bind(key))
	thing.add_child(it)
	return thing


func _collect(key: String) -> void:
	var id: String = key.get_slice(":", 0)
	var i: int = int(key.get_slice(":", 1))
	var thing: Node2D = _things.get(key)
	if thing is LostHen and (thing as LostHen).spooked(_player):
		return
	Quests.on_collect(id, i)
	refresh()
	quest_moved.emit(id, Quests.is_done(id))


# --- Tablero de pedidos ---

func _build_board(c: Vector2i) -> void:
	board_at = Vector2((c.x + 0.5) * 32.0, (c.y + 1) * 32.0)
	var body := StaticBody2D.new()
	body.name = "QuestBoard"
	body.collision_layer = Village.WALL_LAYER
	body.position = board_at
	village._rect_shape_local(body, Rect2(-20, -8, 40, 8))
	village._shadow(body, Vector2(46, 10), Vector2(3, -1))
	var art := Secrets.Drawn.new()
	art.painter = func(n: Node2D) -> void:
		var wood := Color(0.48, 0.32, 0.19)
		for x: int in [-18, 15]:
			n.draw_rect(Rect2(x, -40, 4, 40), OUT)
			n.draw_rect(Rect2(x + 1, -39, 2, 39), wood)
		n.draw_rect(Rect2(-22, -46, 44, 30), OUT)
		n.draw_rect(Rect2(-21, -45, 42, 28), wood)
		n.draw_rect(Rect2(-21, -45, 42, 2), wood.lightened(0.2))
		n.draw_rect(Rect2(-21, -19, 42, 2), wood.darkened(0.3))
		n.draw_rect(Rect2(-23, -49, 46, 4), wood.darkened(0.25))
		# Papelitos clavados (uno por encargo del día que queda).
		var papers: int = Quests.board_offers().size()
		for i: int in papers:
			var px: float = -17 + i * 12
			n.draw_rect(Rect2(px, -42 + (i % 2) * 3, 9, 11), Color(0.93, 0.9, 0.8))
			n.draw_rect(Rect2(px, -42 + (i % 2) * 3, 9, 1), Color(1, 1, 0.95))
			for ly: int in [3, 5, 7]:
				n.draw_rect(Rect2(px + 2, -42 + (i % 2) * 3 + ly, 5, 1), Color(0.45, 0.42, 0.38))
			n.draw_rect(Rect2(px + 4, -42 + (i % 2) * 3, 1, 1), Color(0.7, 0.2, 0.2))
	body.add_child(art)
	_board_art = art
	village.add_child(body)
	var it := Interactable.new()
	_board_it = it
	_board_open = Story.side_open()
	it.enabled = _board_open
	it.name = "BoardRead"
	it.verb = Interactable.Verb.READ
	it.reach = 34.0
	it.position = board_at + Vector2(0, 8)
	it.bubble_offset = Vector2(0, -64)
	it.used.connect(func() -> void: board_used.emit())
	village.add_child(it)


## "!" sobre la cabeza. El de una misión: una placa clara y chica que sube y baja apenas. El de la historia: más
## grande, dorado y con un halo que respira, para que se distinga de lejos.
class QuestMark extends Node2D:
	var story: bool = false
	var _t: float = 0.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var y: float = round(sin(_t * 3.0) * 1.5)
		var o := Color(0.13, 0.09, 0.08)
		if story:
			var glow: float = 0.22 + 0.12 * sin(_t * 2.4)
			draw_circle(Vector2(0, -1 + y), 13.0, Color(1.0, 0.8, 0.3, glow * 0.6))
			draw_circle(Vector2(0, -1 + y), 9.0, Color(1.0, 0.85, 0.4, glow))
			draw_rect(Rect2(-6, -11 + y, 12, 19), o)
			draw_rect(Rect2(-5, -10 + y, 10, 17), Color(1.0, 0.78, 0.2))
			draw_rect(Rect2(-5, -10 + y, 10, 2), Color(1.0, 0.95, 0.6))
			draw_rect(Rect2(-5, 5 + y, 10, 2), Color(0.8, 0.5, 0.12))
			draw_rect(Rect2(-1, -8 + y, 3, 8), o)
			draw_rect(Rect2(-1, 2 + y, 3, 3), o)
			return
		draw_rect(Rect2(-4, -7 + y, 8, 13), o)
		draw_rect(Rect2(-3, -6 + y, 6, 11), Color(0.95, 0.92, 0.84))
		draw_rect(Rect2(-3, -6 + y, 6, 1), Color(1.0, 1.0, 0.95))
		draw_rect(Rect2(-1, -5 + y, 2, 5), o)
		draw_rect(Rect2(-1, 2 + y, 2, 2), o)


## Gallina escapada: la de las gallinas del corral, quieta y picoteando; si llegás corriendo se espanta (dos veces).
class LostHen extends Node2D:
	var _s: Sprite2D
	var _flees: int = 0
	var _t: float = 0.0

	func _ready() -> void:
		_s = Sprite2D.new()
		_s.texture = SHEET
		_s.region_enabled = true
		_s.region_rect = Rect2(0, 0, 32, 32)
		_s.centered = false
		_s.position = Vector2(-16, -30)
		add_child(_s)

	func _process(delta: float) -> void:
		_t += delta
		_s.region_rect = Rect2((4 + int(_t * 3.0) % 2) * 32 if fmod(_t, 4.0) < 1.5 else 0, 0, 32, 32)

	## Si el jugador llega corriendo, salta para el costado (como mucho dos veces) y no se deja agarrar todavía.
	func spooked(p: Player) -> bool:
		if p == null or _flees >= 2 or p.velocity.length() < 90.0:
			return false
		_flees += 1
		var away: Vector2 = (global_position - p.global_position).normalized() * 40.0
		create_tween().tween_property(self, "position", position + away, 0.25)
		return true


## La flor de luna: blanca, entre los juncos, con un brillo que respira.
class MoonFlower extends Node2D:
	var _t: float = 0.0

	func _ready() -> void:
		var l := PointLight2D.new()
		var g := Gradient.new()
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
		var tex := GradientTexture2D.new()
		tex.gradient = g
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5, 0.5)
		tex.fill_to = Vector2(1.0, 0.5)
		l.texture = tex
		l.color = Color(0.75, 0.9, 1.0)
		l.energy = 0.6
		l.texture_scale = 0.4
		l.position = Vector2(0, -10)
		add_child(l)

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var g := Color(0.3, 0.55, 0.3)
		draw_rect(Rect2(0, -10, 1, 10), g)
		draw_rect(Rect2(1, -5, 3, 1), g)
		var glow: float = 0.75 + 0.25 * sin(_t * 2.0)
		var petal := Color(0.92 * glow + 0.08, 0.95 * glow + 0.05, 1.0)
		for o: Vector2 in [Vector2(-2, -12), Vector2(2, -12), Vector2(0, -14), Vector2(0, -10)]:
			draw_rect(Rect2(o, Vector2(2, 2)), petal)
		draw_rect(Rect2(0, -12, 1, 1), Color(1.0, 0.95, 0.6))


## Marca de tiza en un tronco: una cruz medio borrada.
class ChalkMark extends Node2D:
	func _draw() -> void:
		var c := Color(0.95, 0.95, 0.9, 0.75)
		for i: int in 5:
			draw_rect(Rect2(i - 2, i - 2, 1, 1), c)
			if i != 1:
				draw_rect(Rect2(2 - i, i - 2, 1, 1), c)
		draw_rect(Rect2(-3, 3, 7, 1), Color(0.95, 0.95, 0.9, 0.3))
