class_name Skeleton
extends Enemy
## Esqueleto con espada: lento y resistente. Se acerca, se queda quieto brillando en rojo (aviso) y da un tajo.
## El tajo pega si al terminar el aviso el jugador sigue en attack_range y delante de él.

enum State { IDLE, CHASE, WINDUP, ATTACK, RECOVER }

const ATTACK_ARC_DEG: float = 140.0
const SLASH_TIME: float = 0.35
const WINDUP_TINT: float = 0.55

var state: State = State.IDLE
var _timer: float = 0.0
var _aim: Vector2 = Vector2.DOWN

@onready var _visual: CharacterVisual = $Visual


func _ready() -> void:
	super()
	_visual.build("esqueleto")
	_visual.play("idle", Vector2.DOWN)


func _think(delta: float) -> void:
	var p: Player = target()
	var to: Vector2 = (p.global_position - global_position) if p else Vector2.ZERO
	_timer -= delta
	match state:
		State.IDLE:
			velocity = Vector2.ZERO
			_visual.play("idle")
			if p and to.length() <= float(cfg["sight"]):
				state = State.CHASE
		State.CHASE:
			if p == null:
				state = State.IDLE
			elif to.length() <= float(cfg["attack_range"]):
				_start_windup(to)
			else:
				velocity = to.normalized() * float(cfg["speed"])
				_visual.play("walk", to, 0.7)
		State.WINDUP:
			velocity = Vector2.ZERO
			var k: float = 1.0 - clampf(_timer / float(cfg["windup"]), 0.0, 1.0)
			_visual.set_tint(WINDUP_TINT * k)
			if _timer <= 0.0:
				_strike(p, to)
		State.ATTACK:
			velocity = Vector2.ZERO
			if _timer <= 0.0:
				state = State.RECOVER
				_timer = float(cfg["recover"])
				_visual.play("idle")
		State.RECOVER:
			velocity = Vector2.ZERO
			if _timer <= 0.0:
				state = State.CHASE


func _start_windup(to: Vector2) -> void:
	state = State.WINDUP
	_timer = float(cfg["windup"])
	_aim = to.normalized() if to.length() > 0.5 else _aim
	_visual.play("idle", _aim)


func _strike(p: Player, to: Vector2) -> void:
	_visual.set_tint(0.0)
	state = State.ATTACK
	_timer = SLASH_TIME
	_visual.play_for("slash", _aim, SLASH_TIME)
	if p and to.length() <= float(cfg["attack_range"]) * 1.15 and absf(_aim.angle_to(to)) <= deg_to_rad(ATTACK_ARC_DEG) / 2.0:
		p.take_hit(int(cfg["damage"]), global_position)


func _flash(seconds: float) -> void:
	_visual.flash(seconds)


func _on_death() -> void:
	_visual.set_tint(0.0)
	_visual.play("hurt", Vector2.DOWN, 1.5, false)


func debug_shapes() -> Array:
	var shapes: Array = super()
	var c := Color(1.0, 0.3, 0.3) if state == State.WINDUP or state == State.ATTACK else Color(1.0, 0.6, 0.3, 0.4)
	shapes.append([global_position, float(cfg["attack_range"]), c])
	return shapes
