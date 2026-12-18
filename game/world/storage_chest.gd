class_name StorageChest
extends StaticBody2D
## El cofre de guardado de la plaza: dibujo propio más grande que un cofre de botín y un destello que pasa por la
## cerradura cada tanto, para que se lea como algo que se usa. Abre la misma pantalla que el de la casa; R3.12b: es el
## mismo cofre (assets/propio/casa.png), y también se abre de verdad mientras se usa.

signal used

const TEX: Texture2D = preload("res://assets/propio/casa.png")
const PIECES_PATH: String = "res://data/art/casa.json"
const WALL_LAYER: int = 1

var _t: float = 0.0
var _sprite: Sprite2D


func _ready() -> void:
	name = "StorageChest"
	collision_layer = WALL_LAYER
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(40, 14)
	shape.shape = rect
	shape.position = Vector2(0, -7)
	add_child(shape)
	var sh := GroundShadow.new()
	sh.size = Vector2(46, 11)
	sh.alpha = 0.35
	sh.position = Vector2(2, -1)
	sh.show_behind_parent = true
	add_child(sh)
	var s := Sprite2D.new()
	s.texture = TEX
	s.region_enabled = true
	s.centered = false
	s.show_behind_parent = true
	add_child(s)
	_sprite = s
	set_open(false)
	var it := Interactable.new()
	it.name = "Use"
	it.verb = Interactable.Verb.OPEN
	it.reach = 30.0
	it.position = Vector2(0, 6)
	it.bubble_offset = Vector2(0, -50)
	it.used.connect(func() -> void: used.emit())
	add_child(it)


func set_open(open: bool) -> void:
	var pieces: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PIECES_PATH))["casa"]["piezas"]
	var p: Array = pieces["cofre_abierto" if open else "cofre"]
	_sprite.region_rect = Rect2(p[0], p[1], p[2], p[3])
	_sprite.position = Vector2(-float(p[2]) / 2.0, -float(p[3]) + 1.0)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


## Un destello chico en la cerradura cada tanto.
func _draw() -> void:
	var k: float = maxf(0.0, sin(_t * 1.7)) ** 6
	if k > 0.02:
		var c := Color(1.0, 0.9, 0.55, k)
		draw_rect(Rect2(-3, -21, 2, 2), c)
		draw_rect(Rect2(-5, -20, 6, 1), Color(c, k * 0.5))
		draw_rect(Rect2(-2, -23, 1, 6), Color(c, k * 0.5))
