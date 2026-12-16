class_name PushBlock
extends StaticBody2D
## Bloque que se empuja (docs/diseno/mazmorra-zona1.md, §6). R3.8b: con el botón de acción ("Empujar"), de a un tile
## mientras se mantiene (antes, caminando contra él). Tipos:
## - "liviano": losa de piedra de LPC Revised (OGA-BY); se empuja.
## - "pesado": la misma losa, más oscura y con zunchos de hierro; no se mueve (tiembla un poco).
## - "barril": barril común (LPC Revised); se empuja y aprieta placas.
## RoomPuzzle dice si el tile de destino está libre (`can_move`) y vuelve a ponerlo en su lugar al reiniciar la sala.
## El origen es el pie del bloque (abajo, al medio del tile), para ordenarse por profundidad con el jugador.

signal moved(block: PushBlock)
signal heavy_pushed(block: PushBlock)
## R3.8b: se quiso empujar y del otro lado no hay lugar.
signal blocked(block: PushBlock)

const TILE: int = 32
## R3.8b: empujando hacia abajo, a cuánto de la base quedan los pies (apoyados en el borde de arriba) y a cuánto salen
## al soltar (fuera del choque de la piedra).
const DOWN_STAND: float = 16.0
const DOWN_CLEAR: float = 27.0

var kind: String = "liviano"
var tile: Vector2i
var start_tile: Vector2i
var player: Node2D
var can_move: Callable
var sfx: Callable
var cfg: Dictionary = {}
var gone: bool = false
## R3.8b: empujándolo ahora (el jugador está pegado y en Player.State.PUSH).
var busy: bool = false
var _dir: Vector2i = Vector2i.ZERO
var _moving: bool = false
var _use: Interactable
var _player_tw: Tween
var _move_tw: Tween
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
	# R3.8b: tan alto como la piedra dibujada (antes 26): empujando hacia abajo, los pies quedan pegados a su borde.
	r.size = Vector2(28, 22)
	shape.shape = r
	shape.position = Vector2(0, -11)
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
	_add_use()


func is_barrel() -> bool:
	return kind in ["barril", "explosivo"]


func pushable() -> bool:
	return kind != "pesado" and not gone


## Vuelve a su lugar de salida (al reiniciar la sala).
func reset() -> void:
	if _move_tw and _move_tw.is_valid():
		_move_tw.kill()
	_moving = false
	_finish()
	tile = start_tile
	gone = false
	visible = true
	_set_solid(true)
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
	if _use:
		# La pesada también dice "Empujar": al probar, se ve que no se mueve.
		_use.enabled = not gone and (pushable() or kind == "pesado")


## Corre el bloque solo un tile (los tests y las capturas; el empuje del jugador usa _step).
func _slide(to: Vector2i) -> void:
	_move_to(to, float(cfg.get("deslizar", 0.18)), Tween.EASE_OUT)


func _move_to(to: Vector2i, seconds: float, ease_: Tween.EaseType) -> void:
	_moving = true
	tile = to
	_move_tw = _physics_tween()
	_move_tw.tween_property(self, "position", foot_of(to), seconds).set_trans(Tween.TRANS_SINE).set_ease(ease_)
	_move_tw.tween_callback(func() -> void:
		_moving = false
		if busy:
			_step_done()
		else:
			moved.emit(self))


## R3.8b: se empuja con el botón de acción ("Empujar"). El jugador se alinea con la cara de su lado y, mientras lo
## mantiene, empuja de a un tile, con la piedra y él moviéndose juntos y suave. Al soltar, termina el tile y para. Si
## no se puede mover (pesada, o del otro lado no hay lugar), tiembla, suena seco, larga polvo y el jugador hace fuerza.
func _add_use() -> void:
	_use = Interactable.new()
	_use.verb = Interactable.Verb.PUSH
	_use.reach = float(cfg.get("alcance", 30))
	_use.position = Vector2(0, -14)
	_use.bubble_offset = Vector2(0, -26)
	_use.used.connect(_on_use)
	add_child(_use)


func _on_use() -> void:
	if busy or gone or player == null or not is_instance_valid(player) or player.get("state") != Player.State.FREE:
		return
	var center: Vector2 = global_position + Vector2(0, -14)
	var rel: Vector2 = player.global_position + Vector2(0, -3) - center
	var main_axis: Vector2i = Vector2i(-signi(roundi(rel.x)), 0) if absf(rel.x) > absf(rel.y) else Vector2i(0, -signi(roundi(rel.y)))
	var other: Vector2i = Vector2i(0, -signi(roundi(rel.y))) if main_axis.x != 0 else Vector2i(-signi(roundi(rel.x)), 0)
	_dir = Vector2i.ZERO
	for d: Vector2i in [main_axis, other]:
		if d != Vector2i.ZERO and _stand_free(stand_point(d)):
			_dir = d
			break
	if _dir == Vector2i.ZERO:
		return
	busy = true
	_use.hide_bubble(true)
	# Mientras empuja, el jugador no choca con esta piedra: puede apoyarse en ella (hacia abajo, los pies sobre su borde).
	(player as PhysicsBody2D).add_collision_exception_with(self)
	player.call("start_push", Vector2(_dir))
	if not player.is_connected("push_ended", _on_push_ended):
		player.connect("push_ended", _on_push_ended)
	_player_tw = _physics_tween()
	_player_tw.tween_property(player, "global_position", stand_point(_dir), float(cfg.get("alinear", 0.12))).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_player_tw.tween_callback(_step)


