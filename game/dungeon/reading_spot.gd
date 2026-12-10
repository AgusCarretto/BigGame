class_name ReadingSpot
extends StaticBody2D
## M5.4a: algo para leer en el piso 5 (camara.png). `kind`:
## - "nota" (letra m): la mochila de Simón frente a la puerta del jefe, con su nota (historia.md §11.9).
## - "firma" (letra f): la piedra con "Carretto Inc." y una baba dibujada (easter egg del piso 5, mazmorra-zona1.md §8).
## Tocarla emite `read`; Main muestra el texto.

signal read(kind: String)

const TEX: Texture2D = preload("res://assets/propio/camara.png")
const REGIONS: Dictionary = {"nota": Rect2(64, 0, 32, 32), "firma": Rect2(96, 0, 32, 32)}

var kind: String = "nota"


func _ready() -> void:
	collision_layer = Room.WALL_LAYER
	collision_mask = 0
	var shape := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(22, 10)
	shape.shape = r
	shape.position = Vector2(0, -4)
	add_child(shape)
	var sh := GroundShadow.new()
	sh.size = Vector2(28, 8)
	sh.alpha = 0.3
	sh.moves = false
	sh.show_behind_parent = true
	add_child(sh)
	var s := Sprite2D.new()
	s.texture = TEX
	s.region_enabled = true
	s.region_rect = REGIONS.get(kind, REGIONS["nota"])
	s.centered = false
	s.position = Vector2(-16, -30)
	s.show_behind_parent = true
	add_child(s)
	var use := Interactable.new()
	use.name = "Use"
	use.verb = Interactable.Verb.READ if kind == "firma" else Interactable.Verb.LOOK
	use.reach = 36.0
	use.position = Vector2(0, 10)
	use.bubble_offset = Vector2(0, -44)
	use.used.connect(func() -> void: read.emit(kind))
	add_child(use)
