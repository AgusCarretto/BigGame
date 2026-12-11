extends "res://tests/test_base.gd"
## @lento
## Interiores: la puerta de la casa, la tienda y la herrería llevan adentro con un fundido; adentro está su NPC
## (Rosa detrás del mostrador, alcanzable desde adelante; Bruno junto al yunque) o la cama; "Salir" vuelve a la
## aldea, frente a la misma puerta.


func _initialize() -> void:
	var main: Main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _real(0.4)

	# Rosa está en la tienda de 9 a 17; Bruno, en la fragua de adentro de 13 a 17 (a la mañana trabaja afuera, en el alero).
	for case: Array in [["HomeDoor", "casa", "Bed", 10.0], ["ShopDoor", "tienda", "Talk_tendera", 10.0], ["SmithDoor", "herreria", "Talk_herrero", 14.0]]:
		_section(case[1])
		Progress.hour = case[3]
		var door: Interactable = main.room.get_node(case[0])
		var outside: Vector2 = door.global_position
		await _use(main, door)
		_check(main.toast.get_child(0).modulate.a > 0.3, "entrar oscurece la pantalla")
		await _real(0.5)
		_check_eq(main.room_id, case[1], "la puerta lleva adentro")
		_check(main.room is Interior, "es un interior")
		_check(main.hud.place_banner_visible() and main.hud.shown_place() != tr("VILLAGE"), "el cartel dice el lugar (%s)" % main.hud.shown_place())
		var thing: Interactable = main.room.find_child(case[2], true, false)
		_check(thing != null, "adentro está %s" % case[2])
		if thing:
			await _use(main, thing)
			if case[1] == "casa":
				await _real(0.6)
				_check(main.player.get_health().is_full(), "dormir cura")
			else:
				_check(main.dialog.is_open(), "se habla desde adelante del mostrador o el yunque")
				main.dialog.close()
		await _use(main, main.room.get_node("ExitDoor"))
		await _real(0.5)
		_check_eq(main.room_id, "aldea", "Salir vuelve a la aldea")
		_check(main.player.global_position.distance_to(outside) < 40.0, "frente a la misma puerta")
	main.queue_free()
	await _real(0.1)
	_finish()


func _use(main: Main, it: Interactable) -> void:
	var p: Player = main.player
	p.global_position = it.global_position + Vector2(0, 10)
	p.reset_physics_interpolation()
	await _real(0.25)
	for pressed: bool in [true, false]:
		var e := InputEventAction.new()
		e.action = &"action"
		e.pressed = pressed
		Input.parse_input_event(e)
		await _real(0.08)


func _real(seconds: float) -> void:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
