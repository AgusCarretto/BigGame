extends "res://tests/test_base.gd"
## @lento
## Sala de pruebas: se llega desde el menú, tiene esqueleto, murciélago, baba y muñeco; el muñeco no muere y
## cuenta toques y aciertos; los enemigos reaparecen; las áreas de golpe arrancan apagadas y se prenden.


func _initialize() -> void:
	var main: Main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _frames(3)
	_check_eq(main.room_id, "combate", "arranca en la sala de combate")
	_check(not HitboxDebug.enabled, "áreas de golpe apagadas por defecto")

	_section("menú")
	main.menu.open()
	_check(paused, "el menú pausa")
	main.menu.toggle_hitboxes()
	_check(HitboxDebug.enabled, "prende las áreas de golpe")
	main.menu.toggle_hitboxes()
	main.menu.room_requested.emit("pruebas")
	main.menu.close()
	await _frames(3)
	_check_eq(main.room_id, "pruebas", "va a la sala de pruebas")
	_check(not paused, "sin pausa")
	var kinds: Dictionary = {}
	for e: Node in get_nodes_in_group(&"enemies"):
		kinds[e.get_script().get_global_name()] = true
	for k: String in ["Skeleton", "Bat", "Slime", "Dummy"]:
		_check(kinds.has(k), "hay %s" % k)

	_section("muñeco")
	var dummy: Dummy = null
	for e: Node in get_nodes_in_group(&"enemies"):
		if e is Dummy:
			dummy = e
	var player: Player = main.player
	player.global_position = dummy.global_position + Vector2(-20, 0)
	player.reset_physics_interpolation()
	player.get_visual().facing = CharacterVisual.RIGHT
	await _frames(2)
	for i in 4:
		_tap()
		await _real(0.35)
	await _real(0.6)
	_check_eq(dummy.taps, 4, "cuenta los toques")
	_check(dummy.hits >= 4, "cuenta los aciertos (%d)" % dummy.hits)
	_check(not dummy.get_health().is_dead(), "no muere")
	_check(dummy.get_node("Stats").text.contains(str(dummy.hits)), "lo muestra arriba")
	main.menu.reset_dummy_requested.emit()
	_check_eq(dummy.taps + dummy.hits, 0, "el contador se reinicia")

	_section("reaparecen")
	var bat: Bat = null
	for e: Node in get_nodes_in_group(&"enemies"):
		if e is Bat:
			bat = e
	var bats_before: int = get_nodes_in_group(&"enemies").filter(func(n: Node) -> bool: return n is Bat).size()
	bat.apply_hit(9999, bat.global_position, 0)
	await _real(float(main._room_cfg["reaparecer_en"]) + 1.2)
	var bats_after: int = get_nodes_in_group(&"enemies").filter(func(n: Node) -> bool: return n is Bat).size()
	_check_eq(bats_after, bats_before, "el murciélago vuelve a aparecer")
	_check(not main.panel_visible(), "en la sala de pruebas no hay cartel de sala limpia")
	main.queue_free()
	await _frames(2)
	_finish()


func _tap() -> void:
	var down := InputEventAction.new()
	down.action = &"attack"
	down.pressed = true
	Input.parse_input_event(down)
	var up := InputEventAction.new()
	up.action = &"attack"
	up.pressed = false
	Input.parse_input_event(up)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _real(seconds: float) -> void:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
