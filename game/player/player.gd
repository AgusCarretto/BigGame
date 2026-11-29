class_name Player
extends CharacterBody2D
## El protagonista: moverse, cadena de espadazos con apuntado automático, esquive con invulnerabilidad y poción.
## Teclado y botones táctiles llegan como acciones (attack, dodge, item); el joystick escribe move_input.

signal hp_changed(hp: int, max_hp: int)
signal potions_changed(count: int)
signal potion_used(healed: int)
signal hurt(amount: int)
signal hit_landed(target: Node2D, damage: int)
signal died

enum State { FREE, ATTACK, DODGE, DEAD }

const WALL_LAYER: int = 1
const PLAYER_LAYER: int = 2
const ENEMY_LAYER: int = 4
const CHAIN: Array[String] = ["slash", "backslash", "halfslash"]
## Momento del golpe dentro de la animación de ataque (fracción de sus cuadros).
const HIT_AT: float = 0.45
const GHOSTS: int = 3
const KNOCK_FRICTION: float = 900.0

## Dirección del joystick táctil (largo 0 a 1). El teclado se suma.
var move_input: Vector2 = Vector2.ZERO
var potions: int = 0
var state: State = State.FREE

var _cfg: Dictionary
var _health := Health.new()
var _dodge_cd := Cooldown.new()
var _potion_cd := Cooldown.new()
var _chain_index: int = 0
var _chain_left: float = 0.0
var _queued_attack: bool = false
var _hit_done: bool = false
var _aim: Vector2 = Vector2.DOWN
var _dodge_dir: Vector2 = Vector2.ZERO
var _dodge_left: float = 0.0
var _ghost_every: float = 0.0
var _ghost_left: float = 0.0
var _knock: Vector2 = Vector2.ZERO

@onready var _visual: CharacterVisual = $Visual


func _ready() -> void:
	add_to_group(&"player")
	_cfg = CombatData.player()
	collision_layer = PLAYER_LAYER
	collision_mask = WALL_LAYER | ENEMY_LAYER
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	_visual.build("chico")
	_visual.anim_finished.connect(_on_anim_finished)
	_health.setup(int(_cfg["player"]["max_hp"]))
	_health.changed.connect(func(hp: int, max_hp: int) -> void: hp_changed.emit(hp, max_hp))
	potions = int(_cfg["potion"]["count"])
	_visual.play("combat_idle", Vector2.DOWN)


func get_health() -> Health:
	return _health


func get_visual() -> CharacterVisual:
	return _visual


func dodge_cooldown() -> Cooldown:
	return _dodge_cd


func potion_cooldown() -> Cooldown:
	return _potion_cd


func _physics_process(delta: float) -> void:
	_health.tick(delta)
	_dodge_cd.tick(delta)
	_potion_cd.tick(delta)
	_chain_left = maxf(0.0, _chain_left - delta)
	if state != State.DEAD:
		_read_actions()
	var input: Vector2 = (move_input + Controls.keyboard_vector()).limit_length(1.0)
	match state:
		State.FREE:
			velocity = input * float(_cfg["player"]["speed"])
			if input.length() > 0.1:
				_visual.play("walk", input)
			else:
				_visual.play("combat_idle")
		State.ATTACK:
			velocity = Vector2.ZERO
			if not _hit_done and _visual.frame >= int(_visual.frame_count() * HIT_AT):
				_hit_done = true
				_strike()
		State.DODGE:
			_dodge_left -= delta
			velocity = _dodge_dir * float(_cfg["dodge"]["distance"]) / float(_cfg["dodge"]["duration"])
			_ghost_left -= delta
			if _ghost_left <= 0.0:
				_ghost_left = _ghost_every
				_spawn_ghost()
			if _dodge_left <= 0.0:
				_end_dodge()
		State.DEAD:
			velocity = Vector2.ZERO
	velocity += _knock
	_knock = _knock.move_toward(Vector2.ZERO, KNOCK_FRICTION * delta)
	move_and_slide()


func _read_actions() -> void:
	if Input.is_action_just_pressed(&"dodge"):
		try_dodge()
	if Input.is_action_just_pressed(&"item"):
		try_potion()
	if Input.is_action_just_pressed(&"attack") or (Input.is_action_pressed(&"attack") and state == State.FREE):
		try_attack()


func try_attack() -> void:
	match state:
		State.ATTACK:
			_queued_attack = true
		State.FREE:
			_start_attack(_chain_index if _chain_left > 0.0 else 0)


