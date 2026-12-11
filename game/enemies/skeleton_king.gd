class_name SkeletonKing
extends CaptainSkeleton
## M5.4b, el jefe de la zona 1 (letra k): el Rey Esqueleto (docs/diseno/mazmorra-zona1.md §12, historia.md §11.10).
## Un Capitán enorme, con corona, capa y el escudo de hierro de los Diez. Tres fases; cada una suma una idea y empieza
## con una transición (pausa, luz, sonido y algo que se rompe en la sala). Mientras dura la transición no recibe daño y
## no ataca; el golpe que cruza el umbral de vida se corta en el umbral (nunca se saltea una fase).
## 1. Espada y escudo: se cubre de frente (la espada no raja el escudo; tras tres bloqueos empuja), tajo en abanico
##    (después baja la guardia) y embestida (contra una columna queda aturdido). Una bomba le tira el escudo 3 s.
## 2. Las tumbas (a `fase2_vida`): clava la espada, las losas de los costados se parten y de ahí salen esqueletos (de a
##    `tumbas_max`, cada `tumbas_cada` s). Suma el abanico de huesos: aviso de líneas rojas y cinco huesos que se
##    esquivan, se atraviesan esquivando o se parten con la espada.
## 3. Sin escudo (a `fase3_vida`): el escudo se parte. Más rápido; combo de tres cortes (cada uno con su abanico) y un
##    salto: el círculo rojo marca dónde cae, la sala tiembla y caen piedras del techo con su sombra de aviso.
## Números en data/enemies.json → rey. Main pone los efectos de cada señal (Main._king_setup).

## Se despertó (el jugador entró a la sala): "Nadie… pasa."
signal woke
## Empieza la transición a la fase `n` (2 o 3).
signal phase_changing(n: int)
## El momento fuerte de la transición: clava la espada (2) o se parte el escudo (3).
signal phase_event(n: int)
## Terminó la transición: ya pelea en la fase `n`.
signal phase_started(n: int)
## Tiró el abanico de huesos.
signal bones_thrown(from: Vector2)
## Cayó del salto (Main sacude la cámara; las piedras ya están en camino).
signal leaped(at: Vector2)

enum Special { NONE, BONES, COMBO, LEAP }

const KING_SHIELD: Texture2D = preload("res://assets/propio/escudo_rey.png")
const CROWN_TEX: Texture2D = preload("res://assets/propio/rey.png")
const CAPE: Color = Color(0.5, 0.1, 0.09)
const CAPE_DARK: Color = Color(0.3, 0.05, 0.05)
const CAPE_TRIM: Color = Color(0.86, 0.64, 0.24)
const BONE_WARN: Color = Color(1.0, 0.2, 0.15)

var phase: int = 1
var awake: bool = false
## Dónde puede caer el salto y las piedras (la sala; lo pone Main). Vacío: alrededor del jugador, sin límite.
var arena: Rect2 = Rect2()
## Dónde salen los esqueletos (las tumbas; lo pone Main).
var tombs: Array = []
var _intro: float = 0.0
var _trans: float = 0.0
var _trans_len: float = 1.0
var _next: int = 0
var _event_done: bool = false
var _sp: Special = Special.NONE
## 0 aviso, 1 golpe, 2 recuperación.
var _sp_step: int = 0
var _sp_t: float = 0.0
var _sp_len: float = 1.0
var _combo_i: int = 0
var _bone_dirs: Array[Vector2] = []
var _leap_from: Vector2
var _leap_to: Vector2
var _bones_cd: float = 2.0
var _leap_cd: float = 1.5
var _tomb_cd: float = 0.0
var _crown: Sprite2D
var _cape: Node2D


func _init() -> void:
	super()
	enemy_id = "rey"
	death_color = Color(1.0, 0.92, 0.7)
	# Queda de rodillas mientras dice su última frase; Main lo esconde cuando se desarma (_king_finale).
	fade_delay = 30.0
	_visual.scale = Vector2(SCALE, SCALE)
	(get_node("Feet").shape as CircleShape2D).radius = 13.0
	aura_color = Color(1.0, 0.62, 0.22)
	light_color = Color(1.0, 0.7, 0.4)
	shield_scale = 2.0
	mark_lift = 40.0
	_shield.texture = KING_SHIELD
	_cape = Node2D.new()
	_cape.name = "Cape"
	_cape.draw.connect(_draw_cape)
	add_child(_cape)
	move_child(_cape, _aura.get_index() + 1)
	_crown = Sprite2D.new()
	_crown.name = "Crown"
	_crown.texture = CROWN_TEX
	_crown.region_enabled = true
	_crown.region_rect = Rect2(112, 0, 16, 12)
	_crown.z_index = 1
	add_child(_crown)


