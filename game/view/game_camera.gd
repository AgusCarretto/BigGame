class_name GameCamera
extends Camera2D
## Cámara del juego: sigue al blanco con suavizado (usando la posición interpolada de la física, así no tiembla en
## pantallas de 90/120 Hz), se adelanta un poco hacia donde camina, queda dentro de la sala y suma sacudida y
## empujones. Mide el tiempo con reloj real: durante la pausa del golpe la cámara sigue viva.

var target: Node2D
var area: Rect2 = Rect2(-1e6, -1e6, 2e6, 2e6)
var smoothing: float = 9.0
var lead: float = 10.0
var kick_return: float = 14.0
var reduce_effects: bool = false
## M5.4b: algo que también tiene que verse (el Rey en su pelea, el sello en el remate). La cámara se corre hacia ahí
## `focus_weight` de la distancia, sin dejar al jugador afuera de la pantalla (FOCUS_MAX).
var focus: Node2D
var focus_weight: float = 0.0
## Mirar solo el foco, sin el límite (la presentación del Rey, la rotura del sello).
var focus_full: bool = false
const FOCUS_MAX: Vector2 = Vector2(200, 100)
## R3.0: una línea del mundo (el tope del trono) que tiene que quedar debajo de la barra del jefe (HUD_BAND px de
## pantalla), mientras el jugador no quede a más de PLAYER_ABOVE px debajo del centro. INF: nada.
var keep_below_hud: float = INF
const HUD_BAND: float = 48.0
const PLAYER_ABOVE: float = 120.0

var _pos: Vector2
var _kick: Vector2 = Vector2.ZERO
var _shake_amount: float = 0.0
var _shake_until_ms: int = 0
var _shake_len_ms: int = 1
var _last_us: int = 0
var _ready_pos: bool = false
## Deslizamiento a otra sala (mazmorra): desde dónde, cuánto lleva y cuánto dura.
## R3.9b: primer plano de un premio (0: nada, 1: del todo), lo maneja RewardScene durante la pausa.
var close_k: float = 0.0
var _slide_from: Vector2
var _slide_t: float = -1.0
var _slide_len: float = 0.3


func _init() -> void:
	# Con interpolación de física la cámara tiene que procesarse en el paso de física (desde antes de entrar al árbol).
	process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS


func _ready() -> void:
	position_smoothing_enabled = false
	var feel: Dictionary = CombatData.player()["feel"]
	smoothing = float(feel["camera_smoothing"])
	lead = float(feel["camera_lead"])
	kick_return = float(feel["kick_return"])
	_last_us = Time.get_ticks_usec()


## Cambia el área (la sala nueva) y se desliza hasta ella en seconds (sin seguir al blanco mientras tanto).
func slide_to(new_area: Rect2, seconds: float) -> void:
	_slide_from = global_position
	area = new_area
	_slide_t = 0.0
	_slide_len = maxf(0.01, seconds)


func is_sliding() -> bool:
	return _slide_t >= 0.0


## Salta al blanco sin suavizado (al empezar o reiniciar la sala).
func snap() -> void:
	_slide_t = -1.0
	if target:
		_pos = _target_point()
		_ready_pos = true
		_apply(_pos)
		reset_physics_interpolation()


func shake(amount: float, seconds: float) -> void:
	if reduce_effects:
		return
	var now: int = Time.get_ticks_msec()
	_shake_amount = maxf(_shake_amount if now < _shake_until_ms else 0.0, amount)
	_shake_len_ms = maxi(1, int(seconds * 1000.0))
	_shake_until_ms = now + _shake_len_ms


## Empujón en una dirección (vuelve solo).
func kick(v: Vector2) -> void:
	if reduce_effects:
		return
	_kick += v


func shake_offset() -> Vector2:
	return offset


