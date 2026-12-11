extends "res://tests/test_base.gd"
## Interacción en la aldea: nada se abre al pasar; cerca de un NPC aparece su globito (solo el del más cercano) y el
## botón de ataque dice "Hablar"; mantener el botón no pega; tocar el globito o apretar el botón abre el cuadro de
## diálogo con su nombre, su retrato y el texto que aparece de a poco; "Chau" lo cierra y el juego sigue.


func _initialize() -> void:
	var main: Main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _real(0.2)
	# A las 13 Don Elías está en la plaza y Doña Inés teje en su porche (data/rutinas.json).
	Progress.hour = 13.0
	main.go_to("aldea")
	await _real(0.3)
	while not (main.room as Village).people_ready():
		await process_frame
	await _real(0.1)
	var p: Player = main.player
	var rosa: Interactable = main.room.find_child("Talk_anciano", true, false)
	var bruno: Interactable = main.room.find_child("Talk_vecina", true, false)
	_check(rosa != null and bruno != null, "el anciano y la vecina se pueden usar")

	_section("lejos")
	_put(p, rosa.global_position + Vector2(0, 140))
	await _real(0.15)
	_check(main.interaction.focused == null, "lejos no hay nada a tiro")
	_check(not rosa.bubble_visible(), "ni globito")
	_check_eq(main.controls.interact_text, "", "no hay botón de acción (R3.2)")

	_section("cerca")
	_put(p, rosa.global_position + Vector2(0, 14))
	await _real(0.3)
	_check(main.interaction.focused == rosa, "el anciano queda a tiro")
	_check(rosa.bubble_visible() and not bruno.bubble_visible(), "solo su globito")
	_check_eq(main.controls.interact_text, tr("VERB_TALK"), "el botón de acción dice Hablar")
	_check_eq(main.controls.interact_verb, int(Interactable.Verb.TALK), "con el ícono de hablar")
	_check(not main.dialog.is_open() and not main.choice.is_open(), "pasar cerca no abre nada")
	Input.action_press(&"action")
	await _real(0.3)
	Input.action_release(&"action")
	_check_eq(p.state, Player.State.FREE, "mantener la acción no pega")
	main.dialog.close()
	await _real(0.2)
	# R3.2: el ataque siempre pega, aunque haya alguien a tiro: no abre nada.
	p.try_attack()
	_check_eq(p.state, Player.State.ATTACK, "el ataque pega aunque haya alguien a tiro")
	_check(not main.dialog.is_open(), "y no abre el diálogo")
	await _real(0.8)

	_section("hablar")
	await _press()
	_check(main.dialog.is_open(), "el botón abre el diálogo")
	_check(paused, "el juego queda en pausa")
	_check_eq(main.dialog.speaker(), tr("NPC_ELDER"), "con el nombre del anciano")
	_check(main.dialog.has_portrait(), "y su retrato")
	_check(main.dialog.text().contains(Progress.hero_name()) or Progress.hero_name() == "", "el saludo la nombra")
	_check_eq(main.dialog.option_texts(), [tr("OPT_WHAT_NOW"), tr("OPT_ELDER"), tr("BYE")] as Array[String], "ofrece ¿y ahora qué?, hazañas y chau")
	main.dialog.press(2)
	await _real(0.1)
	_check(not main.dialog.is_open() and not paused, "Chau cierra y el juego sigue")
	_check(not main.choice.is_open(), "sin abrir su cartel")

	_section("tocar el globito")
	await _real(0.2)
	(rosa.get_child(1) as Button).pressed.emit()
	_check(main.dialog.is_open(), "tocar el globito también abre el diálogo")
	main.dialog.press(1)
	_check(main.elder.is_open(), "y Encargos abre sus encargos")
	main.elder.close()
	main.queue_free()
	await process_frame
	_finish()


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


func _real(seconds: float) -> void:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