func _ready() -> void:
	super()
	# El Rey no llama refuerzos a media vida como el Capitán: sus esqueletos salen de las tumbas (fase 2).
	_summoned = true
	summon_letters = ["e", "e"]
	# Hueso viejo, más claro que el Capitán y sin el rojo: bajo la luz del sello se lee dorado.
	_visual.modulate = Color(0.9, 0.86, 0.78)
	_place_crown()


## Si puede recibir daño (no en la presentación ni en las transiciones).
func vulnerable() -> bool:
	return awake and _intro <= 0.0 and _trans <= 0.0 and not is_dead()


func in_transition() -> bool:
	return _trans > 0.0


func special() -> Special:
	return _sp


## La espada no le raja el escudo (como al Caballero): se lo tiran las bombas y se parte en la fase 3.
func _block_cracks() -> int:
	return 0


func _speedup() -> float:
	return float(cfg.get("sin_escudo_rapidez", 1.25)) if phase >= 3 else 1.0


func bombed(at: Vector2) -> void:
	if not vulnerable():
		return
	_end_special()
	super(at)


func apply_hit(damage: int, from: Vector2, knockback: float) -> void:
	if not vulnerable():
		last_blocked = false
		return
	var gate: float = _gate()
	var floor_hp: int = 0
	if gate > 0.0:
		floor_hp = ceili(_health.max_hp * gate)
		var allowed: int = _health.hp - floor_hp
		if allowed <= 0:
			_begin_transition(phase + 1)
			return
		var mult: int = 2 if stunned > 0.0 else 1
		if damage * mult > allowed:
			damage = maxi(1, ceili(float(allowed) / mult))
	super(damage, from, knockback)
	if gate > 0.0 and not is_dead() and _health.hp <= floor_hp:
		_health.set_hp(floor_hp)
		_begin_transition(phase + 1)


## La vida donde termina la fase actual (fracción de la máxima; 0 en la última).
func _gate() -> float:
	match phase:
		1:
			return float(cfg["fase2_vida"])
		2:
			return float(cfg["fase3_vida"])
	return 0.0


func _begin_transition(n: int) -> void:
	if _trans > 0.0 or n > 3:
		return
	_end_special()
	_next = n
	_trans_len = float(cfg["transicion"])
	_trans = _trans_len
	_event_done = false
	stunned = 0.0
	guard_open = 0.0
	block_streak = 0
	velocity = Vector2.ZERO
	knock = Vector2.ZERO
	state = State.RECOVER
	_timer = 0.4
	_visual.set_tint(0.0)
	# De pie, de frente: levanta la espada despacio (se lee como "está por pasar algo", no como si cayera).
	_visual.play_for("slash", Vector2.DOWN, _trans_len * 0.55)
	phase_changing.emit(n)


func _think(delta: float) -> void:
	_place_crown()
	_cape.queue_redraw()
	if not awake:
		_wake_check()
		return
	if _intro > 0.0:
		_intro -= delta
		_t += delta
		_aura.queue_redraw()
		velocity = Vector2.ZERO
		if _intro <= 0.0:
			state = State.CHASE
			_visual.play("idle", Vector2.DOWN)
		return
	if _trans > 0.0:
		_transition(delta)
		return
	_bones_cd -= delta
	_leap_cd -= delta
	if phase == 2:
		_tomb_cd -= delta
		if _tomb_cd <= 0.0:
			_tomb_cd = float(cfg["tumbas_cada"])
			_raise_dead()
	if stunned > 0.0 and _sp != Special.NONE:
		_end_special()
	if _sp != Special.NONE:
		_t += delta
		_aura.queue_redraw()
		_telegraph.queue_redraw()
		_special(delta)
		_place_shield()
		return
	super(delta)


## Se despierta cuando el jugador entra a la sala (solo se procesa con el jugador en su sala).
func _wake_check() -> void:
	velocity = Vector2.ZERO
	_visual.play("idle", Vector2.DOWN)
	var p: Player = target()
	if p == null:
		return
	awake = true
	_intro = float(cfg.get("presentacion", 2.0))
	_aim = Vector2.DOWN
	woke.emit()


