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
## La escena de inicio (carga, título y prólogo), para Volver al título.
const BOOT_SCENE: String = "res://game/start/boot.tscn"
const NPCS_PATH: String = "res://data/npcs.json"
## Qué aparece en cada letra del plano.
const ENEMY_SCENES: Dictionary = {
	"E": preload("res://game/enemies/skeleton.tscn"),
	"M": preload("res://game/enemies/bat.tscn"),
	"B": preload("res://game/enemies/slime.tscn"),
	"D": preload("res://game/enemies/dummy.tscn"),
}
const ENEMY_IDS: Dictionary = {"E": "skeleton", "M": "bat", "B": "slime", "J": "boss", "W": "capitan", "I": "reina", "b": "babita", "g": "gusano", "w": "gusano_grande", "a": "arquero", "t": "gemelo", "j": "caballero", "k": "boss"}
const DEATH_SLOWMO: float = 0.35
const DEATH_PANEL_DELAY: float = 1.1 # segundos reales
const HUD_GOLD: Color = Color(1.0, 0.85, 0.35)
## Lo que trae el cofre del jefe la primera vez.
const BOSS_PRIZE: String = "espada_osea"
## R3.7a: el corazón entero que deja el Rey Esqueleto (data/progresion.json → corazones.enteros).
const KING_HEART: String = "z1_rey"
## "¡Bloquea!" sobre el escudo del Capitán.
const BLOCK_COLOR: Color = Color(0.72, 0.86, 1.0)
const SCROLL_TEX: Texture2D = preload("res://assets/propio/pergamino.png")
## Dónde van, desde el lugar de llegada frente a la fuente, el cofre de guardado y el portal del pergamino.
const PLAZA_CHEST: Vector2 = Vector2(-54, -50)
const PLAZA_PORTAL: Vector2 = Vector2(60, -42)
## Si no hay personaje guardado, abrir la creación al empezar. Apagado en los tests headless (como el guardado
## de Save); los tests de la creación lo prenden.
static var ask_for_hero: bool = DisplayServer.get_name() != "headless"
## R3.7b: el aviso de puntos sin repartir (check_points_hint). Apagado en los tests headless, como ask_for_hero:
## aparecería solo en medio de cualquier test con puntos; attributes_test lo prende.
static var points_hint: bool = DisplayServer.get_name() != "headless"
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
## M5.3: el primer Capitán gemelo espera al segundo para formar la pareja.
var _twin_wait: TwinCaptain
## M5.4b: el portal de la Sala del Rey (se abre al vencerlo).
var _king_portal: RoomExit
var _knight_blocks: int = 0
var _rooms: Array = []
var _room_cfg: Dictionary
var _alive_enemies: int = 0
## R3.7b: cada cuánto se mira si toca el aviso de puntos (check_points_hint).
var _hint_t: float = 0.0
## R3.7c: la habilidad que se está enseñando (la escena y la práctica); mientras, no salen otros avisos.
var teaching: String = ""
## La práctica del dash en curso (o null).
var lesson: DashLesson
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
## Llegar a un piso junto a una de sus salidas ("X": la escalera de bajada, al subir desde el piso de abajo).
var _arrive_at_exit: String = ""
## Llegar por el portal del pergamino: dónde estaba el jugador cuando lo abrió.
var _arrive_at: Vector2 = Vector2.INF
## Al despertar en tu casa después de morir: lo que se perdió (para la escena con Doña Inés).
var _woke_after_death: Dictionary = {}
## Retomar una incursión al abrir el juego: la vida que tenía.
var _resume_hp: int = 0
var death: DeathPanel
var storage: StoragePanel
var blessing: BlessingPanel
## El portal del pergamino en la plaza (o el que se está abriendo en la mazmorra).
var return_portal: ReturnPortal
var _channeling: bool = false
var _altar: Altar
## Golpes que entraron desde la última curación de la bendición de sangre.
var _leech_hits: int = 0

@onready var hud: Hud = $Hud
@onready var controls: TouchControls = $TouchControls
@onready var panel: EndPanel = $EndPanel
@onready var vignette: Vignette = $Vignette
## Menú de desarrollo (solo con DevMode; se abre desde game_menu con F10 o el gesto oculto).
@onready var menu: DebugMenu = $DebugMenu
## Menú del jugador: Continuar, Opciones y Volver al título.
var game_menu: GameMenu
## R3.9a: la pantalla de personaje (Equipo y Atributos), aparte del Menú; la abre el retrato del HUD.
var character: CharacterScreen
## Hasta cuándo (ms) esperan los avisos (el remate de un jefe): `_hold_messages`.
var _quiet_until: int = 0
## R3.9b: el festejo de un corazón en curso y el de subir de nivel (uno solo aunque suban varios).
var reward: RewardScene
var level_fx: LevelUpFx
## El primer día y los regresos (Story): escenas, Simón acompañando, "Ahora:" y la brújula.
var story: StoryDirector
@onready var shop: ShopPanel = $ShopPanel
@onready var toast: Toast = $Toast
@onready var choice: ChoicePanel = $ChoicePanel
@onready var inventory: InventoryPanel = $InventoryPanel


func _ready() -> void:
	Progress.new_game()
	toast.avoid = hud.avoid_rect
	hud.coin_landed.connect(_on_coin_landed)
	var save: Node = get_node_or_null("/root/Save")
	if save:
		# R3.7a: una partida de antes no se adapta (se empieza de cero), pero queda una copia intacta del archivo.
		save.call("register_section", Progress.SAVE_SECTION, Progress.to_dict, Progress.from_dict, func(d: Dictionary) -> String:
			return "antes_v%d" % Progress.PARTIDA_V if not Progress.is_current(d) and Progress.has_saved_hero(d) else "")
	if fresh_start:
		fresh_start = false
		Progress.new_game()
	_rooms = JSON.parse_string(FileAccess.get_file_as_string(ROOMS_PATH))["salas"]
	panel.retry_pressed.connect(_on_retry)
	panel.next_pressed.connect(func() -> void: go_to("pruebas"))
	menu.room_requested.connect(go_to)
	menu.floor_requested.connect(_new_incursion)
	game_menu = GameMenu.new()
	game_menu.name = "GameMenu"
	game_menu.hub = inventory
	add_child(game_menu)
	game_menu.dev_requested.connect(menu.open)
	game_menu.title_requested.connect(back_to_title)
	story = StoryDirector.new()
	story.name = "StoryDirector"
	add_child(story)
	story.setup(self)
	menu.reward_requested.connect(dev_reward)
	menu.reset_dummy_requested.connect(func() -> void:
		for d: Node in get_tree().get_nodes_in_group(&"enemies"):
			if d is Dummy:
				d.reset_counts())
	shop.bought.connect(func() -> void:
		player.potions = Progress.potions
		_refresh_hud()
		_sfx("buy")
		_save())
	character = CharacterScreen.new()
	character.name = "CharacterScreen"
	add_child(character)
	character.points_spent.connect(func(_stat: String) -> void:
		player.refresh_stats()
		_refresh_hud()
		_save())
	character.bag_requested.connect(func(index: int) -> void:
		inventory.open_tab("bolsa")
		if index >= 0:
			inventory.tap(inventory.cells().find({"tipo": "objeto", "indice": index})))
	inventory.character_requested.connect(open_character)
	hud.portrait_pressed.connect(open_character)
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
	map.hub = inventory
	add_child(map)
	menu.open_doors_requested.connect(func() -> void:
		if room is DungeonFloor:
			toast.show_text(tr("MENU_DOORS_OPENED") % (room as DungeonFloor).debug_open_room())
			_save())
	creation = CreationPanel.new()
	creation.name = "CreationPanel"
	add_child(creation)
	creation.done.connect(_on_hero_created)
	death = DeathPanel.new()
	death.name = "DeathPanel"
	add_child(death)
	death.revive_confirmed.connect(_revive)
	death.back_chosen.connect(_die_home)
	storage = StoragePanel.new()
	storage.name = "StoragePanel"
	add_child(storage)
	storage.closed.connect(func() -> void:
		# Se ve abierto un momento más: la tapa baja después de que se va la pantalla.
		await get_tree().create_timer(0.35).timeout
		if is_inside_tree() and not storage.is_open():
			_show_chest_open(false))
	storage.changed.connect(func() -> void:
		player.potions = Progress.potions
		_sfx("coin", 0.9)
		_refresh_hud()
		_save())
	inventory.scroll_requested.connect(use_scroll)
	inventory.potion_block = potion_block_reason
	inventory.potion_requested.connect(drink_potion)
	blessing = BlessingPanel.new()
	blessing.name = "BlessingPanel"
	add_child(blessing)
	blessing.chosen.connect(_on_blessing)
	var start: String = start_place()
	if start == Incursion.place():
		_resume_hp = Incursion.saved_hp()
	go_to(start)
	if ask_for_hero:
		# Al final del cuadro, después de armar la aldea (restart también va al final del cuadro y despausa).
		_ask_hero.call_deferred()


## Dónde arranca el juego. Si se cerró en medio de una incursión, se retoma en la entrada de ese piso, con la misma
## incursión, la bolsa y la vida que tenía (docs/decisiones-m4.md). Si no, en la aldea (o en tu casa al despertar en
## una partida nueva). Una incursión sin lugar y sin portal abierto quedó colgada: se da por terminada sin perder nada.
func start_place() -> String:
	if not awakening and Incursion.active() and Incursion.place() != "" and _has_place(Incursion.place()):
		# Si se cerró en medio de una pelea, esa sala vuelve con todos sus enemigos (no cuenta como limpia).
		Incursion.reset_fight()
		return Incursion.place()
	if Incursion.active() and Progress.portal.is_empty():
		Incursion.finish_safe()
	return "casa" if awakening else "aldea"


func _ask_hero() -> void:
	# R3.11b: dos cuadros después de armar la casa, así no se arma todo en el mismo cuadro (la web se trababa).
	for i: int in 2:
		await get_tree().process_frame
		if not is_inside_tree():
			return
	if not Progress.has_hero():
		creation.open()


func _on_hero_created() -> void:
	# R3.11b: lo precargado para la casa ya lo usan la casa y el personaje.
	EntryPreload.release()
	player.refresh_look()
	_refresh_hud()
	_save()
	if awakening:
		awakening = false
		Story.begin()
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


## Una frase de Simón; "▶" pasa a la siguiente.
func wake_line(i: int) -> void:
	var key: String = WAKE_LINES[i]
	if i == 0:
		key += "_BOY" if Progress.hero_body() == "chico" else "_GIRL"
	var text: String = tr(key)
	if text.contains("%s"):
		text = text % Progress.display_name()
	var last: bool = i == WAKE_LINES.size() - 1
	# Al terminar, Simón espera afuera (StoryDirector): "Ahora: andá con Simón a la plaza".
	var next: Callable = (func() -> void:
		if Story.set_stage("plaza"):
			story._on_stage_changed()) if last else wake_line.bind(i + 1)
	_sfx("talk")
	dialog.open(tr("NPC_SIMON"), "simon", text, [{"text": tr("WAKE_GO") if last else tr("WAKE_NEXT"), "action": next}])


