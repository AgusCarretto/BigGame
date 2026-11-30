class_name Main
extends Node2D
## v0.1: salas de combate (data/rooms/salas.json). Arma la sala, el jugador, los enemigos de las letras del plano,
## la cámara, el HUD y los controles; conecta la sensación de golpe y los sonidos; reinicia al morir o al limpiar.
## La sala de pruebas tiene enemigos que reaparecen y un muñeco que cuenta toques y aciertos.

signal death_shown
signal room_cleared

const ROOM_SCENE: PackedScene = preload("res://game/room/room.tscn")
const PLAYER_SCENE: PackedScene = preload("res://game/player/player.tscn")
const ROOMS_PATH: String = "res://data/rooms/salas.json"
## Qué aparece en cada letra del plano.
const ENEMY_SCENES: Dictionary = {
	"E": preload("res://game/enemies/skeleton.tscn"),
	"M": preload("res://game/enemies/bat.tscn"),
	"B": preload("res://game/enemies/slime.tscn"),
	"D": preload("res://game/enemies/dummy.tscn"),
}
const DEATH_SLOWMO: float = 0.35
const DEATH_PANEL_DELAY: float = 1.1 # segundos reales
const CLEAR_PANEL_DELAY: float = 0.9

var room: Room
var room_id: String = ""
var player: Player
var fx: HitFx
var camera: GameCamera
var hitboxes: HitboxDebug
var _rooms: Array = []
var _room_cfg: Dictionary
var _alive_enemies: int = 0
var _ended: bool = false

@onready var hud: Hud = $Hud
@onready var controls: TouchControls = $TouchControls
@onready var panel: EndPanel = $EndPanel
@onready var vignette: Vignette = $Vignette
@onready var menu: DebugMenu = $DebugMenu


func _ready() -> void:
	Progress.new_game()
	var save: Node = get_node_or_null("/root/Save")
	if save:
		save.call("register_section", Progress.SAVE_SECTION, Progress.to_dict, Progress.from_dict)
	_rooms = JSON.parse_string(FileAccess.get_file_as_string(ROOMS_PATH))["salas"]
	panel.retry_pressed.connect(restart)
	panel.next_pressed.connect(func() -> void: go_to("pruebas"))
	menu.room_requested.connect(go_to)
	menu.reset_dummy_requested.connect(func() -> void:
		for d: Node in get_tree().get_nodes_in_group(&"enemies"):
			if d is Dummy:
				d.reset_counts())
	go_to(_rooms[0]["id"])


## Arma la sala con ese id desde cero.
func go_to(id: String) -> void:
	for r: Dictionary in _rooms:
		if r["id"] == id:
			_room_cfg = r
			room_id = id
			Progress.floor_number = int(r.get("piso", 0))
	restart()


func restart() -> void:
	panel.hide_panel()
	get_tree().paused = false
	for n: Node in [room, fx, camera, hitboxes]:
		if n:
			n.queue_free()
			remove_child(n)
	_build()


func panel_visible() -> bool:
	return panel.is_shown()


func _build() -> void:
	_ended = false
	Engine.time_scale = 1.0
	room = ROOM_SCENE.instantiate()
	room.layout_path = _room_cfg["plano"]
	room.recipe_path = _room_cfg["receta"]
	room.seed_override = int(_room_cfg.get("semilla", -1))
	add_child(room)
	player = PLAYER_SCENE.instantiate()
	room.add_child(player)
	player.global_position = room.player_spawn()
	player.reset_physics_interpolation()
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


func _spawn(letter: String, pos: Vector2) -> Enemy:
	var e: Enemy = ENEMY_SCENES[letter].instantiate()
	room.add_child(e)
	e.global_position = pos
	e.reset_physics_interpolation()
	if not e is Dummy:
		_alive_enemies += 1
		e.defeated.connect(_on_enemy_defeated.bind(letter, pos, room))
	return e


func _on_enemy_defeated(letter: String, pos: Vector2, in_room: Room) -> void:
	_sfx("bones")
	if not bool(_room_cfg.get("reaparecen", false)):
		_drop_gold(letter, pos)
	if bool(_room_cfg.get("reaparecen", false)):
		await get_tree().create_timer(float(_room_cfg.get("reaparecer_en", 3.0)), false).timeout
		if is_instance_valid(in_room) and in_room == room:
			_alive_enemies -= 1
			_spawn(letter, pos)
		return
	_alive_enemies -= 1
	if _alive_enemies <= 0 and not _ended:
		_ended = true
		room_cleared.emit()
		await get_tree().create_timer(CLEAR_PANEL_DELAY, true, false, true).timeout
		if is_instance_valid(panel):
			panel.show_clear(room_id != "pruebas")


func _on_player_died() -> void:
	if _ended:
		return
	_ended = true
	fx.set_base_time_scale(DEATH_SLOWMO)
	await get_tree().create_timer(DEATH_PANEL_DELAY, true, false, true).timeout
	if not is_instance_valid(panel) or player == null or player.state != Player.State.DEAD:
		return
	fx.set_base_time_scale(1.0)
	panel.show_death()
	death_shown.emit()


## Monedas por el oro que suelta un enemigo (más en pisos profundos).
func _drop_gold(letter: String, pos: Vector2) -> void:
	var ids: Dictionary = {"E": "skeleton", "M": "bat", "B": "slime"}
	if not ids.has(letter):
		return
	var total: int = Progress.gold_for(CombatData.enemy(ids[letter]), maxi(1, Progress.floor_number))
	for v: int in Coin.split(total, int(Progress.econ()["monedas_max_por_enemigo"])):
		var c := Coin.new()
		c.value = v
		c.player = player
		room.add_child(c)
		c.global_position = pos
		c.launch(Vector2.from_angle(randf() * TAU))
		c.collected.connect(_on_coin)


func _on_coin(value: int) -> void:
	Progress.run_gold += value
	_refresh_hud()
	_sfx("coin")


func _refresh_hud() -> void:
	hud.set_gold(Progress.banked, Progress.run_gold)
	hud.set_place(tr("VILLAGE") if Progress.floor_number == 0 else tr("TRAINING") if Progress.floor_number < 0 else tr("FLOOR_N") % Progress.floor_number)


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


func _sfx(id: String, pitch: float = 1.0) -> void:
	var audio: Node = get_node_or_null("/root/Audio")
	if audio:
		audio.call("play_sfx", id, pitch)
