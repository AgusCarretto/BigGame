class_name Main
extends Node2D
## El ciclo: aldea → piso 1..N → volver por el portal (se guarda el oro) o morir (se pierde) → aldea.
## Lugares en data/rooms/salas.json. Arma cada lugar con jugador, enemigos de las letras del plano, cámara, HUD y
## controles; conecta la sensación de golpe, el oro, las salidas, la tienda y el descanso; guarda la partida.

signal death_shown
signal room_cleared
signal place_changed(id: String)
signal level_up(level: int)

const ROOM_SCENE: PackedScene = preload("res://game/room/room.tscn")
const PLAYER_SCENE: PackedScene = preload("res://game/player/player.tscn")
const ROOMS_PATH: String = "res://data/rooms/salas.json"
const NPCS_PATH: String = "res://data/npcs.json"
## Qué aparece en cada letra del plano.
const ENEMY_SCENES: Dictionary = {
	"E": preload("res://game/enemies/skeleton.tscn"),
	"M": preload("res://game/enemies/bat.tscn"),
	"B": preload("res://game/enemies/slime.tscn"),
	"D": preload("res://game/enemies/dummy.tscn"),
}
const ENEMY_IDS: Dictionary = {"E": "skeleton", "M": "bat", "B": "slime", "J": "boss", "W": "capitan"}
const DEATH_SLOWMO: float = 0.35
const DEATH_PANEL_DELAY: float = 1.1 # segundos reales
const HUD_GOLD: Color = Color(1.0, 0.85, 0.35)
## Lo que trae el cofre del jefe la primera vez.
const BOSS_PRIZE: String = "espada_osea"
## Si no hay personaje guardado, abrir la creación al empezar. Apagado en los tests headless (como el guardado
## de Save); los tests de la creación lo prenden.
static var ask_for_hero: bool = DisplayServer.get_name() != "headless"
## Partida nueva desde el título: al arrancar, se descarta la partida guardada (Boot lo prende).
static var fresh_start: bool = false
## Después de crear el personaje, el despertar en tu casa con Simón (historia.md §11.2). Boot lo prende en una
## partida nueva; también hace que se arranque en tu casa y no en la plaza.
static var awakening: bool = false
## Las frases del despertar, en orden (la primera depende de si es chico o chica).
const WAKE_LINES: Array[String] = ["WAKE_1", "WAKE_2", "WAKE_3"]
## Piedritas contra la ventana antes de que hable Simón.
const PEBBLES: int = 3

## La sala actual (Room en la mazmorra, Village en la aldea; las dos responden lo mismo a Main).
var room: Node2D
var room_id: String = ""
var player: Player
var fx: HitFx
var camera: GameCamera
var hitboxes: HitboxDebug
var exits: Array[RoomExit] = []
## Vida que se conserva entre pisos durante una bajada (0 = llena).
var run_hp: int = 0
var boss_bar: BossBar
var _rooms: Array = []
var _room_cfg: Dictionary
var _alive_enemies: int = 0
var _ended: bool = false
var creation: CreationPanel
var smith: SmithPanel
var elder: ElderPanel
## Qué se puede usar ahora (NPC, puerta, salida) y el cuadro de diálogo de los NPCs.
var interaction: Interaction
var dialog: DialogBox
var map: MapPanel
var _npcs: Dictionary = {}
## La casa por la que se entró (letra del plano de la aldea): al salir, el jugador queda frente a su puerta.
var _door_back: String = ""
var _traveling: bool = false
## Al volver de la mazmorra (portal o pergamino), aparecer en la plaza y no en la salida de casa.
var _arrive_at_plaza: bool = false
## Volviendo a pie por la escalera de subida: aparece en la boca de la mazmorra.
var _arrive_at_mouth: bool = false
## Vida que se conserva al entrar y salir de las casas (la cama es la que cura).
var _carry_hp: int = 0

@onready var hud: Hud = $Hud
@onready var controls: TouchControls = $TouchControls
@onready var panel: EndPanel = $EndPanel
@onready var vignette: Vignette = $Vignette
@onready var menu: DebugMenu = $DebugMenu
@onready var shop: ShopPanel = $ShopPanel
@onready var toast: Toast = $Toast
@onready var choice: ChoicePanel = $ChoicePanel
@onready var inventory: InventoryPanel = $InventoryPanel


