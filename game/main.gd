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
var camera: GameCamera
var _alive_enemies: int = 0
var _ended: bool = false

@onready var hud: Hud = $Hud
@onready var controls: TouchControls = $TouchControls
@onready var panel: EndPanel = $EndPanel
@onready var vignette: Vignette = $Vignette


func _ready() -> void:
	panel.retry_pressed.connect(restart)
	_build()


func restart() -> void:
	panel.hide_panel()
	if room:
		room.queue_free()
		remove_child(room)
	for n: Node in [fx, camera]:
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
		sk.reset_physics_interpolation()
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