## Hablar con un NPC: su saludo en el cuadro de diálogo, con su retrato, y lo que ofrece (más "Chau").
func talk(id: String) -> void:
	var npc: Dictionary = _npcs.get(id, {})
	if npc.is_empty():
		return
	# R3.8c: con la zona 1 terminada y todo lo de abajo leído, Elías tiene algo que decir de "los Diez".
	if id == "anciano" and int(Progress.story.get("rey", 0)) >= 3 and int(Progress.story.get("once", 0)) == 0 and Lore.all_read():
		Progress.story["once"] = 1
		var elias: Dictionary = _npcs.get("anciano", {})
		_sfx("talk")
		# Ajuste de R3.8: no lo acepta ("la piedra vieja engaña"), apoya la mano en el libro y no lo abre.
		dialog.open("", "", tr("ELIAS_ELEVEN_INTRO"), [{"text": tr("WAKE_NEXT"), "action": func() -> void:
			dialog.open(tr(elias.get("nombre", "anciano")), str(elias.get("personaje", "")), tr("ELIAS_ELEVEN"), [{"text": tr("WAKE_NEXT"), "action": func() -> void:
				dialog.open("", "", tr("ELIAS_ELEVEN_HAND"), [{"text": tr("SECRET_OK"), "action": _save}])}])}])
		return
	# Lo que la historia tiene con él (la leyenda, la brújula, el regreso, las puertas).
	if story and story.talk(id):
		return
	# M5.3: si viste a la Encapuchada, Simón lo comenta una vez (historia.md §11.8).
	if id == "simon" and int(Progress.story.get("encapuchada", 0)) == 1:
		Progress.story["encapuchada"] = 2
		_scene([["simon", "HOODED_SIMON_1"], ["simon", "HOODED_SIMON_2"]], 0, _save)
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
			if Story.side_open():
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
	if id == "anciano":
		# Elías como pista: "¿Y ahora qué?" (Story: el objetivo de ahora, en su voz).
		options.push_front({"text": tr("OPT_WHAT_NOW"), "action": func() -> void:
			_secret_text(story.elder_hint())})
	options.append({"text": tr("BYE"), "action": Callable()})
	# Los aldeanos no venden nada: dicen una de sus frases. Quien atiende un local, fuera de él, dice su horario.
	var lines: Array = npc.get("frases", [])
	var hello: String = tr(npc["saludo"]) if npc.has("saludo") else tr(str(lines[randi() % lines.size()]))
	var shop_place: String = Hours.shop_of(id)
	if shop_place != "" and offer == "":
		hello = tr("SHOP_HOURS_TALK" if id == "tendera" else "SMITH_HOURS_TALK") % [Hours.opens(shop_place), Hours.closes(shop_place)]
	if id == "anciano" and story and story.elder_hello() != "":
		hello = story.elder_hello()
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
	# Detrás del jugador (del lado de tierra) y un poco abajo: no tapa la línea ni el corcho.
	var to_water: Vector2 = player.facing.normalized() if player.facing != Vector2.ZERO else Vector2.LEFT
	# (las barras de la pesca van del lado de tierra, a la altura del pecho: Simón queda más abajo)
	_scene_simon.position = player.global_position + (Vector2(-to_water.x * 52.0, 14.0) if absf(to_water.x) > 0.5 else Vector2(-40.0, -to_water.y * 16.0))
	_scene_simon.look = to_water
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
	var text: String = Story.tr_key(str(lines[i][1]))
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
		if is_instance_valid(player):
			player.refresh_stats()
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
		Incursion.set_place(id)
	elif Incursion.active():
		Incursion.set_place("")
	Progress.blessing_on_floor(Progress.floor_number)
	# Al final del cuadro: muchas veces se llega acá desde una zona que el jugador pisó (detección de física),
	# y en ese momento no se puede borrar la sala.
	restart.call_deferred()
	toast.reveal()
	if bool(_room_cfg.get("jefe", false)):
		toast.show_text(tr("BOSS_WARNING"), Color(1.0, 0.55, 0.5))
	# M5.4a: un lugar puede pedir su música ("musica" en salas.json; el piso 5, la de la Cámara, más quieta).
	_music(str(_room_cfg.get("musica", "mazmorra")) if Progress.floor_number > 0 else "aldea")
	place_changed.emit(id)


func restart() -> void:
	panel.hide_panel()
	shop.close()
	choice.close()
	inventory.close()
	if character:
		character.close()
	if is_instance_valid(reward):
		reward.skip()
	hud.points_lag = 0
	dialog.close()
	if map:
		map.close()
	if smith:
		smith.close()
		elder.close()
	if death:
		death.close()
		storage.close()
		blessing.close()
	_channeling = false
	return_portal = null
	get_tree().paused = false
	for n: Node in [room, fx, camera, hitboxes]:
		if n:
			n.queue_free()
			remove_child(n)
	exits.clear()
	# Hito iPhone: las normales de la sala que se va no quedan retenidas por la caché.
	Lighting.release()
	# R3.11b: lo precargado para otro lugar no se va a usar.
	if EntryPreload.place() != "" and EntryPreload.place() != room_id:
		EntryPreload.release()
	_build()
	WebShell.step("lugar:" + room_id)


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
		inside.storage_requested.connect(open_storage)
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
		v.heart_found.connect(func(id: String) -> void: give_heart(id))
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
		df.message.connect(func(text: String) -> void:
			# "¡Sala limpia!" sobra mientras el cartel del jefe vencido ya lo dice. La sala avisa antes de que el remate
			# marque el silencio (se conectó primero): se mira un cuadro después.
			if text == tr("ROOM_CLEAR"):
				await get_tree().process_frame
				if quiet():
					return
			toast.show_text(text))
		df.sound.connect(_sfx)
		df.keys_changed.connect(func() -> void:
			_refresh_hud()
			_save())
		df.gold_found.connect(_on_coin)
		df.loot_found.connect(_on_loot)
		df.special_found.connect(_on_special)
		df.item_found.connect(func(id: String) -> void:
			# El cofre del élite es permanente: su pieza no va a la bolsa (si no, al morir se perdería para siempre).
			Progress.add_item(id)
			toast.show_text(tr("GOT_ITEM") % InventoryPanel.item_title({"id": id, "nivel": 0}), HUD_GOLD)
			_save())
		df.reward_found.connect(_on_reward)
		df.room_entered.connect(func(id: String) -> void:
			_save()
			for en: Variant in df.enemies_in(id):
				if en is TwinCaptain and not is_instance_valid(boss_bar):
					_twins_bar(df.enemies_in(id).filter(func(x: Variant) -> bool: return x is TwinCaptain))
				elif en is CaptainSkeleton and not is_instance_valid(boss_bar):
					_boss_setup(en)
				if (en is QueenSlime or en is BigWorm) and not is_instance_valid(boss_bar):
					_elite_bar(en)
			# La barra del élite se ve solo en su sala (pulido M4.5: quedaba arriba en todo el piso).
			if is_instance_valid(boss_bar):
				boss_bar.visible = df.enemies_in(id).any(func(en: Variant) -> bool: return en is SkeletonBoss or en is QueenSlime or en is BigWorm))
		df.spawn_requested.connect(func(letter: String, pos: Vector2) -> void: _spawn(letter, pos))
		df.exploded.connect(_on_explosion)
		df.pot_broken.connect(_on_pot_loot)
		df.hooded_seen.connect(func(_rid: String) -> void:
			# M5.3: Simón lo comenta al volver (historia.md §11.8).
			if int(Progress.story.get("encapuchada", 0)) == 0:
				Progress.story["encapuchada"] = 1
			camera.shake(2.0, 0.4))
		df.well_used.connect(_wish)
		df.read_requested.connect(_read_spot)
		df.lore_read.connect(_read_lore)
		df.music_requested.connect(_music)
		df.altar_touched.connect(func(a: Altar) -> void:
			_sfx("portal", 0.75)
			_altar = a
			toast.clear()
			blessing.open(Blessings.offer(df.floor_id)))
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
		v.fishing.sound.connect(func(id: String, pitch: float) -> void: _sfx(id, pitch))
		v.fishing.caught.connect(func(_id: String, _cm: int, _first: bool) -> void: _save())
		v.fishing.simon_scene.connect(_fishing_scene.bind(v))
		v.fishing.tutorial_done.connect(_fishing_scene_end.bind(v))
		v.fishing.quest_moved.connect(func(id: String) -> void: _quest_moved(id, Quests.is_done(id)))
		v.quest_world.board_used.connect(_open_board)
		v.quest_world.quest_moved.connect(_quest_moved)
	player = PLAYER_SCENE.instantiate()
	room.add_child(player)
	player.global_position = room.player_spawn()
	# R3.12b: al despertar (partida nueva o después de caer), al lado de la cama.
	if room is Interior and (awakening or not _woke_after_death.is_empty()):
		player.global_position = (room as Interior).wake_spot()
		player.get_visual().facing = CharacterVisual.DOWN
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
	if _arrive_at_exit != "" and room.exits().has(_arrive_at_exit):
		player.global_position = (room.exits()[_arrive_at_exit] as Vector2) + Vector2(0, 36)
		player.get_visual().facing = CharacterVisual.DOWN
	_arrive_at_exit = ""
	if _arrive_at != Vector2.INF:
		player.global_position = _arrive_at
		player.get_visual().facing = CharacterVisual.DOWN
	player.reset_physics_interpolation()
	if _carry_hp > 0 and Progress.floor_number == 0:
		player.get_health().set_hp(_carry_hp)
	_carry_hp = 0
	if run_hp > 0 and Progress.floor_number > 0:
		player.get_health().set_hp(run_hp)
	if _resume_hp > 0 and Progress.floor_number > 0:
		player.get_health().set_hp(_resume_hp)
	_resume_hp = 0
	camera = GameCamera.new()
	camera.name = "GameCamera"
	add_child(camera)
	camera.target = player
	camera.area = room.camera_area(get_viewport().get_visible_rect().size) if room is Village or room is Interior else room.bounds()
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
	player.bombs = Progress.bombs
	player.bombs_enabled = room is DungeonFloor and Progress.has_bombs()
	player.bombs_changed.connect(func(n: int) -> void: Progress.bombs = n)
	player.bomb_dropped.connect(_drop_bomb)
	controls.sync_bomb()
	_refresh_hud()
	_alive_enemies = 0
	var spawns: Dictionary = room.spawns()
	for letter: String in spawns:
		for pos: Vector2 in spawns[letter]:
			_plan_spawn(letter, pos)
	if Progress.floor_number > 0 or room is DungeonFloor:
		_build_exits()
	if room is DungeonFloor:
		# En los pisos de salas, el portal del descanso está abierto desde el principio.
		for ex: RoomExit in exits:
			ex.open()
	elif Progress.floor_number > 0 and _alive_enemies <= 0:
		# Un piso de una sala que ya limpiaste en esta incursión (subiste o volviste por el portal): salidas abiertas.
		for ex: RoomExit in exits:
			ex.open()
	_build_king_portal()
	if room is Village:
		_village_things(room as Village)
	if _arrive_at != Vector2.INF:
		# Llegaste por el portal: se cierra detrás tuyo.
		var p := ReturnPortal.new()
		p.make_usable()
		p.position = _arrive_at
		room.add_child(p)
		p.close()
		_sfx("portal_open", 0.8)
	_arrive_at = Vector2.INF
	if story:
		story.on_place_built.call_deferred()
	if not _woke_after_death.is_empty():
		_wake_after_death.call_deferred(_woke_after_death)
		_woke_after_death = {}


## R2.4: qué piso pisa el jugador, para el sonido de los pasos. En la región, según la celda (la plaza y la roca
## son piedra; el agua, los puentes de madera); adentro de las casas, madera; en la mazmorra, piedra.
func _ground_kind(pos: Vector2) -> String:
	if room is Interior:
		return "madera"
	if room is Village:
		var v := room as Village
		var c := Vector2i(((pos - v.global_position) / 32.0).floor())
		match v.ground_at(c):
			"pasto":
				return "pasto"
			"tierra":
				return "tierra"
			"agua":
				return "madera"
	return "piedra"


## R3.8b: la espada contra una pared maciza de la mazmorra: chispa chica y un "clinc" seco (el muro falso, en cambio,
## suena hueco y suelta polvo: DungeonFloor._on_door_struck). Afuera es un corte al aire.
func _on_wall_struck(at: Vector2, normal: Vector2) -> void:
	if not room is DungeonFloor:
		_sfx("swish")
		return
	_sfx("anvil", 1.8)
	fx.sparks(at + normal * 2.0, normal, Color(1.0, 0.92, 0.7), 0.8)


