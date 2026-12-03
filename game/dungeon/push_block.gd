class_name PushBlock
extends StaticBody2D
## Bloque que se empuja (docs/diseno/mazmorra-zona1.md, §6): caminar contra él 0,4 s lo corre un tile, si del otro
## lado hay lugar. Tipos:
## - "liviano": losa de piedra de LPC Revised (OGA-BY); se empuja.
## - "pesado": la misma losa, más oscura y con zunchos de hierro; no se mueve (tiembla un poco).
## - "barril": barril común (LPC Revised); se empuja y aprieta placas.
## RoomPuzzle dice si el tile de destino está libre (`can_move`) y vuelve a ponerlo en su lugar al reiniciar la sala.
## El origen es el pie del bloque (abajo, al medio del tile), para ordenarse por profundidad con el jugador.

signal moved(block: PushBlock)
signal heavy_pushed(block: PushBlock)

const TILE: int = 32

var kind: String = "liviano"
var tile: Vector2i
var start_tile: Vector2i
var player: Node2D
var can_move: Callable
var sfx: Callable
var cfg: Dictionary = {}
var gone: bool = false
var _push_t: float = 0.0
var _push_dir: Vector2i = Vector2i.ZERO
var _sliding: bool = false
var _shake: float = 0.0
var _tex: Texture2D
var _region: Rect2
var _pie: int = 0


static func foot_of(t: Vector2i) -> Vector2:
	return Vector2(t.x * TILE + TILE / 2.0, t.y * TILE + TILE - 2.0)


func _ready() -> void:
	collision_layer = Room.WALL_LAYER
	collision_mask = 0
	var shape := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(28, 26)
	shape.shape = r
	shape.position = Vector2(0, -13)
	add_child(shape)
	var atlas: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Room.TILES_PATH))
	var rec: String = "barriles" if is_barrel() else "losa"
	var piece: String = "barril" if is_barrel() else kind
	var entry: Dictionary = atlas[rec]
	_tex = load(entry["png"])
	var p: Array = entry["piezas"][piece]
	_region = Rect2(p[0], p[1], p[2], p[3])
	_pie = int(entry.get("pie", {}).get(piece, 0))
	var sh := GroundShadow.new()
	sh.size = Vector2(28, 8)
	sh.alpha = 0.35
	sh.moves = false
	add_child(sh)
	position = foot_of(tile)


func is_barrel() -> bool:
	return kind in ["barril", "explosivo"]


func pushable() -> bool:
	return kind != "pesado" and not gone


## Vuelve a su lugar de salida (al reiniciar la sala).
func reset() -> void:
	tile = start_tile
	gone = false
	visible = true
	_set_solid(true)
	_sliding = false
	_push_t = 0.0
	position = foot_of(tile)
	reset_physics_interpolation()


func _set_solid(on: bool) -> void:
	for c: Node in get_children():
		if c is CollisionShape2D:
			(c as CollisionShape2D).set_deferred("disabled", not on)


func _physics_process(delta: float) -> void:
	if _shake > 0.0:
		_shake = maxf(0.0, _shake - delta)
		queue_redraw()
	if gone or _sliding or player == null or not is_instance_valid(player):
		return
	var dir: Vector2i = _pushing_dir()
	if dir == Vector2i.ZERO or dir != _push_dir:
		_push_dir = dir
		_push_t = 0.0
		return
	_push_t += delta
	if _push_t < float(cfg.get("empujar", 0.4)):
		return
	_push_t = 0.0
	if not pushable():
		_shake = 0.25
		heavy_pushed.emit(self)
		return
	var to: Vector2i = tile + dir
	if can_move.is_valid() and not bool(can_move.call(self, to)):
		_shake = 0.15
		return
	_slide(to)


## Hacia dónde lo empuja el jugador: camina hacia el bloque, pegado a una cara y alineado con ella.
func _pushing_dir() -> Vector2i:
	var input: Vector2 = player.call("_input_vector")
	if input.length() < 0.5:
		return Vector2i.ZERO
	var d := Vector2i(signi(roundi(input.x)), 0) if absf(input.x) > absf(input.y) else Vector2i(0, signi(roundi(input.y)))
	if d == Vector2i.ZERO or player.get("state") != Player.State.FREE:
		return Vector2i.ZERO
	var center := Vector2(tile * TILE) + Vector2(16, 16)
	var rel: Vector2 = player.global_position - center
	var aligned: float = float(cfg.get("alineado", 13))
	var contact: float = float(cfg.get("contacto", 30))
	if d.x != 0:
		if absf(rel.y - 4.0) > aligned or signf(rel.x) != -float(d.x) or absf(rel.x) > contact:
			return Vector2i.ZERO
	else:
		if absf(rel.x) > aligned or signf(rel.y) != -float(d.y) or absf(rel.y) > contact + (6.0 if d.y > 0 else 0.0):
			return Vector2i.ZERO
	return d


func _slide(to: Vector2i) -> void:
	_sliding = true
	tile = to
	if sfx.is_valid():
		sfx.call("push", 1.0)
	var tw := create_tween()
	tw.tween_property(self, "position", foot_of(to), float(cfg.get("deslizar", 0.18))).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void:
		_sliding = false
		moved.emit(self))


func _draw() -> void:
	if gone or _tex == null:
		return
	var jit := Vector2(roundf(sin(_shake * 90.0)) if _shake > 0.0 else 0.0, 0)
	# El dibujo apoya su pie (lo que no es aire) en el origen.
	var pos := Vector2(-_region.size.x / 2.0, -_region.size.y + _pie + 2.0) + jit
	var tint := Color(0.9, 0.86, 0.84)
	if kind == "pesado":
		tint = Color(0.72, 0.7, 0.76)
	_draw_body(pos, tint)
	if kind == "pesado":
		# Zunchos de hierro con remaches: se ve que no se mueve.
		for y: float in [-20.0, -9.0]:
			draw_rect(Rect2(-15 + jit.x, y, 30, 3), Door.OUT)
			draw_rect(Rect2(-14 + jit.x, y + 1, 28, 1), Door.IRON_LIGHT)
			for x: float in [-11.0, 9.0]:
				draw_rect(Rect2(x + jit.x, y, 2, 2), Door.GOLD_DARK)
	elif kind == "liviano":
		# Flechas de empuje grabadas en la cara.
		var c := Vector2(jit.x, -11)
		draw_rect(Rect2(c + Vector2(-6, -1), Vector2(12, 1)), Door.STONE_LIGHT.lightened(0.1))
		draw_rect(Rect2(c + Vector2(-6, -2), Vector2(1, 3)), Door.STONE_LIGHT.lightened(0.1))
		draw_rect(Rect2(c + Vector2(5, -2), Vector2(1, 3)), Door.STONE_LIGHT.lightened(0.1))


## Pulido del piso 1, ronda 2: contorno oscuro de 1 px (biblia §3.2): sin él, el bloque claro se perdía en el piso
## iluminado y parecía un almohadón.
func _draw_body(pos: Vector2, tint: Color) -> void:
	for d: Vector2 in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]:
		draw_texture_rect_region(_tex, Rect2(pos + d, _region.size), _region, Color(Door.OUT, 0.85))
	draw_texture_rect_region(_tex, Rect2(pos, _region.size), _region, tint)
