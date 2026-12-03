class_name Coin
extends Node2D
## Moneda que suelta un enemigo: salta y rebota al caer, gira, y cuando el jugador se acerca la trae un imán suave.
## Al tocarlo emite `collected(value)` y desaparece con un brillo. Con `icon` es un material: no gira, se mece.

signal collected(value: int)

const TEXTURE: Texture2D = preload("res://assets/propio/moneda.png")
const GRAVITY: float = 520.0
const SPIN_FPS: float = 10.0

var value: int = 1
## Ícono de un material (si es null, es una moneda que gira).
var icon: Texture2D
var velocity: Vector2 = Vector2.ZERO
var player: Node2D

var _height: float = 0.0
var _vz: float = 0.0
var _settled: float = 0.0
var _t: float = 0.0
var _magnet: float
var _accel: float
var _pick: float
var _done: bool = false
var _sprite: Sprite2D
var _shadow: GroundShadow


## Lanza la moneda con un salto hacia un lado al azar (`force` > 1: más lejos y más alto, para los jefes).
func launch(dir: Vector2, force: float = 1.0) -> void:
	velocity = dir * randf_range(20.0, 50.0) * force
	_vz = randf_range(90.0, 140.0) * sqrt(force)
	_height = 6.0


func _ready() -> void:
	var e: Dictionary = Progress.econ()
	_magnet = float(e["iman_radio"])
	_accel = float(e["iman_aceleracion"])
	_pick = float(e["recoger_radio"])
	_shadow = GroundShadow.new()
	_shadow.size = Vector2(8, 3)
	_shadow.alpha = 0.35
	add_child(_shadow)
	_sprite = Sprite2D.new()
	if icon:
		_sprite.texture = icon
		_shadow.size = Vector2(12, 4)
	else:
		_sprite.texture = TEXTURE
		_sprite.hframes = 4
	add_child(_sprite)
	_t = randf()


func _physics_process(delta: float) -> void:
	if _done:
		return
	_t += delta
	if icon == null:
		_sprite.frame = int(_t * SPIN_FPS) % 4
	# Salto y rebote en el piso.
	if _height > 0.0 or _vz > 0.0:
		_vz -= GRAVITY * delta
		_height += _vz * delta
		if _height <= 0.0:
			_height = 0.0
			_vz = -_vz * 0.4 if absf(_vz) > 40.0 else 0.0
			velocity *= 0.5
	else:
		_settled += delta
		velocity = velocity.move_toward(Vector2.ZERO, 200.0 * delta)
	if player and is_instance_valid(player) and _settled > 0.15:
		var to: Vector2 = player.global_position - global_position
		if to.length() <= _pick:
			_collect()
			return
		if to.length() <= _magnet:
			velocity = velocity.move_toward(to.normalized() * 260.0, _accel * delta)
	position += velocity * delta
	_sprite.position.y = (-5.0 if icon == null else -8.0 + roundf(sin(_t * 4.0))) - _height
	_shadow.scale_factor = clampf(1.0 - _height / 40.0, 0.5, 1.0)


func _collect() -> void:
	_done = true
	collected.emit(value)
	var t := create_tween()
	t.tween_property(_sprite, "position:y", _sprite.position.y - 10.0, 0.18).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(self, "modulate:a", 0.0, 0.18)
	t.tween_callback(queue_free)


## Monedas para un total de oro: hasta `max_coins`, con el valor repartido.
static func split(total: int, max_coins: int) -> Array[int]:
	var out: Array[int] = []
	if total <= 0:
		return out
	var n: int = clampi(total, 1, max_coins)
	for i in n:
		out.append(total / n + (1 if i < total % n else 0))
	return out
