class_name Pot
extends StaticBody2D
## M5.3: vasija de barro (todos los pisos; letra v del plano o sorteadas contra la pared, ver DungeonFloor._build_pots).
## Un golpe de espada o una explosión la rompe: saltan pedazos, quedan los restos en el piso y suelta un botín chico
## (DungeonFloor.pot_broken; valores en data/economia.json → vasija). Rota queda rota en esta bajada (Incursion, como
## los cofres comunes): en la próxima vuelve a estar entera.

signal broke(pot: Pot)

const TEX: Texture2D = preload("res://assets/propio/vasijas.png")
const CLAY: Array[Color] = [Color("#6e3a22"), Color("#93552e"), Color("#b8763e"), Color("#d49a5c")]

var key: String = ""
var tile: Vector2i
var broken: bool = false
var _sprite: Sprite2D
var _shards: Sprite2D
var _shape: CollisionShape2D


func _ready() -> void:
	add_to_group(&"golpeables")
	add_to_group(&"vasijas")
	collision_layer = Room.WALL_LAYER
	collision_mask = 0
	_shape = CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(18, 12)
	_shape.shape = r
	_shape.position = Vector2(0, 4)
	add_child(_shape)
	_shards = _part(Rect2(96, 0, 32, 32))
	_shards.z_index = -18
	_shards.position = Vector2(0, -4)
	_sprite = _part(Rect2(32 * (absi(tile.x * 5 + tile.y * 3) % 3), 0, 32, 32))
	_sprite.position = Vector2(0, -6)
	_sprite.flip_h = (tile.x + tile.y) % 2 == 0
	_show_broken(broken)


func _part(region: Rect2) -> Sprite2D:
	var s := Sprite2D.new()
	var at := AtlasTexture.new()
	at.atlas = TEX
	at.region = region
	s.texture = at
	add_child(s)
	return s


func _show_broken(on: bool) -> void:
	broken = on
	_sprite.visible = not on
	_shards.visible = on
	_shape.set_deferred("disabled", on)
	if on:
		remove_from_group(&"golpeables")


## La rompe (espada o explosión): pedazos que saltan, polvito y la señal del botín.
func shatter() -> void:
	if broken:
		return
	_show_broken(true)
	var p := CPUParticles2D.new()
	p.texture = DungeonFx._pixel(2)
	p.amount = 12
	p.lifetime = 0.55
	p.one_shot = true
	p.explosiveness = 1.0
	p.direction = Vector2.UP
	p.spread = 75.0
	p.initial_velocity_min = 50.0
	p.initial_velocity_max = 120.0
	p.gravity = Vector2(0, 420)
	var g := Gradient.new()
	g.colors = PackedColorArray([CLAY[3], CLAY[1]])
	p.color_ramp = g
	p.position = Vector2(0, -8)
	add_child(p)
	p.emitting = true
	DungeonFx.dust(get_parent(), Rect2(global_position - Vector2(10, 12), Vector2(20, 14)), 8)
	broke.emit(self)


func hit_point_for(_from: Vector2) -> Vector2:
	return global_position + Vector2(0, -6)


func sword_hit(_player: Node2D, _aim: Vector2, _fire: bool) -> void:
	shatter()
