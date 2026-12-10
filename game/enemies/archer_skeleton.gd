class_name ArcherSkeleton
extends Enemy
## M5.3, esqueleto arquero (letra a; mazmorra-zona1.md §10). Paper doll del esqueleto con el arco normal del generador
## (OGA-BY). Guarda distancia: se aleja si el jugador se acerca a menos de `lejos_min` y se acerca si queda fuera de
## `attack_range` o sin línea de tiro. Apunta con aviso: tensa el arco, se tiñe de rojo y una línea roja marca hacia
## dónde va a tirar; la dirección se fija `aviso_fija` s antes de soltar (se puede esquivar de costado). Tira una
## flecha recta (Arrow) que pasa entre los barrotes de las rejas. Valores en data/enemies.json → arquero.

signal shot(arrow: Arrow)

enum State { IDLE, MOVE, AIM, RECOVER }

## El arco suelta en el cuadro 9 de los 13 de "shoot".
const RELEASE_FRAME: float = 9.0
const SHOOT_FRAMES: float = 13.0
const WINDUP_TINT: float = 0.45
const BOW_HEIGHT: float = 20.0

var state: State = State.IDLE
var _timer: float = 0.0
var _aim: Vector2 = Vector2.DOWN
var _locked: bool = false
var _visual: CharacterVisual
var _line: Node2D
var _strafe: float = 1.0


func _init() -> void:
	enemy_id = "arquero"
	death_color = Color(0.86, 0.84, 0.76)
	var feet := CollisionShape2D.new()
	feet.name = "Feet"
	var circle := CircleShape2D.new()
	circle.radius = 7.0
	feet.shape = circle
	feet.position = Vector2(0, -3)
	add_child(feet)
	_visual = CharacterVisual.new()
	_visual.name = "Visual"
	add_child(_visual)
	_line = Node2D.new()
	_line.name = "AimLine"
	_line.z_index = 1
	_line.draw.connect(_draw_aim)
	add_child(_line)


func _ready() -> void:
	super()
	_visual.build("arquero")
	_visual.play("idle", Vector2.DOWN)
	_strafe = 1.0 if randf() < 0.5 else -1.0


func get_visual() -> CharacterVisual:
	return _visual


func aiming() -> bool:
	return state == State.AIM


## Si hay línea de tiro libre hasta `to` (las rejas no tapan: la flecha pasa entre los barrotes).
func clear_shot(to: Vector2) -> bool:
	# Lo que tapa se mide en el piso (las huellas de las paredes, rocas y columnas), no a la altura del arco.
	var from: Vector2 = global_position + Vector2(0, -4)
	var q := PhysicsRayQueryParameters2D.create(from, to + Vector2(0, -4), Room.WALL_LAYER)
	var exclude: Array[RID] = []
	for i: int in 6:
		q.exclude = exclude
		var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(q)
		if hit.is_empty():
			return true
		if hit["collider"] is InnerGate:
			exclude.append((hit["collider"] as CollisionObject2D).get_rid())
			continue
		return false
	return false


func _think(delta: float) -> void:
	var p: Player = target()
	var to: Vector2 = (p.global_position - global_position) if p else Vector2.ZERO
	var dist: float = to.length()
	# Se apunta del arco al cuerpo del jugador (no a los pies).
	var shot_dir: Vector2 = ((p.global_position + Vector2(0, -10)) - (global_position + Vector2(0, -BOW_HEIGHT))).normalized() if p else _aim
	_timer -= delta
	_line.queue_redraw()
	match state:
		State.IDLE:
			velocity = Vector2.ZERO
			_visual.play("idle")
			if p and dist <= float(cfg["sight"]):
				state = State.MOVE
				_timer = randf_range(0.2, 0.5)
		State.MOVE:
			if p == null:
				state = State.IDLE
				return
			var shot_ok: bool = dist <= float(cfg["attack_range"]) and clear_shot(p.global_position)
			var move := Vector2.ZERO
			if dist < float(cfg["lejos_min"]):
				move = -to.normalized()
			elif not shot_ok:
				move = to.normalized()
			elif _timer > 0.0:
				# Mientras espera para tirar, da pasitos de costado.
				move = to.normalized().orthogonal() * _strafe * 0.5
			if move != Vector2.ZERO:
				if test_move(global_transform, move * 6.0):
					_strafe = -_strafe
					move = move.rotated(PI / 2.0 * _strafe)
				velocity = move * float(cfg["speed"])
				_visual.play("walk", to if dist > float(cfg["lejos_min"]) else to, 0.6)
			else:
				velocity = Vector2.ZERO
				_visual.play("idle", to)
			if shot_ok and _timer <= 0.0 and dist >= float(cfg["lejos_min"]) * 0.7:
				_start_aim(shot_dir)
		State.AIM:
			velocity = Vector2.ZERO
			var windup: float = float(cfg["windup"])
			var left: float = _timer
			if p and not _locked:
				_aim = shot_dir if dist > 1.0 else _aim
				_visual.facing = CharacterVisual.dir_to_facing(_aim)
			if left <= float(cfg["aviso_fija"]):
				_locked = true
			_visual.set_tint(WINDUP_TINT * clampf(1.0 - left / windup, 0.0, 1.0))
			if left <= 0.0:
				_release()
		State.RECOVER:
			velocity = Vector2.ZERO
			if _timer <= 0.0:
				state = State.MOVE
				_timer = randf_range(0.3, 0.8)


func _start_aim(to: Vector2) -> void:
	state = State.AIM
	_locked = false
	_aim = to.normalized()
	var windup: float = float(cfg["windup"])
	_timer = windup
	# Que el cuadro de soltar caiga justo al terminar el aviso.
	_visual.play_for("shoot", _aim, windup * SHOOT_FRAMES / RELEASE_FRAME)


func _release() -> void:
	_visual.set_tint(0.0)
	state = State.RECOVER
	_timer = float(cfg["recover"])
	var a := Arrow.new()
	a.dir = _aim
	a.speed = float(cfg["flecha_velocidad"])
	a.reach = float(cfg["flecha_alcance"])
	a.damage = int(cfg["damage"])
	get_parent().add_child(a)
	a.global_position = global_position + Vector2(0, -BOW_HEIGHT) + _aim * 10.0
	shot.emit(a)


## Línea de aviso: de a trazos, roja, y más llena a medida que se tensa el arco; fija, parpadea.
func _draw_aim() -> void:
	if state != State.AIM or is_dead():
		return
	var k: float = 1.0 - clampf(_timer / maxf(0.01, float(cfg["windup"])), 0.0, 1.0)
	var from := Vector2(0, -BOW_HEIGHT) + _aim * 12.0
	var length: float = 40.0 + 120.0 * k
	var alpha: float = 0.25 + 0.5 * k
	if _locked and fmod(_timer, 0.1) < 0.05:
		alpha = 0.95
	var i: float = 0.0
	while i < length:
		_line.draw_line((from + _aim * i).round(), (from + _aim * minf(i + 5.0, length)).round(), Color(1.0, 0.25, 0.2, alpha), 1.0)
		i += 9.0


func _flash(seconds: float) -> void:
	_visual.flash(seconds)


func apply_hit(damage: int, from: Vector2, knockback: float) -> void:
	super(damage, from, knockback)
	# Un golpe corta la puntería.
	if state == State.AIM and not is_dead():
		_visual.set_tint(0.0)
		state = State.RECOVER
		_timer = 0.5


func _on_death() -> void:
	_visual.set_tint(0.0)
	_visual.play("hurt", Vector2.DOWN, 1.5, false)
