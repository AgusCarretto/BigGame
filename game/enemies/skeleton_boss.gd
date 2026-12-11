class_name SkeletonBoss
extends Enemy
## Mini-jefe del piso 5: el Rey Esqueleto, al doble de tamaño. Tres ataques, cada uno con su aviso rojo en el piso
## antes de pegar (cuanto más lleno el aviso, más cerca está el golpe):
## - Tajo amplio: un abanico delante de él.
## - Golpe al piso: un círculo alrededor; al caer sacude la cámara y levanta polvo.
## - Embestida: una franja hacia el jugador; después corre por ella.
## Con menos de la mitad de vida se enoja: avisa y se mueve más rápido. Números en data/enemies.json ("boss").

signal slammed(at: Vector2, radius: float)

enum State { IDLE, CHASE, WINDUP, ACT, RECOVER }
enum Attack { SWEEP, SLAM, CHARGE }

const SCALE: float = 2.0
const SWEEP_ARC_DEG: float = 150.0
const WINDUP_TINT: float = 0.6
const WARN: Color = Color(1.0, 0.2, 0.15)

var state: State = State.IDLE
var attack: Attack = Attack.SWEEP
var _timer: float = 0.0
var _windup: float = 1.0
var _aim: Vector2 = Vector2.DOWN
var _last: Array[int] = []
var _charge_hit: bool = false
var _visual: CharacterVisual
var _telegraph: Node2D


func _init() -> void:
	enemy_id = "boss"
	death_color = Color(0.9, 0.85, 1.0)
	var feet := CollisionShape2D.new()
	feet.name = "Feet"
	var circle := CircleShape2D.new()
	circle.radius = 13.0
	feet.shape = circle
	feet.position = Vector2(0, -5)
	add_child(feet)
	_telegraph = Node2D.new()
	_telegraph.name = "Telegraph"
	_telegraph.z_index = -1
	_telegraph.draw.connect(_draw_warning)
	add_child(_telegraph)
	_visual = CharacterVisual.new()
	_visual.name = "Visual"
	_visual.scale = Vector2(SCALE, SCALE)
	add_child(_visual)


func _ready() -> void:
	super()
	can_detour = false # R3.0: sus embestidas chocan contra columnas a propósito
	_visual.build("esqueleto")
	_visual.modulate = Color(0.92, 0.86, 1.0)
	_visual.play("idle", Vector2.DOWN)


func raging() -> bool:
	return _health.hp <= _health.max_hp * float(cfg["enojo_bajo"])


func _speedup() -> float:
	return float(cfg["enojo_rapidez"]) if raging() else 1.0


func _think(delta: float) -> void:
	var p: Player = target()
	var to: Vector2 = (p.global_position - global_position) if p else Vector2.ZERO
	_timer -= delta
	_telegraph.queue_redraw()
	match state:
		State.IDLE:
			velocity = Vector2.ZERO
			_visual.play("idle")
			if p and to.length() <= float(cfg["sight"]):
				state = State.CHASE
		State.CHASE:
			if p == null:
				state = State.IDLE
				return
			var pick: int = _choose(to.length())
			if pick >= 0:
				_start(pick as Attack, to)
			else:
				velocity = _chase_velocity(to)
				_visual.play("walk", to, 0.6 * _speedup())
		State.WINDUP:
			velocity = Vector2.ZERO
			if attack == Attack.CHARGE and p:
				# Durante el aviso de la embestida sigue apuntando, pero cada vez más lento: se puede esquivar.
				_aim = _aim.slerp(to.normalized(), delta * 2.0 * clampf(_timer / _windup, 0.0, 1.0)).normalized()
			_visual.set_tint(WINDUP_TINT * progress())
			if _timer <= 0.0:
				_act(p)
		State.ACT:
			if attack == Attack.CHARGE:
				velocity = _aim * float(cfg["embestida_velocidad"])
				if p and not _charge_hit and global_position.distance_to(p.global_position) < 26.0:
					_charge_hit = true
					p.take_hit(int(cfg["embestida_dano"]), global_position)
			else:
				velocity = Vector2.ZERO
			if _timer <= 0.0:
				state = State.RECOVER
				_timer = float(cfg["recover"]) / _speedup()
				_visual.play("idle")
		State.RECOVER:
			velocity = Vector2.ZERO
			if _timer <= 0.0:
				state = State.CHASE


## Cómo camina mientras persigue (los gemelos lo cambian para tomar distancia).
func _chase_velocity(to: Vector2) -> Vector2:
	return to.normalized() * float(cfg["speed"]) * _speedup()


## Qué ataque usar a esa distancia (-1 = seguir caminando). No repite el mismo tres veces seguidas.
func _choose(dist: float) -> int:
	var options: Array[int] = []
	if dist <= float(cfg["tajo_alcance"]) * 0.9:
		options = [Attack.SWEEP, Attack.SWEEP, Attack.SLAM]
	elif dist <= float(cfg["golpe_radio"]) * 0.8:
		options = [Attack.SLAM]
	elif dist >= 90.0 and dist <= float(cfg["sight"]) and randf() < 0.02:
		options = [Attack.CHARGE]
	if options.is_empty():
		return -1
	if _last.size() >= 2 and _last[-1] == _last[-2]:
		options = options.filter(func(a: int) -> bool: return a != _last[-1])
		if options.is_empty():
			options = [Attack.CHARGE] if _last[-1] != Attack.CHARGE else [Attack.SLAM]
	return options[randi() % options.size()]