func _ready() -> void:
	Progress.new_game()
	var save: Node = get_node_or_null("/root/Save")
	if save:
		save.call("register_section", Progress.SAVE_SECTION, Progress.to_dict, Progress.from_dict)
	if fresh_start:
		fresh_start = false
		Progress.new_game()
	_rooms = JSON.parse_string(FileAccess.get_file_as_string(ROOMS_PATH))["salas"]
	panel.retry_pressed.connect(_on_retry)
	panel.next_pressed.connect(func() -> void: go_to("pruebas"))
	menu.room_requested.connect(go_to)
	menu.reset_dummy_requested.connect(func() -> void:
		for d: Node in get_tree().get_nodes_in_group(&"enemies"):
			if d is Dummy:
				d.reset_counts())
	shop.bought.connect(func() -> void:
		player.potions = Progress.potions
		_refresh_hud()
		_sfx("buy")
		_save())
	inventory.points_spent.connect(func() -> void:
		player.refresh_stats()
		_sfx("buy")
		_refresh_hud()
		_save())
	inventory.equipment_changed.connect(func() -> void:
		player.refresh_stats()
		_save())
	_npcs = JSON.parse_string(FileAccess.get_file_as_string(NPCS_PATH))
	interaction = Interaction.new()
	interaction.name = "Interaction"
	add_child(interaction)
	interaction.focus_changed.connect(func(t: Interactable) -> void: controls.set_interact(t))
	smith = SmithPanel.new()
	smith.name = "SmithPanel"
	add_child(smith)
	smith.upgraded.connect(func(slot: String) -> void:
		player.refresh_stats()
		_sfx("anvil")
		toast.show_text(tr("UPGRADED") % InventoryPanel.item_title(Progress.equipped_item(slot)), HUD_GOLD)
		_refresh_hud()
		_save())
	elder = ElderPanel.new()
	elder.name = "ElderPanel"
	add_child(elder)
	elder.claimed.connect(func(_id: String, gold: int) -> void:
		_sfx("buy")
		toast.show_text(tr("CLAIMED") % gold, HUD_GOLD)
		_refresh_hud()
		_save())
	shop.sold.connect(func(_gold: int) -> void:
		_sfx("buy")
		_refresh_hud()
		_save())
	dialog = DialogBox.new()
	dialog.name = "DialogBox"
	add_child(dialog)
	map = MapPanel.new()
	map.name = "MapPanel"
	add_child(map)
	menu.open_doors_requested.connect(func() -> void:
		if room is DungeonFloor:
			toast.show_text(tr("MENU_DOORS_OPENED") % (room as DungeonFloor).debug_open_room())
			_save())
	creation = CreationPanel.new()
	creation.name = "CreationPanel"
	add_child(creation)
	creation.done.connect(_on_hero_created)
	go_to("casa" if awakening else "aldea")
	if ask_for_hero:
		# Al final del cuadro, después de armar la aldea (restart también va al final del cuadro y despausa).
		_ask_hero.call_deferred()


func _ask_hero() -> void:
	if not Progress.has_hero():
		creation.open()


func _on_hero_created() -> void:
	player.refresh_look()
	_refresh_hud()
	_save()
	if awakening:
		awakening = false
		wake_up()
		return
	toast.show_text((tr("WELCOME_BOY") if Progress.hero_body() == "chico" else tr("WELCOME_GIRL")) % Progress.hero_name(), HUD_GOLD)
	_sfx("levelup")
	_save()


## El despertar (historia.md §11.2): piedritas contra la ventana y Simón desde afuera, en el cuadro de diálogo.
func wake_up() -> void:
	await get_tree().create_timer(0.8).timeout
	for i: int in PEBBLES:
		_sfx("pebble", 1.0 + 0.08 * i)
		if is_instance_valid(camera):
			camera.shake(1.5, 0.12)
		await get_tree().create_timer(0.45).timeout
	await get_tree().create_timer(0.35).timeout
	wake_line(0)


## Una frase de Simón; "…" pasa a la siguiente.
func wake_line(i: int) -> void:
	var key: String = WAKE_LINES[i]
	if i == 0:
		key += "_BOY" if Progress.hero_body() == "chico" else "_GIRL"
	var text: String = tr(key)
	if text.contains("%s"):
		text = text % Progress.display_name()
	var last: bool = i == WAKE_LINES.size() - 1
	var next: Callable = Callable() if last else wake_line.bind(i + 1)
	_sfx("talk")
	dialog.open(tr("NPC_SIMON"), "simon", text, [{"text": tr("WAKE_GO") if last else tr("WAKE_NEXT"), "action": next}])


