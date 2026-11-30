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
const ENEMY_IDS: Dictionary = {"E": "skeleton", "M": "bat", "B": "slime", "J": "boss"}
const DEATH_SLOWMO: float = 0.35
const DEATH_PANEL_DELAY: float = 1.1 # segundos reales
const HUD_GOLD: Color = Color(1.0, 0.85, 0.35)
## Lo que trae el cofre del jefe la primera vez.
const BOSS_PRIZE: String = "espada_osea"
## Si no hay personaje guardado, abrir la creación al empezar. Apagado en los tests headless (como el guardado
## de Save); los tests de la creación lo prenden.
static var ask_for_hero: bool = DisplayServer.get_name() != "headless"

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
## Qué se puede usar ahora (NPC, puerta, salida) y el cuadro de diálogo de los NPCs.
var interaction: Interaction
var dialog: DialogBox
var _npcs: Dictionary = {}
## La casa por la que se entró (letra del plano de la aldea): al salir, el jugador queda frente a su puerta.
var _door_back: String = ""
var _traveling: bool = false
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
	dialog = DialogBox.new()
	dialog.name = "DialogBox"
	add_child(dialog)
	creation = CreationPanel.new()
	creation.name = "CreationPanel"
	add_child(creation)
	creation.done.connect(_on_hero_created)
	go_to("aldea")
	if ask_for_hero:
		# Al final del cuadro, después de armar la aldea (restart también va al final del cuadro y despausa).
		_ask_hero.call_deferred()


func _ask_hero() -> void:
	if not Progress.has_hero():
		creation.open()


func _on_hero_created() -> void:
	player.refresh_look()
	_refresh_hud()
	toast.show_text((tr("WELCOME_BOY") if Progress.hero_body() == "chico" else tr("WELCOME_GIRL")) % Progress.hero_name(), HUD_GOLD)
	_sfx("levelup")
	_save()


## Hablar con un NPC: su saludo en el cuadro de diálogo, con su retrato, y lo que ofrece (más "Chau").
func talk(id: String) -> void:
	var npc: Dictionary = _npcs.get(id, {})
	if npc.is_empty():
		return
	var options: Array = []
	match id:
		"tendera":
			options.append({"text": tr("OPT_SHOP"), "action": func() -> void:
				_sfx("shop")
				shop.open()})
		"herrero":
			options.append({"text": tr("OPT_SMITH"), "action": _open_smith})
		"anciano":
			options.append({"text": tr("OPT_ELDER"), "action": _open_elder})
	options.append({"text": tr("BYE"), "action": Callable()})
	# Los aldeanos no venden nada: dicen una de sus frases.
	var lines: Array = npc.get("frases", [])
	var hello: String = tr(npc["saludo"]) if npc.has("saludo") else tr(str(lines[randi() % lines.size()]))
	if hello.contains("%s"):
		hello = hello % Progress.display_name()
	_sfx("talk")
	dialog.open(tr(npc["nombre"]), str(npc["personaje"]), hello, options)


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
		v.enter_requested.connect(func(place: String, letter: String) -> void:
			_door_back = letter
			travel(place))
	else:
		var r: Room = ROOM_SCENE.instantiate()
		r.layout_path = _room_cfg["plano"]
		r.recipe_path = _room_cfg["receta"]
		r.seed_override = int(_room_cfg.get("semilla", -1))
		room = r
	add_child(room)
	player = PLAYER_SCENE.instantiate()
	room.add_child(player)
	player.global_position = room.player_spawn()
	if room is Village and _door_back != "":
		# Saliendo de una casa: frente a su puerta.
		player.global_position = (room as Village).door_front(_door_back)
		player.get_visual().facing = CharacterVisual.DOWN
		_door_back = ""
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
	if Progress.floor_number > 0:
		_build_exits()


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


