extends "res://tests/test_base.gd"
## @lento
## Edificios con identidad (hito 2, docs/diseno/mundo.md §5): herrería con alero, chispas sincronizadas con los
## martillazos de Bruno y vapor; tienda con cartel colgante y frascos que brillan; posada con el farol grande; casa
## de Elías con torre; carpintería; cabaña de Ramiro; muelle con farol y bote. El techo que tapa al jugador se aclara.
## Al volver de la mazmorra se aparece en la plaza. El Menú tiene un contador de FPS.


func _initialize() -> void:
	var main: Main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _real(0.8)
	var v: Village = main.room
	var p: Player = main.player
	p.get_health().setup(100000)

	_section("edificios")
	for n: String in ["Shed", "AnvilSparks", "Steam", "FlaskShelf", "BigLantern", "Tower", "Dock", "DockLamp", "Boat", "Clothesline"]:
		_check(v.find_child(n, true, false) != null, n)
	_check_eq(v.find_children("HangingSign*", "", true, false).size(), 2, "dos carteles colgantes (herrería y tienda)")
	for key: String in ["SIGN_INN", "SIGN_CARPENTER", "SIGN_FISHER", "SIGN_ELDER_HOME"]:
		_check(v.find_child("Sign_" + key, true, false) != null, "cartel %s" % key)

	_section("martillazos")
	# Bruno martilla en el alero antes de abrir la herrería (data/rutinas.json, data/horarios.json).
	Progress.hour = 6.5
	main.go_to("aldea")
	await _real(0.3)
	while not (main.room as Village).people_ready():
		await process_frame
	await _real(0.7)
	v = main.room
	p = main.player
	p.get_health().setup(100000)
	var sparks: Props.Sparks = v.find_child("AnvilSparks", true, false)
	var bruno: Villager = v.townsfolk.person("herrero")
	_check(bruno != null and sparks.active, "a la mañana Bruno trabaja en el yunque y saltan chispas")
	var vis: CharacterVisual = bruno.get_visual()
	sparks.strike()
	await process_frame
	_check_eq(vis.anim, "slash", "cada chispazo es un martillazo de Bruno")
	_check(sparks.strikes_per_minute() > 30.0 and sparks.strikes_per_minute() < 120.0, "a un ritmo de herrero (%d por minuto)" % sparks.strikes_per_minute())

	_section("muelle")
	var dock: Node2D = v.get_node("Dock")
	var planks: Sprite2D = dock.get_node("DockPlanks")
	var on_dock: Vector2 = planks.global_position + Vector2(60, 32)
	_check(dock.get_children().filter(func(n: Node) -> bool: return n is Props.DockPost).size() >= 3, "pilotes en el agua")
	_check(not _solid_at(v, on_dock), "sobre el muelle se camina (%s)" % on_dock)
	_check(_solid_at(v, on_dock + Vector2(0, 80)), "al costado, el agua frena")

	_section("techo semitransparente")
	_check(not v.roof_faded(), "al principio ningún techo está aclarado")
	var shop: Interactable = v.find_child("ShopDoor", true, false)
	_put(p, shop.global_position + Vector2(0, -150))
	await _real(0.6)
	_check(v.roof_faded(), "detrás de la tienda, su techo se aclara")
	_put(p, shop.global_position + Vector2(0, 40))
	await _real(0.6)
	_check(not v.roof_faded(), "delante, vuelve a estar entero")

	_section("vuelta a la plaza")
	main.go_to("piso1")
	await _real(0.4)
	main.call("_return_home")
	await _real(0.5)
	var village: Village = main.room
	_check(main.player.global_position.distance_to(village.plaza_spawn()) < 4.0, "al volver por el portal se aparece en la plaza")
	_check(village.plaza_spawn().distance_to(village.player_spawn()) > 64.0, "y no en la salida de casa")

	_section("FPS")
	var fps: FpsCounter = main.game_menu.fps
	_check(not fps.visible, "el contador empieza oculto")
	main.menu.toggle_fps()
	_check(fps.visible, "el menú de desarrollo lo prende (y Opciones, ver game_menu_test)")
	await _real(1.1)
	_check(fps.text.contains("FPS"), "muestra los FPS (%s)" % fps.text)
	main.menu.toggle_fps()

	main.queue_free()
	await _real(0.2)
	_finish()


func _put(p: Player, at: Vector2) -> void:
	p.global_position = at
	p.reset_physics_interpolation()


func _solid_at(v: Node2D, at: Vector2) -> bool:
	var q := PhysicsPointQueryParameters2D.new()
	q.position = at
	q.collision_mask = 1
	return not v.get_world_2d().direct_space_state.intersect_point(q).is_empty()


func _real(seconds: float) -> void:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
