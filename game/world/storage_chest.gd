class_name StorageChest
extends StaticBody2D
## El cofre de guardado de la plaza (el de tu casa es el baúl del interior): un baúl con zunchos y un brillo dorado
## que respira en la cerradura, para que se lea como algo que se usa. Abre la misma pantalla que el de la casa.

signal used

const TEX: Texture2D = preload("res://assets/lpc/tiles/baul.png")
const WALL_LAYER: int = 1

var _t: float = 0.0


func _ready() -> void:
	name = "StorageChest"
	collision_layer = WALL_LAYER
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(28, 12)
	shape.shape = rect
	shape.position = Vector2(0, -6)
	add_child(shape)
	var sh := GroundShadow.new()
	sh.size = Vector2(32, 9)
	sh.alpha = 0.35
	sh.position = Vector2(2, -1)
	sh.show_behind_parent = true
	add_child(sh)
	var s := Sprite2D.new()
	s.texture = TEX
	s.region_enabled = true
	s.region_rect = Rect2(0, 0, 32, 32)
	s.centered = false
	s.position = Vector2(-16, -30)
	s.show_behind_parent = true
	add_child(s)
	var it := Interactable.new()
	it.name = "Use"
	it.verb = Interactable.Verb.OPEN
	it.reach = 30.0
	it.position = Vector2(0, 6)
	it.bubble_offset = Vector2(0, -44)
	it.used.connect(func() -> void: used.emit())
	add_child(it)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


## Un destello chico en la cerradura cada tanto.
func _draw() -> void:
	var k: float = maxf(0.0, sin(_t * 1.7)) ** 6
	if k > 0.02:
		var c := Color(1.0, 0.9, 0.55, k)
		draw_rect(Rect2(-1, -19, 2, 2), c)
		draw_rect(Rect2(-3, -18, 6, 1), Color(c, k * 0.5))
		draw_rect(Rect2(0, -21, 1, 6), Color(c, k * 0.5))
