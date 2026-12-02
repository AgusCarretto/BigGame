class_name StorageChest
extends StaticBody2D
## El cofre de guardado de la plaza (el de tu casa es el baúl del interior): dibujo propio más grande que un cofre de
## botín (assets/propio/cofre_aldea.png) y un destello que pasa por la cerradura cada tanto, para que se lea como algo
## que se usa. Abre la misma pantalla que el de la casa.

signal used

const TEX: Texture2D = preload("res://assets/propio/cofre_aldea.png")
const WALL_LAYER: int = 1

var _t: float = 0.0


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
	s.centered = false
	s.position = Vector2(-24, -38)
	s.show_behind_parent = true
	add_child(s)
	var it := Interactable.new()
	it.name = "Use"
	it.verb = Interactable.Verb.OPEN
	it.reach = 30.0
	it.position = Vector2(0, 6)
	it.bubble_offset = Vector2(0, -50)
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
		draw_rect(Rect2(-3, -21, 2, 2), c)
		draw_rect(Rect2(-5, -20, 6, 1), Color(c, k * 0.5))
		draw_rect(Rect2(-2, -23, 1, 6), Color(c, k * 0.5))