func _connect_player() -> void:
	interaction.player = player
	interaction.refresh()
	player.ground_at = _ground_kind
	player.footstep.connect(func(ground: String) -> void: _sfx("step_" + ground))
	player.whiff.connect(func(step: Dictionary) -> void: _sfx("swish", float(step["pitch"])))
	player.wall_struck.connect(_on_wall_struck)
	player.hit_landed.connect(func(target: Node2D, damage: int, step: Dictionary, aim: Vector2) -> void:
		# El escudo del Capitán frenó el golpe: chispas frías y "¡Bloquea!" en vez del número (lo pone _on_block).
		if target is CaptainSkeleton and (target as CaptainSkeleton).last_blocked:
			camera.kick(-aim * 2.0)
			return
		# R3.7b: el crítico de la Suerte se ve (número dorado con "!", más pausa y chispas doradas).
		var spark_at: Vector2 = target.global_position + Vector2(0, -16) - aim * 8.0
		if player.last_crit:
			fx.crit_impact(target, damage, float(step["hitstop"]), spark_at, aim)
		else:
			fx.impact(target, damage, HitFx.ENEMY_DAMAGE, float(step["hitstop"]))
		# Bendición de sangre: cada tantos golpes que entran, un cuarto de corazón (R3.7a: la vida va por cuartos).
		var every: int = int(Blessings.total("robo_cada"))
		if every > 0:
			_leech_hits += 1
			if _leech_hits >= every:
				_leech_hits = 0
				if not player.get_health().is_full():
					fx.heal_number(player, player.heal(Hearts.QUARTER))
		fx.sparks(spark_at, aim)
		camera.kick(aim * float(step["camera_kick"]) * (1.5 if player.last_crit else 1.0))
		_sfx("hit", float(step["pitch"]) * (0.85 if player.last_crit else 1.0)))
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
func _on_explosion(pos: Vector2, kind: String = "barril") -> void:
	var cfg: Dictionary = (room as DungeonFloor).values.get(kind, {}) if room is DungeonFloor else {}
	camera.shake(6.0, 0.35)
	if is_instance_valid(player) and player.global_position.distance_to(pos) <= float(cfg.get("radio", 56)):
		player.take_hit(int(cfg.get("dano_jugador", 8)), pos)


## M5.2: la bomba que puso el jugador; al explotar, la explosión de la sala con los números de "bomba".
func _drop_bomb(at: Vector2) -> void:
	if not room is DungeonFloor:
		return
	var df: DungeonFloor = room
	var b := Bomb.new()
	b.fuse = float(df.values.get("bomba", {}).get("mecha", 1.5))
	df.add_child(b)
	b.global_position = at
	_sfx("ignite", 1.3)
	b.boom.connect(func(pos: Vector2) -> void:
		if is_instance_valid(df):
			df.explode(pos, "bomba"))


## M5.2: la baba coronada soltó la corona (cosmético; no vuelve a aparecer).
func _on_crown(_at: Vector2) -> void:
	if not Progress.cosmetics.has("corona_baba"):
		Progress.cosmetics.append("corona_baba")
	_sfx("crystal", 1.2)
	_sfx("levelup")
	toast.show_text(tr("GOT_SLIME_CROWN"), HUD_GOLD)
	_save()


## M5.2: el cofre grande de la zona. La bolsa de bombas llega llena: el botón aparece marcado y un cartel explica cómo
## se usa. La Bolsa grande suma lugar.
func _on_special(id: String) -> void:
	match id:
		"bombas":
			Progress.unlock_bombs()
			_sync_bombs()
			_sfx("victory")
			VictoryBanner.show_on(hud, tr("GOT_BOMBS"))
			controls.hint([&"bomb"])
			dialog.open(tr("BOMBS_TITLE"), "", tr("BOMBS_HELP"), [{"text": tr("SECRET_OK"), "action": Callable()}])
		"bolsa_grande":
			Progress.grow_bomb_bag()
			_sync_bombs()
			_sfx("levelup")
			toast.show_text(tr("GOT_BIG_BAG") % Progress.bomb_bag, HUD_GOLD)
	_save()


## R3.1: lo que dan los cofres de élite y del jefe (docs/diseno/progresion.md). Es permanente: nada va a la bolsa.
func _on_reward(kind: String, id: String) -> void:
	match kind:
		"material":
			Progress.mats[id] = Progress.mat_count(id) + 1
			toast.show_text(tr("GOT_ELITE_MAT") % tr(str(Progress.prog()["materiales"][id]["nombre"])), HUD_GOLD)
		"corazon":
			give_heart(id)
		"tier":
			Progress.set_tier(id)
			if is_instance_valid(player):
				player.refresh_stats()
			toast.show_text(tr("GOT_TIER") % tr(str(Progress.item_def(id)["nombre"])), HUD_GOLD)
	_save()


## R3.7a: un pedazo de corazón (o uno entero, si whole) con su id de data/progresion.json → corazones. Es permanente
## (no va a la bolsa ni se pierde al morir) y cada id se da una sola vez. Con cuatro pedazos (o uno entero) hay un
## corazón nuevo y la vida se llena.
func give_heart(id: String, whole: bool = false) -> void:
	var before: int = Progress.max_hearts()
	var had: int = Progress.pieces_toward_next()
	var got: bool = Progress.add_whole_heart(id) if whole else Progress.add_heart_piece(id) > 0
	if not got:
		return
	var new_heart: bool = Progress.max_hearts() > before
	if new_heart:
		_grant_heart()
	# R3.9b: primero se guarda (cerrar en pleno festejo no pierde ni duplica nada) y después se festeja.
	_save()
	celebrate_heart(new_heart, not whole, had, before)


## La vida sube y se llena; el HUD la muestra recién en el festejo (RewardScene).
func _grant_heart() -> void:
	if not is_instance_valid(player):
		return
	hud.hold_hearts()
	player.refresh_stats()
	player.get_health().set_hp(player.get_health().max_hp)


## R3.9b: el festejo de un pedazo (new_heart false) o de un corazón nuevo. Espera a que no haya nada encima: el remate
## de un jefe, carteles, diálogos, menús u otro festejo. Si cambia el lugar antes, no se festeja (ya está dado).
func celebrate_heart(new_heart: bool, from_pieces: bool, piece: int, hearts_before: int) -> void:
	var my_room: Node = room
	while _reward_busy():
		await get_tree().create_timer(0.2, true, false, true).timeout
		if room != my_room or not is_instance_valid(player):
			hud.release_hearts(player.get_health().hp if is_instance_valid(player) else -1, player.get_health().max_hp if is_instance_valid(player) else -1)
			return
	var settings: Node = get_node_or_null("/root/Settings")
	var r := RewardScene.new()
	r.kind = RewardScene.Kind.HEART if new_heart else RewardScene.Kind.PIECE
	r.from_pieces = from_pieces
	r.piece = piece if from_pieces else 0
	r.hearts_before = hearts_before
	r.reduce_flashes = settings != null and settings.get("reduce_effects") == true
	r.player = player
	r.hud = hud
	r.camera = camera
	r.controls = controls
	reward = r
	add_child(r)


## Si algo tapa o pausa el juego (un festejo espera).
func _reward_busy() -> bool:
	if quiet() or teaching != "" or get_tree().paused or dialog.is_open() or is_instance_valid(reward):
		return true
	if not is_instance_valid(player) or player.state == Player.State.DEAD:
		return true
	return hud.get_children().any(func(n: Node) -> bool: return n is VictoryBanner)


## R3.9b, menú de desarrollo: muestra un festejo. El nivel sube de verdad; el pedazo y el corazón son solo para
## ver (no dan nada: al terminar, el HUD vuelve a los corazones que tenés).
func dev_reward(kind: String) -> void:
	match kind:
		"nivel":
			gain_xp(maxi(1, Progress.xp_to_next() - Progress.xp))
		"pedazo":
			celebrate_heart(false, true, Progress.pieces_toward_next(), Progress.max_hearts())
		"corazon":
			hud.hold_hearts()
			celebrate_heart(true, true, Hearts.pieces_per_heart() - 1, Progress.max_hearts())


## Saltea el festejo en curso (para los tests y las herramientas).
func skip_reward() -> void:
	if is_instance_valid(reward):
		reward.skip()


## Las bombas en la mano: el contador del jugador y el botón (solo en la mazmorra y con la bolsa).
func _sync_bombs() -> void:
	if is_instance_valid(player):
		player.bombs = Progress.bombs
		player.bombs_enabled = room is DungeonFloor and Progress.has_bombs()
	controls.sync_bomb()


func _spawn(letter: String, pos: Vector2) -> Enemy:
	var e: Enemy
	match letter:
		"J":
			e = SkeletonBoss.new()
		"W":
			e = CaptainSkeleton.new()
		"j":
			e = OathKnight.new()
		"k":
			e = SkeletonKing.new()
		"e":
			# M5.4b: esqueleto de las tumbas del Rey (sin botín: "e" no está en ENEMY_IDS).
			e = ENEMY_SCENES["E"].instantiate()
			e.add_to_group(&"rey_esbirros")
		"t":
			var tw := TwinCaptain.new()
			# M5.3: se juntan de a dos (el primero que aparece espera al segundo).
			if is_instance_valid(_twin_wait) and _twin_wait.partner == null and not _twin_wait.is_dead():
				TwinCaptain.pair(_twin_wait, tw)
				_twin_wait = null
			else:
				_twin_wait = tw
			e = tw
		"I":
			e = QueenSlime.new()
		"g":
			e = RockWorm.new()
		"w":
			e = BigWorm.new()
		"a":
			var ar := ArcherSkeleton.new()
			ar.shot.connect(func(arrow: Arrow) -> void:
				_sfx("swish", 1.5)
				arrow.parried.connect(func(at: Vector2) -> void:
					fx.sparks(at, (at - player.global_position).normalized())
					_sfx("anvil", 1.9)))
			e = ar
		"c":
			var cs := CrownedSlime.new()
			cs.crown_dropped.connect(_on_crown)
			e = cs
		"b", "n":
			# b: babita de la Reina (más chica); n: baba del nido (sin botín: no es una letra de ENEMY_IDS).
			e = ENEMY_SCENES["B"].instantiate()
			if letter == "b":
				e.enemy_id = "babita"
				e.add_to_group(&"babitas")
		_:
			e = ENEMY_SCENES[letter].instantiate()
	# R3.1: en los pisos de la mazmorra, sus números siguen la curva de dificultad del piso.
	if room is DungeonFloor:
		e.floor_level = Progress.floor_number
	room.add_child(e)
	e.global_position = pos
	e.reset_physics_interpolation()
	if room is DungeonFloor:
		(room as DungeonFloor).register_enemy(e)
	# El élite muestra su barra recién al entrar a su sala (room_entered).
	if e is SkeletonBoss and not e is CaptainSkeleton:
		_boss_setup(e)
	if e is RockWorm:
		_worm_setup(e)
	if e is QueenSlime:
		_queen_setup(e)
	if e is CaptainSkeleton:
		var cap: CaptainSkeleton = e
		if cap is TwinCaptain:
			cap.defeated.connect(_twin_finale.bind(cap))
		elif cap is OathKnight:
			cap.defeated.connect(_knight_finale.bind(cap))
		elif cap is SkeletonKing:
			_king_setup(cap as SkeletonKing)
		else:
			cap.defeated.connect(_captain_finale.bind(cap))
		cap.blocked.connect(func(at: Vector2) -> void:
			fx.number(cap, tr("SHIELD_BLOCK"), BLOCK_COLOR)
			fx.hitstop(0.04)
			fx.sparks(at, (at - player.global_position).normalized() * -1.0)
			_sfx("anvil", 1.5)
			# M5.4a: al Caballero la espada no le raja el escudo; al tercer bloqueo, una pista (las bombas).
			if cap is OathKnight or cap is SkeletonKing:
				_knight_blocks += 1
				if _knight_blocks == 3:
					toast.show_text(tr("KING_SHIELD_HINT" if cap is SkeletonKing else "KNIGHT_SHIELD_HINT"), HUD_GOLD))
		cap.shield_pushed.connect(func(at: Vector2) -> void:
			camera.shake(3.0, 0.2)
			fx.hitstop(0.06)
			fx.sparks(at, (player.global_position - at).normalized())
			_sfx("anvil", 0.9))
		cap.shield_broken.connect(func(at: Vector2) -> void:
			camera.shake(5.0, 0.35)
			fx.hitstop(0.12)
			fx.sparks(at, Vector2.UP)
			_sfx("crumble", 1.1)
			_sfx("anvil", 0.7)
			# Al Rey se le parte en la transición a la fase 3: ese aviso lo pone _king_setup.
			if not cap is SkeletonKing:
				toast.show_text(tr("SHIELD_BROKEN"), HUD_GOLD))
		# A media vida llama a dos esqueletos (el Caballero, arqueros y después gusanos): humo de aviso y salen.
		(e as CaptainSkeleton).summon.connect(func(points: Array) -> void:
			var letters: Array = cap.summon_letters.duplicate()
			for p: Vector2 in points:
				DungeonFx.smoke(room, p, 0.8)
			_sfx("portal", 0.6)
			await get_tree().create_timer(0.8, false).timeout
			if is_instance_valid(e) and e.is_inside_tree():
				for k: int in points.size():
					_spawn(str(letters[k % letters.size()]), points[k]))
	if not e is Dummy:
		_alive_enemies += 1
		e.defeated.connect(_on_enemy_defeated.bind(letter, pos, room, e))
	return e