## Dónde se paran los pies del jugador para empujar hacia `d` (apoyado en la cara de enfrente).
func stand_point(d: Vector2i) -> Vector2:
	var g: Vector2 = global_position
	match d:
		Vector2i.RIGHT:
			return g + Vector2(-22, -4)
		Vector2i.LEFT:
			return g + Vector2(22, -4)
		Vector2i.DOWN:
			return g + Vector2(0, -DOWN_STAND)
	return g + Vector2(0, 11)


func _stand_free(at: Vector2) -> bool:
	var q := PhysicsShapeQueryParameters2D.new()
	var c := CircleShape2D.new()
	c.radius = 6.0
	q.shape = c
	q.transform = Transform2D(0.0, at + Vector2(0, -3))
	q.collision_mask = Room.WALL_LAYER
	q.exclude = [get_rid()]
	return get_world_2d().direct_space_state.intersect_shape(q, 1).is_empty()


func _step() -> void:
	if player.get("state") != Player.State.PUSH or gone:
		_finish()
		return
	var to: Vector2i = tile + _dir
	if not pushable():
		_refuse(true)
		return
	if can_move.is_valid() and not bool(can_move.call(self, to)):
		_refuse(false)
		return
	var t: float = float(cfg.get("paso", 0.5))
	player.call("push_moving", true)
	_dust(8)
	if sfx.is_valid():
		sfx.call("push", 0.9 + randf() * 0.15)
	_move_to(to, t, Tween.EASE_IN_OUT)
	_player_tw = _physics_tween()
	_player_tw.tween_property(player, "global_position", player.global_position + Vector2(_dir * TILE), t).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## Terminó un tile: si sigue apretando y empujando, otro; si no, para.
func _step_done() -> void:
	moved.emit(self)
	if busy and is_instance_valid(player) and player.get("state") == Player.State.PUSH and Input.is_action_pressed(&"action"):
		_step()
	else:
		_finish()


## No se mueve: tiembla, suena seco, larga un poco de polvo y el jugador hace fuerza un momento.
func _refuse(heavy: bool) -> void:
	_shake = float(cfg.get("forcejeo", 0.4))
	player.call("push_moving", false)
	_dust(4)
	if sfx.is_valid():
		sfx.call("hit", 0.45)
	if heavy:
		heavy_pushed.emit(self)
	else:
		blocked.emit(self)
	_player_tw = _physics_tween()
	_player_tw.tween_interval(float(cfg.get("forcejeo", 0.4)))
	_player_tw.tween_callback(_finish)


func _finish() -> void:
	busy = false
	if _use:
		_use.hide_bubble(false)
	if is_instance_valid(player) and player.get("state") == Player.State.PUSH:
		# Antes de soltarlo, sale de encima del borde de la piedra (si no, el choque lo despegaría de golpe).
		var clear: float = global_position.y - DOWN_CLEAR
		if _dir == Vector2i.DOWN and (player as Node2D).global_position.y > clear:
			var tw := _physics_tween()
			tw.tween_property(player, "global_position:y", clear, 0.08)
			await tw.finished
		player.call("stop_push")
	_release_player()


func _release_player() -> void:
	if is_instance_valid(player) and (player as PhysicsBody2D).get_collision_exceptions().has(self):
		(player as PhysicsBody2D).remove_collision_exception_with(self)


## Un golpe (o soltar en medio de un forcejeo) corta el empuje: el jugador queda donde está; la piedra termina su tile.
func _on_push_ended() -> void:
	if _player_tw and _player_tw.is_valid():
		_player_tw.kill()
	if busy and not _moving:
		busy = false
		_use.hide_bubble(false)
	_release_player()


## Polvo que levanta la base al arrastrarla: sale hacia atrás y a los costados, bajo y corto.
func _dust(amount: int) -> void:
	var host: Node2D = get_parent() as Node2D
	if host == null:
		return
	var p := CPUParticles2D.new()
	p.position = global_position - host.global_position + Vector2(0, -3) - Vector2(_dir) * 12.0
	p.z_index = 1
	p.one_shot = true
	p.explosiveness = 0.75
	p.amount = amount
	p.lifetime = 0.55
	p.texture = DungeonFx._pixel(2)
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(4, 1) if _dir.x != 0 else Vector2(12, 1)
	p.direction = Vector2(-_dir) if _dir != Vector2i.ZERO else Vector2.UP
	p.spread = 70.0
	p.gravity = Vector2(0, 24)
	p.initial_velocity_min = 8.0
	p.initial_velocity_max = 24.0
	p.damping_min = 20.0
	p.damping_max = 30.0
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.5
	var g := Gradient.new()
	g.set_color(0, Color(0.72, 0.64, 0.55, 0.85))
	g.set_color(1, Color(0.55, 0.48, 0.4, 0.0))
	p.color_ramp = g
	host.add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)


func _physics_tween() -> Tween:
	return create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)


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
