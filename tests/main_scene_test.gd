extends "res://tests/test_base.gd"
## Escena principal: esqueletos de data, barra de vida, cartel de muerte una vez y reintentar.


func _initialize() -> void:
	var main: Main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _frames(3)
	var count: int = int(CombatData.enemy("skeleton")["count_in_room"])
	_check_eq(get_nodes_in_group(&"enemies").size(), count, "esqueletos según data")
	var player: Player = main.player

	_section("barra de vida")
	player.take_hit(10, player.global_position + Vector2.LEFT)
	await _frames(1)
	_check_eq(main.hud.shown_hp(), player.get_health().max_hp - 10, "la barra sigue a la vida")

	_section("morir")
	var shown: Array[int] = [0]
	main.death_shown.connect(func() -> void: shown[0] += 1)
	await _real(0.8)
	player.take_hit(9999, player.global_position + Vector2.LEFT)
	player.take_hit(9999, player.global_position + Vector2.LEFT)
	await _real(2.0)
	_check_eq(shown[0], 1, "el cartel aparece una vez")
	_check(main.panel_visible(), "el cartel se ve")

	_section("reintentar")
	main.restart()
	await _frames(3)
	_check(not main.panel_visible(), "sin cartel")
	_check(main.player.get_health().is_full(), "vida llena")
	_check_eq(get_nodes_in_group(&"enemies").size(), count, "enemigos completos")
	_check_eq(Engine.time_scale, 1.0, "tiempo normal")
	_check_eq(get_nodes_in_group(&"player").size(), 1, "un solo jugador")
	main.queue_free()
	await _frames(2)
	_finish()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _real(seconds: float) -> void:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
