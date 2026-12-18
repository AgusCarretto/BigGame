class_name Player
extends CharacterBody2D
## El protagonista. Todo número sale de data/combat.json.
## - Movimiento con aceleración y frenado; la animación de caminar va a la velocidad del desplazamiento.
## - Combo de espada (steps): cada paso tiene su animación, cuadros activos (donde pega), avance, pausa de impacto,
##   tono y empujón de cámara. El blanco se elige en un cono hacia donde mira y se mantiene durante el combo.
## - Esquive con invulnerabilidad y estela; poción.
## Teclado y botones táctiles llegan como acciones (attack, dodge, item); el joystick escribe move_input.

signal hp_changed(hp: int, max_hp: int)
## El equipo o el nivel cambiaron (la espada se ve distinta, la vida máxima cambia...).
signal stats_changed
signal potions_changed(count: int)
signal potion_used(healed: int)
## M5.2: cuántas bombas quedan, y dónde va a caer la que acaba de poner (Main la arma en la sala).
signal bombs_changed(count: int)
signal bomb_dropped(at: Vector2)
signal hurt(amount: int)
## Vida mínima que dejan los golpes (0 = sin piso). StoryDirector la usa en la pelea del murciélago de la plaza.
var hp_floor: int = 0
signal hit_landed(target: Node2D, damage: int, step: Dictionary, aim: Vector2)
## R2.4: un pie toca el piso (cuadros `step_frames` del caminar); `ground` es "piedra", "tierra", "pasto" o "madera".
signal footstep(ground: String)
## R2.4: un corte que no tocó nada (ni enemigo ni golpeable).
signal whiff(step: Dictionary)
## R3.8b: un corte que dio contra una pared maciza (chispa y sonido sólido; el muro falso suena hueco y suelta polvo).
signal wall_struck(at: Vector2, normal: Vector2)
signal swing(step: Dictionary, aim: Vector2)
## Cada toque de ataque (lo cuenta el muñeco de práctica).
signal attack_pressed
signal died
## Un golpe cortó la canalización del pergamino.
signal channel_broken
## La espada se prende o se apaga.
signal sword_lit(on: bool)
## R3.8b: terminó de empujar una piedra (soltó el botón, la piedra no se movió o un golpe lo cortó).
signal push_ended

enum State { FREE, ATTACK, DODGE, DEAD, FISH, CHANNEL, PUSH }

const WALL_LAYER: int = 1
const PLAYER_LAYER: int = 2
const ENEMY_LAYER: int = 4
const GHOSTS: int = 3
const KNOCK_FRICTION: float = 900.0
const CHEST: Vector2 = Vector2(0, -18)
const BUFFERED: Array[StringName] = [&"attack", &"action", &"dodge", &"item", &"bomb"]

## Dirección del joystick táctil (largo 0 a 1). El teclado se suma.
var move_input: Vector2 = Vector2.ZERO
## Lo que se puede usar ahora (lo elige Interaction): el botón de ataque lo usa en vez de pegar.
var interact_target: Interactable
var potions: int = 0
var bombs: int = 0
## Solo en la mazmorra y con la bolsa (Main): afuera el botón de bomba no está.
var bombs_enabled: bool = false
var state: State = State.FREE
## Hacia dónde mira (la última dirección en que caminó): la usa la pesca para saber si mira al agua.
var facing: Vector2 = Vector2.DOWN
var marker: TargetMarker

var _cfg: Dictionary
var _atk: Dictionary
var _health := Health.new()
var _dodge_cd := Cooldown.new()
var _potion_cd := Cooldown.new()
var _bomb_cd := Cooldown.new()
var _move_vel: Vector2 = Vector2.ZERO
## Segundos que le quedan a la espada en llamas (brasero de la mazmorra).
var fire_left: float = 0.0
var _flame: SwordFlame
var _chain_index: int = 0
var _chain_left: float = 0.0
var _queued_attack: bool = false
var _step: Dictionary = {}
var _windows_done: Array[bool] = []
var _aim: Vector2 = Vector2.DOWN
var _locked: Node2D
var _lunge_left: float = 0.0
var _lunge_speed: float = 0.0
var _dodge_dir: Vector2 = Vector2.ZERO
var _dodge_left: float = 0.0
var _ghost_every: float = 0.0
var _ghost_left: float = 0.0
var _knock: Vector2 = Vector2.ZERO
var _buffered: Dictionary = {} # acción -> hasta cuándo vale el toque (ms de reloj real)
var _last_swing_ms: int = -10000
const WEAPON_GLOW: Color = Color(1.0, 0.78, 0.3)
## Lo que suman el equipo y el nivel (Progress.player_stats()).
var stats: Dictionary = {}
## R3.7b: si el último tajo fue crítico (la Suerte; data/atributos.json → critico). Lo lee quien escucha hit_landed.
var last_crit: bool = false
## R3.8a: la fracción de daño que se acarrea al próximo tajo (deal_damage).
var _damage_carry: float = 0.0
var _weapon_light: PointLight2D

