class_name QueenSlime
extends Enemy
## Élite del piso 2 (mazmorra-zona1.md §12): la Baba Reina, una baba enorme con corona y aura verde. Letra I del plano.
## - Salto: se acerca a saltos como las babas, pero cada salto marca en el piso, en rojo claro, dónde va a caer
##   (el aviso se llena mientras se agacha). Al caer pega en ese círculo.
## - Salto grande (el ataque especial): se agacha más tiempo (temblando y en rojo), salta muy alto y cae donde estaba
##   el jugador; el círculo del piso es grande y se llena hasta el golpe. Al caer, onda expansiva, polvo y sacudida.
## - Se divide: cada golpe fuerte (el remate del combo) le arranca una babita que sale despedida (hasta un máximo vivas).
## - A media vida se enoja: descansa menos y hace el salto grande más seguido.
## Números en data/enemies.json ("reina").

signal slammed(at: Vector2, radius: float)
## Una babita sale de su cuerpo hacia esa posición (Main la pone con la letra "b").
signal split(from: Vector2, to: Vector2)

enum State { IDLE, REST, CROUCH, AIR, LAND }

const F_CROUCH: int = 0
const F_AIR: Array[int] = [1, 2, 3, 4]
const F_LAND: int = 5
const F_RECOVER: int = 6
const WARN: Color = Color(1.0, 0.22, 0.18)
const AURA: Color = Color(0.45, 1.0, 0.6)

var state: State = State.IDLE
var big: bool = false
var _timer: float = 0.0
var _from: Vector2
var _to: Vector2
var _air_t: float = 0.0
var _crouch_len: float = 0.3
var _t: float = 0.0
var _hops: int = 0
var _visual: SheetVisual
var _telegraph: Node2D
var _aura: Node2D


func _init() -> void:
	enemy_id = "reina"
	death_color = Color(0.5, 0.9, 0.6)
	var feet := CollisionShape2D.new()
	feet.name = "Feet"
	var circle := CircleShape2D.new()
	circle.radius = 16.0
	feet.shape = circle
	feet.position = Vector2(0, -6)
	add_child(feet)
	_aura = Node2D.new()
	_aura.name = "Aura"
	_aura.z_index = -1
	_aura.draw.connect(_draw_aura)
	add_child(_aura)
	_telegraph = Node2D.new()
	_telegraph.name = "Telegraph"
	_telegraph.z_index = -1
	_telegraph.top_level = true
	_telegraph.draw.connect(_draw_warning)
	add_child(_telegraph)
	_visual = SheetVisual.new()
	_visual.name = "Visual"
	add_child(_visual)


func _ready() -> void:
	super()
	fade_delay = 0.2
	_visual.build("baba_reina")
	_visual.play("quieta", Vector2.DOWN)
	var light := PointLight2D.new()
	light.texture = FirePiece._glow()
	light.color = AURA
	light.energy = 0.3
	light.texture_scale = 1.6
	light.position = Vector2(0, -24)
	add_child(light)


func raging() -> bool:
	return _health.hp <= _health.max_hp * float(cfg["enojo_bajo"])


## Cuánto falta para el golpe (0 recién empieza el aviso, 1 cae): para el relleno del círculo.
func progress() -> float:
	match state:
		State.CROUCH:
			return 0.6 * (1.0 - _timer / _crouch_len)
		State.AIR:
			return 0.6 + 0.4 * clampf(_air_t, 0.0, 1.0)
	return 0.0


func landing_spot() -> Vector2:
	return _to


func get_visual() -> SheetVisual:
	return _visual


func _think(delta: float) -> void:
	_t += delta
	_aura.queue_redraw()
	_telegraph.queue_redraw()
	var p: Player = target()
	var to: Vector2 = (p.global_position - global_position) if p else Vector2.ZERO
	var fast: float = float(cfg["enojo_rapidez"]) if raging() else 1.0
	_timer -= delta * fast
	match state:
		State.IDLE:
			velocity = Vector2.ZERO
			_visual.play("quieta", to)
			if p and to.length() <= float(cfg["sight"]):
				state = State.REST
				_timer = 0.6
		State.REST:
			velocity = Vector2.ZERO
			_visual.position.y = 0.0
			_visual.set_tint(0.0)
			_visual.play("quieta", to)
			if _timer <= 0.0 and p:
				_begin_crouch(p)
		State.CROUCH:
			velocity = Vector2.ZERO
			_visual.show_frame("salto", F_CROUCH, to)
			if big:
				# Tiembla y se pone roja: el salto grande viene.
				var k: float = 1.0 - _timer / _crouch_len
				_visual.position.x = roundf(sin(_t * 60.0) * 1.5 * k)
				_visual.set_tint(0.55 * k, WARN)
			if _timer <= 0.0:
				_visual.position.x = 0.0
				state = State.AIR
				_air_t = 0.0
				_from = global_position
		State.AIR:
			var air_time: float = float(cfg["salto_grande_tiempo" if big else "hop_time"])
			_air_t += delta / air_time
			var k: float = clampf(_air_t, 0.0, 1.0)
			velocity = (_to - _from) / air_time
			_visual.position.y = -sin(k * PI) * float(cfg["salto_grande_alto" if big else "hop_height"])
			_visual.show_frame("salto", F_AIR[mini(int(k * F_AIR.size()), F_AIR.size() - 1)], _to - _from)
			if _air_t >= 1.0:
				_visual.position.y = 0.0
				_visual.set_tint(0.0)
				_land(p)
				state = State.LAND
				_timer = float(cfg["aplaste_grande" if big else "aplaste"])
		State.LAND:
			velocity = Vector2.ZERO
			_visual.show_frame("salto", F_LAND if _timer > 0.15 else F_RECOVER, to)
			if _timer <= 0.0:
				big = false
				state = State.REST
				_timer = float(cfg["rest"]) + randf() * float(cfg["rest_jitter"])