func _transition(delta: float) -> void:
	_t += delta
	_trans -= delta
	velocity = Vector2.ZERO
	_aura.queue_redraw()
	# Destellos cortos mientras dura (no un tinte fijo: la silueta se tiene que leer).
	_visual.set_tint(0.35 if fmod(_t, 0.5) < 0.08 else 0.0)
	if not _event_done and _trans <= _trans_len * 0.55:
		_event_done = true
		if _next == 3:
			_break_shield()
			stunned = 0.0
		else:
			_visual.play_for("slash", Vector2.DOWN, 0.4)
			slammed.emit(global_position, 90.0)
		phase_event.emit(_next)
	_place_shield()
	if _trans <= 0.0:
		_trans = 0.0
		phase = _next
		_visual.set_tint(0.0)
		_visual.play("idle", Vector2.DOWN)
		state = State.CHASE
		_tomb_cd = 0.2 if phase == 2 else 0.0
		_bones_cd = 1.5
		_leap_cd = 1.0
		phase_started.emit(phase)


## Fase 2: si quedan pocos esqueletos de las tumbas, salen dos más.
func _raise_dead() -> void:
	if tombs.is_empty():
		return
	var alive: int = 0
	for e: Node in get_tree().get_nodes_in_group(&"rey_esbirros"):
		if is_instance_valid(e) and not (e as Enemy).is_dead():
			alive += 1
	var want: int = int(cfg["tumbas_max"]) - alive
	if want <= 0:
		return
	var pick: Array = tombs.duplicate()
	pick.shuffle()
	var p: Player = target()
	if p:
		# Las tumbas más lejos del jugador primero: que no le salgan encima.
		pick.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_to(p.global_position) > b.distance_to(p.global_position))
	summon.emit(pick.slice(0, want))


func _choose(dist: float) -> int:
	if phase >= 3:
		if _leap_cd <= 0.0 and dist >= 60.0 and dist <= float(cfg["sight"]):
			_start_special(Special.LEAP)
			return -1
		if dist <= float(cfg["tajo_alcance"]) * 0.9:
			_start_special(Special.COMBO)
			return -1
	if phase == 2 and _bones_cd <= 0.0 and dist >= 80.0:
		_start_special(Special.BONES)
		return -1
	return super(dist)


func _start_special(kind: Special) -> void:
	_sp = kind
	_sp_step = 0
	_combo_i = 0
	velocity = Vector2.ZERO
	var p: Player = target()
	if p:
		_aim = (p.global_position - global_position).normalized()
	match kind:
		Special.BONES:
			_sp_len = float(cfg["huesos_aviso"])
			_bone_dirs.clear()
			var n: int = int(cfg["huesos_cantidad"])
			var spread: float = deg_to_rad(float(cfg["huesos_abanico"]))
			for i: int in n:
				_bone_dirs.append(_aim.rotated(-spread / 2.0 + spread * i / maxf(1.0, n - 1.0)))
		Special.COMBO:
			_sp_len = float((cfg["combo_avisos"] as Array)[0]) / _speedup()
		Special.LEAP:
			_sp_len = float(cfg["salto_aviso"])
			_leap_from = global_position
			_leap_to = _landing(p.global_position if p else global_position)
	_sp_t = _sp_len
	_visual.play("idle", _aim)


func _end_special() -> void:
	if _sp == Special.LEAP and _sp_step == 1:
		# Cortado en el aire (no debería pasar): baja donde está.
		collision_mask = WALL_LAYER | PLAYER_LAYER | ENEMY_LAYER
		_visual.position.y = 0.0
	_sp = Special.NONE
	_visual.set_tint(0.0)
	state = State.RECOVER
	_timer = 0.3
	_telegraph.queue_redraw()


func _special(delta: float) -> void:
	_sp_t -= delta
	var p: Player = target()
	match _sp_step:
		0:
			velocity = Vector2.ZERO
			_visual.set_tint(WINDUP_TINT * sp_progress())
			if _sp_t <= 0.0:
				_sp_step = 1
				_visual.set_tint(0.0)
				_strike(p)
		1:
			if _sp == Special.LEAP:
				_fly(delta)
			elif _sp == Special.COMBO:
				velocity = _aim * 110.0 * clampf(_sp_t / 0.15, 0.0, 1.0)
			else:
				velocity = Vector2.ZERO
			if _sp_t <= 0.0:
				_after_strike(p)
		2:
			velocity = Vector2.ZERO
			if _sp_t <= 0.0:
				_sp = Special.NONE
				state = State.CHASE
				_visual.play("idle", _aim)


## 0 al empezar el aviso del especial, 1 justo antes del golpe.
func sp_progress() -> float:
	return 1.0 - clampf(_sp_t / maxf(0.001, _sp_len), 0.0, 1.0) if _sp_step == 0 else 0.0