@onready var _visual: CharacterVisual = $Visual
## R3.12a: el cuerpo contra las paredes, del ancho del dibujo (_keep_off_walls).
@onready var _sides: CharacterBody2D = $Sides


func _ready() -> void:
	add_to_group(&"player")
	_cfg = CombatData.player()
	_atk = _cfg["attack"]
	collision_layer = PLAYER_LAYER
	collision_mask = WALL_LAYER | ENEMY_LAYER
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	_sides.collision_layer = 0
	_sides.collision_mask = WALL_LAYER
	_sides.motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	_build_look()
	_visual.anim_finished.connect(_on_anim_finished)
	stats = Progress.player_stats()
	_health.setup(max_hp_now())
	_health.changed.connect(func(hp: int, max_hp: int) -> void: hp_changed.emit(hp, max_hp))
	potions = int(_cfg["potion"]["count"])
	_weapon_look()
	_visual.play("combat_idle", Vector2.DOWN)
	marker = TargetMarker.new()
	marker.name = "TargetMarker"
	get_parent().add_child.call_deferred(marker)


func get_health() -> Health:
	return _health


## R3.7a: la vida máxima según los corazones que tenés (con las bendiciones).
func max_hp_now() -> int:
	return Hearts.hp_of(int(stats.get("corazones", Hearts.start())))


## Cura (redondeado a cuartos, nunca menos de uno). Devuelve lo que curó de verdad.
func heal(amount: int) -> int:
	return _health.heal(Hearts.round_amount(amount))


func get_visual() -> CharacterVisual:
	return _visual


func dodge_cooldown() -> Cooldown:
	return _dodge_cd


func potion_cooldown() -> Cooldown:
	return _potion_cd


func bomb_cooldown() -> Cooldown:
	return _bomb_cd


## El enemigo que recibiría el próximo golpe (o el del combo en curso).
func current_target() -> Node2D:
	return _locked if state == State.ATTACK else _pick_target()


## Prende la espada (brasero de la mazmorra) por esos segundos: con ella se prenden las antorchas.
func ignite(seconds: float) -> void:
	var was: bool = fire_left > 0.0
	fire_left = maxf(fire_left, seconds)
	if _flame == null:
		_flame = SwordFlame.new()
		_flame.name = "SwordFlame"
		add_child(_flame)
	_flame.position = CHEST
	_flame.lit = true
	if not was:
		sword_lit.emit(true)


func sword_on_fire() -> bool:
	return fire_left > 0.0


## Qué piso hay en un punto (lo pone Main según el lugar). Sin él, piedra.
var ground_at: Callable
var _last_walk_frame: int = -1