# --- Jefe ---

## Barra de vida arriba y el golpe al piso sacude la cámara y levanta polvo.
func _boss_setup(b: SkeletonBoss) -> void:
	_elite_bar(b)
	b.slammed.connect(_slam_dust)


## La barra de vida arriba (jefe o élite).
func _elite_bar(b: Enemy) -> void:
	var bar := BossBar.new()
	bar.name = "BossBar"
	add_child(bar)
	bar.bind(b)
	boss_bar = bar


## M5.2, gusanos de roca: al salir sacuden y levantan polvo (el grande, con onda y piedras que caen). El grande
## escupe piedras (RockShot), llama a dos gusanos chicos y al morir se desarma (_worm_finale).
func _worm_setup(w: RockWorm) -> void:
	w.emerged.connect(func(at: Vector2, radius: float) -> void:
		if w is BigWorm:
			_slam_dust(at, radius)
			DungeonFx.shockwave(room, at, radius)
			_sfx("crumble", 0.6)
		else:
			camera.shake(2.0, 0.18)
			_sfx("crumble", 1.1)
			DungeonFx.dust(room, Rect2(at - Vector2(12, 8), Vector2(24, 12)), 14))
	if not w is BigWorm:
		return
	var big: BigWorm = w
	big.defeated.connect(_worm_finale.bind(big))
	big.spat.connect(func(from: Vector2, to: Vector2) -> void:
		_sfx("pebble", 0.6)
		var shot := RockShot.new()
		shot.from = from
		shot.to = to
		shot.time = float(big.cfg["piedra_tiempo"])
		shot.radius = float(big.cfg["piedra_radio"])
		shot.damage = int(big.cfg["piedra_dano"])
		shot.landed.connect(func(at: Vector2) -> void:
			_sfx("pebble", 0.9)
			DungeonFx.dust(room, Rect2(at - Vector2(8, 5), Vector2(16, 10)), 8))
		room.add_child(shot))
	big.summon.connect(func(points: Array) -> void:
		_sfx("crumble", 1.2)
		for at: Vector2 in points:
			_spawn("g", at))


