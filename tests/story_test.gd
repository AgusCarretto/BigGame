extends "res://tests/test_base.gd"
## @lento
## El primer día guiado (R2.1, historia.md §11.2 a §11.6): Simón acompaña, el murciélago de la plaza, la leyenda
## frente a la estatua, la brújula en la boca, la primera bajada, el regreso y las puertas. Además: "Ahora:" en el
## HUD y el diario, la aguja, la presentación gradual (misiones, tablero y pesca después de la primera vuelta),
## los "!" de la historia y los textos según el cuerpo.


func _initialize() -> void:
	_section("Reglas")
	Progress.new_game()
	_check_eq(Story.stage(), "libre", "una partida nueva sin despertar es el juego abierto (los tests de siempre)")
	_check_eq(Story.clean(null, 0, true)["etapa"], "leyenda", "partida de antes de R2 sin bajadas: la leyenda")
	_check_eq(Story.clean(null, 3, true)["etapa"], "libre", "con bajadas: el juego abierto")
	Story.begin()
	_check_eq(Story.stage(), "despertar", "el despertar empieza el primer día")
	_check(not Story.set_stage("despertar") and Story.set_stage("plaza") and not Story.set_stage("despertar"), "solo avanza")
	Progress.hero = {"cuerpo": "chica", "nombre": "Agus"}
	_check(Story.tr_key("STORY_Z1_02").ends_with("sola."), "chica: \"nacer lo hiciste sola\"")
	_check(Story.tr_key("STORY_Z1_08").contains("sos la que"), "chica: \"vos sos la que más ganas tiene\"")
	_check(Story.tr_key("Q_HENS_END_2").contains("eras chica"), "chica: las escenas de misiones también (\"cuando eras chica\")")
	Progress.hero = {"cuerpo": "chico", "nombre": "Agus"}
	_check(Story.tr_key("STORY_Z1_02").ends_with("solo."), "chico: \"solo\"")
	_check(Story.tr_key("STORY_Z1_GO").contains("llevalo"), "chico: \"llevalo\"")

	_section("Presentación gradual")
	_check(Quests.offers("vecina").is_empty(), "sin misiones de vecinos antes de la primera vuelta")
	_check(Quests.board_offers().is_empty(), "ni pedidos en el tablero")
	_check(not Story.side_open() and not Story.has_compass(), "ni pesca ni brújula")

	_section("Plaza: Simón acompaña")
	Main.ask_for_hero = false
	var main: Main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _real(0.4)
	# Main arranca una partida nueva: el primer día se vuelve a empezar y se sale de casa.
	Progress.hero = {"cuerpo": "chico", "nombre": "Agus"}
	Story.begin()
	main.go_to("aldea")
	await _real(0.6)
	_check_eq(Story.stage(), "plaza", "al salir: etapa plaza")
	var v: Village = main.room as Village
	await _real(0.3)
	var simon: Villager = v.townsfolk.person("simon")
	_check(simon != null and simon.global_position.distance_to(main.player.global_position) < 80.0, "Simón espera al lado del jugador al salir")
	_check_eq(main.hud.shown_goal(), tr("NOW_PLAZA_SHORT"), "HUD: \"Ahora\" corto")
	_check(not main.hud.compass_visible(), "sin brújula todavía")
	var board: Interactable = v.find_child("BoardRead", true, false)
	_check(board != null and not board.enabled, "el tablero no se usa todavía")
	main.inventory.open()
	main.inventory.show_tab("diario")
	var now_label: Label = main.inventory.find_child("Now", true, false)
	_check(now_label != null and now_label.text == tr("NOW_LABEL") % tr("NOW_PLAZA"), "el diario arranca con \"Ahora:\"")
	main.inventory.close()
	# Caminar hacia la plaza: Simón sigue.
	var front: Vector2 = main.story._statue_front()
	_place(main, front + Vector2(0, 420))
	var gap: float = simon.global_position.distance_to(main.player.global_position)
	await _real(2.0)
	var gap2: float = simon.global_position.distance_to(main.player.global_position)
	_check(gap2 < gap - 120.0 or gap2 < 70.0, "Simón va con el jugador (de %d a %d px)" % [gap, gap2])

	_section("Murciélago")
	_place(main, front + Vector2(0, 200))
	await _real(0.5)
	_check_eq(Story.stage(), "murcielago", "cerca de la estatua baja el murciélago")
	var bat: Enemy = main.story.bat
	_check(bat != null and is_instance_valid(bat), "hay un murciélago en la plaza")
	_check(main.controls.hints.has(&"attack") and not main.controls.hints.has(&"dodge"), "late el botón de atacar (R3.7c: el dash todavía no existe)")
	main.player.get_health().setup(100)
	main.player.take_hit(200, main.player.global_position + Vector2(10, 0))
	_check(main.player.get_health().hp >= 30, "la primera pelea no te mata (vida %d)" % main.player.get_health().hp)
	bat.apply_hit(999, main.player.global_position, 0)
	await _real(0.6)
	_check_eq(Story.stage(), "leyenda", "vencido el murciélago: la leyenda")
	_check(main.controls.hints.is_empty(), "se apagan las marcas de los botones")
	var elias: Villager = v.townsfolk.person("anciano")
	_check(elias != null, "Elías llega a la plaza")
	await _real(0.5)
	_check(elias.get_node_or_null("StoryMark") != null, "Elías tiene el \"!\" de la historia")
	_check(simon.get_node_or_null("QuestMark") == null, "y nadie tiene \"!\" de misión")

	_section("La leyenda")
	main.talk("anciano")
	_check(main.dialog.is_open() and main.dialog.text() == Story.tr_key("STORY_Z1_01"), "empieza §11.3")
	for i: int in 6:
		main.dialog.press(0)
	_check_eq(main.dialog.text(), Story.tr_key("STORY_Z1_07"), "la frase n.º 1 de la promesa")
	_check_eq(main.dialog.option_texts(), [tr("STORY_ANS_GO"), tr("STORY_ANS_DOUBT")] as Array[String], "dos respuestas")
	main.dialog.press(1)
	_check_eq(main.dialog.text(), Story.tr_key("STORY_Z1_08"), "si dudás: \"puede que no seas vos\"")
	main.dialog.press(0)
	main.dialog.press(0)
	_check_eq(main.dialog.speaker(), tr("NPC_SIMON"), "Simón se ofrece a llevarte")
	main.dialog.press(0)
	_check_eq(Story.stage(), "a_la_boca", "a la boca")
	_check_eq(main.hud.shown_goal(), tr("NOW_FOLLOW_SIMON_SHORT"), "Ahora: seguir a Simón")

	_section("La brújula")
	var mouth: Vector2 = main.story._mouth_front()
	simon.global_position = mouth + Vector2(-34, 4)
	_place(main, mouth + Vector2(0, 40))
	await _real(0.6)
	_check(main.dialog.is_open() and main.dialog.text() == tr("STORY_Z1_10"), "en la boca empieza §11.4")
	for i: int in 5:
		main.dialog.press(0)
	_check_eq(Story.stage(), "bajar", "con la brújula: a bajar")
	await _real(0.3)
	_check(main.hud.compass_visible(), "la aguja aparece en el HUD")
	var to_mouth: float = (main.story.target_position() - main.player.global_position).angle()
	_check(absf(angle_difference(main.hud._compass_angle, to_mouth)) < 0.2, "y apunta a la boca")
	_check(main.story.elder_hello() == Story.tr_key("HELLO_ELDER_BUSY"), "Elías no dice \"contame qué encontraste\" si nunca bajaste")

	_section("Primera bajada y regreso")
	main.call("_on_entrance")
	await _real(1.2)
	_check(main.room is DungeonFloor, "baja al piso 1")
	_check_eq(Story.stage(), "piso1", "Ahora: el piso 1")
	main.call("_walk_home")
	await _real(1.2)
	_check(main.room is Village, "vuelve a la aldea")
	_check_eq(Story.stage(), "volviste", "Simón te espera")
	v = main.room as Village
	simon = v.townsfolk.person("simon")
	_check(simon != null and simon.global_position.distance_to(main.player.global_position) < 120.0, "cerca de donde llegaste")
	await _real(2.5)
	_check(main.dialog.is_open() and main.dialog.text() == tr("STORY_Z1_15"), "\"¡Volviste! Traje dos manzanas\"")
	for i: int in 3:
		main.dialog.press(0)
	_check_eq(Story.stage(), "contale", "Ahora: contarle a Elías")
	main.talk("anciano")
	_check_eq(main.dialog.text(), tr("STORY_Z1_18"), "§11.6, las puertas")
	for i: int in 3:
		main.dialog.press(0)
	_check_eq(Story.stage(), "libre", "el juego abierto")
	_check(not Quests.offers("vecina").is_empty(), "ahora sí hay misiones de los vecinos")
	await _real(0.5)
	_check((v.find_child("BoardRead", true, false) as Interactable).enabled, "y el tablero")
	_check(main.hud.shown_goal() == tr("NOW_DEEPER_SHORT") % 2, "Ahora: llegar al piso 2")
	var was_deep: int = Progress.deepest
	for f: int in [2, 3, 4, 5]:
		Progress.deepest = f
		_check_eq(Story.now_text(true), tr("NOW_FLOOR%d_SHORT" % f), "Ahora: la pista del piso %d" % f)
	Progress.deepest = was_deep

	_section("Las vueltas siguientes")
	main.call("_on_entrance")
	await _real(1.2)
	main.call("_walk_home")
	await _real(1.0)
	v = main.room as Village
	var someone: Villager = v.townsfolk.people.values()[0]
	_place(main, someone.global_position + Vector2(40, 0))
	await _real(0.4)
	var said: Array[String] = []
	for who: Villager in v.townsfolk.people.values():
		if who.bubble().is_showing():
			said.append(who.bubble().text())
	var lines: Array[String] = []
	for k: String in ["RETURN_SAY_1", "RETURN_SAY_2", "RETURN_SAY_3", "RETURN_SAY_4"]:
		lines.append(tr(k))
	_check(said.any(func(t: String) -> bool: return t in lines), "al volver, el primer vecino que cruzás comenta (%s)" % [said])
	# R3.11b: el objetivo no cambió al volver: el del centro no lo repite (queda solo el de arriba a la izquierda).
	_check(main.toast.current_text() != tr("NOW_LABEL") % Story.now_text(), "al volver sin objetivo nuevo, el centro no repite el \"Ahora:\"")
	_check_eq(main.hud.shown_goal(), Story.now_text(true), "el objetivo sigue arriba a la izquierda")

	main.queue_free()
	await _real(0.2)
	_finish()


func _place(main: Main, at: Vector2) -> void:
	main.player.global_position = at
	main.player.reset_physics_interpolation()


func _real(seconds: float) -> void:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