func _strike(p: Player) -> void:
	match _sp:
		Special.BONES:
			_sp_t = 0.4
			_visual.play_for("slash", _aim, 0.4)
			var from: Vector2 = global_position + Vector2(0, -30)
			for d: Vector2 in _bone_dirs:
				var b := BoneShot.new()
				b.dir = d
				b.speed = float(cfg["huesos_velocidad"])
				b.damage = int(cfg["huesos_dano"])
				b.reach = float(cfg["huesos_alcance"])
				get_parent().add_child(b)
				b.global_position = from + d * 18.0
			bones_thrown.emit(from)
		Special.COMBO:
			_sp_t = 0.22
			_visual.play_for("slash", _aim, 0.22)
			var to: Vector2 = (p.global_position - global_position) if p else Vector2.ZERO
			if p and to.length() <= float(cfg["tajo_alcance"]) and absf(_aim.angle_to(to)) <= deg_to_rad(SWEEP_ARC_DEG) / 2.0:
				p.take_hit(int(cfg["combo_dano"]), global_position)
		Special.LEAP:
			_sp_t = float(cfg["salto_tiempo"])
			_sp_len = _sp_t
			collision_mask = 0
			_visual.play("walk", (_leap_to - _leap_from).normalized() if _leap_to != _leap_from else Vector2.DOWN, 0.0)


func _after_strike(p: Player) -> void:
	match _sp:
		Special.BONES:
			_bones_cd = float(cfg["huesos_cada"])
			_recover(0.6)
		Special.COMBO:
			_combo_i += 1
			var avisos: Array = cfg["combo_avisos"]
			if _combo_i < avisos.size():
				# El corte que sigue: vuelve a apuntar y avisa de nuevo (más corto).
				_sp_step = 0
				_sp_len = float(avisos[_combo_i]) / _speedup()
				_sp_t = _sp_len
				if p:
					_aim = (p.global_position - global_position).normalized()
				_visual.play("idle", _aim)
			else:
				_recover(float(cfg["combo_recupera"]))
		Special.LEAP:
			_land(p)


func _recover(seconds: float) -> void:
	_sp_step = 2
	_sp_t = seconds
	_visual.play("idle", _aim)


## Dónde cae el salto: donde estaba el jugador, dentro de la sala y lejos de columnas y paredes (si no, más cerca del
## punto de partida, de a poco).
func _landing(want: Vector2) -> Vector2:
	var to: Vector2 = want
	if arena.has_area():
		to = to.clamp(arena.position + Vector2(24, 40), arena.end - Vector2(24, 24))
	var from: Vector2 = global_position
	for i: int in 12:
		var pt: Vector2 = to.lerp(from, i / 12.0)
		if _free_at(pt):
			return pt
	return from


func _free_at(pt: Vector2) -> bool:
	if not is_inside_tree():
		return true
	var q := PhysicsShapeQueryParameters2D.new()
	var c := CircleShape2D.new()
	c.radius = 16.0
	q.shape = c
	q.transform = Transform2D(0.0, pt + Vector2(0, -5))
	q.collision_mask = WALL_LAYER
	return get_world_2d().direct_space_state.intersect_shape(q, 1).is_empty()


func _fly(_delta: float) -> void:
	var k: float = 1.0 - clampf(_sp_t / maxf(0.001, _sp_len), 0.0, 1.0)
	velocity = Vector2.ZERO
	global_position = _leap_from.lerp(_leap_to, k)
	_visual.position.y = -roundf(sin(k * PI) * 56.0)


func _land(p: Player) -> void:
	global_position = _leap_to
	_visual.position.y = 0.0
	collision_mask = WALL_LAYER | PLAYER_LAYER | ENEMY_LAYER
	var r: float = float(cfg["salto_radio"])
	if p and p.global_position.distance_to(global_position) <= r:
		p.take_hit(int(cfg["salto_dano"]), global_position)
	slammed.emit(global_position, r)
	leaped.emit(global_position)
	_drop_rocks(p)
	_leap_cd = float(cfg["salto_cada"])
	_recover(float(cfg["salto_recupera"]))
	_visual.play_for("slash", Vector2.DOWN, 0.4)


## Piedras del techo: una donde está el jugador y las demás alrededor (dentro de la sala), con su sombra de aviso.
func _drop_rocks(p: Player) -> void:
	var center: Vector2 = p.global_position if p else global_position
	var n: int = int(cfg["rocas"])
	var far: float = float(cfg["rocas_lejos"])
	var spots: Array[Vector2] = [center]
	var tries: int = 0
	while spots.size() < n and tries < 60:
		tries += 1
		var pt: Vector2 = center + Vector2.from_angle(randf() * TAU) * randf_range(36.0, far)
		if arena.has_area() and not arena.grow(-28.0).has_point(pt):
			continue
		if spots.any(func(s: Vector2) -> bool: return s.distance_to(pt) < 34.0):
			continue
		spots.append(pt)
	for i: int in spots.size():
		var rock := FallingRock.new()
		# La del jugador cae última: le da tiempo a moverse.
		rock.time = float(cfg["rocas_aviso"]) + (0.25 if i == 0 else randf_range(0.0, 0.2))
		rock.radius = float(cfg["rocas_radio"])
		rock.damage = int(cfg["rocas_dano"])
		get_parent().add_child(rock)
		rock.global_position = spots[i]