## M5.1, la Baba Reina: la caída del salto grande sacude y levanta polvo; las babitas salen despedidas en arco.
func _queen_setup(q: QueenSlime) -> void:
	q.defeated.connect(_queen_finale.bind(q))
	q.slammed.connect(func(at: Vector2, radius: float) -> void:
		if radius > 0.0:
			_slam_dust(at, radius)
			DungeonFx.shockwave(room, at, radius)
		else:
			camera.shake(1.5, 0.15)
			_sfx("step_tierra", 0.6))
	q.split.connect(func(from: Vector2, to: Vector2) -> void:
		_sfx("pebble", 0.7)
		var b: Enemy = _spawn("b", from)
		if b == null:
			return
		var t := b.create_tween()
		t.tween_property(b, "global_position", to, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		var vis: Node2D = b.get_node_or_null("Visual")
		if vis:
			var up := vis.create_tween()
			up.tween_property(vis, "position:y", -14.0, 0.15).set_ease(Tween.EASE_OUT)
			up.tween_property(vis, "position:y", 0.0, 0.15).set_ease(Tween.EASE_IN))


func _slam_dust(at: Vector2, radius: float) -> void:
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
	get_tree().create_timer(1.0).timeout.connect(dust.queue_free)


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
		# Escalera de subida: al piso de arriba (a su escalera de bajada) o, desde el piso 1, a la boca de la mazmorra.
		var up: RoomExit = _make_exit(RoomExit.Kind.STAIRS_UP, marks["^"], _go_up)
		up.open()
		exits.append(up)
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
	go_to(floor_place(to_floor))
	_save()


## El lugar de un piso: los pisos de salas (zona1_pisoN) reemplazan a los de una sala a medida que se hacen.
func floor_place(n: int) -> String:
	var new_id: String = "zona1_piso%d" % n
	return new_id if _has_place(new_id) else "piso%d" % n


func _has_place(id: String) -> bool:
	return _rooms.any(func(r: Dictionary) -> bool: return r["id"] == id)


## Bajada nueva desde la boca de la mazmorra: otra incursión (enemigos y cofres comunes se sortean de nuevo).
func _new_incursion(to_floor: int) -> void:
	Incursion.start()
	_descend(to_floor)


## Escalera de subida: desde el piso 1, a la boca de la mazmorra (la incursión termina sin perder nada); desde los
## otros, al piso de arriba, junto a su escalera de bajada (misma incursión: lo limpio sigue limpio).
func _go_up() -> void:
	if Progress.floor_number <= 1:
		_walk_home()
		return
	_sfx("stairs", 1.15)
	run_hp = player.get_health().hp
	_arrive_at_exit = "X"
	go_to(floor_place(Progress.floor_number - 1))
	_save()


## Volver a pie por la escalera de subida: se guarda todo lo de la bajada y se aparece en la boca de la mazmorra.
func _walk_home() -> void:
	var got: int = Incursion.finish_safe()
	run_hp = 0
	_sfx("stairs")
	Clock.after_dungeon(maxi(1, Progress.floor_number))
	_arrive_at_mouth = true
	go_to("aldea")
	if got > 0:
		toast.show_text(tr("BANKED") % got, HUD_GOLD)
	_save()


## El portal de salida de un piso (el del jefe, o el de los pisos viejos de una sala): se guarda todo y la incursión
## termina.
func _return_home() -> void:
	var got: int = Incursion.finish_safe()
	run_hp = 0
	_sfx("portal")
	Clock.after_dungeon(maxi(1, Progress.floor_number))
	_arrive_at_plaza = true
	go_to("aldea")
	if got > 0:
		toast.show_text(tr("BANKED") % got, HUD_GOLD)
	_save()


# --- Aldea ---

## La boca de la mazmorra: se baja al comienzo de cualquier zona alcanzada (con una sola y sin portal abierto, directo).
## Si hay un portal del pergamino abierto, avisa que bajar por acá lo cierra y empieza una bajada nueva.
func _on_entrance() -> void:
	# Antes de la brújula manda la historia (la escena en la boca, o "todavía no").
	if story and story.on_entrance():
		return
	var zones: Array = Zones.unlocked()
	var portal_open: bool = not Progress.portal.is_empty()
	if zones.size() <= 1 and not portal_open:
		_new_incursion(Zones.start_floor(1))
		return
	var lines: Array = [tr("DESCEND_TEXT")]
	if portal_open:
		lines.append(tr("DESCEND_PORTAL_WARNING"))
	var opts: Array = []
	for z: Dictionary in zones:
		var start: int = int(z["piso_inicio"])
		opts.append({"text": tr("DESCEND_ZONE") % [tr(str(z["nombre"])), start], "action": _new_incursion.bind(start)})
	choice.open(tr("DESCEND_TITLE"), lines, opts)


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
	_hint_t += delta
	if _hint_t >= 0.5:
		_hint_t = 0.0
		check_points_hint()


## R3.7b: la primera vez que hay puntos sin repartir, en un momento tranquilo (sin pelea, sin remate, sin diálogo,
## menú ni pantalla abierta, y sin una escena de la historia), un cartel ofrece ir a repartirlos. Una sola vez.
func check_points_hint() -> void:
	if not points_hint or Progress.points <= 0 or int(Progress.story.get("aviso_puntos", 0)) == 1:
		return
	if not _calm():
		return
	Progress.story["aviso_puntos"] = 1
	dialog.open("", "", tr("POINTS_HINT"), [
		{"text": tr("POINTS_HINT_GO"), "action": func() -> void: open_character("atributos")},
		{"text": tr("POINTS_HINT_LATER"), "action": _save}])


## R3.7c: el enemigo que enseña una habilidad cayó (data/habilidades.json → aprende_al_vencer). Cuando termina su
## remate y no hay otro cartel, la escena breve: la mochila vieja del aventurero entre las piedras, su nota y la
## habilidad aprendida; después, una práctica corta en la misma sala, ya vacía. Si el jugador se fue de la sala o
## cayó, la aprende igual, sin escena.
func _teach_skill(id: String, at: Vector2) -> void:
	if teaching != "":
		return
	teaching = id
	var my_room: Node = room
	var cfg: Dictionary = Skills.def(id)
	await get_tree().create_timer(0.5, true, false, true).timeout
	while is_instance_valid(self) and (quiet() or dialog.is_open() or inventory.is_open() or character.is_open() or get_tree().paused):
		await get_tree().create_timer(0.25, true, false, true).timeout
	if not is_instance_valid(self):
		return
	await get_tree().create_timer(0.6, true, false, true).timeout
	var here: bool = room == my_room and is_instance_valid(player) and not player.get_health().is_dead()
	if not here:
		_learn_skill(id, false)
		return
	var pack := DashLesson.Pack.new()
	pack.name = "AdventurerPack"
	room.add_child(pack)
	pack.global_position = at.round()
	# Ajuste de R3.8: en su sala ("mochila" en el JSON del piso), la mochila queda al pie de la pared norte y la nota
	# del aventurero, clavada en la pared al lado; la cámara las mira durante la escena.
	var spot: Dictionary = (room as DungeonFloor).pack_spot((room as DungeonFloor).current) if room is DungeonFloor else {}
	if not spot.is_empty():
		pack.global_position = spot["mochila"]
		var note := LoreSpot.new()
		note.readable = false
		note.entry = {"tipo": "nota"}
		room.add_child(note)
		note.name = "AdventurerNote"
		note.global_position = spot["nota"]
		if (room as DungeonFloor).light_2d():
			# Dibujadas por código: reciben la luz 2D como el piso (sin normal, la antorcha las quema).
			pack.material = Lighting.flat_material()
			note.material = Lighting.flat_material()
		camera.focus = pack
		camera.focus_weight = 1.0
		camera.focus_full = true
	_sfx("crumble", 1.4)
	# La mochila se ve un momento antes del diálogo (el cuadro tapa la mitad de abajo y en la mazmorra la cámara no se
	# corre de la sala).
	await get_tree().create_timer(1.1, true, false, true).timeout
	if not is_instance_valid(self):
		return
	var lines: Array = cfg.get("escena", [])
	_scene_line(lines, 0, func() -> void:
		if is_instance_valid(camera) and camera.focus == pack:
			camera.focus = null
			camera.focus_weight = 0.0
			camera.focus_full = false
		_learn_skill(id, true))


## Una línea de la escena y, con "Seguir", la próxima; al final, `done`.
func _scene_line(lines: Array, i: int, done: Callable) -> void:
	if i >= lines.size():
		done.call()
		return
	_sfx("talk")
	dialog.open("", "", tr(str(lines[i])), [{"text": tr("SECRET_OK"), "action": func() -> void: _scene_line(lines, i + 1, done)}])


## Aprende la habilidad: el botón aparece (marcado), el cartel y, si se puede, la práctica.
func _learn_skill(id: String, practice: bool) -> void:
	teaching = ""
	if not Progress.learn_skill(id):
		return
	if is_instance_valid(player):
		player.refresh_stats()
	_save()
	VictoryBanner.show_on(hud, tr("DASH_LEARNED"))
	_sfx("levelup", 1.1)
	controls.hint([&"dodge"])
	if not practice or not is_instance_valid(player):
		toast.show_text(tr("DASH_LEARNED_SHORT"), HUD_GOLD)
		return
	var p: Dictionary = Skills.def(id).get("practica", {})
	var area: Rect2 = (room as DungeonFloor).room_rect((room as DungeonFloor).current) if room is DungeonFloor else Rect2(player.global_position - Vector2(160, 90), Vector2(320, 180))
	var dir: Vector2 = Vector2.RIGHT if player.global_position.x < area.get_center().x else Vector2.LEFT
	lesson = DashLesson.new()
	lesson.name = "DashLesson"
	room.add_child(lesson)
	lesson.global_position = Vector2.ZERO
	lesson.setup(player, player.global_position, dir, int(p.get("marcas", 3)), float(p.get("separacion", 44)), area)
	# El aviso de la práctica, cuando se va el cartel (si no, se enciman).
	get_tree().create_timer(VictoryBanner.IN + VictoryBanner.HOLD, true, false, true).timeout.connect(func() -> void:
		if is_instance_valid(lesson) and lesson.lit_count() == 0:
			toast.show_text(tr("DASH_PRACTICE"), HUD_GOLD))
	lesson.finished.connect(func() -> void:
		Progress.story["dash_practica"] = 1
		toast.show_text(tr("DASH_PRACTICE_DONE"), HUD_GOLD)
		_sfx("victory", 1.3)
		_save())


## Un momento sin nada en curso: para avisos que pueden esperar.
func _calm() -> bool:
	if get_tree().paused or _traveling or _ended or quiet() or not is_instance_valid(player):
		return false
	if player.get_health().is_dead() or player.state != Player.State.FREE or _current_fight() != "":
		return false
	if teaching != "" or dialog.is_open() or inventory.is_open() or character.is_open() or (story != null and story.busy()):
		return false
	for p: Variant in [creation, smith, elder, map, death, storage, blessing, shop, choice]:
		if p != null and is_instance_valid(p) and bool((p as Object).call("is_open")):
			return false
	return true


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
	if is_instance_valid(who) and who.has_meta(&"incursion_key") and Progress.floor_number > 0 and in_room == room:
		Incursion.mark_dead(_incursion_floor(), str(who.get_meta(&"incursion_key")), _room_of(at))
		# Se guarda al terminar la pelea de la sala: desde ahí ya cuenta como limpia aunque se cierre el juego.
		if _current_fight() == "":
			_save.call_deferred()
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
		var zone: int = Zones.on_boss_defeated(Progress.floor_number)
		if zone > 0:
			toast.show_text(tr("ZONE_UNLOCKED") % tr(str(Zones.get_zone(zone)["nombre"])), HUD_GOLD)
	if Progress.floor_number > 0 and Incursion.active() and randf() < float(Progress.econ()["pergamino_enemigo"]):
		_drop_scroll(at)
	if ENEMY_IDS.has(letter) and Progress.floor_number > 0:
		Progress.add_kill(ENEMY_IDS[letter])
		gain_xp(Progress.xp_for(ENEMY_IDS[letter], Progress.floor_number))
		var eid: String = str(who.get("enemy_id")) if is_instance_valid(who) and who.get("enemy_id") != null else str(ENEMY_IDS[letter])
		var skill: String = Skills.taught_by(eid)
		if skill != "" and not Progress.has_skill(skill):
			_teach_skill(skill, at)
		_drop_material(Progress.material_drop(ENEMY_IDS[letter]), at)
	_alive_enemies -= 1
	if _alive_enemies <= 0 and not _ended and Progress.floor_number > 0:
		room_cleared.emit()
		_open_exits()


## R2.4, remate del Capitán: pausa, destello, cámara lenta, se desarma en huesos, el oro salta (`_drop_gold`), una
## victoria corta en vez de la música y el cartel grande. Los valores, en `combat.json` → `feel.remate`.
func _captain_finale(cap: CaptainSkeleton, banner: String = "") -> void:
	_hold_messages("mensajes")
	var cfg: Dictionary = CombatData.player()["feel"]["remate"]
	var at: Vector2 = cap.global_position
	fx.hitstop(float(cfg["pausa"]))
	camera.shake(float(cfg["sacudida"]), 0.5)
	_screen_flash(float(cfg["destello"]))
	cap.visible = false
	var bones := BoneBurst.new()
	room.add_child(bones)
	bones.global_position = at
	bones.burst(int(cfg["huesos"]))
	_sfx("crumble", 0.8)
	_sfx("bones", 0.7)
	VictoryBanner.show_on(hud, banner if banner != "" else tr("CAPTAIN_DEFEATED"))
	if banner == "":
		story.on_captain_defeated()
	var audio: Node = get_node_or_null("/root/Audio")
	var music: String = str(audio.call("current_music_id")) if audio else ""
	if audio:
		audio.call("stop_music", 0.15)
	_sfx("victory")
	fx.set_base_time_scale(float(cfg["camara_lenta"]))
	await get_tree().create_timer(float(cfg["lenta_dura"]), true, false, true).timeout
	if not _ended:
		fx.set_base_time_scale(1.0)
	await get_tree().create_timer(float(cfg["musica_vuelve"]), true, false, true).timeout
	if audio and music != "" and str(audio.call("current_music_id")) == "":
		audio.call("play_music", music, 1.2)


## M5.4a: cae el Caballero del Juramento: el remate del Capitán, con su cartel y sin la etapa de la historia.
func _knight_finale(k: OathKnight) -> void:
	_captain_finale(k, tr("KNIGHT_DEFEATED"))


# --- M5.4b: el Rey Esqueleto ---

## El Rey en su sala: se para delante del trono, sabe dónde están las tumbas y la sala (para el salto y las piedras), y
## cada señal pone su efecto: la presentación ("Nadie… pasa." y su música), las transiciones (pausa, sacudida, aviso,
## luz de otro color; en la 2 se abren las tumbas, en la 3 se parte el escudo y la música se apura) y el remate.
func _king_setup(k: SkeletonKing) -> void:
	var df: DungeonFloor = room as DungeonFloor if room is DungeonFloor else null
	var hall: KingHall = df.king_hall if df else null
	if hall:
		k.global_position = hall.king_spot()
		k.reset_physics_interpolation()
		k.tombs = hall.tomb_points()
	if df:
		var rid: String = str(df.plan.room_at(k.global_position).get("id", ""))
		if rid != "":
			k.arena = df.room_rect(rid)
	k.defeated.connect(_king_finale.bind(k))
	k.woke.connect(func() -> void:
		var b := SpeechBubble.new()
		room.add_child(b)
		# Al costado de la cabeza: arriba quedaría debajo del HUD (y el HUD lo transparenta).
		b.global_position = k.global_position + Vector2(76, -44)
		b.say(tr("KING_INTRO"), 2.4)
		# La cámara lo mira mientras habla y después lo mantiene a la vista (sin dejar al jugador afuera).
		camera.focus = k
		camera.focus_weight = 0.8
		camera.focus_full = true
		get_tree().create_timer(float(k.cfg["presentacion"]) * 0.8, true, false, true).timeout.connect(func() -> void:
			if is_instance_valid(camera) and camera.focus == k:
				camera.focus_full = false
				camera.focus_weight = 0.4)
		camera.shake(2.5, 0.4)
		_sfx("anvil", 0.45)
		_music("rey"))
	k.phase_changing.connect(func(n: int) -> void:
		fx.hitstop(0.15)
		camera.shake(4.0, 0.5)
		_sfx("crumble", 0.7)
		toast.show_text(tr("KING_PHASE2" if n == 2 else "KING_PHASE3"), HUD_GOLD)
		if n == 3:
			var audio: Node = get_node_or_null("/root/Audio")
			if audio:
				audio.call("stop_music", 0.4))
	k.phase_event.connect(func(n: int) -> void:
		if hall:
			hall.set_mood(n)
		if df and df.rooms.has(df.current):
			(df.rooms[df.current] as Room).set_light_level(0.82 if n == 2 else 0.72)
		if n == 2:
			_sfx("crumble", 0.55)
			if hall:
				hall.open_tombs()
				for p: Vector2 in hall.tomb_points():
					DungeonFx.dust(room, Rect2(p - Vector2(14, 20), Vector2(28, 40)), 14)
		else:
			DungeonFx.shockwave(room, k.global_position, 90.0))
	k.phase_started.connect(func(n: int) -> void:
		if n == 3:
			_music("rey_furia"))
	k.bones_thrown.connect(func(_from: Vector2) -> void: _sfx("bones", 1.4))
	k.leaped.connect(func(at: Vector2) -> void:
		DungeonFx.shockwave(room, at, float(k.cfg["salto_radio"]))
		_sfx("crumble", 0.6))


## El portal de la Sala del Rey: escondido hasta que cae el Rey (y abierto desde ahí, para siempre).
func _build_king_portal() -> void:
	_king_portal = null
	var df: DungeonFloor = room as DungeonFloor if room is DungeonFloor else null
	if df == null or df.king_hall == null:
		return
	_king_portal = _make_exit(RoomExit.Kind.PORTAL, df.king_hall.portal_pos, _return_home)
	if df.king_hall.broken:
		_king_portal.open()


## Cae el Rey (historia.md §11.10): sus esqueletos y lo que está en el aire se van con él; pausa, destello y cámara
## lenta; de rodillas dice su última frase; se desarma (la corona rueda); el sello del piso se rompe y la luz del fondo
## se apaga; el cartel del Rey y el de la zona completada; se abre el portal. Valores en combat.json → feel.remate.
func _king_finale(k: SkeletonKing) -> void:
	_hold_messages("mensajes_rey")
	var cfg: Dictionary = CombatData.player()["feel"]["remate"]
	var at: Vector2 = k.global_position
	var df: DungeonFloor = room as DungeonFloor if room is DungeonFloor else null
	var hall: KingHall = df.king_hall if df else null
	var my_room: Node = room
	Progress.story["rey"] = maxi(1, int(Progress.story.get("rey", 0)))
	# R3.7a: el corazón entero del Rey se gana ya (aunque se salga antes del final del remate); se ve después.
	var king_heart: bool = Progress.add_whole_heart(KING_HEART)
	_save()
	for e: Node in get_tree().get_nodes_in_group(&"rey_esbirros"):
		if is_instance_valid(e) and not (e as Enemy).is_dead():
			(e as Enemy).apply_hit(9999, (e as Node2D).global_position + Vector2(0, -1), 0.0)
	for n: Node in get_tree().get_nodes_in_group(&"piedras_rey"):
		n.queue_free()
	for n: Node in get_tree().get_nodes_in_group(&"flechas"):
		if n is BoneShot:
			n.queue_free()
	fx.hitstop(float(cfg["pausa"]) * 1.5)
	camera.shake(float(cfg["sacudida"]) * 1.3, 0.7)
	_screen_flash(float(cfg["destello"]))
	var audio: Node = get_node_or_null("/root/Audio")
	if audio:
		audio.call("stop_music", 0.3)
	_sfx("bones", 0.6)
	fx.set_base_time_scale(float(cfg["camara_lenta"]))
	var b := SpeechBubble.new()
	room.add_child(b)
	b.global_position = at + Vector2(0, -96)
	# El globo va con reloj de juego (en cámara lenta): se escala para que dure lo mismo en tiempo real.
	b.say(tr("KING_LAST"), (float(cfg.get("rey_frase", 2.6)) - 0.5) * float(cfg["camara_lenta"]))
	await get_tree().create_timer(float(cfg.get("rey_frase", 2.6)), true, false, true).timeout
	if room != my_room:
		fx.set_base_time_scale(1.0)
		return
	# Se desarma: huesos, y la corona sale rodando.
	if is_instance_valid(k):
		k.visible = false
	var bones := BoneBurst.new()
	room.add_child(bones)
	bones.global_position = at
	bones.burst(int(cfg["huesos"]) + 8)
	_king_crown(at)
	_sfx("crumble", 0.8)
	camera.shake(float(cfg["sacudida"]), 0.5)
	await get_tree().create_timer(0.5, true, false, true).timeout
	if room != my_room:
		fx.set_base_time_scale(1.0)
		return
	# El sello se rompe y la luz del fondo se apaga (la cámara lo mira).
	var seal_time: float = float(cfg.get("sello", 2.6))
	if hall:
		camera.focus = hall.seal_node()
		camera.focus_weight = 0.85
		camera.focus_full = true
		hall.break_seal(seal_time)
		_sfx("anvil", 0.4)
		get_tree().create_timer(seal_time * 0.25, true, false, true).timeout.connect(func() -> void:
			if room == my_room:
				_screen_flash(float(cfg["destello"]) * 1.4)
				camera.shake(6.0, 0.6)
				DungeonFx.shockwave(room, hall.seal_pos, 140.0)
				_sfx("crumble", 0.5)
				_sfx("portal", 0.5))
	fx.set_base_time_scale(1.0)
	_sfx("victory")
	VictoryBanner.show_on(hud, tr("KING_DEFEATED"))
	await get_tree().create_timer(seal_time + 0.5, true, false, true).timeout
	if room != my_room:
		return
	VictoryBanner.show_on(hud, tr("ZONE1_DONE"))
	camera.focus = null
	camera.focus_full = false
	_sfx("levelup", 0.8)
	# R3.9b: el corazón del Rey se festeja después del cartel (celebrate_heart espera a que se vaya).
	if king_heart and is_instance_valid(player):
		_grant_heart()
		celebrate_heart(true, false, 0, Progress.max_hearts() - 1)
	if is_instance_valid(_king_portal):
		_king_portal.open()
		_sfx("portal")
	_save()
	await get_tree().create_timer(float(cfg["musica_vuelve"]) + 2.0, true, false, true).timeout
	if audio and room == my_room and str(audio.call("current_music_id")) == "":
		audio.call("play_music", str(_room_cfg.get("musica", "mazmorra")), 1.2)


## La corona del Rey: sale volando en arco, rebota y queda en el piso.
func _king_crown(at: Vector2) -> void:
	var c := Sprite2D.new()
	c.texture = preload("res://assets/propio/rey.png")
	c.region_enabled = true
	c.region_rect = Rect2(112, 0, 16, 12)
	c.scale = Vector2(1.5, 1.5)
	room.add_child(c)
	c.global_position = at + Vector2(0, -100)
	var land: Vector2 = at + Vector2(30, 6)
	var t := c.create_tween().set_ignore_time_scale(true)
	t.tween_property(c, "global_position:x", land.x, 0.7)
	t.parallel().tween_property(c, "global_position:y", land.y, 0.7).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(c, "rotation", 1.2, 0.7)


## M5.3: una barra para los dos Capitanes gemelos (y el golpe al piso levanta polvo, como el del Capitán).
func _twins_bar(list: Array) -> void:
	var bar := BossBar.new()
	bar.name = "BossBar"
	add_child(bar)
	bar.bind_group(list)
	boss_bar = bar
	for t: Variant in list:
		(t as SkeletonBoss).slammed.connect(_slam_dust)


## M5.3: cae un gemelo. Si queda el otro: se desarma en huesos con una pausa corta y el otro se enoja (aviso). Si era
## el último: el remate entero del Capitán, con su cartel.
func _twin_finale(t: TwinCaptain) -> void:
	if not t.alone():
		var at: Vector2 = t.global_position
		fx.hitstop(0.12)
		camera.shake(4.0, 0.3)
		t.visible = false
		var bones := BoneBurst.new()
		room.add_child(bones)
		bones.global_position = at
		bones.burst(10)
		_sfx("crumble", 0.9)
		_sfx("bones", 0.8)
		toast.show_text(tr("TWIN_RAGE"), HUD_GOLD)
		return
	_hold_messages("mensajes")
	var cfg: Dictionary = CombatData.player()["feel"]["remate"]
	var at2: Vector2 = t.global_position
	fx.hitstop(float(cfg["pausa"]))
	camera.shake(float(cfg["sacudida"]), 0.5)
	_screen_flash(float(cfg["destello"]))
	t.visible = false
	var b2 := BoneBurst.new()
	room.add_child(b2)
	b2.global_position = at2
	b2.burst(int(cfg["huesos"]))
	_sfx("crumble", 0.8)
	_sfx("bones", 0.7)
	VictoryBanner.show_on(hud, tr("TWINS_DEFEATED"))
	var audio: Node = get_node_or_null("/root/Audio")
	var music: String = str(audio.call("current_music_id")) if audio else ""
	if audio:
		audio.call("stop_music", 0.15)
	_sfx("victory")
	fx.set_base_time_scale(float(cfg["camara_lenta"]))
	await get_tree().create_timer(float(cfg["lenta_dura"]), true, false, true).timeout
	if not _ended:
		fx.set_base_time_scale(1.0)
	await get_tree().create_timer(float(cfg["musica_vuelve"]), true, false, true).timeout
	if audio and music != "" and str(audio.call("current_music_id")) == "":
		audio.call("play_music", music, 1.2)

## M5.1, remate de la Baba Reina (como el del Capitán): pausa, destello, sacudida, revienta en gotas que caen y quedan
## como charcos, la corona sale volando y rueda, y el cartel grande. Valores en combat.json → feel.remate.
func _queen_finale(q: QueenSlime) -> void:
	_hold_messages("mensajes")
	var cfg: Dictionary = CombatData.player()["feel"]["remate"]
	var at: Vector2 = q.global_position
	fx.hitstop(float(cfg["pausa"]))
	camera.shake(float(cfg["sacudida"]), 0.5)
	_screen_flash(float(cfg["destello"]))
	q.visible = false
	var goo := GooBurst.new()
	room.add_child(goo)
	goo.global_position = at
	goo.burst(int(cfg["huesos"]) + 6)
	_sfx("pebble", 0.5)
	_sfx("crumble", 0.7)
	VictoryBanner.show_on(hud, tr("QUEEN_DEFEATED"))
	# Las babitas que quedan se derriten con su reina.
	for b: Node in get_tree().get_nodes_in_group(&"babitas"):
		if b is Enemy and not (b as Enemy).is_dead():
			(b as Enemy).apply_hit(999, at, 0.0)
	var audio: Node = get_node_or_null("/root/Audio")
	var music: String = str(audio.call("current_music_id")) if audio else ""
	if audio:
		audio.call("stop_music", 0.15)
	_sfx("victory")
	fx.set_base_time_scale(float(cfg["camara_lenta"]))
	await get_tree().create_timer(float(cfg["lenta_dura"]), true, false, true).timeout
	if not _ended:
		fx.set_base_time_scale(1.0)
	await get_tree().create_timer(float(cfg["musica_vuelve"]), true, false, true).timeout
	if audio and music != "" and str(audio.call("current_music_id")) == "":
		audio.call("play_music", music, 1.2)


## M5.2: el Gusano de Roca grande se desarma en piedras y cristales; los gusanos chicos que quedan se hunden con él.
func _worm_finale(w: BigWorm) -> void:
	_hold_messages("mensajes")
	var cfg: Dictionary = CombatData.player()["feel"]["remate"]
	var at: Vector2 = w.global_position
	fx.hitstop(float(cfg["pausa"]))
	camera.shake(float(cfg["sacudida"]), 0.6)
	_screen_flash(float(cfg["destello"]))
	w.visible = false
	var rocks := RockBurst.new()
	room.add_child(rocks)
	rocks.global_position = at
	rocks.burst(int(cfg["huesos"]) + 4)
	_slam_dust(at, 40.0)
	_sfx("crumble", 0.5)
	_sfx("crystal", 0.8)
	VictoryBanner.show_on(hud, tr("WORM_DEFEATED"))
	for e: Node in get_tree().get_nodes_in_group(&"enemies"):
		if e is RockWorm and e != w and not (e as Enemy).is_dead():
			(e as Enemy).burrowed = false
			(e as Enemy).apply_hit(999, at, 0.0)
	var audio: Node = get_node_or_null("/root/Audio")
	var music: String = str(audio.call("current_music_id")) if audio else ""
	if audio:
		audio.call("stop_music", 0.15)
	_sfx("victory")
	fx.set_base_time_scale(float(cfg["camara_lenta"]))
	await get_tree().create_timer(float(cfg["lenta_dura"]), true, false, true).timeout
	if not _ended:
		fx.set_base_time_scale(1.0)
	await get_tree().create_timer(float(cfg["musica_vuelve"]), true, false, true).timeout
	if audio and music != "" and str(audio.call("current_music_id")) == "":
		audio.call("play_music", music, 1.2)


## Destello blanco de toda la pantalla que se apaga solo (no con "Reducir efectos").
func _screen_flash(alpha: float) -> void:
	var settings: Node = get_node_or_null("/root/Settings")
	if alpha <= 0.0 or (settings != null and settings.get("reduce_effects") == true):
		return
	var r := ColorRect.new()
	r.name = "ScreenFlash"
	r.color = Color(1, 1, 1, alpha)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.add_child(r)
	var t := r.create_tween().set_ignore_time_scale(true)
	t.tween_property(r, "color:a", 0.0, 0.35)
	t.tween_callback(r.queue_free)


## Monedas por el oro que suelta un enemigo (más en pisos profundos). Los jefes sueltan más monedas y más lejos
## (R2.4: el botín salta).
func _drop_gold(letter: String, pos: Vector2) -> void:
	if not ENEMY_IDS.has(letter):
		return
	var total: int = Progress.gold_for(CombatData.enemy(ENEMY_IDS[letter]), maxi(1, Progress.floor_number))
	total = roundi(total * (1.0 + Blessings.total("oro")) * (1.0 + Attributes.bonus("botin")))
	var boss: bool = letter in ["W", "J", "I", "w", "t", "j", "k"]
	var econ: Dictionary = Progress.econ()
	for v: int in Coin.split(total, int(econ["monedas_max_jefe"] if boss else econ["monedas_max_por_enemigo"])):
		var c := Coin.new()
		c.value = v
		c.player = player
		room.add_child(c)
		c.global_position = pos
		c.launch(Vector2.from_angle(randf() * TAU), 1.8 if boss else 1.0)
		c.collected.connect(func(v: int) -> void: _on_coin(v, c.global_position))


## M5.3: lo que suelta una vasija rota: monedas que saltan (las trae el imán) y, a veces, una bomba o una poción.
## M5.3, el pozo de los deseos: una moneda por toque (de lo que llevás). A las `aviso` el agua brilla; a las `monedas`
## sube la moneda vieja de oro (una vez; suma `premio` al oro guardado).
## M5.4a: la nota de Simón (historia.md §11.9) y la piedra de la firma.
## R3.8c: una inscripción, una nota o un rayado de la mazmorra. Lo leído queda en Diario > Notas.
func _read_lore(e: Dictionary) -> void:
	_sfx("scroll_read")
	var fresh: bool = Lore.mark(str(e["id"]))
	dialog.open(tr(Lore.kind_key(e)), "", tr(str(e["texto"])), [{"text": tr("SECRET_OK"), "action": func() -> void:
		if fresh:
			toast.show_text(tr("LORE_NOTED"))
			_save()}])


func _read_spot(kind: String) -> void:
	_sfx("talk")
	if kind == "firma":
		Progress.secrets["firma"] = 1
		_secret_text(tr("SIGNATURE_STONE"))
		return
	var simon: Dictionary = _npcs.get("simon", {})
	dialog.open("", "", tr("SIMON_NOTE_INTRO"), [{"text": tr("WAKE_NEXT"), "action": func() -> void:
		Progress.story["nota_simon"] = 1
		dialog.open(tr(simon.get("nombre", "simon")), str(simon.get("personaje", "")), tr("SIMON_NOTE"), [{"text": tr("SECRET_OK"), "action": _save}])}])


func _wish(w: WishingWell) -> void:
	var cfg: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/secretos.json"))["pozo_deseos"]
	var n: int = int(Progress.secrets.get("pozo_deseos", 0))
	if n >= int(cfg["monedas"]):
		_secret_text(tr("WELL_DONE"))
		return
	var cost: int = int(cfg["costo"])
	if Progress.run_gold < cost:
		_secret_text(tr("WELL_NO_GOLD"))
		return
	Progress.run_gold -= cost
	hud.set_gold(Progress.banked, Progress.run_gold)
	n += 1
	Progress.secrets["pozo_deseos"] = n
	w.splash()
	_sfx("coin", 0.7)
	if n >= int(cfg["monedas"]):
		Progress.banked += int(cfg["premio"])
		hud.set_gold(Progress.banked, Progress.run_gold)
		_sfx("victory")
		_secret_text(tr("WELL_PRIZE") % int(cfg["premio"]))
	elif n == int(cfg["aviso"]):
		_secret_text(tr("WELL_GLOW"))
	else:
		toast.show_text(tr("WELL_COIN"), HUD_GOLD)
	_save()


func _on_pot_loot(at: Vector2, loot: Dictionary) -> void:
	var gold: int = int(loot.get("oro", 0))
	for v: int in Coin.split(gold, 3):
		var c := Coin.new()
		c.value = v
		c.player = player
		room.add_child(c)
		c.global_position = at
		c.launch(Vector2.from_angle(randf() * TAU), 0.7)
		c.collected.connect(func(v2: int) -> void: _on_coin(v2, c.global_position))
	if int(loot.get("bombas", 0)) > 0 or bool(loot.get("pocion", false)):
		_on_loot({"bombas": int(loot.get("bombas", 0)), "pocion": bool(loot.get("pocion", false))})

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
		# R3.1: la Corona del Rey es un trofeo de historia (no va a la bolsa ni se vende).
		if bool(Progress.prog()["materiales"][id].get("trofeo", false)):
			Progress.add_trophy(id)
			toast.show_text(tr("GOT_TROPHY") % tr(str(Progress.prog()["materiales"][id]["nombre"])), HUD_GOLD)
			_save()
		else:
			Progress.add_run_mat(id)
		_sfx("coin", 0.8))


