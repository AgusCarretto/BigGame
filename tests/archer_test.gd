extends "res://tests/test_base.gd"
## @lento
## M5.3: el esqueleto arquero (docs/decisiones-m5.md). Arte del generador con licencia permitida, guarda distancia,
## avisa antes de tirar (línea roja), la flecha lastima, se esquiva, la espada la parte, pasa entre los barrotes de
## las rejas y frena en las rocas.

var main: Main


func _initialize() -> void:
	main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _frames(3)
	Progress.new_game()
	Progress.hero = {"cuerpo": "chica", "nombre": "Alma"}
	main.go_to("aldea")
	await _real(0.5)
	main.call("_new_incursion", 3)
	await _real(0.6)
	var df: DungeonFloor = main.room as DungeonFloor
	var p: Player = main.player
	var rect: Rect2 = df.room_rect("rocas")
	p.global_position = rect.position + Vector2(5, 5) * 32.0
	p.reset_physics_interpolation()
	await _real(0.6)
	_check_eq(df.current, "rocas", "el jugador está en la sala de las rocas")

	_section("el arte")
	var parts: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/art/parts.json"))
	_check(parts.has("arquero"), "el arquero está en parts.json")
	var ids: Array = (parts["arquero"]["capas"] as Array).map(func(c: Dictionary) -> String: return str(c["id"]))
	_check(ids.any(func(i: String) -> bool: return i.begins_with("weapon_ranged_bow_normal")), "con el arco normal (OGA-BY)")
	_check(not ids.any(func(i: String) -> bool: return i.contains("recurve") or i.contains("great")), "y no los arcos CC-BY-SA")

	_section("apunta con aviso y tira")
	var a: ArcherSkeleton = main.call("_spawn", "a", p.global_position + Vector2(150, 0))
	await _frames(2)
	_check(a.get_visual().has_anim("shoot"), "tiene la animación de tirar")
	var arrows: Array = []
	a.shot.connect(func(ar: Arrow) -> void: arrows.append(ar))
	var aimed_before: bool = false
	var hp0: int = p.get_health().hp
	for i: int in 240:
		await physics_frame
		if a.aiming() and arrows.is_empty():
			aimed_before = true
		if not arrows.is_empty():
			break
	_check(aimed_before, "antes de tirar, apunta (aviso)")
	_check(arrows.size() == 1, "tira una flecha")
	p.get_health().set("_invuln_left", 0.0)
	for i: int in 90:
		await physics_frame
	_check(p.get_health().hp < hp0, "la flecha lastima (%d -> %d)" % [hp0, p.get_health().hp])

	_section("guarda distancia")
	p.global_position = a.global_position + Vector2(-40, 0)
	p.reset_physics_interpolation()
	var d0: float = a.global_position.distance_to(p.global_position)
	for i: int in 50:
		await physics_frame
	_check(a.global_position.distance_to(p.global_position) > d0 + 4.0, "si el jugador se acerca, se aleja")
	a.queue_free()
	await _frames(2)

	_section("la flecha: se esquiva, se parte y pasa las rejas")
	p.get_health().setup(p.get_health().max_hp)
	var hp1: int = p.get_health().hp
	p.get_health().make_invulnerable(1.0)
	var ar := _arrow(df, p.global_position + Vector2(60, -10), Vector2.LEFT)
	for i: int in 30:
		await physics_frame
	_check(p.get_health().hp == hp1, "esquivando (invulnerable), pasa de largo")
	_check(not is_instance_valid(ar) or ar.global_position.x < p.global_position.x - 4.0, "y sigue de largo")
	p.get_health().set("_invuln_left", 0.0)
	var ar2 := _arrow(df, p.global_position + Vector2(40, -10), Vector2.LEFT)
	ar2.sword_hit(p, Vector2.RIGHT, false)
	for i: int in 30:
		await physics_frame
	_check(p.get_health().hp == hp1, "la espada la parte: no lastima")
	var gate := InnerGate.new()
	gate.tiles = 1
	gate.vertical = true
	df.add_child(gate)
	var at: Vector2 = p.global_position + Vector2(64, -10)
	gate.global_position = Vector2(snappedf(at.x, 32.0), snappedf(at.y, 32.0) + 16.0)
	await _frames(3)
	var archer2: ArcherSkeleton = main.call("_spawn", "a", p.global_position + Vector2(120, 0))
	await _frames(2)
	_check(archer2.clear_shot(p.global_position), "la reja no tapa el tiro")
	var rock: Rock = (df.puzzles["rocas"] as RoomPuzzle).rocks[0]
	_check(not archer2.clear_shot(rock.global_position + (rock.global_position - archer2.global_position).normalized() * 40.0), "una roca sí")
	_finish()


func _arrow(df: DungeonFloor, at: Vector2, dir: Vector2) -> Arrow:
	var a := Arrow.new()
	a.dir = dir
	a.damage = 9
	df.add_child(a)
	a.global_position = at
	return a


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _real(seconds: float) -> void:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