func _physics_process(delta: float) -> void:
	if fire_left > 0.0:
		fire_left -= delta
		if _flame:
			_flame.aim = _facing_vector() if state != State.ATTACK else _aim
			_flame.left = fire_left
		if fire_left <= 0.0:
			fire_left = 0.0
			if _flame:
				_flame.lit = false
			sword_lit.emit(false)
	_health.tick(delta)
	_dodge_cd.tick(delta)
	_potion_cd.tick(delta)
	_bomb_cd.tick(delta)
	_chain_left = maxf(0.0, _chain_left - delta)
	if (_chain_left <= 0.0 and state == State.FREE) or not is_instance_valid(_locked):
		_locked = null
	if state != State.DEAD and state != State.FISH and state != State.CHANNEL and state != State.PUSH:
		_read_actions()
	var input: Vector2 = _input_vector()
	var p: Dictionary = _cfg["player"]
	match state:
		State.FREE:
			var want: Vector2 = input * float(p["speed"]) * float(stats["velocidad"])
			var rate: float = float(p["accel"]) if input.length() > 0.05 else float(p["decel"])
			_move_vel = _move_vel.move_toward(want, rate * delta)
			velocity = _move_vel
			if _move_vel.length() > 6.0:
				var look: Vector2 = input if input.length() > 0.1 else _move_vel
				facing = _dir4(look)
				_visual.play("walk", look, _move_vel.length() / float(p["walk_anim_speed"]))
				_footsteps(p)
			else:
				_visual.play("combat_idle")
				_last_walk_frame = -1
		State.ATTACK:
			_move_vel = Vector2.ZERO
			velocity = Vector2.ZERO
			if _lunge_left > 0.0:
				_lunge_left -= delta
				velocity = _aim * _lunge_speed
			_check_active_frames()
		State.DODGE:
			_dodge_left -= delta
			velocity = _dodge_dir * float(_cfg["dodge"]["distance"]) / float(_cfg["dodge"]["duration"])
			_ghost_left -= delta
			if _ghost_left <= 0.0:
				_ghost_left = _ghost_every
				_spawn_ghost()
			if _dodge_left <= 0.0:
				_end_dodge()
		State.FISH, State.CHANNEL, State.PUSH:
			_move_vel = Vector2.ZERO
			velocity = Vector2.ZERO
		State.DEAD:
			_move_vel = Vector2.ZERO
			velocity = Vector2.ZERO
	velocity += _knock
	_knock = _knock.move_toward(Vector2.ZERO, KNOCK_FRICTION * delta)
	_keep_off_walls(delta)
	move_and_slide()
	_update_marker()


## R3.12a: contra las paredes choca el ancho del dibujo (`Sides`, 24 px), así el personaje nunca queda dibujado encima de
## una pared, una baranda o un mueble; contra los enemigos, el pie de siempre (`Feet`, 14 px), que es el del combate
## (a qué distancia se pegan, si te encierran). Primero camina el cuerpo ancho y el jugador va adonde ese llegó.
func _keep_off_walls(delta: float) -> void:
	if delta <= 0.0:
		return # la pausa del golpe (time_scale 0)
	_sides.position = Vector2.ZERO
	_sides.velocity = velocity
	_sides.move_and_slide()
	velocity = (_sides.global_position - global_position) / delta
	_sides.position = Vector2.ZERO


## Pescar: el jugador queda quieto mirando al agua; el botón lo usa el minijuego (Fishing).
func start_fishing(dir: Vector2) -> void:
	state = State.FISH
	facing = dir
	_move_vel = Vector2.ZERO
	_visual.play("combat_idle", dir)
	# Con la caña en la mano, la espada no se ve.
	_visual.set_hidden("weapon", true)


func stop_fishing() -> void:
	_visual.set_hidden("weapon", false)
	if state == State.FISH:
		state = State.FREE


## R3.8b: empujar una piedra (PushBlock): quieto, sin la espada, inclinado hacia `dir`. Lo mueve la piedra.
func start_push(dir: Vector2) -> void:
	if state != State.FREE:
		return
	state = State.PUSH
	facing = dir
	_move_vel = Vector2.ZERO
	_knock = Vector2.ZERO
	_visual.set_hidden("weapon", true)
	_visual.play("push" if _visual.has_anim("push") else "combat_idle", dir, 0.0)


## Con la piedra andando, la animación camina; trabada, queda en la pose de hacer fuerza.
func push_moving(on: bool) -> void:
	if state == State.PUSH:
		_visual.play("push" if _visual.has_anim("push") else "combat_idle", Vector2.ZERO, 1.0 if on else 0.0)


func stop_push() -> void:
	if state != State.PUSH:
		return
	state = State.FREE
	_visual.set_hidden("weapon", false)
	_visual.play("combat_idle")
	push_ended.emit()


func cast_swing() -> void:
	_visual.play("slash", facing, 1.0, false)


static func _dir4(v: Vector2) -> Vector2:
	if absf(v.x) > absf(v.y):
		return Vector2.RIGHT if v.x > 0.0 else Vector2.LEFT
	return Vector2.DOWN if v.y > 0.0 else Vector2.UP


func _input_vector() -> Vector2:
	return (move_input + Controls.keyboard_vector()).limit_length(1.0)