## Oro levantado: se suma enseguida, y en la pantalla la moneda vuela al contador (`Hud.fly_coin`); suena al llegar,
## cada vez un poco más agudo si llegan seguidas (R2.4). `from`: dónde estaba, en el mundo (si no, el jugador).
## R2.5: en la superficie (el murciélago de la plaza) va directo al guardado: el "+N" es solo el oro de una bajada.
func _on_coin(value: int, from: Vector2 = Vector2.INF) -> void:
	if Progress.floor_number == 0:
		Progress.banked += value
	else:
		Progress.run_gold += value
	var at: Vector2 = from if from != Vector2.INF else (player.global_position + Vector2(0, -16) if player else Vector2.ZERO)
	hud.fly_coin(get_viewport().get_canvas_transform() * at, value)
	_refresh_hud()


var _coin_combo: int = 0
var _coin_last_ms: int = 0


func _on_coin_landed(_value: int) -> void:
	var now: int = Time.get_ticks_msec()
	_coin_combo = mini(_coin_combo + 1, 10) if now - _coin_last_ms < 500 else 0
	_coin_last_ms = now
	_sfx("coin", 1.0 + 0.05 * _coin_combo)


## Morir: cámara lenta y, en la mazmorra, la pantalla de muerte (revivir pagando o volver a la aldea). En la sala de
## pruebas, el cartel de siempre con Reintentar.
func _on_player_died() -> void:
	if _ended:
		return
	_ended = true
	if _channeling:
		_cancel_scroll()
	var in_dungeon: bool = Progress.floor_number > 0
	fx.set_base_time_scale(DEATH_SLOWMO)
	if in_dungeon:
		death.prepare()
		_sfx("death")
	await get_tree().create_timer(DEATH_PANEL_DELAY, true, false, true).timeout
	if not is_instance_valid(panel) or player == null or player.state != Player.State.DEAD:
		return
	fx.set_base_time_scale(1.0)
	if in_dungeon:
		# El momento queda congelado detrás del velo mientras se elige.
		get_tree().paused = true
		death.open(death_info())
	else:
		panel.show_death("", "")
	death_shown.emit()


