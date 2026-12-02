class_name ExplosiveBarrel
extends PushBlock
## Barril explosivo (docs/diseno/mazmorra-zona1.md, §7): el barril de LPC Revised teñido de rojo, con una calavera
## pintada y una mecha. Un golpe de espada (o una explosión cerca) lo prende: titila 2 s, cada vez más rápido, y
## explota. La explosión la arma RoomPuzzle (rompe paredes agrietadas, prende antorchas, lastima y encadena barriles).
## También se empuja como un barril común.

signal exploded(barrel: ExplosiveBarrel)

var lit: bool = false
var fuse_left: float = 0.0
var _last_hit: int = -100000


func _ready() -> void:
	kind = "explosivo"
	super._ready()
	add_to_group(&"golpeables")


func hit_point_for(_from: Vector2) -> Vector2:
	return global_position + Vector2(0, -14)


func sword_hit(_player: Node2D, _aim: Vector2, _fire: bool) -> void:
	if gone or Time.get_ticks_msec() - _last_hit < 300:
		return
	_last_hit = Time.get_ticks_msec()
	light_fuse(float(cfg.get("mecha", 2.0)))


func light_fuse(seconds: float) -> void:
	if gone:
		return
	if lit:
		fuse_left = minf(fuse_left, seconds)
		return
	lit = true
	fuse_left = seconds
	if sfx.is_valid():
		sfx.call("ignite", 1.3)


func reset() -> void:
	lit = false
	fuse_left = 0.0
	super.reset()


func pushable() -> bool:
	return not lit and super.pushable()


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if not lit or gone:
		return
	var before: float = fuse_left
	fuse_left -= delta
	# Un "tic" por cada medio segundo que pasa.
	if floori(before * 2.0) != floori(fuse_left * 2.0) and fuse_left > 0.0 and sfx.is_valid():
		sfx.call("click", 1.6)
	queue_redraw()
	if fuse_left <= 0.0:
		lit = false
		gone = true
		visible = false
		_set_solid(false)
		exploded.emit(self)


func _draw_body(pos: Vector2, _tint: Color) -> void:
	var blink: bool = false
	if lit:
		# Titila más rápido a medida que se acaba la mecha.
		var period: float = lerpf(0.08, 0.4, clampf(fuse_left / 2.0, 0.0, 1.0))
		blink = fmod(fuse_left, period) < period * 0.5
	var tint := Color(1.0, 0.62, 0.55) if not blink else Color(1.6, 1.5, 1.4)
	super._draw_body(pos, tint)
	# Calavera pintada en el frente.
	var c := Vector2(0, -16)
	var bone := Color(0.95, 0.9, 0.78)
	draw_rect(Rect2(c + Vector2(-4, -4), Vector2(8, 6)), bone)
	draw_rect(Rect2(c + Vector2(-3, 2), Vector2(6, 2)), bone)
	draw_rect(Rect2(c + Vector2(-3, -2), Vector2(2, 2)), Door.OUT)
	draw_rect(Rect2(c + Vector2(1, -2), Vector2(2, 2)), Door.OUT)
	draw_rect(Rect2(c + Vector2(-1, 2), Vector2(1, 1)), Door.OUT)
	draw_rect(Rect2(c + Vector2(1, 2), Vector2(1, 1)), Door.OUT)
	# Mecha arriba, con la chispa si está prendida.
	var top := Vector2(3, -29)
	draw_line(top, top + Vector2(3, -6), Door.OUT, 2.0)
	draw_line(top, top + Vector2(3, -6), Color(0.8, 0.7, 0.5), 1.0)
	if lit:
		var s := top + Vector2(3, -7)
		draw_rect(Rect2(s - Vector2(1, 1), Vector2(3, 3)), Color(1.0, 0.85, 0.3))
		draw_rect(Rect2(s, Vector2(1, 1)), Color(1, 1, 1))
