class_name Dummy
extends Enemy
## Muñeco de práctica: vida infinita, no se mueve ni ataca. Cuenta los toques de ataque del jugador cerca suyo
## y los golpes que le acertó, y lo muestra arriba de la cabeza. Se sacude un poco con cada golpe.

const COUNT_RADIUS: float = 80.0

var taps: int = 0
var hits: int = 0

var _shake: float = 0.0
@onready var _visual: SheetVisual = $Visual
@onready var _label: Label = $Stats


func _ready() -> void:
	super()
	collision_layer = WALL_LAYER | ENEMY_LAYER # no se corre al chocarlo
	_visual.build("muneco")
	_visual.play("quieto")
	_update_label()


## Lo llama Main con cada toque de ataque del jugador.
func count_tap(player_pos: Vector2) -> void:
	if player_pos.distance_to(global_position) <= COUNT_RADIUS:
		taps += 1
		_update_label()


func reset_counts() -> void:
	taps = 0
	hits = 0
	_update_label()


func apply_hit(damage: int, from: Vector2, _knockback: float) -> void:
	hits += 1
	_health.setup(int(cfg["max_hp"])) # vida infinita
	_flash(float(_feel["flash_time"]))
	_shake = 1.0
	damaged.emit(damage)
	_update_label()


func _think(delta: float) -> void:
	velocity = Vector2.ZERO
	knock = Vector2.ZERO
	_shake = move_toward(_shake, 0.0, delta * 5.0)
	_visual.position.x = round(sin(_shake * 40.0) * 2.0 * _shake)


func _flash(seconds: float) -> void:
	_visual.flash(seconds)


func _update_label() -> void:
	if _label:
		_label.text = tr("DUMMY_STATS") % [hits, taps]