## Lo que muestra la pantalla de muerte.
func death_info() -> Dictionary:
	var carried: int = Progress.total_gold()
	return {
		"costo": Incursion.revive_cost(Progress.floor_number),
		"puede": Incursion.can_revive(Progress.floor_number),
		"encima": carried,
		# R3.11b: se pierde solo una parte del oro de esta bajada (el guardado no).
		"perdida": floori(Progress.run_gold * float(Progress.econ()["perdida_oro"])),
		"bolsa": Incursion.bag_size(),
		"corazones": int(Progress.econ()["revivir"]["corazones"]),
	}


## Revivir pagando: en la misma sala, con parte de la vida y unos segundos de invulnerabilidad, con la columna de luz.
func _revive() -> void:
	if not Incursion.revive(Progress.floor_number):
		return
	var c: Dictionary = Progress.econ()["revivir"]
	death.close()
	get_tree().paused = false
	fx.set_base_time_scale(1.0)
	_ended = false
	player.revive(mini(Hearts.hp_of(int(c["corazones"])), player.get_health().max_hp), float(c["invulnerable"]))
	player.add_child(LevelUpFx.new())
	camera.shake(2.0, 0.25)
	_sfx("levelup", 0.8)
	toast.show_text(tr("REVIVED"), HUD_GOLD)
	_refresh_hud()
	_save()


## Volver a la aldea después de morir: se pierde lo juntado en la bajada y una parte del oro de la bajada; despertás en
## tu casa.
func _die_home() -> void:
	var lost: Dictionary = Incursion.lose()
	run_hp = 0
	death.close()
	_save()
	await toast.darken(0.6)
	Clock.after_dungeon(maxi(1, Progress.floor_number))
	_woke_after_death = lost
	go_to("casa")


## La escena al despertar en tu casa: Doña Inés te reta (historia.md: "te reta cuando volvés herido") y cuenta que
## Julián te trajo; después, lo que se perdió.
func _wake_after_death(lost: Dictionary) -> void:
	await get_tree().create_timer(0.6).timeout
	var tail: String = "DEATH_INES_%d" % (1 + Progress.day % 3)
	var n: int = int(lost.get("materiales", 0)) + int(lost.get("objetos", 0))
	var summary: String = tr("DEATH_LOST") % [int(lost.get("oro", 0)), n]
	_sfx("talk")
	dialog.open(tr("NPC_NEIGHBOR"), "vecina", tr("DEATH_INES_0"), [{"text": tr("WAKE_NEXT"), "action": func() -> void:
		_sfx("talk")
		dialog.open(tr("NPC_NEIGHBOR"), "vecina", tr(tail), [{"text": tr("DEATH_INES_OK"), "action": func() -> void:
			toast.show_text(summary, Color(1.0, 0.7, 0.6))}])}])


func _on_retry() -> void:
	if Progress.floor_number > 0:
		go_to("aldea")
	else:
		restart()


# --- Incursión: enemigos, botín, bolsa ---

## La sala de un lugar del piso (en los pisos de una sala, "*": el piso entero).
func _room_of(pos: Vector2) -> String:
	if room is DungeonFloor:
		return str((room as DungeonFloor).plan.room_at(pos).get("id", ""))
	return "*"


## La sala donde hay una pelea ahora ("" si no hay enemigos vivos donde está el jugador).
func _current_fight() -> String:
	if room is DungeonFloor:
		var df: DungeonFloor = room
		return df.current if df.alive_in(df.current) > 0 else ""
	return "*" if _alive_enemies > 0 else ""


## Dónde guarda la incursión lo de este piso (el id del piso de salas o el lugar del piso de una sala).
func _incursion_floor() -> String:
	return (room as DungeonFloor).floor_id if room is DungeonFloor else room_id


## Un enemigo del plano. En una incursión: si ya lo venciste (y su sala ya se limpió alguna vez) no vuelve, y la tabla
## de sorteo del piso elige cuál sale en ese lugar. El élite vencido no vuelve nunca.
func _plan_spawn(letter: String, pos: Vector2) -> void:
	var key: String = Incursion.enemy_key(pos)
	var df: DungeonFloor = room as DungeonFloor if room is DungeonFloor else null
	if df and letter in ["W", "I", "w", "t", "j", "k"] and df.elite_beaten(pos):
		return
	# La baba coronada aparece hasta que le sacás la corona.
	if letter == "c" and Progress.cosmetics.has("corona_baba"):
		return
	if Progress.floor_number > 0 and Incursion.active():
		if Incursion.is_dead(_incursion_floor(), key) and (df == null or df.cleared_at(pos)):
			return
		if df:
			letter = Incursion.pick(_incursion_floor(), key, letter, df.enemy_table(pos))
	var e: Enemy = _spawn(letter, pos)
	e.set_meta(&"incursion_key", key)


## Lo que trae un cofre común además del oro: va a la bolsa.
func _on_loot(loot: Dictionary) -> void:
	var got: Array[String] = []
	if bool(loot.get("pocion", false)) and Progress.potions < int(Progress.econ()["pociones_max"]):
		Progress.potions += 1
		player.potions = Progress.potions
		got.append(tr("ITEM_POTION"))
	if bool(loot.get("pergamino", false)) and Progress.scrolls < int(Progress.econ()["pergamino"]["max"]):
		Progress.scrolls += 1
		got.append(tr("ITEM_SCROLL"))
	var nb: int = Progress.add_bombs(int(loot.get("bombas", 0)))
	if nb > 0:
		_sync_bombs()
		got.append(tr("ITEM_BOMBS") % nb)
	var mat: String = str(loot.get("material", ""))
	if mat != "":
		Progress.add_run_mat(mat)
		got.append(tr(str(Progress.prog()["materiales"][mat]["nombre"])).capitalize())
	if not got.is_empty():
		toast.show_text("+ " + ", ".join(got), HUD_GOLD)
	_refresh_hud()


## Un pergamino que salta como las monedas (botín raro de los enemigos).
func _drop_scroll(pos: Vector2) -> void:
	var c := Coin.new()
	c.icon = SCROLL_TEX
	c.player = player
	room.add_child(c)
	c.global_position = pos
	c.launch(Vector2.from_angle(randf() * TAU))
	c.collected.connect(func(_v: int) -> void:
		if Progress.scrolls < int(Progress.econ()["pergamino"]["max"]):
			Progress.scrolls += 1
			toast.show_text("+ " + tr("ITEM_SCROLL"), HUD_GOLD)
		_sfx("coin", 0.7))