## Hablar con un NPC: su saludo en el cuadro de diálogo, con su retrato, y lo que ofrece (más "Chau").
func talk(id: String) -> void:
	var npc: Dictionary = _npcs.get(id, {})
	if npc.is_empty():
		return
	var options: Array = []
	# Rosa y Bruno atienden en su local, en su horario (data/horarios.json); Rosa vende pociones en la posada.
	var offer: String = Hours.offer(id, room_id, Progress.hour)
	match [id, offer]:
		["tendera", "todo"]:
			options.append({"text": tr("OPT_SHOP"), "action": func() -> void:
				_sfx("shop")
				shop.open()})
		["tendera", "pociones"]:
			options.append({"text": tr("OPT_POTIONS"), "action": func() -> void:
				_sfx("shop")
				shop.open("comprar", true)})
		["herrero", "todo"]:
			options.append({"text": tr("OPT_SMITH"), "action": _open_smith})
		["anciano", _]:
			options.append({"text": tr("OPT_ELDER"), "action": _open_elder})
		["ramiro", _]:
			# Ramiro compra los pescados y vende su caña.
			if Progress.fish_count() > 0:
				options.append({"text": tr("OPT_SELL_FISH"), "action": func() -> void:
					var gold: int = Progress.sell_all_fish()
					_sfx("shop")
					_secret_text(tr("FISH_SOLD") % gold)})
			if not Progress.rods.has("ramiro"):
				var price: int = int(Progress.fish_cfg()["canas"]["ramiro"]["precio"])
				options.append({"text": tr("OPT_BUY_ROD") % price, "action": func() -> void:
					if Progress.banked < price:
						_secret_text(tr("ROD_NO_GOLD") % price)
						return
					Progress.banked -= price
					Progress.rods.append("ramiro")
					_sfx("shop")
					_secret_text(tr("ROD_BOUGHT"))})
	# Misiones: lo que se hace hablándole (entregar, contarle) y las misiones nuevas que ofrece.
	for qid: String in Quests.talk_steps(id):
		options.push_front({"text": tr(Quests.def(qid)["titulo"]), "action": _quest_talk.bind(qid)})
	if Quests.can_take_more():
		for qid: String in Quests.offers(id):
			options.push_front({"text": tr("Q_ASK") % tr(Quests.def(qid)["titulo"]), "action": _quest_offer.bind(qid)})
	options.append({"text": tr("BYE"), "action": Callable()})
	# Los aldeanos no venden nada: dicen una de sus frases. Quien atiende un local, fuera de él, dice su horario.
	var lines: Array = npc.get("frases", [])
	var hello: String = tr(npc["saludo"]) if npc.has("saludo") else tr(str(lines[randi() % lines.size()]))
	var shop_place: String = Hours.shop_of(id)
	if shop_place != "" and offer == "":
		hello = tr("SHOP_HOURS_TALK" if id == "tendera" else "SMITH_HOURS_TALK") % [Hours.opens(shop_place), Hours.closes(shop_place)]
	if hello.contains("%s"):
		hello = hello % Progress.display_name()
	_sfx("talk")
	dialog.open(tr(npc["nombre"]), str(npc["personaje"]), hello, options)


## Un secreto muestra un texto (sin retrato) y se guarda la partida.
func _secret_text(text: String) -> void:
	_sfx("talk")
	dialog.open("", "", text, [{"text": tr("SECRET_OK"), "action": Callable()}])
	_save()


## La primera tarde en el muelle (historia.md 11.7): Simón te da su caña de bambú y te enseña a pescar.
var _scene_simon: Villager


func _fishing_scene(v: Village) -> void:
	_scene_simon = Villager.new()
	_scene_simon.id = "simon"
	_scene_simon.name = "SceneSimon"
	_scene_simon.character = str((_npcs.get("simon", {}) as Dictionary).get("personaje", "simon"))
	_scene_simon.position = player.global_position + Vector2(-26, 0)
	_scene_simon.look = Vector2.RIGHT
	v.add_child(_scene_simon)
	_sfx("talk")
	dialog.open(tr("NPC_SIMON"), "simon", tr("FISH_SIMON_1"), [{"text": tr("WAKE_GO"), "action": func() -> void:
		v.fishing.start_tutorial()
		_save()}])


func _fishing_scene_end(v: Village) -> void:
	var lines: Array[String] = ["FISH_SIMON_2", "FISH_SIMON_3", "FISH_SIMON_4"]
	_simon_line(v, lines, 0)


func _simon_line(v: Village, lines: Array[String], i: int) -> void:
	var last: bool = i == lines.size() - 1
	_sfx("talk")
	dialog.open(tr("NPC_SIMON"), "simon", tr(lines[i]), [{"text": tr("WAKE_NEXT") if not last else tr("BYE"), "action": func() -> void:
		if last:
			if is_instance_valid(_scene_simon):
				_scene_simon.queue_free()
		else:
			_simon_line(v, lines, i + 1)}])


# --- Misiones (game/quests.gd) ---

## Una línea de escena: quién la dice (id de NPC) y la clave del texto; al seguir, la próxima o `done`.
func _scene(lines: Array, i: int, done: Callable) -> void:
	if i >= lines.size():
		if done.is_valid():
			done.call()
		return
	var who: String = lines[i][0]
	var npc: Dictionary = _npcs.get(who, {})
	var text: String = tr(str(lines[i][1]))
	if text.contains("%s"):
		text = text % Progress.display_name()
	_sfx("talk")
	dialog.open(tr(npc.get("nombre", who)), str(npc.get("personaje", "")), text, [{"text": tr("WAKE_NEXT") if i < lines.size() - 1 else tr("SECRET_OK"), "action": _scene.bind(lines, i + 1, done)}])


func _quest_offer(qid: String) -> void:
	var m: Dictionary = Quests.def(qid)
	_scene(m.get("intro", []), 0, func() -> void:
		if Quests.start(qid):
			toast.show_text(tr("Q_STARTED") % tr(m["titulo"]))
			_save())


func _quest_talk(qid: String) -> void:
	if Quests.do_talk(qid):
		_quest_finish(qid)
	else:
		_quest_moved(qid, false)


