class_name Rock
extends StaticBody2D
## Roca de las minas (M5.2, letra r del plano): tapa el paso y la espada no la parte (rebota con una chispa y polvito).
## Solo la rompe una explosión cerca (bomba o barril). Rota queda rota para siempre (DungeonState, "roca:sala:x,y"):
## quedan los escombros en el piso.

signal struck(rock: Rock)

const TEX: Texture2D = preload("res://assets/propio/rocas.png")

var tile: Vector2i
var key: String = ""
var broken: bool = false
var _sprite: Sprite2D
var _rubble: Sprite2D
var _shape: CollisionShape2D
var _last_hit: int = -1000


func _ready() -> void:
	add_to_group(&"golpeables")
	add_to_group(&"rocas")
	collision_layer = Room.WALL_LAYER
	collision_mask = 0
	_shape = CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(28, 22)
	_shape.shape = r
	_shape.position = Vector2(0, 2)
	add_child(_shape)
	_rubble = _part(Rect2(64, 0, 32, 32))
	_rubble.z_index = -18
	_rubble.modulate = Color(1, 1, 1, 0.85)
	_sprite = _part(Rect2(32 * ((tile.x * 7 + tile.y * 3) % 2), 0, 32, 32))
	_sprite.position = Vector2(0, -4)
	_sprite.flip_h = (tile.x + tile.y) % 2 == 0
	set_broken(broken, false)


func _part(region: Rect2) -> Sprite2D:
	var s := Sprite2D.new()
	var at := AtlasTexture.new()
	at.atlas = TEX
	at.region = region
	s.texture = at
	add_child(s)
	return s


func set_broken(on: bool, fx: bool = true) -> void:
	broken = on
	_sprite.visible = not on
	_rubble.visible = on
	_shape.set_deferred("disabled", on)
	if on:
		remove_from_group(&"golpeables")
	if on and fx:
		DungeonFx.dust(get_parent(), Rect2(global_position - Vector2(16, 16), Vector2(32, 32)), 36)


func hit_point_for(_from: Vector2) -> Vector2:
	return global_position + Vector2(0, -6)


func sword_hit(_player: Node2D, _aim: Vector2, _fire: bool) -> void:
	if broken or Time.get_ticks_msec() - _last_hit < 300:
		return
	_last_hit = Time.get_ticks_msec()
	DungeonFx.dust(get_parent(), Rect2(global_position - Vector2(10, 14), Vector2(20, 12)), 6)
	struck.emit(self)
