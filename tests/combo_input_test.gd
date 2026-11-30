extends "res://tests/test_base.gd"
## @lento
## Tocar ataque muchas veces al lado de un enemigo: ningún toque se pierde (tampoco durante la pausa de impacto),
## el combo no se corta mientras se toca y cada tajo con el enemigo pegado pega.

const TAP_EVERY_MS: int = 110
const TAP_FOR_MS: int = 3000


func _initialize() -> void:
	var main: Main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _real(0.3)
	main.go_to("piso2")
	await _real(0.3)
	var player: Player = main.player
	# Un esqueleto quieto y sin daño, pegado al jugador; los demás, lejos y quietos.
	var enemies: Array[Node] = get_nodes_in_group(&"enemies")
	var target: Enemy = enemies[0]
	for e: Enemy in enemies:
		e.cfg = e.cfg.duplicate()
		e.cfg["speed"] = 0
		e.cfg["damage"] = 0
		e.cfg["sight"] = 0
		e.cfg["max_hp"] = 100000
		e.get_health().setup(100000)
		if e != target:
			e.global_position = Vector2(64, 64)
	target.global_position = player.global_position + Vector2(20, 0)
	player.get_visual().facing = CharacterVisual.RIGHT
	await _real(0.2)

	var swings: Array[int] = [0]
	var hits: Array[int] = [0]
	player.swing.connect(func(_s: Dictionary, _a: Vector2) -> void: swings[0] += 1)
	player.hit_landed.connect(func(t: Node2D, _d: int, _s: Dictionary, _a: Vector2) -> void:
		if t == target:
			hits[0] += 1)
	var free_since: int = -1
	var longest_free: int = 0
	var start: int = Time.get_ticks_msec()
	var next_tap: int = start
	while Time.get_ticks_msec() - start < TAP_FOR_MS:
		var now: int = Time.get_ticks_msec()
		if now >= next_tap:
			_tap()
			next_tap += TAP_EVERY_MS
		# Mientras se toca, el jugador no debería quedarse quieto (salvo el instante entre toques).
		if player.state == Player.State.FREE and now - start > 300:
			if free_since < 0:
				free_since = now
			longest_free = maxi(longest_free, now - free_since)
		else:
			free_since = -1
		await process_frame
	_section("tocar rápido al lado de un enemigo")
	print("    tajos: %d, golpes: %d, mayor pausa sin atacar: %d ms" % [swings[0], hits[0], longest_free])
	_check(swings[0] >= 10, "el combo sigue mientras se toca (%d tajos en 3 s)" % swings[0])
	_check(longest_free <= 150, "no se corta: mayor pausa %d ms" % longest_free)
	_check_eq(hits[0], swings[0], "con el enemigo pegado, cada tajo pega")
	main.queue_free()
	await process_frame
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


func _real(seconds: float) -> void:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