## Cada toque queda guardado un rato (attack.input_buffer, en reloj real): ninguno se pierde aunque caiga en la
## pausa de impacto, cuando el tiempo del juego está frenado.
func _input(event: InputEvent) -> void:
	for action: StringName in BUFFERED:
		if event.is_action_pressed(action, false, true):
			_buffered[action] = Time.get_ticks_msec() + int(float(_atk["input_buffer"]) * 1000.0)
			if action == &"attack" and state != State.DEAD:
				attack_pressed.emit()


func _take_buffered(action: StringName) -> bool:
	if Time.get_ticks_msec() < int(_buffered.get(action, 0)):
		_buffered[action] = 0
		return true
	return false


func _read_actions() -> void:
	if _take_buffered(&"dodge"):
		try_dodge()
	if _take_buffered(&"item"):
		try_potion()
	if _take_buffered(&"bomb"):
		try_bomb()
	# R3.2: la acción (hablar, entrar, abrir, levantar, pescar) va en su botón; el de ataque siempre pega.
	if _take_buffered(&"action") and is_instance_valid(interact_target) and state == State.FREE:
		interact_target.interact()
		return
	if _take_buffered(&"attack") or (Input.is_action_pressed(&"attack") and state == State.FREE):
		try_attack()


# --- Ataque ---

func try_attack() -> void:
	match state:
		State.ATTACK:
			_queued_attack = true
		State.FREE:
			_start_attack(_chain_index if _chain_left > 0.0 else 0)


func _steps() -> Array:
	return _atk["steps"]


func _start_attack(index: int) -> void:
	_chain_index = index
	_step = _steps()[index]
	_queued_attack = false
	_windows_done.clear()
	for w: Array in _step["active"]:
		_windows_done.append(false)
	# Mantiene el blanco durante el combo mientras siga vivo y cerca; si no, elige uno nuevo.
	if not (index > 0 and _valid_lock()):
		_locked = _pick_target()
	_aim = (_locked.global_position - global_position).normalized() if _locked else _facing_vector()
	if _aim == Vector2.ZERO:
		_aim = _facing_vector()
	var lunge: float = float(_step["lunge"])
	if _locked:
		lunge = clampf(global_position.distance_to(_locked.global_position) - float(_atk["range"]) * 0.6, 0.0, lunge)
	_lunge_left = float(_atk["lunge_time"])
	_lunge_speed = lunge / maxf(0.001, _lunge_left)
	_move_vel = Vector2.ZERO
	state = State.ATTACK
	_visual.play(str(_step["anim"]), _aim, attack_anim_speed(), false)


## R3.7b: la Agilidad acelera la animación del tajo (y con ella las ventanas de golpe y el corte del combo).
func attack_anim_speed() -> float:
	return float(_atk["anim_speed"]) * float(stats.get("ataque", 1.0))


## El daño del tajo en curso (o del primero, si no hay): el del paso, más el del arma, por la Fuerza; ×1,5 si es
## crítico.
func strike_damage(crit: bool) -> int:
	return strike_damage_for(_step if not _step.is_empty() else _steps()[0], crit)


## El daño de un paso del combo con las stats de ahora, redondeado (para mostrar).
func strike_damage_for(step: Dictionary, crit: bool) -> int:
	return roundi(strike_damage_raw(step, crit))


## R3.8a: el daño exacto de un paso, con la fracción de la Fuerza (lo usa también tools/simular_dificultad.gd).
func strike_damage_raw(step: Dictionary, crit: bool) -> float:
	var damage: float = (int(step["damage"]) + int(stats["dano"])) * float(stats["fuerza"])
	return damage * float(Attributes.crit()["multiplicador"]) if crit else damage


## R3.8a: el daño que pega de verdad este tajo. La fracción de la Fuerza se acarrea al siguiente (con un punto, el
## primer tajo hace 10,3: antes se redondeaba a 10 y el punto no se notaba nunca); en promedio pega exacto.
func deal_damage(crit: bool) -> int:
	var total: float = strike_damage_raw(_step if not _step.is_empty() else _steps()[0], crit) + _damage_carry
	var dealt: int = floori(total + 0.0001)
	_damage_carry = total - dealt
	return dealt