func _start(a: Attack, to: Vector2) -> void:
	attack = a
	_last.append(a)
	if _last.size() > 3:
		_last.pop_front()
	state = State.WINDUP
	var key: String = ["tajo_aviso", "golpe_aviso", "embestida_aviso"][a]
	_windup = float(cfg[key]) / _speedup()
	_timer = _windup
	_aim = to.normalized() if to.length() > 0.5 else _aim
	_visual.play("idle", _aim)


## 0 al empezar el aviso, 1 justo antes del golpe.
func progress() -> float:
	return 1.0 - clampf(_timer / maxf(0.001, _windup), 0.0, 1.0) if state == State.WINDUP else 0.0


func _act(p: Player) -> void:
	_visual.set_tint(0.0)
	state = State.ACT
	var to: Vector2 = (p.global_position - global_position) if p else Vector2.ZERO
	match attack:
		Attack.SWEEP:
			_timer = 0.4
			_visual.play_for("slash", _aim, 0.4)
			if p and to.length() <= float(cfg["tajo_alcance"]) and absf(_aim.angle_to(to)) <= deg_to_rad(SWEEP_ARC_DEG) / 2.0:
				p.take_hit(int(cfg["damage"]), global_position)
		Attack.SLAM:
			_timer = 0.45
			_visual.play_for("slash", Vector2.DOWN, 0.45)
			slammed.emit(global_position, float(cfg["golpe_radio"]))
			if p and to.length() <= float(cfg["golpe_radio"]):
				p.take_hit(int(cfg["golpe_dano"]), global_position)
		Attack.CHARGE:
			_timer = float(cfg["embestida_tiempo"])
			_charge_hit = false
			_visual.play("walk", _aim, 2.2)


func _draw_warning() -> void:
	if state != State.WINDUP:
		return
	var k: float = progress()
	var edge := Color(WARN, 0.55 + 0.35 * k)
	var fill := Color(WARN, 0.12 + 0.22 * k)
	match attack:
		Attack.SWEEP:
			var r: float = float(cfg["tajo_alcance"])
			var half: float = deg_to_rad(SWEEP_ARC_DEG) / 2.0
			_draw_fan(r, half, fill, edge)
			_draw_fan(r * k, half, Color(WARN, 0.25), Color(0, 0, 0, 0))
		Attack.SLAM:
			var r: float = float(cfg["golpe_radio"])
			_draw_ellipse(r, fill, edge)
			_draw_ellipse(r * k, Color(WARN, 0.25), Color(0, 0, 0, 0))
		Attack.CHARGE:
			var length: float = float(cfg["embestida_velocidad"]) * float(cfg["embestida_tiempo"])
			var side: Vector2 = _aim.orthogonal() * 14.0
			var far: Vector2 = _aim * length
			var pts := PackedVector2Array([side, far + side, far - side, -side])
			_telegraph.draw_colored_polygon(pts, fill)
			_telegraph.draw_polyline(PackedVector2Array([side, far + side, far - side, -side, side]), edge, 1.0)
			_telegraph.draw_colored_polygon(PackedVector2Array([side, _aim * length * k + side, _aim * length * k - side, -side]), Color(WARN, 0.2))


## Abanico en el piso (aplastado en Y, como lo demás que está en el suelo).
func _draw_fan(r: float, half: float, fill: Color, edge: Color) -> void:
	if r < 1.0:
		return
	var base: float = _aim.angle()
	var pts := PackedVector2Array([Vector2.ZERO])
	for i in 17:
		var a: float = base - half + 2.0 * half * i / 16.0
		pts.append(Vector2(cos(a) * r, sin(a) * r * 0.6))
	_telegraph.draw_colored_polygon(pts, fill)
	if edge.a > 0.0:
		pts.append(Vector2.ZERO)
		_telegraph.draw_polyline(pts, edge, 1.0)


func _draw_ellipse(r: float, fill: Color, edge: Color) -> void:
	if r < 1.0:
		return
	var pts := PackedVector2Array()
	for i in 33:
		var a: float = TAU * i / 32.0
		pts.append(Vector2(cos(a) * r, sin(a) * r * 0.6))
	_telegraph.draw_colored_polygon(pts, fill)
	if edge.a > 0.0:
		_telegraph.draw_polyline(pts, edge, 1.0)


func _flash(seconds: float) -> void:
	_visual.flash(seconds)


func _on_death() -> void:
	_visual.set_tint(0.0)
	_telegraph.queue_redraw()
	_visual.play("hurt", Vector2.DOWN, 1.0, false)


func get_visual() -> CharacterVisual:
	return _visual


func debug_shapes() -> Array:
	var shapes: Array = super()
	shapes.append([global_position, float(cfg["tajo_alcance"]), Color(1.0, 0.3, 0.3) if state == State.WINDUP else Color(1.0, 0.6, 0.3, 0.4)])
	return shapes