## La posición se sigue en el paso de física (como el jugador): la interpolación de física suaviza a los dos
## juntos, así el personaje no tiembla contra el fondo en pantallas de 90/120 Hz.
func _physics_process(delta: float) -> void:
	if target == null or not is_instance_valid(target):
		return
	if not _ready_pos:
		snap()
	if close_k > 0.0:
		return
	var dt: float = delta if Engine.time_scale > 0.0 else 0.0
	_pos = _pos.lerp(_target_point(), 1.0 - exp(-smoothing * dt / maxf(0.01, Engine.time_scale)))
	if _slide_t >= 0.0:
		_slide_t += dt / maxf(0.01, Engine.time_scale)
		var k: float = clampf(_slide_t / _slide_len, 0.0, 1.0)
		k = k * k * (3.0 - 2.0 * k)
		global_position = _slide_from.lerp(_clamped(_pos), k)
		if _slide_t >= _slide_len:
			_slide_t = -1.0
		return
	_apply(_pos)


## Sacudida y empujón con reloj real (siguen durante la pausa del golpe).
func _process(_delta: float) -> void:
	var now_us: int = Time.get_ticks_usec()
	var dt: float = clampf((now_us - _last_us) / 1_000_000.0, 0.0, 0.1)
	_last_us = now_us
	_kick = _kick.lerp(Vector2.ZERO, 1.0 - exp(-kick_return * dt))
	var now: int = Time.get_ticks_msec()
	var shake_v := Vector2.ZERO
	if now < _shake_until_ms:
		var k: float = float(_shake_until_ms - now) / _shake_len_ms
		shake_v = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _shake_amount * k
	offset = _kick + shake_v


## R3.9b: se acerca hacia at (k de 0 a 1, zoom hasta z). Con k 0 vuelve a donde estaba. Sin interpolación: se usa
## en pausa, con la cámara procesando aparte.
func set_close_up(k: float, at: Vector2, z: float) -> void:
	close_k = clampf(k, 0.0, 1.0)
	zoom = Vector2.ONE * lerpf(1.0, z, close_k)
	if close_k <= 0.0:
		zoom = Vector2.ONE
		_apply(_pos)
	else:
		global_position = _clamped(_clamped(_pos).lerp(at, close_k))
	reset_physics_interpolation()


func _target_point() -> Vector2:
	var p: Vector2 = target.global_position + Vector2(0, -16)
	if "velocity" in target:
		# Se adelanta hasta `lead` px hacia donde camina, proporcional a la velocidad (llega al máximo a 110 px/s).
		var v: Vector2 = target.get("velocity")
		p += v / maxf(110.0, v.length()) * lead
	if focus != null and is_instance_valid(focus) and focus_weight > 0.0:
		var d: Vector2 = (focus.global_position + Vector2(0, -40) - p) * focus_weight
		p += d if focus_full else d.clamp(-FOCUS_MAX, FOCUS_MAX)
	if keep_below_hud < INF and not focus_full:
		var half_y: float = get_viewport_rect().size.y / 2.0 / zoom.y
		var want: float = keep_below_hud + half_y - HUD_BAND
		p.y = minf(p.y, maxf(want, target.global_position.y - PLAYER_ABOVE))
	return p


func _apply(p: Vector2) -> void:
	global_position = _clamped(p)


func _clamped(p: Vector2) -> Vector2:
	return clamp_to(p, area, get_viewport_rect().size / zoom)


## Dónde queda el centro de una vista de tamaño view que quiere ir a p sin salirse de area (centrada si no entra).
static func clamp_to(p: Vector2, area: Rect2, view: Vector2) -> Vector2:
	var half: Vector2 = view / 2.0
	var lo: Vector2 = area.position + half
	var hi: Vector2 = area.end - half
	var x: float = area.get_center().x if lo.x > hi.x else clampf(p.x, lo.x, hi.x)
	var y: float = area.get_center().y if lo.y > hi.y else clampf(p.y, lo.y, hi.y)
	return Vector2(x, y)
