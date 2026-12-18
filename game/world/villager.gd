class_name Villager
extends CharacterBody2D
## Un aldeano. Dos formas de moverse:
## - "guiado" (las rutinas por horario, Townsfolk): sigue un camino hasta su punto y ahí hace lo suyo: quieto,
##   sentado, trabajar (golpe de herramienta cada tanto) o pasear (camina entre puntos cercanos);
## - las rutinas simples de antes ("caminar", "sentarse", "charlar"), que siguen sirviendo para los tests.
## Cuando el jugador anda cerca, de vez en cuando dice una frase (globo). Se habla con él con el botón de acción.
## Choca con el jugador (si lo tiene adelante, espera); los guiados no chocan con las cosas, porque su camino ya las
## esquiva, ni entre ellos (así nunca se traban dos en una puerta).

signal talk_requested(id: String)
## Llegó al final de su camino.
signal arrived

const WALL_LAYER: int = 1
const PLAYER_LAYER: int = 2
const SPEED: float = 32.0
## Distancia del jugador a la que empieza a decir frases sueltas (px) y cada cuánto, como mínimo (s).
const CHATTY_RADIUS: float = 120.0
const SAY_EVERY: Vector2 = Vector2(7.0, 12.0)
## Cada cuánto da un golpe cuando trabaja (s). 0 = solo cuando se lo piden (Bruno sigue a las chispas del yunque).
const WORK_EVERY: float = 1.2

var id: String = ""
var character: String = ""
var routine: String = "caminar"
var points: Array[Vector2] = []
var pause: float = 2.5
## Hacia dónde mira cuando está quieto (sentado, charlando o en una pausa).
var look: Vector2 = Vector2.DOWN
var phrases: Array = []
var partner: Villager
## Lo que hace al llegar (guiado): quieto, sentado, trabajar, pasear, y los trabajos con herramienta (WorkTool.KINDS).
var activity: String = "quieto"
var work_every: float = WORK_EVERY
## R3.12c: carpir: azadazos por lugar, y el respiro antes de pasar al siguiente.
const HOE_STROKES: int = 4
const HOE_REST: float = 1.4
var _strokes: int = 0
var _hoe_frame: int = -1
## Veces la velocidad de caminar (Simón acompañando camina al paso del jugador).
var speed_scale: float = 1.0

var _path: PackedVector2Array = PackedVector2Array()
var _visual: CharacterVisual
## La herramienta en la mano mientras trabaja (martillar, cortar, carpir, barrer, pescar, leer, tejer).
var _tool: WorkTool
var _bubble: SpeechBubble
var _talk: Interactable
var _target: int = 0
var _wait: float = 0.0
var _say_t: float = 0.0
var _work_t: float = 0.0
## Cuánto lleva trabado al caminar (no pasa a "quieto" por un tropezón de un cuadro).
var _blocked_t: float = 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	collision_layer = WALL_LAYER
	collision_mask = PLAYER_LAYER if routine == "guiado" else WALL_LAYER | PLAYER_LAYER
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	_rng.seed = hash(id)
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 7.0
	shape.shape = circle
	shape.position = Vector2(0, -3)
	add_child(shape)
	_visual = CharacterVisual.new()
	add_child(_visual)
	_visual.build(character)
	_tool = WorkTool.new()
	_tool.name = "WorkTool"
	_tool.visible = false
	_tool.body = _visual
	add_child(_tool)
	_tool.ripple_requested.connect(func(at: Vector2) -> void:
		var v: Node = get_parent()
		if v is Village and (v as Village).water_life:
			(v as Village).water_life.ripple(at, 6.0))
	_visual.anim_finished.connect(func(a: String) -> void:
		if a == "slash":
			_visual.play("idle", look))
	_bubble = SpeechBubble.new()
	_bubble.position = Vector2(0, -60)
	add_child(_bubble)
	_talk = Interactable.new()
	_talk.name = "Talk_" + id
	_talk.verb = Interactable.Verb.TALK
	_talk.reach = 38.0
	_talk.bubble_offset = Vector2(0, -64)
	_talk.used.connect(func() -> void: talk_requested.emit(id))
	add_child(_talk)
	_say_t = _rng.randf_range(2.0, SAY_EVERY.y)
	match routine:
		"sentarse":
			_visual.play("sit", look)
		_:
			_visual.play("idle", look)
	if routine == "caminar" and not points.is_empty():
		_wait = _rng.randf_range(0.0, pause)
	if routine == "guiado":
		_apply_activity()


func is_sitting() -> bool:
	return _visual.anim == "sit"


func is_walking() -> bool:
	return _visual.anim == "walk"


## Se queda quieto mirando hacia `dir` (corta el camino que estaba haciendo).
func stop(dir: Vector2) -> void:
	_path = PackedVector2Array()
	look = dir
	activity = "quieto"
	_visual.play("idle", dir)


func is_traveling() -> bool:
	return not _path.is_empty()


func bubble() -> SpeechBubble:
	return _bubble


func get_visual() -> CharacterVisual:
	return _visual