func _draw_warning() -> void:
	if _sp == Special.NONE or _sp_step != 0:
		super()
		return
	var k: float = sp_progress()
	var edge := Color(WARN, 0.55 + 0.35 * k)
	var fill := Color(WARN, 0.12 + 0.22 * k)
	match _sp:
		Special.BONES:
			# Una línea por hueso, en el piso: de dónde sale a dónde llega (se llena hacia afuera).
			var reach: float = 150.0
			for d: Vector2 in _bone_dirs:
				var dd := Vector2(d.x, d.y * 0.6)
				_telegraph.draw_line((dd * 16.0).round(), (dd * reach).round(), Color(BONE_WARN, 0.3 + 0.3 * k), 3.0)
				_telegraph.draw_line((dd * 16.0).round(), (dd * (16.0 + (reach - 16.0) * k)).round(), edge, 1.0)
		Special.COMBO:
			var r: float = float(cfg["tajo_alcance"])
			var half: float = deg_to_rad(SWEEP_ARC_DEG) / 2.0
			_draw_fan(r, half, fill, edge)
			_draw_fan(r * k, half, Color(WARN, 0.25), Color(0, 0, 0, 0))
		Special.LEAP:
			var r: float = float(cfg["salto_radio"])
			_telegraph.draw_set_transform(_leap_to - global_position)
			_draw_ellipse(r, fill, edge)
			_draw_ellipse(r * k, Color(WARN, 0.25), Color(0, 0, 0, 0))
			_telegraph.draw_set_transform(Vector2.ZERO)


## La corona sobre la calavera (sigue la altura del salto).
func _place_crown() -> void:
	if not is_instance_valid(_crown):
		return
	_crown.visible = not is_dead()
	var f: int = CharacterVisual.dir_to_facing(_aim)
	var dx: float = 0.0
	match f:
		CharacterVisual.LEFT:
			dx = -2.0
		CharacterVisual.RIGHT:
			dx = 2.0
	_crown.position = Vector2(dx, -97.0 + _visual.position.y)
	_crown.scale = Vector2(1.5, 1.5)
	_crown.z_index = 1


## La capa roja con borde de oro, detrás del cuerpo (de espaldas, delante).
func _draw_cape() -> void:
	if is_dead():
		return
	var f: int = CharacterVisual.dir_to_facing(_aim)
	var lift: float = _visual.position.y
	var sway: float = roundf(sin(_t * 2.0) * 1.5)
	var top: float = -78.0 + lift
	var bottom: float = -10.0 + lift
	var w_top: float = 15.0
	var w_bot: float = 27.0 if f in [CharacterVisual.UP, CharacterVisual.DOWN] else 18.0
	var shift: float = 0.0
	match f:
		CharacterVisual.LEFT:
			shift = 8.0
		CharacterVisual.RIGHT:
			shift = -8.0
	_cape.z_index = 1 if f == CharacterVisual.UP else -1
	var pts := PackedVector2Array([
		Vector2(-w_top + shift * 0.3, top), Vector2(w_top + shift * 0.3, top),
		Vector2(w_bot + shift + sway, bottom), Vector2(-w_bot + shift + sway, bottom)])
	_cape.draw_colored_polygon(pts, CAPE)
	_cape.draw_colored_polygon(PackedVector2Array([pts[0], pts[0] + Vector2(6, 0), pts[3] + Vector2(6, 0), pts[3]]), CAPE_DARK)
	_cape.draw_line(pts[3], pts[2], CAPE_TRIM, 2.0)
	_cape.draw_polyline(PackedVector2Array([pts[0], pts[3], pts[2], pts[1]]), Color(0.12, 0.02, 0.02), 1.0)


func _on_death() -> void:
	_end_special()
	super()
	_crown.visible = false
	_cape.queue_redraw()


func debug_shapes() -> Array:
	var shapes: Array = super()
	if _sp == Special.LEAP:
		shapes.append([_leap_to, float(cfg["salto_radio"]), Color(1.0, 0.3, 0.3)])
	return shapes
