class_name WishingWell
extends StaticBody2D
## M5.3, el pozo de los deseos del osario (letra d; secreto del piso 4): tocarlo tira una moneda (del oro que llevás) y
## suena en el fondo. Cada tantas monedas pasa algo (data/secretos.json → pozo_deseos): al final, una moneda vieja de
## oro sube del agua. Main lleva la cuenta (Progress.secrets) y dice qué pasó.

signal used(w: WishingWell)

const TEX: Texture2D = preload("res://assets/propio/pozo_deseos.png")

var _use: Interactable
var _ripple: float = 0.0


func _ready() -> void:
	add_to_group("pozo_deseos")
	collision_layer = Room.WALL_LAYER
	collision_mask = 0
	var shape := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(36, 16)
	shape.shape = r
	shape.position = Vector2(0, -8)
	add_child(shape)
	var sh := GroundShadow.new()
	sh.size = Vector2(44, 12)
	sh.alpha = 0.3
	sh.moves = false
	sh.show_behind_parent = true
	add_child(sh)
	var s := Sprite2D.new()
	s.texture = TEX
	s.centered = false
	s.position = Vector2(-24, -44)
	s.show_behind_parent = true
	add_child(s)
	_use = Interactable.new()
	_use.name = "Use"
	_use.verb = Interactable.Verb.TOUCH
	_use.reach = 40.0
	_use.position = Vector2(0, 12)
	_use.bubble_offset = Vector2(0, -60)
	_use.used.connect(func() -> void: used.emit(self))
	add_child(_use)


## Una onda en el agua (la moneda cayó).
func splash() -> void:
	_ripple = 1.0


func _process(delta: float) -> void:
	if _ripple > 0.0:
		_ripple = maxf(0.0, _ripple - delta * 1.2)
		queue_redraw()


func _draw() -> void:
	if _ripple <= 0.0:
		return
	var k: float = 1.0 - _ripple
	var c := Vector2(0, -15)
	var rx: float = 3.0 + k * 10.0
	var pts := PackedVector2Array()
	for i: int in 17:
		var a: float = TAU * i / 16.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * rx * 0.55))
	draw_polyline(pts, Color(0.75, 0.9, 1.0, 0.7 * _ripple), 1.0)
