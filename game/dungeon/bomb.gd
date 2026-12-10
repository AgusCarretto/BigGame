class_name Bomb
extends Node2D
## Una bomba puesta en el piso (M5.2, mazmorra-zona1.md §7). La mecha chisporrotea, la bomba titila en rojo cada vez
## más rápido y a los "mecha" segundos (data/puzzles.json, "bomba") explota: DungeonFloor.explode(pos, "bomba") rompe
## paredes agrietadas y rocas, prende antorchas, lastima (también al jugador, poquito), le baja el escudo al Capitán y
## hace salir al gusano de abajo de la tierra. Otra explosión cerca la hace explotar enseguida.

signal boom(at: Vector2)

const TEX: Texture2D = preload("res://assets/propio/bomba.png")
const HOP: float = 0.16

var fuse: float = 1.5
var _left: float = 1.5
var _t: float = 0.0
var _done: bool = false
var _sprite: Sprite2D
var _sparks: CPUParticles2D


func _ready() -> void:
	add_to_group(&"bombs")
	_left = fuse
	var shadow := Node2D.new()
	shadow.name = "Shadow"
	shadow.z_index = -1
	shadow.draw.connect(func() -> void:
		shadow.draw_set_transform(Vector2(0, 0), 0.0, Vector2(1.0, 0.45))
		shadow.draw_circle(Vector2.ZERO, 6.0, Color(0, 0, 0, 0.35))
		shadow.draw_set_transform(Vector2.ZERO))
	add_child(shadow)
	_sprite = Sprite2D.new()
	_sprite.name = "Sprite"
	var at := AtlasTexture.new()
	at.atlas = TEX
	at.region = Rect2(0, 0, 16, 16)
	_sprite.texture = at
	_sprite.position = Vector2(0, -8)
	add_child(_sprite)
	_sparks = CPUParticles2D.new()
	_sparks.name = "Fuse"
	_sparks.position = Vector2(4, -16)
	_sparks.amount = 10
	_sparks.lifetime = 0.3
	_sparks.direction = Vector2.UP
	_sparks.spread = 70.0
	_sparks.initial_velocity_min = 18.0
	_sparks.initial_velocity_max = 40.0
	_sparks.gravity = Vector2(0, 90)
	_sparks.scale_amount_min = 1.0
	_sparks.scale_amount_max = 1.0
	_sparks.color_ramp = _spark_ramp()
	_sparks.local_coords = false
	add_child(_sparks)


static func _spark_ramp() -> Gradient:
	var g := Gradient.new()
	g.set_color(0, Color(1.0, 0.95, 0.7))
	g.set_color(1, Color(1.0, 0.45, 0.1, 0.0))
	return g


## Cuánto le falta (0 a 1): para los tests y la mecha.
func left() -> float:
	return _left


## Otra explosión cerca: explota enseguida (en cadena, con un pelito de retraso).
func chain(delay: float) -> void:
	_left = minf(_left, delay)


func _process(delta: float) -> void:
	if _done:
		return
	_t += delta
	_left -= delta
	var k: float = 1.0 - clampf(_left / fuse, 0.0, 1.0)
	# Al ponerla da un saltito; después titila en rojo, cada vez más rápido.
	var hop: float = -sin(clampf(_t / HOP, 0.0, 1.0) * PI) * 4.0
	var rate: float = lerpf(2.5, 12.0, k * k)
	var hot: bool = sin(_t * rate * TAU) > (0.2 - k * 0.6)
	(_sprite.texture as AtlasTexture).region = Rect2(16 if hot else 0, 0, 16, 16)
	var shake: float = (1.0 if int(_t * 30.0) % 2 == 0 else -1.0) if _left < 0.35 else 0.0
	_sprite.position = Vector2(shake, roundf(-8.0 + hop))
	_sparks.position = Vector2(4 + shake, roundf(-16.0 + hop))
	if _left <= 0.0:
		_done = true
		boom.emit(global_position)
		queue_free()
