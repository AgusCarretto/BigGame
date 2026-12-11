class_name Bat
extends Enemy
## Murciélago: duerme colgado hasta ver al jugador; después revolotea alrededor de forma errática, avisa (se
## frena y brilla en rojo), se lanza en línea recta hacia donde estaba el jugador, pega si lo toca y se aleja.
## Vuela: su sombra queda en el piso y el cuerpo va más arriba. Poca vida, sin resistencia al retroceso.

enum State { SLEEP, HOVER, WINDUP, DIVE, RETREAT }

var state: State = State.SLEEP
var _timer: float = 0.0
var _cooldown: float = 0.0
var _t: float = 0.0
var _dive_dir: Vector2 = Vector2.DOWN
var _hit_this_dive: bool = false
var _noise := FastNoiseLite.new()

@onready var _visual: SheetVisual = $Visual
@onready var _shadow: GroundShadow = $Shadow


func _ready() -> void:
	super()
	collision_mask = WALL_LAYER # vuela: no lo frenan el jugador ni otros enemigos
	_visual.build("murcielago")
	_visual.play("colgado", Vector2.DOWN)
	_noise.seed = randi()
	_noise.frequency = 0.8
	_t = randf() * 10.0
	# R2.2: contorno para que se lea contra el piso y una sombra más firme debajo.
	_visual.set_outline(float(cfg.get("outline", 1.0)))
	_visual.modulate = Color(1.3, 1.22, 1.3)
	_shadow.size = Vector2(18, 6)
	_shadow.alpha = 0.5


func _think(delta: float) -> void:
	_t += delta
	_timer -= delta
	_cooldown -= delta
	var p: Player = target()
	var to: Vector2 = (p.global_position - global_position) if p else Vector2.ZERO
	var height: float = float(cfg["hover_height"])
	match state:
		State.SLEEP:
			velocity = Vector2.ZERO
			height = 4.0
			if p and to.length() <= float(cfg["sight"]):
				state = State.HOVER
				_cooldown = float(cfg["cooldown"]) * 0.5
		State.HOVER:
			if p == null:
				velocity = velocity.move_toward(Vector2.ZERO, 300.0 * delta)
			else:
				# Ronda alrededor del jugador a orbit_radius, con un desvío errático.
				var want: Vector2 = p.global_position - to.normalized() * float(cfg["orbit_radius"])
				var wobble := Vector2(_noise.get_noise_1d(_t * 3.0), _noise.get_noise_1d(_t * 3.0 + 50.0)) * 70.0
				var desired: Vector2 = ((want - global_position) * 2.0 + wobble).limit_length(float(cfg["speed"]))
				velocity = velocity.move_toward(desired, 400.0 * delta)
				if _cooldown <= 0.0 and to.length() < float(cfg["orbit_radius"]) * 1.6:
					state = State.WINDUP
					_timer = float(cfg["windup"])
			_visual.play("vuelo", to if to != Vector2.ZERO else velocity)
		State.WINDUP:
			velocity = velocity.move_toward(Vector2.ZERO, 600.0 * delta)
			var k: float = 1.0 - clampf(_timer / float(cfg["windup"]), 0.0, 1.0)
			_visual.set_tint(0.55 * k)
			_visual.play("ataque", to, 0.6, false)
			if _timer <= 0.0:
				_visual.set_tint(0.0)
				state = State.DIVE
				_timer = float(cfg["dive_time"])
				_dive_dir = to.normalized() if to.length() > 1.0 else Vector2.DOWN
				_hit_this_dive = false
		State.DIVE:
			velocity = _dive_dir * float(cfg["dive_speed"])
			height = float(cfg["hover_height"]) * 0.45
			_visual.play("vuelo", _dive_dir, 2.0)
			if p and not _hit_this_dive and to.length() <= float(cfg["contact_radius"]):
				_hit_this_dive = true
				p.take_hit(int(cfg["damage"]), global_position)
			if _timer <= 0.0 or get_slide_collision_count() > 0:
				state = State.RETREAT
				_timer = float(cfg["retreat_time"])
		State.RETREAT:
			var away: Vector2 = -to.normalized() if to.length() > 1.0 else -_dive_dir
			velocity = velocity.move_toward(away * float(cfg["retreat_speed"]), 600.0 * delta)
			_visual.play("vuelo", velocity)
			if _timer <= 0.0:
				state = State.HOVER
				_cooldown = float(cfg["cooldown"])
	# El cuerpo vuela (con un vaivén) y la sombra queda en el piso.
	_visual.position.y = lerpf(_visual.position.y, -height + sin(_t * 7.0) * 1.5, 1.0 - exp(-12.0 * delta))
	_shadow.scale_factor = clampf(1.1 - (-_visual.position.y) / 40.0, 0.5, 1.0)


func _on_return_home() -> void:
	super()
	_visual.play("colgado", Vector2.DOWN)


func _flash(seconds: float) -> void:
	_visual.flash(seconds)


func _on_death() -> void:
	_visual.set_tint(0.0)
	_visual.play("muerte", Vector2.DOWN)
	create_tween().tween_property(_visual, "position:y", 0.0, 0.3).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)


func debug_shapes() -> Array:
	var shapes: Array = super()
	shapes.append([global_position, float(cfg["contact_radius"]), Color(1.0, 0.3, 0.3) if state == State.DIVE else Color(1.0, 0.6, 0.3, 0.5)])
	return shapes
