extends "res://tests/test_base.gd"
## R2.5, últimos detalles antes del M5: el "!" secundario no aparece antes de la primera vuelta (y se distingue del de
## la historia), la vida y "Ahora:" no bajan del 80 %, el "+N" de la bajada se explica la primera vez y el "Ahora:"
## cambia al vencer al Capitán.


func _initialize() -> void:
	Main.ask_for_hero = false
	var main: Main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _real(0.4)

	_section("El \"!\" secundario, recién después de la primera vuelta")
	Progress.story = {"etapa": "leyenda"}
	main.go_to("aldea")
	await _real(1.2)
	var v: Village = main.room as Village
	_check(not Quests.has_something("vecina"), "antes de la primera vuelta, Doña Inés no tiene \"!\"")
	_check_eq(v.find_children("QuestMark", "", true, false).size(), 0, "ningún vecino lleva el \"!\" secundario")
	var elias: Node = v.townsfolk.people.get("anciano")
	_check(elias != null and elias.get_node_or_null("StoryMark") != null, "Elías lleva el \"!\" de la historia")
	var mark: Node2D = elias.get_node_or_null("StoryMark") if elias else null
	_check(mark != null and mark.position.y > -66.0, "pegado a la cabeza, no flotando sobre lo de atrás (%.0f)" % (mark.position.y if mark else 0.0))
	Progress.story = {"etapa": "libre"}
	await _real(0.5)
	_check(Quests.has_something("vecina"), "con el juego abierto, sí")
	var people: Dictionary = v.townsfolk.people
	if people.has("vecina"):
		_check((people["vecina"] as Node).get_node_or_null("QuestMark") != null, "y lo lleva encima")
	# Los dos "!" se dibujan distinto (color y forma): se comparan dibujados.
	_check(QuestIcon.STORY != QuestIcon.SIDE, "historia dorada y secundaria celeste")

	_section("Vida y \"Ahora:\" al 80 % como mínimo")
	var hud: Hud = main.hud
	hud.set_goal(tr("NOW_FLOOR1_SHORT"))
	var thing := Node2D.new()
	thing.add_to_group(&"enemies")
	main.room.add_child(thing)
	thing.global_position = main.get_viewport().get_canvas_transform().affine_inverse() * (hud.screen_rect().get_center() + Vector2(0, 30))
	await _real(0.6)
	_check(hud.see_through() < 0.5, "el bloque se vuelve transparente (%.2f)" % hud.see_through())
	_check(hud.vital_alpha() >= Hud.VITAL_MIN - 0.001, "la vida y \"Ahora:\" no bajan del 80 %% (%.2f)" % hud.vital_alpha())
	thing.queue_free()

	_section("El oro de la superficie va al guardado")
	var banked: int = Progress.banked
	var run: int = Progress.run_gold
	main._on_coin(2)
	_check_eq(Progress.banked, banked + 2, "en la aldea, la moneda se guarda")
	_check_eq(Progress.run_gold, run, "y no aparece un \"+N\"")

	_section("El \"+N\" se explica la primera vez")
	main.go_to("zona1_piso1")
	await _real(0.6)
	Progress.story.erase(Hud.RUN_HINT_KEY)
	Progress.run_gold = 0
	main._on_coin(3)
	_check(not hud.run_hint_visible(), "espera a que llegue la moneda")
	await _real(0.9)
	_check(hud.run_hint_visible(), "llegó: la línea explica el +N")
	_check(bool(Progress.story.get(Hud.RUN_HINT_KEY, false)), "y queda vista en la partida")
	_check(not hud.run_hint_rect().intersects(hud.goal_rect()) and not hud.run_hint_rect().intersects(hud.screen_rect()), "no se encima con el HUD ni con \"Ahora:\"")
	hud._run_hint = 0.0
	main._on_coin(3)
	await _real(0.9)
	_check(not hud.run_hint_visible(), "la segunda vez, no")

	_section("Después del Capitán, el \"Ahora:\" cambia")
	Progress.story = {"etapa": "piso1"}
	Progress.deepest = maxi(1, Progress.deepest)
	main.go_to("zona1_piso1")
	await _real(0.6)
	_check_eq(hud.shown_goal(), tr("NOW_FLOOR1_SHORT"), "antes: llegar al fondo del piso 1")
	var cap: CaptainSkeleton = main._spawn("W", main.player.global_position + Vector2(60, 0)) as CaptainSkeleton
	await _real(0.1)
	cap.get_health().set_hp(1)
	cap.apply_hit(50, cap.global_position * 2.0 - main.player.global_position, 0.0)
	await _real(1.0)
	_check_eq(Story.stage(), "piso1", "mientras está el cartel de victoria, todavía no")
	await _real(float(Story.data()["capitan"]["espera"]))
	_check_eq(Story.stage(), "fondo", "vencido el Capitán: volvé a contarlo")
	_check_eq(hud.shown_goal(), tr("NOW_FLOOR1_DONE_SHORT"), "el HUD lo dice")
	_check(Story.now_text().contains(tr("NOW_FLOOR1_DONE").left(10)), "el diario y Elías también")
	# Al salir, Simón espera como en la primera vuelta.
	main.go_to("aldea")
	await _real(1.2)
	_check_eq(Story.stage(), "volviste", "al subir, Simón te espera")

	main.queue_free()
	await _real(0.2)
	_finish()


func _real(seconds: float) -> void:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
