extends "res://tests/test_base.gd"
## Salidas de los pisos (RoomExit): nada se usa al pisarlas. Abierta, la salida muestra su globito y el botón de
## acción dice "Volver" o "Bajar"; recién al apretarlo lleva a la aldea o al piso siguiente. Pararse encima justo
## cuando se abre tampoco cuenta (antes, por un aviso de física atrasado, eso mandaba a la aldea).


func _initialize() -> void:
	var main: Main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _frames(3)
	main.go_to("piso1")
	await _frames(3)
	var p: Player = main.player
	p.get_health().setup(100000)
	var portal: RoomExit = _portal(main)

	_section("cerrada y abierta debajo del jugador")
	_put(p, portal.global_position)
	await physics_frame
	await physics_frame
	portal.open()
	for i: int in 6:
		await physics_frame
	_check_eq(main.room_id, "piso1", "abrirse debajo del jugador no lo lleva a la aldea")

	_section("pisarla")
	_put(p, portal.global_position + Vector2(0, -120))
	await _real(0.15)
	_check(not portal.use_point().is_focused(), "lejos no hay globito")
	_check_eq(main.controls.interact_text, "", "y el botón es la espada")
	_put(p, portal.global_position)
	await _real(0.2)
	_check_eq(main.room_id, "piso1", "pisarla no la usa")
	_check(portal.use_point().bubble_visible(), "aparece el globito")
	_check_eq(main.controls.interact_text, tr("VERB_BACK"), "el botón dice Volver")

	_section("usarla")
	await _press()
	_check_eq(main.room_id, "aldea", "el botón de acción lleva a la aldea")
	main.queue_free()
	await _frames(2)
	_finish()


func _portal(main: Main) -> RoomExit:
	return main.exits.filter(func(x: RoomExit) -> bool: return x.kind == RoomExit.Kind.PORTAL)[0]


func _put(p: Player, at: Vector2) -> void:
	p.global_position = at
	p.reset_physics_interpolation()


func _press() -> void:
	for pressed: bool in [true, false]:
		var e := InputEventAction.new()
		e.action = &"action"
		e.pressed = pressed
		Input.parse_input_event(e)
		await _real(0.12)


func _frames(n: int) -> void:
	for i: int in n:
		await process_frame


func _real(seconds: float) -> void:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
