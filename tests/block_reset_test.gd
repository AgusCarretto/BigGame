extends "res://tests/touch_base.gd"
## @lento
## Ajuste de R3.8: al salir de una sala con el puzzle a medias, las piedras (y los barriles que se empujan) vuelven a su
## lugar. En cada sala con bloques de los pisos 1 a 5 de la zona 1: corre cada bloque un tile (sin resolver el
## puzzle), sale de la sala caminando por una puerta abierta (o, si no hay ninguna, a la sala de al lado), vuelve y
## comprueba que todos están en su lugar de salida. También al irse del piso y volver a bajar.

const FLOORS: Array[int] = [1, 2, 3, 4, 5]
const DIRS: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]
const ACTION: Dictionary = {"N": &"move_up", "S": &"move_down", "W": &"move_left", "E": &"move_right"}

var main: Main
var df: DungeonFloor
var _rooms: int = 0
var _walked: int = 0


func _initialize() -> void:
	main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _frames(3)
	Progress.new_game()
	Progress.hero = {"cuerpo": "chico", "nombre": "Agus"}
	for n: int in FLOORS:
		await _floor(n)
	_section("total")
	_check(_rooms >= 8, "salas con piedras revisadas: %d" % _rooms)
	_check(_walked >= 4, "salidas caminando por una puerta: %d" % _walked)
	await _leave_floor()
	main.queue_free()
	await _frames(2)
	_finish()


func _floor(n: int) -> void:
	_section("piso %d" % n)
	main.go_to("zona1_piso%d" % n)
	await _real(0.6)
	df = main.room as DungeonFloor
	_check(df != null, "se arma el piso")
	var ids: Array = df.puzzles.keys()
	ids.sort()
	for room_id: String in ids:
		var p: RoomPuzzle = df.puzzles[room_id]
		if p.is_solved() or not p.blocks.any(func(b: PushBlock) -> bool: return b.pushable()):
			continue
		await _room(room_id, p)


func _room(room_id: String, p: RoomPuzzle) -> void:
	await _goto(room_id)
	_kill(room_id)
	var moved: int = 0
	for b: PushBlock in p.blocks:
		if not b.pushable():
			continue
		for d: Vector2i in DIRS:
			var to: Vector2i = b.tile + d
			if p.plates.any(func(q: PressurePlate) -> bool: return q.tile == to):
				continue
			if p._can_move(b, to):
				b._slide(to)
				await _real(0.3)
				moved += 1
				break
	_check(moved > 0, "%s: se corre al menos una piedra" % room_id)
	if p.is_solved():
		_check(true, "%s: correrla resolvió el puzzle (no se reinicia, está bien)" % room_id)
		return
	_rooms += 1
	var walked: int = _walked
	var out: String = await _exit(room_id)
	var how: String = "caminando por la puerta" if _walked > walked else "a la sala de al lado (sin puerta abierta)"
	_check(out != "" and df.current == out, "%s: sale a %s, %s" % [room_id, out, how])
	await _goto(room_id)
	var home: bool = p.blocks.all(func(b: PushBlock) -> bool:
		return b.tile == b.start_tile and b.position.is_equal_approx(b.foot_of(b.start_tile)))
	_check(home, "%s: al salir con el puzzle a medias, las piedras vuelven a su lugar" % room_id)


## Sale caminando por una puerta abierta de la sala (parado en el hueco, hacia afuera); si no hay, va a la sala de
## al lado. Devuelve la sala a la que llegó.
func _exit(room_id: String) -> String:
	for door: Door in df.doors.values():
		var d: Dictionary = door.info
		if not door.is_open or (d["a"] != room_id and d["b"] != room_id):
			continue
		var side: String = FloorPlan.side_from(d, room_id)
		var gap: Rect2 = FloorPlan.gap_px(d)
		var inward: Vector2 = -Vector2(_dir_of(side))
		main.player.global_position = gap.get_center() + inward * 40.0
		main.player.reset_physics_interpolation()
		await _frames(3)
		if df.current != room_id:
			continue
		var action: StringName = ACTION[side]
		Input.action_press(action)
		var t: float = 0.0
		while df.current == room_id and t < 2.0:
			await physics_frame
			t += 1.0 / 60.0
		Input.action_release(action)
		await _frames(3)
		if df.current != room_id:
			_walked += 1
			return df.current
	var other: String = ""
	for door: Door in df.doors.values():
		var d: Dictionary = door.info
		if d["a"] == room_id or d["b"] == room_id:
			other = FloorPlan.other(d, room_id)
			break
	if other != "":
		await _goto(other)
	return df.current if df.current != room_id else ""


## Irse del piso con una piedra corrida y volver a bajar: el piso se arma de nuevo con todo en su lugar.
func _leave_floor() -> void:
	_section("irse del piso y volver")
	main.go_to("zona1_piso1")
	await _real(0.6)
	df = main.room as DungeonFloor
	var target: Array = []
	for room_id: String in df.puzzles:
		var p: RoomPuzzle = df.puzzles[room_id]
		if not p.is_solved() and p.blocks.any(func(b: PushBlock) -> bool: return b.pushable()):
			target = [room_id, p]
			break
	_check(not target.is_empty(), "una sala con piedras en el piso 1")
	if target.is_empty():
		return
	await _goto(target[0])
	_kill(target[0])
	var p: RoomPuzzle = target[1]
	for b: PushBlock in p.blocks:
		for d: Vector2i in DIRS:
			if b.pushable() and p._can_move(b, b.tile + d):
				b._slide(b.tile + d)
				await _real(0.3)
				break
	main.go_to("zona1_piso2")
	await _real(0.6)
	main.go_to("zona1_piso1")
	await _real(0.6)
	df = main.room as DungeonFloor
	p = df.puzzles[target[0]]
	_check(p.blocks.all(func(b: PushBlock) -> bool: return b.tile == b.start_tile), "al volver a bajar, en su lugar")


func _dir_of(side: String) -> Vector2i:
	match side:
		"N":
			return Vector2i.UP
		"S":
			return Vector2i.DOWN
		"W":
			return Vector2i.LEFT
	return Vector2i.RIGHT


func _goto(id: String) -> void:
	main.player.global_position = df.room_rect(id).get_center()
	main.player.reset_physics_interpolation()
	for i in 4:
		await physics_frame
	await _frames(2)


func _kill(room_id: String) -> void:
	for e: Variant in df.enemies_in(room_id):
		(e as Enemy).apply_hit(99999, main.player.global_position, 0)
