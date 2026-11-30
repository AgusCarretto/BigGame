class_name Villager
extends CharacterBody2D
## Un aldeano con una rutina simple (data/rooms/recetas/aldea.json → aldeanos, nombres y frases en data/npcs.json):
## - "caminar": va de un punto al siguiente (en loop), se queda un rato en cada uno mirando a un lado;
## - "sentarse": sentado en un banco, mirando hacia abajo;
## - "charlar": parado frente a su compañero; se turnan para decir frases.
## Cuando el jugador anda cerca, de vez en cuando dice una frase de ambientación (globo sobre la cabeza). Se habla
## con él con el botón de acción (Interactable): el cuadro de diálogo muestra su nombre y una de sus frases.
## Choca con el jugador (si lo tiene adelante, espera) y se ordena por profundidad como todo lo demás.

signal talk_requested(id: String)

const WALL_LAYER: int = 1
const PLAYER_LAYER: int = 2
const SPEED: float = 30.0
## Distancia del jugador a la que empieza a decir frases sueltas (px) y cada cuánto, como mínimo (s).
const CHATTY_RADIUS: float = 120.0
const SAY_EVERY: Vector2 = Vector2(7.0, 12.0)

var id: String = ""
var character: String = ""
var routine: String = "caminar"
var points: Array[Vector2] = []
var pause: float = 2.5
## Hacia dónde mira cuando está quieto (sentado, charlando o en una pausa).
var look: Vector2 = Vector2.DOWN
var phrases: Array = []
var partner: Villager

var _visual: CharacterVisual
var _bubble: SpeechBubble
var _talk: Interactable
var _target: int = 0
var _wait: float = 0.0
var _say_t: float = 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	collision_layer = WALL_LAYER
	collision_mask = WALL_LAYER | PLAYER_LAYER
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


func is_sitting() -> bool:
	return _visual.anim == "sit"


func is_walking() -> bool:
	return _visual.anim == "walk"


func bubble() -> SpeechBubble:
	return _bubble


func get_visual() -> CharacterVisual:
	return _visual


## Dice una frase suya al azar (para las charlas y las frases sueltas).
func say_something() -> void:
	if phrases.is_empty():
		return
	_bubble.say(tr(str(phrases[_rng.randi() % phrases.size()])))


func random_phrase() -> String:
	return tr(str(phrases[_rng.randi() % phrases.size()])) if not phrases.is_empty() else ""


func _physics_process(delta: float) -> void:
	velocity = Vector2.ZERO
	if routine == "caminar" and not points.is_empty():
		_walk(delta)
	_chatter(delta)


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
	velocity = to.normalized() * SPEED
	var before: Vector2 = global_position
	move_and_slide()
	# Si algo (el jugador) le corta el paso, espera quieto mirándolo.
	if global_position.distance_to(before) < SPEED * delta * 0.3:
		_visual.play("idle", to)
	else:
		_visual.play("walk", to, 0.6)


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
