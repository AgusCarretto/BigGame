extends "res://tests/test_base.gd"
## @lento
## Los secretos de la región (hito 5, data/secretos.json): cada uno está en el mapa con su pista, se resuelve como dice
## el diseño y queda guardado (Progress.secrets).


func _initialize() -> void:
	Progress.secrets = {}
	Progress.hour = 11.0
	var main: Main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _frames(3)
	main.go_to("aldea")
	await _real(0.8)
	var v: Village = main.room
	var s: Secrets = v.secrets
	var cfg: Dictionary = Progress.secrets_cfg()

	_section("están en el mapa")
	for n: String in ["HollowTree", "HollowRoot", "StatueOfTen", "LooseTile", "PlazaWell", "IslandPost", "TrainingDummy", "ChoppingStump", "SawLogs", "Door_arbol_hueco", "LookStatue", "LookWell"]:
		_check(v.find_child(n, false, false) != null, n)
	_check_eq(s.runes.size(), 5, "cinco piedras rúnicas")
	_check(v.find_children("Crack", "", false, false).size() + v.find_children("Crack*", "", false, false).size() >= 2, "las dos grietas (cascada y bodega)")
	_check(v.find_child("Look_PROMISE_HOOK", false, false) != null, "el poste de la isla se mira desde el muelle")
	_check(v.hedges.size() > 10, "el estanque escondido está cerrado por un cerco (%d arbustos)" % v.hedges.size())

	_section("piedras rúnicas")
	var order: Array = cfg["runas_orden"]
	s.touch_rune(int(order[0]))
	_check_eq(s.runes_lit(), 1, "la primera del orden se prende")
	s.touch_rune(int(order[2]))
	_check_eq(s.runes_lit(), 0, "una fuera de orden apaga todas")
	main.dialog.close()
	for id: Variant in order:
		s.touch_rune(int(id))
	_check(bool(Progress.secrets.get("runas", false)) and s.runes_lit() == 5, "en el orden de la estatua: resuelto")
	_check(main.dialog.is_open() and main.dialog.text() == tr("RUNE_SOLVED"), "y lo cuenta")
	main.dialog.close()
	await _real(0.8)
	_check(v.hedges.is_empty(), "el cerco se abre")

	_section("baldosa suelta y el gato")
	var p: Player = main.player
	p.global_position = s.tile_at + Vector2(0, 12)
	p.reset_physics_interpolation()
	await _frames(2)
	for i: int in int(cfg["gato"]["golpes"]):
		p.swing.emit({}, Vector2.UP)
	_check(bool(Progress.secrets.get("baldosa", false)), "a los golpes la baldosa se levanta")
	_check(is_instance_valid(s.cat), "abajo hay un gato")
	main.dialog.close()
	var start_day: int = Progress.day
	Progress.fish = {}
	s.feed_cat()
	_check_eq(main.dialog.text(), tr("CAT_WANTS_FISH"), "el gato pide un pescado")
	main.dialog.close()
	Progress.fish = {"mojarra": 5}
	s.feed_cat()
	main.dialog.close()
	s.feed_cat()
	_check_eq(main.dialog.text(), tr("CAT_FED_TODAY"), "come una vez por día")
	main.dialog.close()
	for d: int in range(1, int(cfg["gato"]["dias"])):
		Progress.day = start_day + d
		s.feed_cat()
		main.dialog.close()
	_check_eq(str(Progress.secrets.get("gato", "")), "casa", "tres días seguidos: se muda a tu casa")
	main.go_to("casa")
	await _frames(4)
	_check(main.room.find_child("HomeCat", false, false) != null, "y duerme en tu cama")

	_section("círculo de hongos (de noche)")
	Progress.hour = 23.0
	main.go_to("aldea")
	await _real(0.8)
	v = main.room
	s = v.secrets
	p = main.player
	p.global_position = s.circle_center
	p.reset_physics_interpolation()
	await _real(float(cfg["bendicion"]["segundos_quieto"]) + 0.8)
	_check_eq(str(Progress.secrets.get("bendicion", "")), "lista", "quieto en el medio: bendición")
	main.dialog.close()
	var hp_before: int = p.get_health().max_hp
	main.go_to("piso1")
	await _frames(4)
	_check_eq(main.player.get_health().max_hp, hp_before + Hearts.hp_of(int(cfg["bendicion"]["corazones"])), "en la bajada da un corazón más")
	main.go_to("aldea")
	await _frames(4)
	_check(not Progress.secrets.has("bendicion"), "y se termina al volver")

	_section("árbol hueco")
	Progress.hour = 11.0
	var gold: int = Progress.banked
	main.go_to("arbol_hueco")
	await _frames(4)
	var chalk: Label = main.room.find_child("ChalkText", true, false)
	_check(chalk != null and chalk.text.contains(Progress.display_name()), "los dibujos de tiza con tu nombre")
	var box: Interactable = main.room.find_child("Secret_caja", true, false)
	_check(box != null, "la caja de chucherías")
	if box:
		box.used.emit()
		_check_eq(Progress.banked, gold + int(cfg["arbol_oro"]), "con %d de oro" % int(cfg["arbol_oro"]))
		main.dialog.close()
		box.used.emit()
		_check_eq(Progress.banked, gold + int(cfg["arbol_oro"]), "una sola vez")
		main.dialog.close()

	_section("promesas")
	main.go_to("aldea")
	await _real(0.6)
	var well: Interactable = main.room.find_child("LookWell", false, false)
	well.used.emit()
	_check_eq(main.dialog.text(), tr("PROMISE_WELL"), "el pozo sugiere un farol")
	main.dialog.close()
	_finish()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _real(seconds: float) -> void:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
