class_name RockWorm
extends Enemy
## Gusano de roca (M5.2, mazmorra-zona1.md §10; letra g): vive bajo tierra en las minas.
## - Bajo tierra (burrowed): no se ve ni se le puede pegar; un montoncito de tierra con piedritas que saltan lo delata
##   mientras se acerca al jugador.
## - Aviso: se queda quieto debajo de donde estaba el jugador y el piso se raja (grietas que crecen sobre una mancha
##   roja); al terminar el aviso sale de golpe y pega a quien esté encima.
## - Arriba: se queda un rato afuera, vulnerable; si el jugador está cerca, muerde (se echa atrás en rojo, se lanza).
##   Después se vuelve a meter.
## - Una explosión cerca mientras está abajo lo saca aturdido (las bombas sirven contra él).
## Números en data/enemies.json ("gusano"; el élite, "gusano_grande", hereda todo esto: BigWorm).

## Salió del piso en esa posición (radio del golpe): polvo y sacudida en Main.
signal emerged(at: Vector2, radius: float)

enum State { UNDER, WARN, EMERGE, UP, BITE, DIVE, STUN }

const WARN_COLOR: Color = Color(1.0, 0.28, 0.18)
const CRACK: Color = Color(0.1, 0.06, 0.05)
const DIRT: Array[Color] = [Color(0.27, 0.2, 0.15), Color(0.4, 0.31, 0.24), Color(0.55, 0.44, 0.34)]
const EMERGE_TIME: float = 0.4
const DIVE_TIME: float = 0.35
const BITE_FRAMES: float = 0.33

var state: State = State.UNDER
var spot: Vector2
var sheet: String = "gusano"
## Cuántas grietas salen del centro del aviso, y cuánto escala el dibujo (el élite es el doble).
var crack_rays: int = 6
var size_k: float = 1.0
var _timer: float = 0.0
var _len: float = 1.0
var _t: float = 0.0
var _bit: bool = false
var _bite_cd: float = 0.0
var _crack_lines: Array = []
## Surco que deja bajo tierra: [posición global, momento] cada TRAIL_STEP segundos.
var _trail: Array = []
const TRAIL_STEP: float = 0.08
const TRAIL_LIFE: float = 0.9
var _visual: SheetVisual
var _mound: Node2D
var _cracks: Node2D


func _init() -> void:
	enemy_id = "gusano"
	death_color = Color(0.6, 0.5, 0.42)
	_mound = Node2D.new()
	_mound.name = "Mound"
	_mound.z_index = -1
	_mound.draw.connect(_draw_mound)
	add_child(_mound)
	_cracks = Node2D.new()
	_cracks.name = "Cracks"
	_cracks.z_index = -1
	_cracks.top_level = true
	_cracks.draw.connect(_draw_cracks)
	add_child(_cracks)
	_visual = SheetVisual.new()
	_visual.name = "Visual"
	add_child(_visual)


func _ready() -> void:
	super()
	_add_feet()
	_visual.build(sheet)
	_visual.set_outline(1.0)
	_go_under(float(cfg["primera_espera"]))


func _add_feet() -> void:
	var feet := CollisionShape2D.new()
	feet.name = "Feet"
	var circle := CircleShape2D.new()
	circle.radius = 9.0 * size_k
	feet.shape = circle
	feet.position = Vector2(0, -4) * size_k
	add_child(feet)


func get_visual() -> SheetVisual:
	return _visual


## Cuánto falta para que salga (0 recién empieza el aviso, 1 sale).
func progress() -> float:
	return 1.0 - clampf(_timer / _len, 0.0, 1.0) if state == State.WARN else 0.0


func _set_burrowed(on: bool) -> void:
	burrowed = on
	collision_layer = 0 if on else ENEMY_LAYER
	collision_mask = WALL_LAYER if on else (WALL_LAYER | PLAYER_LAYER | ENEMY_LAYER)
	_visual.visible = not on


func _go_under(wait: float) -> void:
	state = State.UNDER
	_set_burrowed(true)
	_timer = wait


## R3.0: al salir el jugador de la sala, vuelve bajo tierra a su lugar.
func _on_return_home() -> void:
	_crack_lines = []
	_cracks.queue_redraw()
	_visual.set_tint(0.0)
	_go_under(float(cfg["primera_espera"]))


func _begin_warn(at: Vector2, seconds: float) -> void:
	state = State.WARN
	spot = at
	_len = seconds
	_timer = seconds
	_crack_lines = _make_cracks()