## Un paso nuevo (aviso corto con lo que sigue) o el final (la escena y el premio).
func _quest_moved(qid: String, finished: bool) -> void:
	if finished:
		_quest_finish(qid)
		return
	toast.show_text(Quests.step_text(qid))
	_save()


func _quest_finish(qid: String) -> void:
	var m: Dictionary = Quests.def(qid)
	_scene(m.get("escena", []), 0, func() -> void:
		var gold: int = Quests.reward(qid)
		toast.show_text(tr("Q_DONE") % [tr(m["titulo"]), gold], Color(1.0, 0.85, 0.35))
		_save())


## El tablero de pedidos: los encargos del día para tomar y los que ya se pueden entregar.
func _open_board() -> void:
	# Los pedidos van numerados en el texto (los títulos son largos); las opciones son cortas: Entregar / Tomar n.
	var options: Array = []
	for qid: String in Quests.talk_steps("tablero"):
		options.append({"text": tr("BOARD_DELIVER_SHORT"), "action": _quest_talk.bind(qid)})
	var lines: Array[String] = []
	if Quests.can_take_more():
		var offers: Array = Quests.board_offers()
		for i: int in offers.size():
			var qid: String = offers[i]
			lines.append("%d. %s (+%d)" % [i + 1, tr(Quests.def(qid)["titulo"]), int(Quests.def(qid)["premio"]["oro"])])
			options.append({"text": tr("BOARD_TAKE") % (i + 1), "action": func() -> void:
				if Quests.start(qid):
					toast.show_text(tr("Q_STARTED") % tr(Quests.def(qid)["titulo"]))
					_save()})
	options.append({"text": tr("BYE"), "action": Callable()})
	_sfx("talk")
	var text: String = "\n".join(lines) if not lines.is_empty() else tr("BOARD_EMPTY")
	if not Quests.can_take_more():
		text = tr("BOARD_FULL")
	dialog.open(tr("BOARD_NAME"), "", text, options)


## La caja del escondite del árbol hueco: chucherías y oro, una sola vez.
func _on_secret_used(id: String) -> void:
	if id != "arbol_hueco_caja":
		return
	if bool(Progress.secrets.get("arbol", false)):
		_secret_text(tr("SECRET_TREE_EMPTY"))
		return
	Progress.secrets["arbol"] = true
	var gold: int = int(Progress.secrets_cfg()["arbol_oro"])
	Progress.banked += gold
	toast.show_text("+%d" % gold, Color(1.0, 0.85, 0.35))
	_secret_text(tr("SECRET_TREE_BOX") % gold)


## Ir a otro lugar con fundido: la pantalla se oscurece, se arma el lugar y se aclara.
func travel(id: String) -> void:
	if _traveling:
		return
	_traveling = true
	_carry_hp = player.get_health().hp if is_instance_valid(player) else 0
	get_tree().paused = true
	_sfx("door")
	await toast.darken(0.22)
	_traveling = false
	go_to(id)


func floors() -> int:
	return int(Progress.econ()["pisos"])


## Arma el lugar con ese id desde cero.
func go_to(id: String) -> void:
	for r: Dictionary in _rooms:
		if r["id"] == id:
			_room_cfg = r
			room_id = id
			Progress.floor_number = int(r.get("piso", 0))
	if Progress.floor_number > 0:
		Progress.reach(Progress.floor_number)
	Progress.blessing_on_floor(Progress.floor_number)
	# Al final del cuadro: muchas veces se llega acá desde una zona que el jugador pisó (detección de física),
	# y en ese momento no se puede borrar la sala.
	restart.call_deferred()
	toast.reveal()
	if bool(_room_cfg.get("jefe", false)):
		toast.show_text(tr("BOSS_WARNING"), Color(1.0, 0.55, 0.5))
	_music("mazmorra" if Progress.floor_number > 0 else "aldea")
	place_changed.emit(id)


func restart() -> void:
	panel.hide_panel()
	shop.close()
	choice.close()
	inventory.close()
	dialog.close()
	if map:
		map.close()
	if smith:
		smith.close()
		elder.close()
	get_tree().paused = false
	for n: Node in [room, fx, camera, hitboxes]:
		if n:
			n.queue_free()
			remove_child(n)
	exits.clear()
	_build()


func panel_visible() -> bool:
	return panel.is_shown()


