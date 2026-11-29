class_name Main
extends Node2D
## v0.1: una sala de combate. Arma la sala, el jugador, los esqueletos de data, el HUD y los controles,
## conecta la sensación de golpe y los sonidos, y reinicia la sala al morir o al limpiarla.

signal death_shown
signal room_cleared

const ROOM_SCENE: PackedScene = preload("res://game/room/room.tscn")
const PLAYER_SCENE: PackedScene = preload("res://game/player/player.tscn")
const SKELETON_SCENE: PackedScene = preload("res://game/enemies/skeleton.tscn")
const DEATH_SLOWMO: float = 0.35
const DEATH_PANEL_DELAY: float = 1.1 # segundos reales
const CLEAR_PANEL_DELAY: float = 0.9

var room: Room
var player: Player
var fx: HitFx
var _alive_enemies: int = 0
var _ended: bool = false

@onready var hud: Hud = $Hud
@onready var controls: TouchControls = $TouchControls
@onready var panel: EndPanel = $EndPanel


func _ready() -> void:
	panel.retry_pressed.connect(restart)
	_build()


func restart() -> void:
	panel.hide_panel()
	if room:
		room.queue_free()
		remove_child(room)
	if fx:
		fx.queue_free()
		remove_child(fx)
	_build()


func panel_visible() -> bool:
	return panel.is_shown()


func _build() -> void:
	_ended = false
	Engine.time_scale = 1.0
	room = ROOM_SCENE.instantiate()
	add_child(room)
	player = PLAYER_SCENE.instantiate()
	room.add_child(player)
	player.global_position = room.player_spawn()
	var cam: Camera2D = player.get_node("Camera")
	var b: Rect2 = room.bounds()
	cam.limit_left = int(b.position.x)
	cam.limit_top = int(b.position.y)
	cam.limit_right = int(b.end.x)
	cam.limit_bottom = int(b.end.y)
	cam.reset_smoothing()
	fx = HitFx.new()
	add_child(fx)
	fx.camera = cam
	player.hit_landed.connect(func(target: Node2D, damage: int) -> void:
		fx.impact(target, damage)
		_sfx("hit"))
	player.hurt.connect(func(amount: int) -> void:
		fx.impact(player, amount, HitFx.PLAYER_DAMAGE)
		_sfx("hurt"))
	player.potion_used.connect(func(healed: int) -> void:
		fx.heal_number(player, healed)
		_sfx("potion"))
	player.died.connect(_on_player_died)
	hud.bind(player)
	controls.player = player
	var spawns: Array[Vector2] = room.enemy_spawns()
	var count: int = mini(int(CombatData.enemy("skeleton")["count_in_room"]), spawns.size())
	_alive_enemies = count
	for i in count:
		var sk: Skeleton = SKELETON_SCENE.instantiate()
		room.add_child(sk)
		sk.global_position = spawns[i]
		sk.defeated.connect(_on_enemy_defeated)


func _on_enemy_defeated() -> void:
	_sfx("bones")
	_alive_enemies -= 1
	if _alive_enemies <= 0 and not _ended:
		_ended = true
		room_cleared.emit()
		await get_tree().create_timer(CLEAR_PANEL_DELAY, true, false, true).timeout
		if is_instance_valid(panel):
			panel.show_clear()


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


func _sfx(id: String) -> void:
	var audio: Node = get_node_or_null("/root/Audio")
	if audio:
		audio.call("play_sfx", id)