## Tira el crítico de este tajo (una vez por ventana de golpe: si pega a varios, es crítico para todos).
func roll_crit() -> bool:
	last_crit = randf() < float(stats.get("critico", 0.0))
	return last_crit


func _valid_lock() -> bool:
	return _locked != null and is_instance_valid(_locked) and not _locked.get_health().is_dead() \
		and global_position.distance_to(_locked.global_position) <= float(_atk["keep_target_radius"])


func _pick_target() -> Node2D:
	var input: Vector2 = _input_vector()
	var look: Vector2 = input.normalized() if input.length() > 0.2 else _facing_vector()
	return Targeting.pick(global_position, look, _enemies(), float(_atk["aim_radius"]), float(_atk["cone_deg"]))


## El golpe cae en el primer cuadro de cada ventana activa del paso (una vez por ventana). En cada ventana se
## vuelve a apuntar al blanco del combo y, si quedó un poco lejos, se da un paso corto hacia él. Pasadas las
## ventanas, desde el cuadro `cancel` un toque guardado arranca el paso siguiente sin esperar la recuperación.
func _check_active_frames() -> void:
	var windows: Array = _step.get("active", [])
	for i in windows.size():
		if not _windows_done[i] and _visual.frame >= int(windows[i][0]):
			_windows_done[i] = true
			_track_target(i > 0)
			var frames: float = float(windows[i][1]) - float(windows[i][0]) + 1.0
			_last_swing_ms = Time.get_ticks_msec()
			swing.emit(_step, _aim)
			_spawn_trail(frames / (CharacterVisual.FPS.get(str(_step["anim"]), 14.0) * attack_anim_speed()))
			_strike()
	if _queued_attack and not _windows_done.has(false) and _visual.frame >= int(_step["cancel"]):
		_start_attack((_chain_index + 1) % _steps().size())


func _track_target(nudge: bool) -> void:
	if not _valid_lock():
		return
	var to: Vector2 = _locked.global_position - global_position
	if to.length() > 1.0:
		_aim = to.normalized()
	if nudge:
		var gap: float = to.length() - float(_atk["range"]) * 0.6
		if gap > 0.0:
			_lunge_left = float(_atk["lunge_time"])
			_lunge_speed = minf(gap, float(_step["lunge"]) + 4.0) / _lunge_left


## Un paso por cada cuadro de apoyo del caminar (`player.step_frames`), una vez por cuadro.
func _footsteps(p: Dictionary) -> void:
	var f: int = _visual.frame
	if f == _last_walk_frame:
		return
	_last_walk_frame = f
	# Los números del JSON llegan como float: has(2) no encontraría 2.0.
	if p.get("step_frames", []).any(func(sf: Variant) -> bool: return int(sf) == f):
		footstep.emit(str(ground_at.call(global_position)) if ground_at.is_valid() else "piedra")


func _strike() -> void:
	var landed: bool = false
	roll_crit()
	var damage: int = deal_damage(last_crit)
	var half_arc: float = deg_to_rad(float(_atk["arc_deg"])) / 2.0
	var reach: float = float(_atk["range"])
	for e: Node2D in _enemies():
		var to: Vector2 = e.global_position - global_position
		if e.get_health().is_dead():
			continue
		# El blanco del combo tiene un margen extra de alcance: es a quien el jugador quiere pegarle.
		var locked: bool = e == _locked and to.length() <= reach * float(_atk["lock_reach"])
		if not locked:
			if to.length() > reach:
				continue
			if to.length() > 4.0 and absf(_aim.angle_to(to)) > half_arc:
				continue
		e.apply_hit(damage, global_position, float(_step["knockback"]))
		hit_landed.emit(e, damage, _step, _aim)
		landed = true
	# Lo que se golpea sin ser enemigo (palancas, cristales, barriles, muros falsos, braseros, antorchas): cada uno
	# dice dónde recibe el golpe y no cuenta dos golpes del mismo corte.
	for n: Node in get_tree().get_nodes_in_group(&"golpeables"):
		var at: Vector2 = n.call("hit_point_for", global_position)
		var to: Vector2 = at - global_position
		if to.length() > reach + 10.0:
			continue
		if to.length() > 6.0 and absf(_aim.angle_to(to)) > half_arc:
			continue
		n.call("sword_hit", self, _aim, sword_on_fire())
		landed = true
	if not landed and not _strike_wall(reach):
		whiff.emit(_step)