func _build() -> void:
	_ended = false
	Engine.time_scale = 1.0
	if _room_cfg.get("tipo", "") == "interior":
		var inside := Interior.new()
		inside.place = _room_cfg["interior"]
		room = inside
		inside.rest_requested.connect(_rest)
		inside.talk_requested.connect(talk)
		inside.secret_used.connect(_on_secret_used)
		inside.exit_requested.connect(func() -> void: travel("aldea"))
	elif _room_cfg.get("tipo", "") == "aldea":
		var v := Village.new()
		v.layout_path = _room_cfg["plano"]
		v.recipe_path = _room_cfg["receta"]
		room = v
		v.rest_requested.connect(_rest)
		v.shop_requested.connect(talk.bind("tendera"))
		v.descend_requested.connect(_on_entrance)
		v.elder_requested.connect(talk.bind("anciano"))
		v.smith_requested.connect(talk.bind("herrero"))
		v.talk_requested.connect(talk)
		# Vecinos sin interior: golpear la puerta y que conteste el dueño desde adentro.
		v.secret_message.connect(_secret_text)
		v.knock_requested.connect(func(owner: String, line: String) -> void:
			_sfx("door")
			dialog.open(tr(owner), "", tr(line), [{"text": tr("BYE"), "action": Callable()}]))
		v.enter_requested.connect(func(place: String, letter: String) -> void:
			# Fuera de horario el local está cerrado: el aviso dice cuándo abre.
			if not Hours.is_open(place, Progress.hour):
				_sfx("talk")
				toast.show_text(tr("SHOP_CLOSED") % [Hours.opens(place), Hours.closes(place)])
				return
			_door_back = letter
			travel(place))
	elif _room_cfg.get("tipo", "") == "mazmorra":
		var df := DungeonFloor.new()
		df.plan_path = _room_cfg["piso_json"]
		room = df
		df.message.connect(func(text: String) -> void: toast.show_text(text))
		df.sound.connect(_sfx)
		df.keys_changed.connect(func() -> void:
			_refresh_hud()
			_save())
		df.gold_found.connect(_on_coin)
		df.room_entered.connect(func(id: String) -> void:
			_save()
			for en: Variant in df.enemies_in(id):
				if en is CaptainSkeleton and not is_instance_valid(boss_bar):
					_boss_setup(en))
		df.spawn_requested.connect(func(letter: String, pos: Vector2) -> void: _spawn(letter, pos))
		df.exploded.connect(_on_explosion)
		df.fountain_used.connect(func() -> void:
			player.get_health().set_hp(player.get_health().max_hp)
			fx.heal_number(player, player.get_health().max_hp))
	else:
		var r: Room = ROOM_SCENE.instantiate()
		r.layout_path = _room_cfg["plano"]
		r.recipe_path = _room_cfg["receta"]
		r.seed_override = int(_room_cfg.get("semilla", -1))
		room = r
	add_child(room)
	# La pesca se arma en el _ready de la aldea: se conecta después de agregarla.
	if room is Village and (room as Village).fishing:
		var v: Village = room
		v.fishing.message.connect(func(text: String) -> void: toast.show_text(text))
		v.fishing.caught.connect(func(_id: String, _cm: int, _first: bool) -> void: _save())
		v.fishing.simon_scene.connect(_fishing_scene.bind(v))
		v.fishing.tutorial_done.connect(_fishing_scene_end.bind(v))
		v.fishing.quest_moved.connect(func(id: String) -> void: _quest_moved(id, Quests.is_done(id)))
		v.quest_world.board_used.connect(_open_board)
		v.quest_world.quest_moved.connect(_quest_moved)
	player = PLAYER_SCENE.instantiate()
	room.add_child(player)
	player.global_position = room.player_spawn()
	if room is Village and _door_back != "":
		# Saliendo de una casa: frente a su puerta.
		player.global_position = (room as Village).door_front(_door_back)
		player.get_visual().facing = CharacterVisual.DOWN
		_door_back = ""
	elif room is Village and _arrive_at_plaza:
		player.global_position = (room as Village).plaza_spawn()
		player.get_visual().facing = CharacterVisual.DOWN
	_arrive_at_plaza = false
	if room is Village and _arrive_at_mouth:
		var mouth: Node2D = room.get_node_or_null("DungeonEntrance")
		if mouth:
			player.global_position = mouth.global_position + Vector2(0, 36)
			player.get_visual().facing = CharacterVisual.DOWN
	_arrive_at_mouth = false
	player.reset_physics_interpolation()
	if _carry_hp > 0 and Progress.floor_number == 0:
		player.get_health().set_hp(_carry_hp)
	_carry_hp = 0
	if run_hp > 0 and Progress.floor_number > 0:
		player.get_health().set_hp(run_hp)
	camera = GameCamera.new()
	camera.name = "GameCamera"
	add_child(camera)
	camera.target = player
	camera.area = room.bounds()
	camera.make_current()
	camera.snap()
	if room is DungeonFloor:
		(room as DungeonFloor).start(player, camera)
	map.bind(room as DungeonFloor if room is DungeonFloor else null)
	vignette.configure(room.vignette())
	fx = HitFx.new()
	add_child(fx)
	fx.camera = camera
	hitboxes = HitboxDebug.new()
	add_child(hitboxes)
	_warm_up()
	_connect_player()
	hud.bind(player)
	controls.player = player
	player.potions = Progress.potions
	player.potions_changed.connect(func(n: int) -> void: Progress.potions = n)
	_refresh_hud()
	_alive_enemies = 0
	var spawns: Dictionary = room.spawns()
	for letter: String in spawns:
		for pos: Vector2 in spawns[letter]:
			_spawn(letter, pos)
	if Progress.floor_number > 0 or room is DungeonFloor:
		_build_exits()
	if room is DungeonFloor:
		# En los pisos de salas, el portal del descanso está abierto desde el principio.
		for ex: RoomExit in exits:
			ex.open()


