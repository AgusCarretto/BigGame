class_name CrownedSlime
extends Enemy
## La baba coronada (M5.2, mazmorra-zona1.md §9, secreto del piso 3; letra c): una baba chiquita con una corona que
## no pega: cuando te acercás huye a saltitos rápidos, cambiando de dirección. Si la alcanzás, un golpe y deja caer
## la corona (cosmético "corona_baba"; Main la guarda y no vuelve a aparecer).

signal crown_dropped(at: Vector2)

const HOP_TIME: float = 0.28
const HOP_HEIGHT: float = 9.0
const GOLD: Array[Color] = [Color("#6a4a12"), Color("#b8841e"), Color("#f0c040"), Color("#fff0a0")]
const GEM: Color = Color("#d8405a")

var _visual: SheetVisual
var _crown: Node2D
var _timer: float = 0.0
var _hop: float = -1.0
var _from: Vector2
var _to: Vector2
var _t: float = 0.0


func _init() -> void:
	enemy_id = "coronada"
	death_color = Color(0.55, 0.9, 0.6)
	var feet := CollisionShape2D.new()
	feet.name = "Feet"
	var circle := CircleShape2D.new()
	circle.radius = 6.0
	feet.shape = circle
	feet.position = Vector2(0, -3)
	add_child(feet)
	_visual = SheetVisual.new()
	_visual.name = "Visual"
	add_child(_visual)
	_crown = Node2D.new()
	_crown.name = "Crown"
	_crown.draw.connect(_draw_crown)
	_visual.add_child(_crown)


func _ready() -> void:
	super()
	_visual.build("baba")
	_visual.set_outline(1.0)
	_visual.play("quieta")


func get_visual() -> SheetVisual:
	return _visual


func _think(delta: float) -> void:
	_t += delta
	_timer -= delta
	_crown.queue_redraw()
	var p: Player = target()
	if _hop >= 0.0:
		_hop += delta / HOP_TIME
		var k: float = clampf(_hop, 0.0, 1.0)
		velocity = (_to - _from) / HOP_TIME
		_visual.position.y = roundf(-sin(k * PI) * HOP_HEIGHT)
		_visual.show_frame("salto", 1 + mini(int(k * 4.0), 3))
		if _hop >= 1.0:
			_hop = -1.0
			_visual.position.y = 0.0
			_timer = randf_range(0.12, 0.3)
		return
	velocity = Vector2.ZERO
	_visual.play("quieta")
	if p == null or _timer > 0.0:
		return
	var away: Vector2 = global_position - p.global_position
	if away.length() > float(cfg["sight"]):
		return
	# Huye: lejos del jugador, con un desvío al azar (si una pared tapa, prueba otro lado).
	var dir: Vector2 = away.normalized().rotated(randf_range(-0.9, 0.9))
	for i: int in 6:
		if not test_move(global_transform, dir * float(cfg["hop_distance"])):
			break
		dir = dir.rotated(PI / 3.0)
	_from = global_position
	_to = global_position + dir * float(cfg["hop_distance"])
	_hop = 0.0


func _flash(seconds: float) -> void:
	_visual.flash(seconds)


func _on_death() -> void:
	_visual.position = Vector2.ZERO
	_visual.play("muerte")
	_crown.visible = false
	crown_dropped.emit(global_position)


## La corona dorada con una gema roja, de 11 × 7 con contorno oscuro (pulido M5.2: la de 9 × 5 sin contorno se perdía
## contra la baba); brilla un píxel de vez en cuando.
func _draw_crown() -> void:
	var y: float = -24.0 + (1.0 if _hop < 0.0 and fmod(_t, 0.8) < 0.4 else 0.0)
	var o := Vector2(-5, y)
	var line := Color("#2a1a08")
	# contorno: base y tres puntas
	_crown.draw_rect(Rect2(o + Vector2(-1, 3), Vector2(13, 5)), line)
	var points: Array = [[0.0, 2.0], [4.0, 3.0], [9.0, 2.0]]
	for pt: Array in points:
		_crown.draw_rect(Rect2(o + Vector2(pt[0] - 1.0, -1), Vector2(pt[1] + 2.0, 5)), line)
	# oro
	_crown.draw_rect(Rect2(o + Vector2(0, 4), Vector2(11, 3)), GOLD[1])
	_crown.draw_rect(Rect2(o + Vector2(0, 4), Vector2(11, 1)), GOLD[2])
	for pt: Array in points:
		_crown.draw_rect(Rect2(o + Vector2(pt[0], 0), Vector2(pt[1], 4)), GOLD[2])
	_crown.draw_rect(Rect2(o + Vector2(0, 0), Vector2(1, 4)), GOLD[3])
	_crown.draw_rect(Rect2(o + Vector2(0, 6), Vector2(11, 1)), GOLD[0])
	_crown.draw_rect(Rect2(o + Vector2(5, 4), Vector2(1, 2)), GEM)
	_crown.draw_rect(Rect2(o + Vector2(2, 5), Vector2(1, 1)), GEM.lightened(0.2))
	_crown.draw_rect(Rect2(o + Vector2(8, 5), Vector2(1, 1)), GEM.lightened(0.2))
	if fmod(_t, 1.6) < 0.15:
		_crown.draw_rect(Rect2(o + Vector2(9, -1), Vector2(1, 1)), Color.WHITE)