## Guiado: se queda donde está haciendo `what` (pasear usa `wander`).
func set_activity(what: String, dir: Vector2, wander: Array[Vector2] = []) -> void:
	activity = what
	look = dir
	points = wander
	_target = 0
	if is_inside_tree():
		_apply_activity()


## Guiado: camina por `path` y al llegar hace `what`.
func walk(path: PackedVector2Array, what: String, dir: Vector2, wander: Array[Vector2] = []) -> void:
	_path = path
	if _tool:
		_tool.set_kind("", dir)
	activity = what
	look = dir
	points = wander
	_target = 0


## Un golpe de herramienta (Bruno lo da con cada chispazo del yunque).
func swing() -> void:
	if _path.is_empty() and _visual.has_anim("slash"):
		_visual.play("slash", look, 1.0, false)
		_tool.strike()


## Dice una frase suya al azar (para las charlas y las frases sueltas).
func say_something() -> void:
	if phrases.is_empty():
		return
	_bubble.say(tr(str(phrases[_rng.randi() % phrases.size()])))


func random_phrase() -> String:
	return tr(str(phrases[_rng.randi() % phrases.size()])) if not phrases.is_empty() else ""


func _apply_activity() -> void:
	match activity:
		"sentado", "leer", "tejer", "pescar":
			# Pose fija: en una silla o banco, salvo para pescar (sentado en el borde, en el piso).
			_visual.hold_frame = 0 if activity == "pescar" else 2
			_visual.play("sit" if _visual.has_anim("sit") else "idle", look)
		_:
			_visual.play("idle", look)
	_tool.set_kind(activity, look)


func tool_kind() -> String:
	return _tool.kind if _tool and _tool.visible else ""


func _physics_process(delta: float) -> void:
	velocity = Vector2.ZERO
	if routine == "guiado":
		_guided(delta)
	elif routine == "caminar" and not points.is_empty():
		_walk(delta)
	_chatter(delta)


func _guided(delta: float) -> void:
	if not _path.is_empty():
		var to: Vector2 = _path[0] - global_position
		if to.length() < 3.0:
			_path.remove_at(0)
			if _path.is_empty():
				_apply_activity()
				arrived.emit()
			return
		_step(to, delta)
		return
	match activity:
		"pasear":
			if not points.is_empty():
				_walk(delta)
		"carpir":
			_hoe(delta)
		"trabajar", "martillar", "cortar":
			if work_every > 0.0:
				_work_t += delta
				if _work_t >= work_every:
					_work_t = 0.0
					swing()


## R3.12c: carpir: en cada punto da unos azadazos (la azada sigue a las manos, WorkTool), descansa apoyado en ella y pasa
## al siguiente con la azada al hombro.
func _hoe(delta: float) -> void:
	if _wait > 0.0:
		_wait -= delta
		if _wait <= 0.0 and not points.is_empty():
			_target = (_target + 1) % points.size()
		return
	if not points.is_empty() and points[_target].distance_to(global_position) >= 2.0:
		_step(points[_target] - global_position, delta)
		_strokes = 0
		return
	if _visual.anim != "hoe":
		_visual.play("hoe", Vector2.DOWN)
		_hoe_frame = -1
	var f: int = _visual.frame
	if f == _hoe_frame:
		return
	if f == 5:
		_tool.strike()
		_strokes += 1
	elif f == 2 and _strokes >= HOE_STROKES:
		_strokes = 0
		_wait = HOE_REST
		_visual.play("idle", Vector2.DOWN)
	_hoe_frame = f


func _step(to: Vector2, delta: float) -> void:
	velocity = to.normalized() * SPEED * speed_scale
	var before: Vector2 = global_position
	move_and_slide()
	# Si el jugador le corta el paso, espera quieto mirándolo.
	if global_position.distance_to(before) < SPEED * speed_scale * delta * 0.3:
		_blocked_t += delta
		if _blocked_t > 0.25:
			_visual.play("idle", to)
	else:
		_blocked_t = 0.0
		_visual.play("walk", to, 0.6 * speed_scale)


func _walk(delta: float) -> void:
	if _wait > 0.0:
		_wait -= delta
		_visual.play("idle", look)
		return
	var to: Vector2 = points[_target] - global_position
	if to.length() < 2.0:
		_target = (_target + 1) % points.size()
		_wait = pause
		look = [Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT][_rng.randi() % 3]
		return
	_step(to, delta)


## Frases: los que charlan se turnan; los demás hablan solos de vez en cuando si el jugador está cerca.
func _chatter(delta: float) -> void:
	_say_t -= delta
	if _say_t > 0.0:
		return
	_say_t = _rng.randf_range(SAY_EVERY.x, SAY_EVERY.y)
	if routine == "charlar":
		if partner == null or not partner.bubble().is_showing():
			say_something()
		return
	var p: Node = get_tree().get_first_node_in_group(&"player")
	if p is Node2D and (p as Node2D).global_position.distance_to(global_position) < CHATTY_RADIUS:
		say_something()
