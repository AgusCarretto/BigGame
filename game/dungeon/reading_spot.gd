class_name ReadingSpot
extends StaticBody2D
## M5.4a: algo para leer en el piso 5 (camara.png). `kind`:
## - "nota" (letra m): la mochila de Simón frente a la puerta del jefe, con su nota (historia.md §11.9).
## - "firma" (letra f): la piedra con "Carretto Inc." y una baba dibujada (easter egg del piso 5, mazmorra-zona1.md §8).
## Tocarla emite `read`; Main muestra el texto.

signal read(kind: String)

const TEX: Texture2D = preload("res://assets/propio/camara.png")
const REGIONS: Dictionary = {"nota": Rect2(64, 0, 32, 32), "firma": Rect2(160, 128, 32, 48)}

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
	s.position = Vector2(-16, -46 if kind == "firma" else -30)
	s.show_behind_parent = true
	add_child(s)
	if kind == "firma":
		_glow()
	var use := Interactable.new()
	use.name = "Use"
	use.verb = Interactable.Verb.READ if kind == "firma" else Interactable.Verb.LOOK
	use.reach = 36.0
	use.position = Vector2(0, 10)
	use.bubble_offset = Vector2(0, -44)
	use.used.connect(func() -> void: read.emit(kind))
	add_child(use)


## Pulido, ronda 2: la firma brilla apenas, para que se distinga de la pared y llame a leerla.
func _glow() -> void:
	var g := Sprite2D.new()
	g.name = "Glow"
	g.texture = FirePiece._glow()
	g.modulate = Color(1.0, 0.8, 0.45, 0.32)
	g.scale = Vector2.ONE * 0.45
	g.position = Vector2(0, -24)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	g.material = add
	g.show_behind_parent = true
	add_child(g)
	var tw := g.create_tween().set_loops()
	tw.tween_property(g, "modulate:a", 0.16, 2.2).set_trans(Tween.TRANS_SINE)
	tw.tween_property(g, "modulate:a", 0.32, 2.2).set_trans(Tween.TRANS_SINE)
