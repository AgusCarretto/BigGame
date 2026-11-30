extends "res://tests/test_base.gd"
## Salidas de los pisos (RoomExit): pararse encima cuando se abre no cuenta, entrar sí, y un toque de la salida
## cerrada en el paso de física anterior a abrirse no cuenta como entrada (Godot avisa body_entered un paso tarde:
## antes eso mandaba a la aldea).


func _initialize() -> void:
	var main: Main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _frames(3)
	main.go_to("piso1")
	await _frames(3)
	var p: Player = main.player
	p.get_health().setup(100000)
	var portal: RoomExit = _portal(main)
	var away: Vector2 = portal.global_position + Vector2(0, -120)

	_section("tocarla cerrada y abrirla en el mismo cuadro")
	_put(p, portal.global_position)
	await physics_frame
	await physics_frame
	_put(p, away)
	portal.open()
	for i: int in 4:
		await physics_frame
	_check_eq(main.room_id, "piso1", "no lleva a la aldea")

	_section("parado encima al abrirse")
	main.go_to("piso1")
	await _frames(3)
	p = main.player
	p.get_health().setup(100000)
	portal = _portal(main)
	_put(p, portal.global_position)
	await physics_frame
	portal.open()
	for i: int in 4:
		await physics_frame
	_check_eq(main.room_id, "piso1", "no cuenta")

	_section("salir y entrar")
	_put(p, away)
	await physics_frame
	await physics_frame
	_check_eq(main.room_id, "piso1", "salir no la usa")
	_put(p, portal.global_position)
	await physics_frame
	await _frames(2)
	_check_eq(main.room_id, "aldea", "entrar lleva a la aldea")

	main.queue_free()
	await _frames(2)
	_finish()


func _portal(main: Main) -> RoomExit:
	return main.exits.filter(func(x: RoomExit) -> bool: return x.kind == RoomExit.Kind.PORTAL)[0]


func _put(p: Player, at: Vector2) -> void:
	p.global_position = at
	p.reset_physics_interpolation()


func _frames(n: int) -> void:
	for i: int in n:
		await process_frame