# --- Altar de bendiciones ---

## Se eligió una bendición: dura la incursión. El altar se apaga hasta la próxima bajada.
func _on_blessing(id: String) -> void:
	if not room is DungeonFloor:
		return
	Blessings.add(id)
	Blessings.use_altar((room as DungeonFloor).floor_id)
	if is_instance_valid(_altar):
		_altar.spend()
	player.refresh_stats()
	var fx_node := LevelUpFx.new()
	fx_node.modulate = Blessings.color(id).lightened(0.2)
	player.add_child(fx_node)
	_sfx("levelup", 1.1)
	toast.show_text(tr("BLESSED") % tr(str(Blessings.def(id)["nombre"])), Blessings.color(id).lightened(0.3))
	_refresh_hud()
	_save()


# --- Cofre de guardado ---

func open_storage() -> void:
	_sfx("shop")
	# R3.12b: el cofre de verdad se abre mientras se mira adentro.
	_show_chest_open(true)
	storage.open()


func _show_chest_open(open: bool) -> void:
	if room is Interior:
		(room as Interior).set_chest_open(open)
	elif room is Village:
		var chest: StorageChest = room.get_node_or_null("StorageChest")
		if chest:
			chest.set_open(open)


# --- Pergamino de regreso ---

## Por qué no se puede usar el pergamino acá ("" si se puede).
## Por qué no se puede tomar una poción desde la Bolsa ("" si se puede).
func potion_block_reason() -> String:
	if not is_instance_valid(player) or player.state == Player.State.DEAD or player.potions <= 0:
		return tr("POTION_WAIT")
	if player.get_health().is_full():
		return tr("POTION_FULL")
	if not player.potion_cooldown().ready():
		return tr("POTION_WAIT")
	return ""


## La poción tomada desde la Bolsa: cierra el menú y la toma, así se ven la cura y el número.
func drink_potion() -> void:
	inventory.close()
	if is_instance_valid(player):
		player.try_potion()


func scroll_block_reason() -> String:
	if Progress.scrolls <= 0:
		return tr("SCROLL_NONE")
	if Progress.floor_number <= 0 or not Incursion.active() or not is_instance_valid(player):
		return tr("SCROLL_ONLY_DUNGEON")
	if _boss_fight():
		return tr("SCROLL_BOSS")
	if player.state != Player.State.FREE:
		return tr("SCROLL_BUSY")
	return ""


## Pelea con un jefe o un élite en la sala actual.
func _boss_fight() -> bool:
	for e: Node in get_tree().get_nodes_in_group(&"enemies"):
		if (e is SkeletonBoss or e is QueenSlime or e is BigWorm) and is_instance_valid(e) and not (e as Enemy).get_health().is_dead():
			if not room is DungeonFloor or (room as DungeonFloor).enemies_in((room as DungeonFloor).current).has(e):
				return true
	return false


## Leer el pergamino: el jugador se queda quieto y el anillo de runas se dibuja en el piso. Un golpe lo corta (no se
## gasta); si termina, se abre el portal y te lleva a la aldea.
func use_scroll() -> void:
	inventory.close()
	var why: String = scroll_block_reason()
	if why != "":
		toast.show_text(why, Color(1.0, 0.7, 0.6))
		_sfx("talk", 0.8)
		return
	_channeling = true
	player.start_channel()
	var p := ReturnPortal.new()
	p.name = "ReturnPortal"
	p.channel(float(Progress.econ()["pergamino"]["canalizar"]))
	# Un pelo detrás del jugador: en el orden por profundidad, el jugador queda delante de la grieta.
	p.position = player.global_position + Vector2(0, -2)
	room.add_child(p)
	return_portal = p
	_sfx("scroll_read")
	var broken: Array = [false]
	var on_break: Callable = func() -> void: broken[0] = true
	player.channel_broken.connect(on_break, CONNECT_ONE_SHOT)
	await get_tree().create_timer(float(Progress.econ()["pergamino"]["canalizar"]), false).timeout
	if not _channeling or not is_instance_valid(p) or not is_instance_valid(player):
		return
	if broken[0] or player.state != Player.State.CHANNEL:
		_cancel_scroll()
		toast.show_text(tr("SCROLL_BROKEN"), Color(1.0, 0.7, 0.6))
		return
	if player.channel_broken.is_connected(on_break):
		player.channel_broken.disconnect(on_break)
	_channeling = false
	Progress.scrolls -= 1
	_sfx("portal_open")
	camera.shake(1.5, 0.3)
	await p.open()
	if not is_instance_valid(player):
		return
	# El jugador entra a la luz.
	var vis: CharacterVisual = player.get_visual()
	var t := create_tween().set_parallel(true)
	t.tween_property(vis, "modulate", Color(2.0, 2.4, 2.6, 0.0), 0.35)
	t.tween_property(vis, "scale", Vector2(0.6, 1.3), 0.35)
	await t.finished
	_through_portal(p.position + Vector2(0, 2))


func _cancel_scroll() -> void:
	_channeling = false
	player.stop_channel()
	if is_instance_valid(return_portal):
		return_portal.fizzle()
	return_portal = null


## Cruzar el portal del pergamino a la aldea: lo que llevás queda a salvo, el portal queda abierto en la plaza y la
## incursión sigue (se continúa desde ese mismo lugar al volver a cruzarlo).
func _through_portal(at: Vector2) -> void:
	Progress.portal = {"lugar": room_id, "pos": [at.x, at.y], "vida": player.get_health().hp}
	var got: int = Incursion.bank_bag()
	run_hp = 0
	Clock.after_dungeon(maxi(1, Progress.floor_number))
	_arrive_at_plaza = true
	await toast.darken(0.25)
	go_to("aldea")
	if got > 0:
		toast.show_text(tr("BANKED") % got, HUD_GOLD)
	_save()


## Volver a cruzar el portal desde la plaza: al mismo lugar de la mazmorra, en la misma incursión. Se cierra.
func _enter_return_portal() -> void:
	if Progress.portal.is_empty():
		return
	var pos: Array = Progress.portal.get("pos", [0, 0])
	_arrive_at = Vector2(float(pos[0]), float(pos[1]))
	run_hp = maxi(int(Progress.portal.get("vida", 0)), player.get_health().hp)
	var place: String = str(Progress.portal["lugar"])
	Progress.portal = {}
	_sfx("portal_open", 0.9)
	await toast.darken(0.25)
	go_to(place)
	_save()


## En la plaza: el cofre de guardado junto a la fuente y, si hay uno abierto, el portal del pergamino.
func _village_things(v: Village) -> void:
	var chest := StorageChest.new()
	chest.position = v.plaza_spawn() + PLAZA_CHEST
	v.add_child(chest)
	v.add_night_light(chest, "cofre")
	chest.used.connect(open_storage)
	if not Progress.portal.is_empty():
		var p := ReturnPortal.new()
		p.name = "ReturnPortal"
		p.make_usable()
		p.position = v.plaza_spawn() + PLAZA_PORTAL
		v.add_child(p)
		p.used.connect(_enter_return_portal)
		return_portal = p


## Suma experiencia y festeja si sube de nivel.
func gain_xp(n: int) -> void:
	var points_before: int = Progress.points
	var ups: int = Progress.add_xp(n)
	if ups > 0:
		# R3.9b: el "+N" del retrato aparece cuando llega el punto volando; se guarda ya (cerrar no lo pierde).
		hud.points_lag += maxi(0, Progress.points - points_before)
		_save()
	_refresh_hud()
	if ups > 0:
		_celebrate_level()


## Subir de nivel: destello, luz dorada, chispas, sonido, cartel y vida llena.
## R3.6a: mientras pasa el remate de un jefe (`combat.json` → `feel.remate`, `key`: segundos) los avisos esperan
## y al jugador no le pega nadie (los refuerzos que quedan pegaban en plena celebración: ojos nuevos R3).
func _hold_messages(key: String) -> void:
	var secs: float = float(CombatData.player()["feel"]["remate"].get(key, 3.0))
	_quiet_until = maxi(_quiet_until, Time.get_ticks_msec() + int(secs * 1000.0))
	if is_instance_valid(player):
		player.get_health().make_invulnerable(secs)


func quiet() -> bool:
	return Time.get_ticks_msec() < _quiet_until


func _celebrate_level() -> void:
	# R3.6a: durante el remate de un jefe (su última frase, los carteles) el festejo espera a que termine. El remate
	# se conecta antes que _on_enemy_defeated, así que ya marcó el silencio cuando llega la experiencia.
	while quiet():
		await get_tree().create_timer(0.2, true, false, true).timeout
		if not is_instance_valid(player):
			return
	player.get_health().setup(player.get_health().max_hp)
	level_up.emit(Progress.level)
	# R3.9b: varios niveles juntos (o uno mientras dura el festejo) son un solo festejo.
	if is_instance_valid(level_fx) and level_fx.get_parent() == player:
		level_fx.bump(Progress.level)
		return
	var settings: Node = get_node_or_null("/root/Settings")
	var reduce: bool = settings != null and settings.get("reduce_effects") == true
	_sfx(str(RewardScene.data()["nivel"]["sonido"]))
	level_fx = LevelUpFx.new()
	level_fx.level = Progress.level
	level_fx.hud = hud
	level_fx.reduce_flashes = reduce
	player.add_child(level_fx)
	if not reduce:
		player.get_visual().flash(0.18)


func _refresh_hud() -> void:
	hud.set_xp(Progress.level, float(Progress.xp) / Progress.xp_to_next())
	hud.set_points(Progress.points)
	hud.portrait.refresh_look()
	hud.set_hero_name(Progress.hero_name())
	inventory.update_badge()
	hud.set_gold(Progress.banked, Progress.run_gold)
	hud.set_blessings(Blessings.active())
	if room is DungeonFloor:
		var fid: String = (room as DungeonFloor).floor_id
		hud.set_keys(DungeonState.keys(fid), DungeonState.has_big_key(fid), (room as DungeonFloor).has_big_key_chest())
	else:
		hud.set_keys(-1, false)
	hud.set_place(tr(str(_room_cfg["nombre"])) if _room_cfg.has("nombre") else tr("VILLAGE") if Progress.floor_number == 0 else tr("TRAINING") if Progress.floor_number < 0 else tr("FLOOR_N") % Progress.floor_number)


## R3.9a: abre la pantalla de personaje (el retrato del HUD, C, Select, el aviso de puntos o un pedido viejo de
## "equipo"/"puntos" al menú). Sin vista: en Atributos si hay puntos, si no en Equipo.
func open_character(view: String = "") -> void:
	if character == null or dialog.is_open():
		return
	if character.is_open():
		if view != "":
			character.show_view(view, true)
		return
	if get_tree().paused and not inventory.is_open():
		return
	if inventory.is_open():
		inventory.close()
	character.open(view)


## Menú → Volver al título: guarda y vuelve a la pantalla de inicio (Continuar retoma desde acá).
func back_to_title() -> void:
	_save()
	get_tree().paused = false
	Engine.time_scale = 1.0
	get_tree().change_scene_to_file.call_deferred(BOOT_SCENE)


# --- Para StoryDirector ---

func spawn_enemy(letter: String, pos: Vector2) -> Enemy:
	return _spawn(letter, pos)


func npc_data(id: String) -> Dictionary:
	return _npcs.get(id, {})


func sfx(id: String, pitch: float = 1.0) -> void:
	_sfx(id, pitch)


func save() -> void:
	_save()


func _save() -> void:
	if Progress.floor_number > 0 and Incursion.active() and is_instance_valid(player) and not player.get_health().is_dead():
		Incursion.set_place(room_id, player.get_health().hp)
		Incursion.set_fight(_incursion_floor(), _current_fight())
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