## R3.8b: si el corte llega a una pared (o a algo sólido de la sala), dónde. Un muro falso o una pared agrietada que la
## espada alcanza así recibe el golpe como golpeable (nunca suena macizo).
func _strike_wall(reach: float) -> bool:
	var from: Vector2 = global_position + Vector2(0, -6)
	var query := PhysicsRayQueryParameters2D.create(from, from + _aim * reach, Room.WALL_LAYER, [get_rid()])
	var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return false
	var owner_node: Node = (hit["collider"] as Node).get_parent()
	if owner_node != null and owner_node.is_in_group(&"golpeables"):
		owner_node.call("sword_hit", self, _aim, sword_on_fire())
		return true
	wall_struck.emit(hit["position"], hit["normal"])
	return true


func _on_anim_finished(anim: String) -> void:
	if state == State.ATTACK and anim == str(_step.get("anim", "")):
		var next: int = (_chain_index + 1) % _steps().size()
		if _queued_attack or Input.is_action_pressed(&"attack"):
			_start_attack(next)
		else:
			state = State.FREE
			_chain_index = next
			_chain_left = float(_atk["chain_window"])


func _spawn_trail(grow_time: float) -> void:
	var cfg: Dictionary = _cfg["feel"]["trail"]
	var t := SwordTrail.new()
	t.aim = _aim
	t.sweep_dir = float(_step["trail_dir"])
	t.arc_deg = float(_atk["arc_deg"])
	t.radius = float(cfg["radius"])
	t.width = float(cfg["width"])
	t.alpha = float(cfg["alpha"])
	t.color = Color(cfg["color"])
	# R3.1: cada tier de la espada tiene el color de su tajo.
	if str(stats.get("estela", "")) != "":
		t.color = Color(str(stats["estela"]))
		t.alpha = minf(1.0, t.alpha * 1.25)
	if sword_on_fire():
		t.color = Color(1.0, 0.55, 0.15)
		t.alpha = minf(1.0, t.alpha * 1.4)
	t.grow_time = grow_time
	t.fade_time = float(cfg["time"])
	t.position = CHEST
	add_child(t)


func _update_marker() -> void:
	if marker == null:
		return
	if state == State.DEAD:
		marker.set_target(null)
	elif state == State.ATTACK:
		marker.set_target(_locked)
	else:
		marker.set_target(_pick_target())


# --- Esquive y poción ---

## R3.7c: el dash existe recién cuando se aprende (Progress.skills, data/habilidades.json).
func can_dash() -> bool:
	return bool(stats.get("dash", false))


## Sin encadenar: la recarga arranca con el dash y hasta que termina no sale otro. La Agilidad la acorta.
func try_dodge() -> void:
	if not can_dash() or state == State.DEAD or state == State.DODGE or not _dodge_cd.ready():
		return
	var input: Vector2 = _input_vector()
	_dodge_dir = input.normalized() if input.length() > 0.1 else _facing_vector()
	var d: Dictionary = _cfg["dodge"]
	state = State.DODGE
	_queued_attack = false
	_dodge_left = float(d["duration"])
	_ghost_every = float(d["duration"]) / GHOSTS
	_ghost_left = 0.0
	_dodge_cd.start(dash_cooldown())
	_health.make_invulnerable(float(d["invuln"]))
	collision_mask = WALL_LAYER # se pasa a través de los enemigos, nunca de las paredes
	_visual.play_for("jump", _dodge_dir, float(d["duration"]))


func _end_dodge() -> void:
	state = State.FREE
	collision_mask = WALL_LAYER | ENEMY_LAYER
	# Sale del esquive con algo de impulso, así no frena en seco.
	_move_vel = _dodge_dir * float(_cfg["player"]["speed"]) * 0.6
	_visual.play("combat_idle")


## La recarga del dash: la de data/combat.json, menos lo que acorte la Agilidad.
func dash_cooldown() -> float:
	return float(_cfg["dodge"]["cooldown"]) * (1.0 - float(stats.get("recarga_dash", 0.0)))


## Corazones que cura una poción (R3.7a: tres, uno más con el Amuleto de Marta).
func potion_hearts() -> int:
	return int(_cfg["potion"]["corazones"]) + int(stats.get("pocion_corazones", 0))


