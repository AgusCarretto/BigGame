class_name Slime
extends Enemy
## Baba: se acerca a saltos. Descansa, se agacha (aviso), salta hacia donde está el jugador y al caer lastima a
## todo lo que esté a land_radius. En el aire el cuerpo sube en arco (además de lo que estira el dibujo).
## Al morir se desparrama en un charco que queda un rato.

enum State { REST, CROUCH, AIR, LAND, STUCK }

## Cuadros de la animación "salto" (hoja de la baba): agachada, despegue, sube, arriba, cae, aplaste, recupera.
const F_CROUCH: int = 0
const F_AIR: Array[int] = [1, 2, 3, 4]
const F_LAND: int = 5
const F_RECOVER: int = 6

var state: State = State.REST
var _timer: float = 0.0
var _from: Vector2
var _to: Vector2
var _air_t: float = 0.0
var _landed_hit: bool = false
## M5.1: pegada a una placa de baba (no salta más; si muere, la placa se suelta).
var _stuck_at: Vector2
var _wobble: float = 0.0

@onready var _visual: SheetVisual = $Visual


func _ready() -> void:
	super()
	fade_delay = 1.2
	_visual.build("baba")
	# Las babitas que suelta la Reina: la misma hoja, más chica.
	if cfg.has("escala"):
		_visual.scale = Vector2.ONE * float(cfg["escala"])
	_visual.play("quieta", Vector2.DOWN)
	_timer = _rest_time()


func _rest_time() -> float:
	return float(cfg["rest"]) + randf() * float(cfg["rest_jitter"])


func _think(delta: float) -> void:
	var p: Player = target()
	var to: Vector2 = (p.global_position - global_position) if p else Vector2.ZERO
	_timer -= delta
	match state:
		State.STUCK:
			knock = Vector2.ZERO
			velocity = (_stuck_at - global_position) * 12.0
			_wobble += delta
			_visual.position.y = 0.0
			_visual.scale = Vector2(1.0 + 0.06 * sin(_wobble * 9.0), 1.0 - 0.06 * sin(_wobble * 9.0)) * float(cfg.get("escala", 1.0))
			_visual.play("quieta", to)
		State.REST:
			velocity = Vector2.ZERO
			_visual.position.y = 0.0
			_visual.play("quieta", to)
			if _timer <= 0.0 and p and to.length() <= float(cfg["sight"]):
				state = State.CROUCH
				_timer = float(cfg["crouch"])
		State.CROUCH:
			velocity = Vector2.ZERO
			_visual.show_frame("salto", F_CROUCH, to)
			if _timer <= 0.0:
				state = State.AIR
				_air_t = 0.0
				_from = global_position
				var dist: float = minf(to.length(), float(cfg["hop_distance"]))
				_to = global_position + (to.normalized() * dist if to.length() > 1.0 else Vector2.ZERO)
				_landed_hit = false
		State.AIR:
			_air_t += delta / float(cfg["hop_time"])
			var k: float = clampf(_air_t, 0.0, 1.0)
			velocity = (_to - _from) / float(cfg["hop_time"])
			_visual.position.y = -sin(k * PI) * float(cfg["hop_height"])
			_visual.show_frame("salto", F_AIR[mini(int(k * F_AIR.size()), F_AIR.size() - 1)], _to - _from)
			if _air_t >= 1.0:
				state = State.LAND
				_timer = 0.22
				_visual.position.y = 0.0
				_land(p)
		State.LAND:
			velocity = Vector2.ZERO
			_visual.show_frame("salto", F_LAND if _timer > 0.1 else F_RECOVER, to)
			if _timer <= 0.0:
				state = State.REST
				_timer = _rest_time()


## Si está en el piso (no saltando): puede pegarse a una placa de baba.
func grounded() -> bool:
	return state in [State.REST, State.CROUCH, State.LAND]


func is_stuck() -> bool:
	return state == State.STUCK


## M5.1: queda pegada encima de la placa de baba (se acomoda al centro y tiembla).
func stick(at: Vector2) -> void:
	state = State.STUCK
	_stuck_at = at
	_wobble = 0.0


func _land(p: Player) -> void:
	if p and not _landed_hit and p.global_position.distance_to(global_position) <= float(cfg["land_radius"]):
		_landed_hit = true
		p.take_hit(int(cfg["damage"]), global_position)


func _flash(seconds: float) -> void:
	_visual.flash(seconds)


func _on_death() -> void:
	_visual.scale = Vector2.ONE * float(cfg.get("escala", 1.0))
	_visual.position.y = 0.0
	_visual.set_tint(0.0)
	_visual.play("muerte", Vector2.DOWN)


func debug_shapes() -> Array:
	var shapes: Array = super()
	var c := Color(1.0, 0.3, 0.3) if state == State.AIR or state == State.LAND else Color(1.0, 0.6, 0.3, 0.4)
	shapes.append([_to if state == State.AIR else global_position, float(cfg["land_radius"]), c])
	return shapes