func _emerge() -> void:
	global_position = spot
	reset_physics_interpolation()
	_set_burrowed(false)
	state = State.EMERGE
	_timer = EMERGE_TIME
	var p: Player = target()
	var radius: float = float(cfg["sale_radio"])
	if p and p.global_position.distance_to(spot) <= radius:
		# El golpe lo tira hacia afuera (hacia abajo si estaba justo encima): nunca queda metido en el cuerpo.
		var away: Vector2 = p.global_position - spot
		p.take_hit(int(cfg["sale_dano"]), spot - (away.normalized() if away.length() > 3.0 else Vector2.UP) * 10.0)
	emerged.emit(spot, radius)


func _think(delta: float) -> void:
	_t += delta
	_timer -= delta
	_bite_cd = maxf(0.0, _bite_cd - delta)
	if state == State.UNDER and (_trail.is_empty() or _t - float(_trail[-1][1]) >= TRAIL_STEP):
		_trail.append([global_position, _t])
		if _trail.size() > 12:
			_trail.pop_front()
	_mound.queue_redraw()
	_cracks.queue_redraw()
	var p: Player = target()
	var to: Vector2 = (p.global_position - global_position) if p else Vector2.ZERO
	match state:
		State.UNDER:
			_under(p, to)
		State.WARN:
			# Abajo, termina de acomodarse justo debajo de las grietas.
			velocity = (spot - global_position) / maxf(_timer, 0.05)
			if _timer <= 0.0:
				_emerge()
		State.EMERGE:
			velocity = Vector2.ZERO
			var k: float = 1.0 - clampf(_timer / EMERGE_TIME, 0.0, 1.0)
			_visual.show_frame("salir", mini(int(k * 5.0), 4))
			if _timer <= 0.0:
				_on_up()
		State.UP:
			velocity = Vector2.ZERO
			_visual.play("quieto")
			_up(p, to)
		State.BITE:
			velocity = Vector2.ZERO
			_bite(p, to)
		State.DIVE:
			velocity = Vector2.ZERO
			var k: float = 1.0 - clampf(_timer / DIVE_TIME, 0.0, 1.0)
			_visual.show_frame("salir", 4 - mini(int(k * 5.0), 4))
			if _timer <= 0.0:
				_go_under(float(cfg["bajo_tiempo"]))
		State.STUN:
			velocity = Vector2.ZERO
			_visual.show_frame("quieto", 0)
			_visual.position.x = roundf(sin(_t * 40.0) * 1.0)
			if _timer <= 0.0:
				_visual.position.x = 0.0
				_visual.set_tint(0.0)
				state = State.UP
				_timer = 0.8


## Bajo tierra: va hacia el jugador; cuando está cerca (y pasó la espera), avisa donde está el jugador.
func _under(p: Player, to: Vector2) -> void:
	if p == null or to.length() > float(cfg["sight"]):
		velocity = Vector2.ZERO
		return
	velocity = to.normalized() * float(cfg["bajo_velocidad"]) if to.length() > 4.0 else Vector2.ZERO
	if _timer <= 0.0 and to.length() <= float(cfg["sale_cerca"]):
		_begin_warn(p.global_position, float(cfg["aviso"]))


func _on_up() -> void:
	state = State.UP
	_timer = float(cfg["arriba"])
	_visual.play("quieto")


func _up(p: Player, to: Vector2) -> void:
	if p and to.length() <= float(cfg["morder_alcance"]) and _bite_cd <= 0.0:
		state = State.BITE
		_timer = float(cfg["windup"]) + BITE_FRAMES
		_len = _timer
		_bit = false
		return
	if _timer <= 0.0:
		state = State.DIVE
		_timer = DIVE_TIME


## Mordida: se echa atrás en rojo (windup), se lanza (pega si el jugador sigue a tiro) y vuelve.
func _bite(p: Player, to: Vector2) -> void:
	var windup: float = float(cfg["windup"])
	var elapsed: float = _len - _timer
	if elapsed < windup:
		_visual.show_frame("morder", 0 if elapsed < windup * 0.5 else 1)
		_visual.set_tint(0.5 * elapsed / windup, WARN_COLOR)
		return
	_visual.set_tint(0.0)
	var f: int = 2 + mini(int((elapsed - windup) / BITE_FRAMES * 2.0), 1)
	_visual.show_frame("morder", f)
	if not _bit:
		_bit = true
		if p and to.length() <= float(cfg["morder_alcance"]) + 4.0:
			p.take_hit(int(cfg["damage"]), global_position)
	if _timer <= 0.0:
		_bite_cd = 0.6
		state = State.UP
		_timer = maxf(0.4, float(cfg["arriba"]) * 0.5)


## Una explosión cerca: si estaba abajo, sale aturdido (al lado de la bomba no hay donde esconderse).
func bombed(_at: Vector2) -> void:
	if _dead or not state in [State.UNDER, State.WARN]:
		return
	spot = global_position
	_emerge()
	state = State.STUN
	_timer = float(cfg["aturdido"])
	_visual.set_tint(0.35, Color(1.0, 0.95, 0.6))


