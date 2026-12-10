class_name Enemy
extends CharacterBody2D
## Base de los enemigos: vida, retroceso, destello al recibir y muerte (destello, fundido y partículas).
## Cada tipo implementa _think(delta) y lee sus números de data/enemies.json con enemy_id.

signal damaged(amount: int)
signal defeated

const WALL_LAYER: int = 1
const PLAYER_LAYER: int = 2
const ENEMY_LAYER: int = 4
const KNOCK_FRICTION: float = 600.0
const FADE_TIME: float = 0.4

@export var enemy_id: String = ""
@export var death_color: Color = Color(0.85, 0.85, 0.8)

var cfg: Dictionary
var knock: Vector2 = Vector2.ZERO
## Cuánto espera antes de desvanecerse al morir (la baba deja el charco un rato).
var fade_delay: float = 0.1
## Bajo tierra (el gusano de roca, M5.2): no se le puede pegar ni apuntar.
var burrowed: bool = false
var _health := Health.new()
var _dead: bool = false
var _feel: Dictionary


func _ready() -> void:
	add_to_group(&"enemies")
	cfg = CombatData.enemy(enemy_id)
	_feel = CombatData.player()["feel"]
	_health.setup(int(cfg["max_hp"]))
	collision_layer = ENEMY_LAYER
	collision_mask = WALL_LAYER | PLAYER_LAYER | ENEMY_LAYER
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING


func get_health() -> Health:
	return _health


func is_dead() -> bool:
	return _dead


func apply_hit(damage: int, from: Vector2, knockback: float) -> void:
	if _dead or burrowed or not _health.apply_damage(damage, from):
		return
	var away: Vector2 = global_position - from
	knock = (away.normalized() if away.length() > 0.5 else Vector2.DOWN) * knockback * (1.0 - float(cfg["knockback_resist"]))
	_flash(float(_feel["flash_time"]))
	damaged.emit(damage)
	if _health.is_dead():
		_die()


func _physics_process(delta: float) -> void:
	_health.tick(delta)
	if _dead:
		velocity = Vector2.ZERO
	else:
		_think(delta)
	velocity += knock
	knock = knock.move_toward(Vector2.ZERO, KNOCK_FRICTION * delta)
	move_and_slide()


## Lo implementa cada enemigo: decide velocity y animación.
func _think(_delta: float) -> void:
	pass


func _flash(_seconds: float) -> void:
	pass


func target() -> Player:
	var p: Node = get_tree().get_first_node_in_group(&"player")
	if p is Player and p.state != Player.State.DEAD:
		return p
	return null


func _die() -> void:
	_dead = true
	remove_from_group(&"enemies")
	collision_layer = 0
	collision_mask = WALL_LAYER
	defeated.emit()
	_on_death()
	var burst := CPUParticles2D.new()
	burst.one_shot = true
	burst.emitting = true
	burst.amount = 14
	burst.lifetime = 0.5
	burst.explosiveness = 1.0
	burst.spread = 180.0
	burst.direction = Vector2.UP
	burst.initial_velocity_min = 40.0
	burst.initial_velocity_max = 90.0
	burst.gravity = Vector2(0, 220)
	burst.scale_amount_min = 1.0
	burst.scale_amount_max = 2.0
	burst.color = death_color
	burst.position = Vector2(0, -16)
	add_child(burst)
	var t := create_tween()
	t.tween_interval(fade_delay)
	t.tween_property(self, "modulate:a", 0.0, FADE_TIME)
	t.tween_callback(queue_free)


## Para que cada tipo cambie su animación al morir.
func _on_death() -> void:
	pass


## Formas para ver las áreas de golpe (HitboxDebug): [centro, radio, color]. El cuerpo, más lo que agregue cada tipo.
func debug_shapes() -> Array:
	var shapes: Array = []
	var feet: CollisionShape2D = get_node_or_null("Feet")
	if feet and feet.shape is CircleShape2D:
		shapes.append([global_position + feet.position, (feet.shape as CircleShape2D).radius, Color(0.4, 0.8, 1.0)])
	return shapes
