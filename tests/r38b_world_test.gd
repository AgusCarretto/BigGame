extends "res://tests/touch_base.gd"
## @lento
## R3.8b, mundo (los toques, de verdad: touch_base.gd):
## - Puentes: cada punta tiene su remate de piedra apoyado en tierra firme (nunca agua entre el camino y las tablas).
## - Paredes falsas y de bomba: la sala las dibuja con su propia pared (celdas selladas) hasta que se abren; las
##   secretas solo tienen un detalle fuera de lugar (WallDetail), sin latido; la brújula no tintinea por ellas ni marca
##   lo que hay detrás; también hay detalles de señuelo en paredes macizas.
## - Golpes: la espada contra un muro falso suena hueco y suelta polvo; contra la pared maciza, chispa y sonido seco.
## - Esqueletos colgados: rotos (sin piernas), más oscuros y pegados a la pared.
## Empujar piedras: puzzles_test (con el dedo) y push_stuck_test (ningún puzzle encierra al jugador).

var main: Main


func _initialize() -> void:
	Main.ask_for_hero = false
	Main.fresh_start = true
	Main.awakening = false
	Main.points_hint = false
	main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _real(0.6)
	Progress.hero = {"cuerpo": "chica", "nombre": "Agus"}
	Progress.story = {"etapa": "libre"}
	await _bridges()
	await _walls()
	await _hits()
	await _hanging()
	main.queue_free()
	await _frames(2)
	_finish()


func _bridges() -> void:
	_section("puentes: remate de piedra en cada punta")
	var v: Village = main.room as Village
	_check(v != null, "arranca en la aldea")
	if v == null:
		return
	for deck_name: String in ["Bridge", "LogBridge"]:
		var deck: Node2D = v.find_child(deck_name, true, false)
		_check(deck != null, "está el %s" % deck_name)
		if deck == null:
			continue
		var ends: Array = deck.get_children().filter(func(n: Node) -> bool: return n is BridgeEnd)
		_check_eq(ends.size(), 2, "%s: un remate en cada punta" % deck_name)
		for e: BridgeEnd in ends:
			var land: Vector2 = e.global_position + e.along * (e.into_land - 2.0) - v.global_position
			var cell := Vector2i((land / 32.0).floor())
			_check(not (v.call("_water_hit", cell) as Rect2).has_area(), "%s: la punta %s apoya en tierra firme" % [deck_name, str(e.along)])
			_check(e.over_deck >= 4.0 and e.into_land >= 10.0, "%s: la losa se mete en la orilla y sobre las tablas" % deck_name)


func _walls() -> void:
	_section("paredes falsas y de bomba: la pared de la sala, sin latido ni pistas de la brújula")
	var decoys: int = 0
	var looks: Dictionary = {}
	for n: int in range(1, 6):
		main.go_to("zona1_piso%d" % n)
		await _real(0.8)
		var df: DungeonFloor = main.room as DungeonFloor
		var hidden: Dictionary = df.hidden_rooms()
		for r: Room in df.rooms.values():
			decoys += r.get_children().filter(func(c: Node) -> bool: return c is WallDetail).size()
		for d: Dictionary in df.plan.doors:
			if not d["tipo"] in DungeonFloor.WALL_DOORS:
				continue
			var door: Door = df.doors[d["id"]]
			var tag: String = "piso %d, %s %s" % [n, d["tipo"], d["id"]]
			looks[door.look] = int(looks.get(door.look, 0)) + 1
			_check(not door.is_open, "%s: cerrada al empezar" % tag)
			for rid: String in [d["a"], d["b"]]:
				var cells: Array[Vector2i] = df.call("_gap_cells_in", d, df.plan.room(rid))
				var room: Room = df.rooms[rid]
				_check(not cells.is_empty() and cells.all(func(c: Vector2i) -> bool: return room.sealed.has(c)), "%s: la sala %s la dibuja como su pared" % [tag, rid])
			var details: int = door.get_children().filter(func(c: Node) -> bool: return c is WallDetail).size()
			_check(door.find_child("BeatGlow", true, false) == null, "%s: no late" % tag)
			if door.look == "secreta":
				_check_eq(details, 2, "%s: secreta, con un detalle de cada lado" % tag)
				var far: String = d["b"] if hidden.has(d["b"]) else d["a"]
				_check(not df.has_secret(d["a"] if far == d["b"] else d["b"]) or _tagged_secret(df, d), "%s: la brújula no tintinea por ella" % tag)
			else:
				_check_eq(details, 0, "%s: %s, con grietas a la vista y sin detalle" % [tag, door.look])
		for m: Dictionary in df.map_info()["brujula"]:
			_check(not hidden.has(str(m["sala"])), "piso %d: la brújula no marca nada detrás de una pared secreta (%s)" % [n, m["sala"]])
		if n == 1:
			await _open_first_wall(df)
	_check(decoys >= 10, "hay detalles de señuelo en paredes macizas (%d)" % decoys)
	_check(looks.get("clara", 0) == 1 and looks.get("visible", 0) >= 2, "una pared clara (la primera) y las demás obligatorias visibles: %s" % str(looks))