func _connect_player() -> void:
	interaction.player = player
	interaction.refresh()
	player.hit_landed.connect(func(target: Node2D, damage: int, step: Dictionary, aim: Vector2) -> void:
		fx.impact(target, damage, HitFx.ENEMY_DAMAGE, float(step["hitstop"]))
		fx.sparks(target.global_position + Vector2(0, -16) - aim * 8.0, aim)
		camera.kick(aim * float(step["camera_kick"]))
		_sfx("hit", float(step["pitch"])))
	player.hurt.connect(func(amount: int) -> void:
		fx.impact(player, amount, HitFx.PLAYER_DAMAGE)
		_sfx("hurt"))
	player.potion_used.connect(func(healed: int) -> void:
		fx.heal_number(player, healed)
		_sfx("potion"))
	player.attack_pressed.connect(func() -> void:
		for d: Node in get_tree().get_nodes_in_group(&"enemies"):
			if d is Dummy:
				d.count_tap(player.global_position))
	player.died.connect(_on_player_died)
	player.sword_lit.connect(func(on: bool) -> void: _sfx("ignite", 1.2 if on else 0.7))


## Un barril explotó: sacude la cámara y, si el jugador está cerca, lo lastima un poco.
func _on_explosion(pos: Vector2) -> void:
	var cfg: Dictionary = (room as DungeonFloor).values.get("barril", {}) if room is DungeonFloor else {}
	camera.shake(6.0, 0.35)
	if is_instance_valid(player) and player.global_position.distance_to(pos) <= float(cfg.get("radio", 56)):
		player.take_hit(int(cfg.get("dano_jugador", 8)), pos)


func _spawn(letter: String, pos: Vector2) -> Enemy:
	var e: Enemy
	match letter:
		"J":
			e = SkeletonBoss.new()
		"W":
			e = CaptainSkeleton.new()
		_:
			e = ENEMY_SCENES[letter].instantiate()
	room.add_child(e)
	e.global_position = pos
	e.reset_physics_interpolation()
	if room is DungeonFloor:
		(room as DungeonFloor).register_enemy(e)
	# El élite muestra su barra recién al entrar a su sala (room_entered).
	if e is SkeletonBoss and not e is CaptainSkeleton:
		_boss_setup(e)
	if e is CaptainSkeleton:
		# A media vida llama a dos esqueletos: humo de aviso y salen.
		(e as CaptainSkeleton).summon.connect(func(points: Array) -> void:
			for p: Vector2 in points:
				DungeonFx.smoke(room, p, 0.8)
			_sfx("portal", 0.6)
			await get_tree().create_timer(0.8, false).timeout
			if is_instance_valid(e) and e.is_inside_tree():
				for p: Vector2 in points:
					_spawn("E", p))
	if not e is Dummy:
		_alive_enemies += 1
		e.defeated.connect(_on_enemy_defeated.bind(letter, pos, room, e))
	return e


# --- Jefe ---

## Barra de vida arriba y el golpe al piso sacude la cámara y levanta polvo.
func _boss_setup(b: SkeletonBoss) -> void:
	var bar := BossBar.new()
	bar.name = "BossBar"
	add_child(bar)
	bar.bind(b)
	boss_bar = bar
	b.slammed.connect(func(at: Vector2, radius: float) -> void:
		camera.shake(5.0, 0.4)
		_sfx("hit", 0.55)
		var dust := CPUParticles2D.new()
		dust.position = at
		dust.one_shot = true
		dust.explosiveness = 0.9
		dust.amount = 26
		dust.lifetime = 0.6
		dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE_SURFACE
		dust.emission_sphere_radius = radius * 0.7
		dust.scale_amount_min = 2.0
		dust.scale_amount_max = 4.0
		dust.gravity = Vector2(0, -20)
		dust.initial_velocity_min = 10.0
		dust.initial_velocity_max = 30.0
		dust.spread = 180.0
		dust.color = Color(0.7, 0.65, 0.6, 0.6)
		dust.emitting = true
		room.add_child(dust)
		get_tree().create_timer(1.0).timeout.connect(dust.queue_free))


## El cofre del jefe: la primera vez trae la espada ósea; después, oro.
func _drop_chest(at: Vector2) -> void:
	var has_sword: bool = Progress.items.any(func(it: Dictionary) -> bool: return it["id"] == BOSS_PRIZE)
	var chest := Chest.new()
	chest.name = "Chest"
	chest.prize_icon = load(Progress.item_def(BOSS_PRIZE)["icono"]) if not has_sword else preload("res://assets/propio/pocion.png")
	room.add_child(chest)
	chest.global_position = at
	chest.opened.connect(func() -> void:
		_sfx("levelup")
		if not has_sword:
			Progress.add_item(BOSS_PRIZE)
			toast.show_text(tr("GOT_ITEM") % InventoryPanel.item_title({"id": BOSS_PRIZE, "nivel": 0}), HUD_GOLD)
		else:
			Progress.potions = mini(Progress.potions + 2, int(Progress.econ()["pociones_max"]))
			player.potions = Progress.potions
			toast.show_text(tr("GOT_POTIONS"), HUD_GOLD)
		_save())