func is_stunned() -> bool:
	return state == State.STUN


func apply_hit(damage: int, from: Vector2, knockback: float) -> void:
	if state == State.STUN:
		damage = roundi(damage * float(cfg.get("aturdido_dano", 1.5)))
	super(damage, from, knockback)


func _flash(seconds: float) -> void:
	_visual.flash(seconds)


func _on_death() -> void:
	_set_burrowed(false)
	_visual.position = Vector2.ZERO
	_visual.set_tint(0.0)
	_visual.play("muerte")
	_cracks.queue_redraw()
	_mound.queue_redraw()


# --- Dibujo ---

## Grietas del aviso: rayos quebrados desde el centro (al azar en cada aviso), de 0 a su largo con el progreso.
func _make_cracks() -> Array:
	var out: Array = []
	var radius: float = float(cfg["sale_radio"])
	for i: int in crack_rays:
		var a: float = TAU * (float(i) + randf_range(-0.3, 0.3)) / crack_rays
		var pts: Array[Vector2] = [Vector2.ZERO]
		var segs: int = 3
		for s: int in segs:
			a += randf_range(-0.5, 0.5)
			var r: float = radius * (float(s + 1) / segs) * randf_range(0.8, 1.05)
			pts.append(Vector2(cos(a) * r, sin(a) * r * 0.5).round())
		out.append(pts)
	return out


## El montoncito que se mueve bajo tierra: tierra removida con piedritas que saltan.
func _draw_mound() -> void:
	if _dead or state != State.UNDER:
		return
	var k: float = size_k
	# Pulido M5.2: antes era una mancha plana que se confundía con las del piso. Ahora deja un surco de tierra removida
	# detrás y el montículo tiene volumen (sombra, cuerpo, cima clara y contorno), con un temblor mientras avanza.
	var now: float = _t
	for p: Array in _trail:
		var age: float = now - float(p[1])
		if age < TRAIL_LIFE:
			var a: float = 0.45 * (1.0 - age / TRAIL_LIFE)
			var at: Vector2 = (to_local(p[0]) - Vector2(2, 1) * k).round()
			_mound.draw_rect(Rect2(at, Vector2(4, 2) * k), Color(DIRT[0], a))
	var wob: float = roundf(sin(_t * 18.0)) * 0.5
	_mound.draw_set_transform(Vector2(wob, 0), 0.0, Vector2(1.0, 0.5))
	_mound.draw_circle(Vector2(1, 2) * k, 9.0 * k, Color(0.0, 0.0, 0.0, 0.3))
	_mound.draw_circle(Vector2.ZERO, 8.0 * k, Color(0.12, 0.09, 0.07, 0.9))
	_mound.draw_circle(Vector2.ZERO, 7.0 * k, DIRT[1])
	_mound.draw_circle(Vector2(-1.5, -2) * k, 4.0 * k, DIRT[2])
	_mound.draw_set_transform(Vector2.ZERO)
	for i: int in 3:
		var ph: float = fmod(_t * 3.0 + i * 0.33, 1.0)
		var at := Vector2((i - 1) * 4.0 * k, -2.0 - sin(ph * PI) * 5.0 * k).round()
		_mound.draw_rect(Rect2(at, Vector2(2, 2) * k), DIRT[2])


func _draw_cracks() -> void:
	if _dead or state != State.WARN:
		return
	var k: float = progress()
	var radius: float = float(cfg["sale_radio"])
	_cracks.draw_set_transform(spot, 0.0, Vector2(1.0, 0.5))
	_cracks.draw_circle(Vector2.ZERO, radius, Color(WARN_COLOR, 0.1 + 0.12 * k))
	_cracks.draw_arc(Vector2.ZERO, radius, 0.0, TAU, 36, Color(WARN_COLOR, 0.35 + 0.4 * k), 1.0)
	_cracks.draw_set_transform(Vector2.ZERO)
	var w: float = 2.0 if size_k > 1.0 else 1.0
	for line: Array in _crack_lines:
		var pts: Array = line
		var n: int = pts.size() - 1
		var reach: float = k * n
		for s: int in n:
			if reach <= s:
				break
			var a: Vector2 = spot + (pts[s] as Vector2)
			var b: Vector2 = spot + (pts[s + 1] as Vector2)
			var part: float = clampf(reach - s, 0.0, 1.0)
			_cracks.draw_line(a, a.lerp(b, part).round(), CRACK, w)
	# Piedritas que saltan en el centro cuando está por salir.
	if k > 0.55:
		for i: int in 4:
			var ph: float = fmod(_t * 4.0 + i * 0.25, 1.0)
			var at := spot + Vector2((i - 1.5) * 5.0 * size_k, -sin(ph * PI) * 6.0 * size_k).round()
			_cracks.draw_rect(Rect2(at, Vector2(2, 2)), DIRT[2])