## Si la sala tiene otra razón para tintinear (la etiqueta "secreto" o un cofre escondido).
func _tagged_secret(df: DungeonFloor, d: Dictionary) -> bool:
	for rid: String in [d["a"], d["b"]]:
		if (df.plan.room(rid)["etiquetas"] as Array).has("secreto"):
			return true
	return false


## La pared clara del piso 1 se vuela con una bomba: las dos salas dejan de dibujarla.
func _open_first_wall(df: DungeonFloor) -> void:
	for d: Dictionary in df.plan.doors:
		var door: Door = df.doors[d["id"]]
		if door.look != "clara":
			continue
		df.explode(FloorPlan.gap_px(d).get_center(), "bomba")
		await _real(0.6)
		_check(door.is_open, "la bomba abre la pared clara")
		for rid: String in [d["a"], d["b"]]:
			var room: Room = df.rooms[rid]
			var cells: Array[Vector2i] = df.call("_gap_cells_in", d, df.plan.room(rid))
			_check(cells.all(func(c: Vector2i) -> bool: return not room.sealed.has(c) and not room.call("_wall_drawn", c)), "y la sala %s ya no la dibuja" % rid)
		return
	_check(false, "el piso 1 tiene una pared clara")


func _hits() -> void:
	_section("golpes: hueco y polvo contra el muro falso, chispa contra la pared")
	main.go_to("zona1_piso1")
	await _real(0.8)
	var df: DungeonFloor = main.room as DungeonFloor
	var wall: Dictionary = {}
	for d: Dictionary in df.plan.doors:
		if d["tipo"] == "muro_falso":
			wall = d
	if wall.is_empty():
		_check(false, "el piso 1 tiene un muro falso")
		return
	var rid: String = wall["b"]
	df.call("_enter", rid, false)
	_clear_enemies()
	var sounds: Array[String] = []
	df.sound.connect(func(id: String, _p: float) -> void: sounds.append(id))
	var solid: Array[Vector2] = []
	main.player.wall_struck.connect(func(at: Vector2, _n: Vector2) -> void: solid.append(at))
	var g: Rect2 = FloorPlan.gap_px(wall)
	await _stand(Vector2(g.end.x + 10.0, g.get_center().y + 6.0))
	_face(Vector2.LEFT)
	var dust_before: int = _particles(df)
	await _attack_tap()
	_check(sounds.has("hollow"), "el muro falso suena hueco")
	_check(_particles(df) > dust_before, "y suelta polvo")
	_check(solid.is_empty(), "y no suena macizo")
	sounds.clear()
	await _real(0.5)
	# La misma pared, tres tiles más abajo: maciza.
	await _stand(Vector2(g.end.x + 10.0, g.end.y + 60.0))
	_face(Vector2.LEFT)
	await _attack_tap()
	_check(not solid.is_empty(), "la pared maciza responde al golpe (chispa)")
	_check(not sounds.has("hollow"), "y no suena hueca")


func _hanging() -> void:
	_section("esqueletos colgados: rotos, oscuros y pegados a la pared")
	var df: DungeonFloor = main.room as DungeonFloor
	var broken: int = 0
	var whole: int = 0
	for r: Room in df.rooms.values():
		for s: Node in r.find_children("*", "Sprite2D", true, false):
			var sp := s as Sprite2D
			if not sp.region_enabled:
				continue
			if sp.region_rect == Rect2(128, 0, 32, 64):
				whole += 1
			elif sp.region_rect == Rect2(128, 0, 32, Room.HANGING_CUT):
				broken += 1
				_check(sp.modulate == Room.HANGING_TONE, "más oscuro que la pared")
	_check(broken > 0, "hay esqueletos colgados en el piso 1 (%d)" % broken)
	_check_eq(whole, 0, "ninguno entero (con piernas hasta el piso)")


func _stand(at: Vector2) -> void:
	main.player.global_position = at
	main.player.reset_physics_interpolation()
	main.player.velocity = Vector2.ZERO
	await _real(0.15)


## Un toque de verdad sobre el botón de ataque, y espera a que termine el tajo.
func _attack_tap() -> void:
	var rects: Dictionary = main.controls.button_rects()
	var at: Vector2 = root.get_final_transform() * (rects[&"attack"] as Rect2).get_center()
	_touch(at, true)
	await _real(0.08)
	_touch(at, false)
	await _real(0.25)


## Mira hacia ahí (sin enemigos, el tajo va hacia donde mira el dibujo).
func _face(dir: Vector2) -> void:
	(main.player.get("_visual") as CharacterVisual).play("combat_idle", dir)


func _particles(n: Node) -> int:
	return n.find_children("*", "CPUParticles2D", true, false).size()


func _clear_enemies() -> void:
	for e: Node in root.get_tree().get_nodes_in_group(&"enemies"):
		e.queue_free()
