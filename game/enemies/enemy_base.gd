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
## R3.1: el piso de la mazmorra donde aparece (Main lo pone antes de agregarlo); escala sus números según la curva
## de data/dificultad.json (Difficulty). 0: sin escalar (la sala de pruebas, la aldea).
var floor_level: int = 0
var knock: Vector2 = Vector2.ZERO
## Cuánto espera antes de desvanecerse al morir (la baba deja el charco un rato).
var fade_delay: float = 0.1
## Bajo tierra (el gusano de roca, M5.2): no se le puede pegar ni apuntar.
var burrowed: bool = false
## R3.0: la sala del enemigo (DungeonFloor la pone al anotarlo; sin área, no hay límite). Nunca sale de ese
## rectángulo, y al salir el jugador de la sala vuelve a home_pos con la vida que tenía (return_home).
var home_rect: Rect2 = Rect2()
var home_pos: Vector2 = Vector2.ZERO
## Si se traba contra algo queriendo moverse, pide un camino nuevo (los jefes que embisten contra columnas, no).
var can_detour: bool = true
## (desde, hasta) -> PackedVector2Array: el camino por la sala (DungeonFloor.path_between). Sin él, un paso al costado.
var path_finder: Callable
var _stuck_t: float = 0.0
var _detour: PackedVector2Array = PackedVector2Array()
var _detour_t: float = 0.0
var _health := Health.new()
var _dead: bool = false
var _feel: Dictionary


func _ready() -> void:
	add_to_group(&"enemies")
	cfg = CombatData.enemy(enemy_id)
	if floor_level > 0:
		cfg = Difficulty.scaled(cfg, enemy_id, floor_level)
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
		_follow_detour(delta)
	var wanted: Vector2 = velocity
	velocity += knock
	knock = knock.move_toward(Vector2.ZERO, KNOCK_FRICTION * delta)
	var before: Vector2 = global_position
	move_and_slide()
	_confine()
	if not _dead:
		_watch_stuck(delta, before, wanted)


## R3.0: el rectángulo de la sala por donde puede andar (sin paredes; DungeonFloor.inner_rect).
func _confine() -> void:
	if not home_rect.has_area() or home_rect.has_point(global_position):
		return
	var p: Vector2 = global_position.clamp(home_rect.position, home_rect.end)
	if not is_equal_approx(p.x, global_position.x):
		velocity.x = 0.0
		knock.x = 0.0
	if not is_equal_approx(p.y, global_position.y):
		velocity.y = 0.0
		knock.y = 0.0
	global_position = p


## R3.0: quiere moverse y casi no avanza durante un rato: busca otro camino hacia donde iba.
func _watch_stuck(delta: float, before: Vector2, wanted: Vector2) -> void:
	if not can_detour or burrowed or wanted.length() < 12.0:
		_stuck_t = maxf(0.0, _stuck_t - delta)
		return
	var moved: float = global_position.distance_to(before)
	if moved < wanted.length() * delta * 0.25:
		_stuck_t += delta
	else:
		_stuck_t = maxf(0.0, _stuck_t - delta * 0.5)
	var cfg_room: Dictionary = room_cfg()
	if _stuck_t < float(cfg_room.get("trabado", 0.6)) or not _detour.is_empty():
		return
	_stuck_t = 0.0
	var p: Player = target()
	var goal: Vector2 = p.global_position if p else global_position + wanted.normalized() * 64.0
	var path := PackedVector2Array()
	if path_finder.is_valid():
		path = path_finder.call(global_position, goal)
	if path.is_empty():
		# Sin mapa de la sala: un paso al costado (para el lado que no mira a la pared).
		var side: Vector2 = wanted.normalized().orthogonal() * (1.0 if randf() < 0.5 else -1.0)
		path = PackedVector2Array([global_position + side * 24.0])
	_detour = path
	_detour_t = float(cfg_room.get("desvio", 1.6))


## Mientras sigue un desvío, la velocidad que eligió el enemigo apunta al próximo punto del camino.
func _follow_detour(delta: float) -> void:
	if _detour.is_empty():
		return
	_detour_t -= delta
	while not _detour.is_empty() and global_position.distance_to(_detour[0]) < 6.0:
		_detour.remove_at(0)
	if _detour.is_empty() or _detour_t <= 0.0:
		_detour = PackedVector2Array()
		return
	var speed: float = velocity.length()
	if speed > 5.0:
		velocity = (_detour[0] - global_position).normalized() * speed


static func room_cfg() -> Dictionary:
	return CombatData.player().get("sala", {})


## R3.0: el jugador salió de la sala: vuelve a su lugar, deja de perseguir y conserva la vida.
func return_home() -> void:
	if _dead or not home_rect.has_area():
		return
	global_position = home_pos
	velocity = Vector2.ZERO
	knock = Vector2.ZERO
	_detour = PackedVector2Array()
	_stuck_t = 0.0
	reset_physics_interpolation()
	_on_return_home()


## Cada tipo vuelve a su estado de reposo. Por defecto, el primer estado de su enum y sin el tinte del aviso.
func _on_return_home() -> void:
	if "state" in self:
		set("state", 0)
	var v: Node = get_node_or_null("Visual")
	if v and v.has_method("set_tint"):
		v.call("set_tint", 0.0)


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