func _begin_crouch(p: Player) -> void:
	_hops += 1
	var every: int = int(cfg["salto_grande_cada_enojada" if raging() else "salto_grande_cada"])
	big = _hops % every == 0
	_crouch_len = float(cfg["salto_grande_aviso" if big else "crouch"])
	_timer = _crouch_len
	state = State.CROUCH
	var to: Vector2 = p.global_position - global_position
	if big:
		_to = p.global_position
	else:
		var dist: float = minf(to.length(), float(cfg["hop_distance"]))
		_to = global_position + (to.normalized() * dist if to.length() > 1.0 else Vector2.ZERO)


func _land(p: Player) -> void:
	var radius: float = float(cfg["salto_grande_radio" if big else "land_radius"])
	var dmg: int = int(cfg["salto_grande_dano" if big else "damage"])
	if p and p.global_position.distance_to(global_position) <= radius:
		p.take_hit(dmg, global_position)
	slammed.emit(global_position, radius if big else 0.0)


## Cada golpe fuerte (retroceso alto: el remate) le arranca una babita, mientras no haya demasiadas vivas.
func apply_hit(damage: int, from: Vector2, knockback: float) -> void:
	var was_dead: bool = _dead
	super(damage, from, knockback)
	if was_dead or _dead or knockback < float(cfg["golpe_fuerte"]):
		return
	var alive: int = get_tree().get_nodes_in_group(&"babitas").size()
	if alive >= int(cfg["babitas_max"]):
		return
	var away: Vector2 = (global_position - from).normalized()
	for i: int in int(cfg["babitas_por_golpe"]):
		var dir: Vector2 = away.rotated(randf_range(-1.2, 1.2) + (i - 0.5) * 1.4)
		split.emit(global_position + Vector2(0, -8), global_position + dir * float(cfg["babitas_lejos"]))


func _flash(seconds: float) -> void:
	_visual.flash(seconds)


func _on_death() -> void:
	_visual.position = Vector2.ZERO
	_visual.set_tint(0.0)
	_visual.play("muerte", Vector2.DOWN)
	_telegraph.queue_redraw()


## Aura verde que late bajo el cuerpo (más rápida si está enojada).
func _draw_aura() -> void:
	if _dead:
		return
	var a: float = 0.2 + 0.08 * sin(_t * (6.0 if raging() else 3.5))
	var c: Color = AURA.lerp(WARN, 0.5) if raging() else AURA
	for i: int in 3:
		_aura.draw_set_transform(Vector2(0, -2), 0.0, Vector2(1.0, 0.45))
		_aura.draw_circle(Vector2.ZERO, 34.0 - i * 8.0, Color(c, a * (0.5 + i * 0.25)))
	_aura.draw_set_transform(Vector2.ZERO)


## El aviso de dónde cae: elipse roja que se llena (como el Rey Esqueleto). La grande lleva doble borde.
func _draw_warning() -> void:
	if _dead or not state in [State.CROUCH, State.AIR]:
		return
	var r: float = float(cfg["salto_grande_radio" if big else "land_radius"])
	var k: float = progress()
	_telegraph.draw_set_transform(_to, 0.0, Vector2(1.0, 0.5))
	_telegraph.draw_circle(Vector2.ZERO, r, Color(WARN, 0.12 + (0.1 if big else 0.0)))
	_telegraph.draw_circle(Vector2.ZERO, r * k, Color(WARN, 0.3))
	_telegraph.draw_arc(Vector2.ZERO, r, 0.0, TAU, 40, Color(WARN, 0.85), 1.0)
	if big:
		_telegraph.draw_arc(Vector2.ZERO, r - 4.0, 0.0, TAU, 40, Color(WARN, 0.5), 1.0)
	_telegraph.draw_set_transform(Vector2.ZERO)


func debug_shapes() -> Array:
	var shapes: Array = super()
	if state in [State.CROUCH, State.AIR]:
		shapes.append([_to, float(cfg["salto_grande_radio" if big else "land_radius"]), Color(1.0, 0.3, 0.3)])
	return shapes