# --- Salidas de los pisos ---

func _build_exits() -> void:
	var marks: Dictionary = room.exits()
	if marks.has("O"):
		exits.append(_make_exit(RoomExit.Kind.PORTAL, marks["O"], _return_home))
	if marks.has("^"):
		# Escalera de subida (entrada de los pisos nuevos): se vuelve a pie a la boca de la mazmorra.
		exits.append(_make_exit(RoomExit.Kind.STAIRS, marks["^"], _walk_home))
	if marks.has("X") and Progress.floor_number < floors():
		exits.append(_make_exit(RoomExit.Kind.STAIRS, marks["X"], func() -> void: _descend(Progress.floor_number + 1)))


func _make_exit(kind: RoomExit.Kind, pos: Vector2, action: Callable) -> RoomExit:
	var ex := RoomExit.new()
	ex.kind = kind
	ex.position = pos
	ex.used.connect(action)
	room.add_child(ex)
	return ex


func _open_exits() -> void:
	for ex: RoomExit in exits:
		ex.open()
	_sfx("portal")
	toast.show_text(tr("WAY_OPEN") if Progress.floor_number < floors() else tr("LAST_FLOOR"))


func _descend(to_floor: int) -> void:
	_sfx("stairs")
	run_hp = player.get_health().hp if Progress.floor_number > 0 else 0
	# Los pisos de salas (zona1_pisoN) reemplazan a los de una sala a medida que se hacen.
	var new_id: String = "zona1_piso%d" % to_floor
	go_to(new_id if _rooms.any(func(r: Dictionary) -> bool: return r["id"] == new_id) else "piso%d" % to_floor)
	_save()


## Volver a pie por la escalera de subida: se guarda el oro de la bajada y se aparece en la boca de la mazmorra.
func _walk_home() -> void:
	var got: int = Progress.bank_run()
	run_hp = 0
	_sfx("stairs")
	Clock.after_dungeon(maxi(1, Progress.floor_number))
	_arrive_at_mouth = true
	go_to("aldea")
	if got > 0:
		toast.show_text(tr("BANKED") % got, HUD_GOLD)
	_save()


func _return_home() -> void:
	var got: int = Progress.bank_run()
	Progress.portal_floor = maxi(Progress.portal_floor, Progress.floor_number)
	run_hp = 0
	_sfx("portal")
	Clock.after_dungeon(maxi(1, Progress.floor_number))
	_arrive_at_plaza = true
	go_to("aldea")
	if got > 0:
		toast.show_text(tr("BANKED") % got, HUD_GOLD)
	_save()


# --- Aldea ---

## La entrada: si ya se volvió por un portal, deja elegir entre el piso 1 y el siguiente al último portal.
func _on_entrance() -> void:
	var from: int = Progress.portal_start(floors())
	if from == 0:
		_descend(1)
		return
	choice.open(tr("DESCEND_TITLE"), [tr("DESCEND_TEXT")], [
		{"text": tr("DESCEND_FLOOR1"), "action": func() -> void: _descend(1)},
		{"text": tr("DESCEND_PORTAL") % from, "action": func() -> void: _descend(from)},
	])


## Dormir en la cama: fundido a negro, vida llena y se guarda.
func _rest() -> void:
	get_tree().paused = true
	await toast.darken(0.35)
	Clock.sleep()
	player.get_health().setup(player.get_health().max_hp)
	get_tree().paused = false
	toast.reveal()
	_sfx("potion")
	toast.show_text(tr("RESTED"))
	_save()


## El reloj de la región corre solo afuera, en la aldea (no en las casas ni en la mazmorra, ni con el juego en pausa).
func _process(delta: float) -> void:
	var outside: bool = room is Village
	if outside and not get_tree().paused and not _traveling:
		Clock.advance(delta)
	hud.set_clock(Clock.text(Progress.hour) if outside else "", Clock.night(Progress.hour, Clock.seals()) > 0.5)


## Don Elías: sus encargos (pantalla propia).
func _open_elder() -> void:
	elder.open()


## "Llegar al piso 4": el texto del encargo.
static func milestone_name(m: Dictionary) -> String:
	return Progress.milestone_text(m)


## Bruno: la pantalla de la herrería.
func _open_smith() -> void:
	smith.open()


# --- Enemigos, oro, muerte ---

func _on_enemy_defeated(letter: String, pos: Vector2, in_room: Node2D, who: Node2D = null) -> void:
	var at: Vector2 = who.global_position if is_instance_valid(who) else pos
	_sfx("bones")
	if bool(_room_cfg.get("reaparecen", false)):
		await get_tree().create_timer(float(_room_cfg.get("reaparecer_en", 3.0)), false).timeout
		if is_instance_valid(in_room) and in_room == room:
			_alive_enemies -= 1
			_spawn(letter, pos)
		return
	_drop_gold(letter, at)
	if letter == "J":
		_drop_chest(at)
	if ENEMY_IDS.has(letter) and Progress.floor_number > 0:
		Progress.add_kill(ENEMY_IDS[letter])
		gain_xp(Progress.xp_for(ENEMY_IDS[letter], Progress.floor_number))
		_drop_material(Progress.material_drop(ENEMY_IDS[letter]), at)
	_alive_enemies -= 1
	if _alive_enemies <= 0 and not _ended and Progress.floor_number > 0:
		room_cleared.emit()
		_open_exits()