## Devuelve false si no hizo nada: muerto, sin pociones, en recarga o con la vida llena.
func try_potion() -> bool:
	if state == State.DEAD or potions <= 0 or not _potion_cd.ready() or _health.is_full():
		return false
	# R3.1: el Amuleto de Marta (accesorio) hace que curen más.
	var healed: int = heal(Hearts.hp_of(potion_hearts()))
	potions -= 1
	_potion_cd.start(float(_cfg["potion"]["cooldown"]))
	potions_changed.emit(potions)
	potion_used.emit(healed)
	return true


## Vuelve a leer el equipo y el nivel (después de equipar, mejorar o repartir puntos). Conserva la vida que faltaba.
## Vuelve a armar el paper doll con el personaje de la partida (al terminar de crearlo).
## Pone una bomba delante de los pies (hacia donde mira). Devuelve false si no puede: sin bolsa o fuera de la mazmorra,
## sin bombas, en recarga, pescando o con demasiadas bombas encendidas.
func try_bomb() -> bool:
	var cfg: Dictionary = _cfg["bomb"]
	if not bombs_enabled or bombs <= 0 or not _bomb_cd.ready() or state in [State.DEAD, State.FISH, State.CHANNEL]:
		return false
	if get_tree().get_nodes_in_group(&"bombs").size() >= int(cfg["vivas"]):
		return false
	bombs -= 1
	_bomb_cd.start(float(cfg["cooldown"]))
	bombs_changed.emit(bombs)
	var dir: Vector2 = _facing_vector()
	var to: Vector2 = global_position + dir * float(cfg["adelante"])
	# Nunca adentro de una pared: si hay una en el medio, queda pegada a ella.
	var q := PhysicsRayQueryParameters2D.create(global_position, to + dir * 6.0, WALL_LAYER)
	var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		to = (hit["position"] as Vector2) - dir * 6.0
	bomb_dropped.emit(to)
	return true


func refresh_look() -> void:
	var anim: String = _visual.anim
	_build_look()
	_weapon_look()
	_visual.play(anim if anim != "" else "combat_idle")


func _build_look() -> void:
	_visual.build(Progress.hero_body())
	_visual.apply_look(Progress.hero_look())


func refresh_stats() -> void:
	var missing: int = _health.max_hp - _health.hp
	stats = Progress.player_stats()
	_health.setup(max_hp_now())
	_health.set_hp(maxi(Hearts.QUARTER, _health.max_hp - missing))
	_weapon_look()
	stats_changed.emit()


## La espada mejorada brilla más cuanto más nivel tiene; la ósea tiene su color aunque no esté mejorada.
func _weapon_look() -> void:
	var lv: int = int(stats.get("nivel_arma", 0))
	var tint: String = str(stats.get("tinte_arma", ""))
	var amount: float = 0.0 if lv == 0 and tint == "" else clampf(0.25 + 0.15 * lv, 0.0, 1.0)
	var color: Color = Color(tint) if tint != "" else WEAPON_GLOW
	_visual.set_glow("weapon", amount, color)
	# Una luz chica del color del arma: en la mazmorra se nota el resplandor alrededor.
	if _weapon_light == null:
		_weapon_light = PointLight2D.new()
		var grad := Gradient.new()
		grad.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
		var tex := GradientTexture2D.new()
		tex.gradient = grad
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5, 0.5)
		tex.fill_to = Vector2(1.0, 0.5)
		tex.width = 64
		tex.height = 64
		_weapon_light.texture = tex
		_weapon_light.position = Vector2(0, -18)
		add_child(_weapon_light)
	_weapon_light.color = color
	_weapon_light.energy = amount * 0.6
	_weapon_light.visible = amount > 0.0