func _start_attack(index: int) -> void:
	_chain_index = index
	_queued_attack = false
	_hit_done = false
	var target: Node2D = Targeting.nearest(global_position, _enemies(), float(_cfg["attack"]["aim_radius"]))
	_aim = (target.global_position - global_position).normalized() if target else _facing_vector()
	if _aim == Vector2.ZERO:
		_aim = _facing_vector()
	state = State.ATTACK
	_visual.play(CHAIN[index], _aim, float(_cfg["attack"]["anim_speed"]), false)


func _strike() -> void:
	var a: Dictionary = _cfg["attack"]
	var damage: int = int(a["damage"][mini(_chain_index, a["damage"].size() - 1)])
	var half_arc: float = deg_to_rad(float(a["arc_deg"])) / 2.0
	for e: Node2D in _enemies():
		var to: Vector2 = e.global_position - global_position
		if to.length() > float(a["range"]) or e.get_health().is_dead():
			continue
		if to.length() > 4.0 and absf(_aim.angle_to(to)) > half_arc:
			continue
		e.apply_hit(damage, global_position, float(a["knockback"]))
		hit_landed.emit(e, damage)


func _on_anim_finished(anim: String) -> void:
	if state == State.ATTACK and anim in CHAIN:
		var next: int = (_chain_index + 1) % CHAIN.size()
		if _queued_attack or Input.is_action_pressed(&"attack"):
			_start_attack(next)
		else:
			state = State.FREE
			_chain_index = next
			_chain_left = float(_cfg["attack"]["chain_window"])


func try_dodge() -> void:
	if state == State.DEAD or state == State.DODGE or not _dodge_cd.ready():
		return
	var input: Vector2 = (move_input + Controls.keyboard_vector()).limit_length(1.0)
	_dodge_dir = input.normalized() if input.length() > 0.1 else _facing_vector()
	var d: Dictionary = _cfg["dodge"]
	state = State.DODGE
	_queued_attack = false
	_dodge_left = float(d["duration"])
	_ghost_every = float(d["duration"]) / GHOSTS
	_ghost_left = 0.0
	_dodge_cd.start(float(d["cooldown"]))
	_health.make_invulnerable(float(d["invuln"]))
	collision_mask = WALL_LAYER # se pasa a través de los enemigos, nunca de las paredes
	_visual.play_for("jump", _dodge_dir, float(d["duration"]))


func _end_dodge() -> void:
	state = State.FREE
	collision_mask = WALL_LAYER | ENEMY_LAYER
	_visual.play("combat_idle")


## Devuelve false si no hizo nada: muerto, sin pociones, en recarga o con la vida llena.
func try_potion() -> bool:
	if state == State.DEAD or potions <= 0 or not _potion_cd.ready() or _health.is_full():
		return false
	var healed: int = _health.heal(int(_cfg["potion"]["heal"]))
	potions -= 1
	_potion_cd.start(float(_cfg["potion"]["cooldown"]))
	potions_changed.emit(potions)
	potion_used.emit(healed)
	return true


## Golpe de un enemigo. Devuelve true si dolió.
func take_hit(damage: int, from: Vector2) -> bool:
	if state == State.DEAD or not _health.apply_damage(damage, from):
		return false
	_health.make_invulnerable(float(_cfg["player"]["hurt_invuln"]))
	_knock = (global_position - from).normalized() * float(_cfg["player"]["hurt_knockback"])
	_visual.flash(float(_cfg["feel"]["flash_time"]))
	hurt.emit(damage)
	if _health.is_dead():
		_die()
	return true


func _die() -> void:
	state = State.DEAD
	collision_layer = 0
	_visual.play("hurt", Vector2.DOWN, 1.0, false)
	died.emit()


func _facing_vector() -> Vector2:
	return [Vector2.UP, Vector2.LEFT, Vector2.DOWN, Vector2.RIGHT][_visual.facing]


func _enemies() -> Array[Node2D]:
	var out: Array[Node2D] = []
	for n: Node in get_tree().get_nodes_in_group(&"enemies"):
		if n is Node2D:
			out.append(n)
	return out


## Silueta que queda atrás durante el esquive y se desvanece.
func _spawn_ghost() -> void:
	var ghost := Node2D.new()
	ghost.global_position = global_position
	ghost.modulate = Color(0.6, 0.85, 1.0, 0.55)
	for s: Sprite2D in _visual.layers():
		if s.visible:
			var copy := Sprite2D.new()
			copy.texture = s.texture
			copy.hframes = s.hframes
			copy.vframes = s.vframes
			copy.frame = s.frame
			copy.position = s.position
			ghost.add_child(copy)
	get_parent().add_child(ghost)
	var t := ghost.create_tween()
	t.tween_property(ghost, "modulate:a", 0.0, 0.25)
	t.tween_callback(ghost.queue_free)