## Monedas por el oro que suelta un enemigo (más en pisos profundos).
func _drop_gold(letter: String, pos: Vector2) -> void:
	if not ENEMY_IDS.has(letter):
		return
	var total: int = Progress.gold_for(CombatData.enemy(ENEMY_IDS[letter]), maxi(1, Progress.floor_number))
	for v: int in Coin.split(total, int(Progress.econ()["monedas_max_por_enemigo"])):
		var c := Coin.new()
		c.value = v
		c.player = player
		room.add_child(c)
		c.global_position = pos
		c.launch(Vector2.from_angle(randf() * TAU))
		c.collected.connect(_on_coin)


## Un material que salta como las monedas (lo trae el mismo imán).
func _drop_material(id: String, pos: Vector2) -> void:
	if id == "":
		return
	var c := Coin.new()
	c.icon = load(Progress.prog()["materiales"][id]["icono"])
	c.player = player
	room.add_child(c)
	c.global_position = pos
	c.launch(Vector2.from_angle(randf() * TAU))
	c.collected.connect(func(_v: int) -> void:
		Progress.add_run_mat(id)
		_sfx("coin", 0.8))


func _on_coin(value: int) -> void:
	Progress.run_gold += value
	_refresh_hud()
	_sfx("coin")


func _on_player_died() -> void:
	if _ended:
		return
	_ended = true
	var subtitle: String = ""
	var button: String = ""
	if Progress.floor_number > 0:
		var lost: Dictionary = Progress.die()
		subtitle = tr("LOST_GOLD") % [lost["run"] + lost["bank"], lost["bank"]]
		button = tr("BACK_TO_VILLAGE")
		run_hp = 0
		_refresh_hud()
		_save()
	fx.set_base_time_scale(DEATH_SLOWMO)
	await get_tree().create_timer(DEATH_PANEL_DELAY, true, false, true).timeout
	if not is_instance_valid(panel) or player == null or player.state != Player.State.DEAD:
		return
	fx.set_base_time_scale(1.0)
	panel.show_death(subtitle, button)
	death_shown.emit()


func _on_retry() -> void:
	if Progress.floor_number > 0:
		go_to("aldea")
	else:
		restart()


## Suma experiencia y festeja si sube de nivel.
func gain_xp(n: int) -> void:
	var ups: int = Progress.add_xp(n)
	_refresh_hud()
	if ups > 0:
		_celebrate_level()


## Subir de nivel: destello, luz dorada, chispas, sonido, cartel y vida llena.
func _celebrate_level() -> void:
	_sfx("levelup")
	var fx_node := LevelUpFx.new()
	player.add_child(fx_node)
	player.get_visual().flash(0.35)
	player.get_health().setup(player.get_health().max_hp)
	toast.show_text(tr("LEVEL_UP") % [Progress.level, Progress.points], HUD_GOLD)
	level_up.emit(Progress.level)
	_save()


func _refresh_hud() -> void:
	hud.set_xp(Progress.level, float(Progress.xp) / Progress.xp_to_next())
	hud.set_hero_name(Progress.hero_name())
	inventory.update_badge()
	hud.set_gold(Progress.banked, Progress.run_gold)
	if room is DungeonFloor:
		var fid: String = (room as DungeonFloor).floor_id
		hud.set_keys(DungeonState.keys(fid), DungeonState.has_big_key(fid))
	else:
		hud.set_keys(-1, false)
	hud.set_place(tr(str(_room_cfg["nombre"])) if _room_cfg.has("nombre") else tr("VILLAGE") if Progress.floor_number == 0 else tr("TRAINING") if Progress.floor_number < 0 else tr("FLOOR_N") % Progress.floor_number)


func _save() -> void:
	var save: Node = get_node_or_null("/root/Save")
	if save:
		save.call("save_now")


## Muestra una vez, fuera de la vista, los efectos que usan shaders propios (chispas aditivas, estela), así el
## primer golpe no se traba compilándolos (en el celular se nota).
func _warm_up() -> void:
	var far := Vector2(-4000, -4000)
	fx.sparks(far, Vector2.RIGHT)
	var trail := SwordTrail.new()
	trail.position = far
	trail.grow_time = 0.05
	trail.fade_time = 0.05
	add_child(trail)


func _music(id: String) -> void:
	var audio: Node = get_node_or_null("/root/Audio")
	if audio:
		audio.call("play_music", id)


func _sfx(id: String, pitch: float = 1.0) -> void:
	var audio: Node = get_node_or_null("/root/Audio")
	if audio:
		audio.call("play_sfx", id, pitch)