## Golpe de un enemigo. Devuelve true si dolió. R3.7a: el golpe se cuenta en cuartos de corazón y la coraza resta
## cuartos enteros, pero siempre llega al menos uno (Hearts.damage).
func take_hit(damage: int, from: Vector2) -> bool:
	damage = Hearts.damage(damage, int(stats.get("defensa", 0)))
	# Piso de vida (la primera pelea, guionada, no puede matar): el golpe llega hasta ahí y no más.
	if hp_floor > 0:
		damage = mini(damage, _health.hp - hp_floor)
		if damage <= 0:
			return false
	if state == State.DEAD or not _health.apply_damage(damage, from):
		return false
	_health.make_invulnerable(float(_cfg["player"]["hurt_invuln"]))
	_knock = (global_position - from).normalized() * float(_cfg["player"]["hurt_knockback"])
	# R2.2: el jugador no se pone blanco al recibir (quedaba una silueta que no se reconocía): se tiñe de rojo un
	# instante. El destello blanco queda para lo que el jugador golpea.
	stop_push()
	_hurt_tint()
	Haptics.vibrate(int(_cfg["feel"].get("hurt_vibration_ms", 60)))
	hurt.emit(damage)
	if _health.is_dead():
		_die()
	elif state == State.CHANNEL:
		state = State.FREE
		channel_broken.emit()
	return true


func _hurt_tint() -> void:
	if not _visual.flash_enabled:
		return
	var t := create_tween().set_ignore_time_scale()
	t.tween_method(func(v: float) -> void: _visual.set_tint(v), 0.65, 0.0, float(_cfg["feel"].get("hurt_tint_time", 0.28)))


## Un empujón (el escudo del Capitán): sale despedido con `push` y recibe `damage` (si no es invulnerable).
func shove(push: Vector2, damage: int, from: Vector2) -> void:
	if state == State.DEAD:
		return
	stop_push()
	if damage > 0:
		take_hit(damage, from)
	_knock = push


## Leer el pergamino de regreso: quieto, con los brazos en alto, hasta que termine o lo corten de un golpe.
func start_channel() -> void:
	if state == State.DEAD:
		return
	state = State.CHANNEL
	_visual.play("spellcast" if _visual.has_anim("spellcast") else "combat_idle", Vector2.DOWN)


func stop_channel() -> void:
	if state == State.CHANNEL:
		state = State.FREE


## Revivir en el lugar (pantalla de muerte): con `hp` de vida y unos segundos de invulnerabilidad, titilando.
func revive(hp: int, invuln: float) -> void:
	_health.revive(hp)
	_health.make_invulnerable(invuln)
	state = State.FREE
	collision_layer = PLAYER_LAYER
	_knock = Vector2.ZERO
	_visual.play("combat_idle", Vector2.DOWN)
	_visual.flash(0.3)
	var blink := create_tween().set_loops(int(invuln / 0.16))
	blink.tween_property(_visual, "modulate:a", 0.35, 0.08)
	blink.tween_property(_visual, "modulate:a", 1.0, 0.08)


func _die() -> void:
	state = State.DEAD
	collision_layer = 0
	_visual.play("hurt", Vector2.DOWN, 1.0, false)
	died.emit()


## Formas para ver las áreas de golpe (HitboxDebug): alcance, cono de puntería, el tajo recién dado y el margen
## extra sobre el blanco del combo.
func debug_shapes() -> Array:
	var shapes: Array = []
	var reach: float = float(_atk["range"])
	shapes.append([global_position, reach, Color(1, 1, 1, 0.35)])
	var input: Vector2 = _input_vector()
	var look: Vector2 = input.normalized() if input.length() > 0.2 else _facing_vector()
	var cone: float = deg_to_rad(float(_atk["cone_deg"])) / 2.0
	shapes.append(["sector", global_position, float(_atk["aim_radius"]), look.angle() - cone, look.angle() + cone, Color(1.0, 0.9, 0.4, 0.25)])
	if Time.get_ticks_msec() - _last_swing_ms < 160:
		var arc: float = deg_to_rad(float(_atk["arc_deg"])) / 2.0
		shapes.append(["sector", global_position, reach, _aim.angle() - arc, _aim.angle() + arc, Color(1.0, 0.25, 0.25, 0.8)])
	if _valid_lock():
		shapes.append([global_position, reach * float(_atk["lock_reach"]), Color(1.0, 0.55, 0.2, 0.5)])
	return shapes


func _facing_vector() -> Vector2:
	return [Vector2.UP, Vector2.LEFT, Vector2.DOWN, Vector2.RIGHT][_visual.facing]


func _enemies() -> Array[Node2D]:
	var out: Array[Node2D] = []
	for n: Node in get_tree().get_nodes_in_group(&"enemies"):
		if n is Node2D and not (n is Enemy and (n as Enemy).burrowed):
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
