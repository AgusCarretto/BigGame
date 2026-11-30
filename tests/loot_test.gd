extends "res://tests/test_base.gd"
## @lento
## Un enemigo muerto suelta monedas que saltan, el imán las trae cuando el jugador se acerca y el HUD suma el oro.


func _initialize() -> void:
	var main: Main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _real(0.3)
	main.go_to("combate")
	await _real(0.3)
	Progress.run_gold = 0
	var player: Player = main.player
	var sk: Enemy = get_nodes_in_group(&"enemies")[0]
	var far: Vector2 = sk.global_position
	player.global_position = far + Vector2(150, 0)
	player.reset_physics_interpolation()
	sk.apply_hit(99999, far, 0)
	await _real(0.5)
	var coins: Array = main.room.get_children().filter(func(n: Node) -> bool: return n is Coin)
	_check(coins.size() >= 1, "suelta monedas (%d)" % coins.size())
	_check_eq(Progress.run_gold, 0, "lejos: no se juntan solas")
	player.global_position = far + Vector2(30, 0)
	player.reset_physics_interpolation()
	await _real(1.2)
	_check(Progress.run_gold > 0, "el imán las trae al acercarse (%d de oro)" % Progress.run_gold)
	_check_eq(main.room.get_children().filter(func(n: Node) -> bool: return n is Coin).size(), 0, "no quedan monedas")
	_check_eq(main.hud.shown_gold(), Progress.total_gold(), "el HUD muestra el oro")
	_check(main.hud.shown_place() != "", "el HUD muestra el lugar")
	main.queue_free()
	await process_frame
	_finish()


func _real(seconds: float) -> void:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