func _spawn(letter: String, pos: Vector2) -> Enemy:
	var e: Enemy = SkeletonBoss.new() if letter == "J" else ENEMY_SCENES[letter].instantiate()
	room.add_child(e)
	e.global_position = pos
	e.reset_physics_interpolation()
	if e is SkeletonBoss:
		_boss_setup(e)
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
	go_to("piso%d" % to_floor)
	_save()


func _return_home() -> void:
	var got: int = Progress.bank_run()
	Progress.portal_floor = maxi(Progress.portal_floor, Progress.floor_number)
	run_hp = 0
	_sfx("portal")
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
	player.get_health().setup(player.get_health().max_hp)
	get_tree().paused = false
	toast.reveal()
	_sfx("potion")
	toast.show_text(tr("RESTED"))
	_save()


## El anciano: compra los materiales guardados y paga los hitos cumplidos. Se rearma después de cada venta.
func _open_elder() -> void:
	var p: Dictionary = Progress.prog()
	var lines: Array = [tr("ELDER_TEXT")]
	var options: Array = []
	for id: String in p["materiales"]:
		var n: int = Progress.mat_count(id)
		var name: String = tr(p["materiales"][id]["nombre"])
		if n > 0:
			options.append({"text": tr("ELDER_SELL") % [n, name, n * Progress.mat_price(id)], "action": func() -> void:
				Progress.sell_mat(id)
				_after_trade()})
	var pending: Array = Progress.pending_milestones()
	if not pending.is_empty():
		var total: int = 0
		for m: Dictionary in pending:
			total += int(m["premio"])
			lines.append(tr("ELDER_MS") % [milestone_name(m), int(m["premio"])])
		options.append({"text": tr("ELDER_CLAIM") % total, "action": func() -> void:
			Progress.claim_milestones()
			_after_trade()})
	choice.open(tr("ELDER_TITLE"), lines, options)


static func milestone_name(m: Dictionary) -> String:
	var s: String = TranslationServer.translate(m["nombre"])
	return s % int(m["piso"]) if m.has("piso") and s.contains("%d") else s


## El herrero: mejora lo que tenés puesto (+1, +2...) con oro y materiales. Dice qué falta si no alcanza.
func _open_smith() -> void:
	var options: Array = []
	for slot: String in ["arma", "armadura"]:
		var it: Dictionary = Progress.equipped_item(slot)
		if it.is_empty():
			continue
		var cost: Dictionary = Progress.upgrade_cost(slot)
		if cost.is_empty():
			options.append({"text": tr("SMITH_MAX") % InventoryPanel.item_title(it), "action": func() -> void: pass, "disabled": true})
			continue
		var missing: Dictionary = Progress.upgrade_missing(slot)
		options.append({
			"text": tr("SMITH_UPGRADE") % [InventoryPanel.item_title(it), int(it["nivel"]) + 1, _cost_text(cost)],
			"action": func() -> void:
				if Progress.upgrade(slot):
					player.refresh_stats()
					_sfx("anvil")
					toast.show_text(tr("UPGRADED") % InventoryPanel.item_title(Progress.equipped_item(slot)), HUD_GOLD)
					_refresh_hud()
					_save()
					_open_smith(),
			"disabled": not missing.is_empty(),
			"note": "" if missing.is_empty() else tr("SMITH_MISSING") % _cost_text(missing),
		})
	choice.open(tr("SMITH_TITLE"), [tr("SMITH_TEXT")], options)


## "30 de oro, 3 huesos, 2 alas"
func _cost_text(cost: Dictionary) -> String:
	var parts: Array[String] = []
	if int(cost.get("oro", 0)) > 0:
		parts.append(tr("GOLD_N") % int(cost["oro"]))
	var mats: Dictionary = cost.get("materiales", {})
	for id: String in mats:
		parts.append("%d %s" % [int(mats[id]), tr(Progress.prog()["materiales"][id]["nombre"])])
	return ", ".join(parts)


func _after_trade() -> void:
	_sfx("buy")
	_refresh_hud()
	_save()
	_open_elder()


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
