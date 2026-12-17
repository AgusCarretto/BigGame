extends "res://tests/test_base.gd"
## v0.3: nivel de cuenta. Experiencia por enemigo, curva de niveles, puntos para vida/fuerza/velocidad, el festejo
## al subir y que el jugador cambie de verdad.


func _initialize() -> void:
	_section("experiencia y niveles")
	Progress.new_game()
	_check_eq(Progress.level, 1, "se empieza en nivel 1")
	_check(Progress.xp_for("skeleton", 1) > Progress.xp_for("bat", 1), "el esqueleto da más que el murciélago")
	_check(Progress.xp_for("skeleton", 4) > Progress.xp_for("skeleton", 1), "más hondo, más experiencia")
	var need: int = Progress.xp_to_next()
	_check_eq(Progress.add_xp(need - 1), 0, "un punto antes no sube")
	_check_eq(Progress.add_xp(1), 1, "con lo justo sube un nivel")
	_check_eq(Progress.level, 2, "nivel 2")
	_check_eq(Progress.xp, 0, "la barra vuelve a cero")
	_check(Progress.xp_to_next() > need, "el siguiente nivel pide más")
	var per: int = int(Progress.prog()["experiencia"]["puntos_por_nivel"])
	_check_eq(Progress.points, per, "da puntos para repartir")
	_check(Progress.add_xp(100000) > 1, "mucha experiencia junta sube varios niveles")

	_section("puntos")
	Progress.new_game()
	_check(not Progress.spend("fuerza"), "sin puntos no se reparte")
	_check(not Progress.STATS.has("vida"), "R3.7a: no hay punto de vida (la vida son los corazones)")
	Progress.points = 3
	var base: Dictionary = Progress.player_stats()
	_check(Progress.spend("fuerza") and Progress.spend("agilidad"), "un punto en cada uno")
	_check(not Progress.spend("vida"), "en vida no se puede")
	var st: Dictionary = Progress.player_stats()
	_check_eq(int(st["corazones"]), int(base["corazones"]), "los puntos no dan corazones")
	_check(st["fuerza"] > base["fuerza"], "más fuerza")
	_check(st["velocidad"] > base["velocidad"], "la Agilidad da más velocidad")
	_check(not Progress.spend("velocidad"), "R3.7b: Velocidad ya no es un atributo")
	Progress.points = 99
	var cap: int = Attributes.max_points()
	while Progress.spend("fuerza"):
		pass
	_check_eq(int(Progress.spent["fuerza"]), cap, "cada atributo tiene tope (%d)" % cap)

	_section("guardado")
	Progress.level = 5
	Progress.xp = 3
	var d: Dictionary = Progress.to_dict()
	Progress.new_game()
	Progress.from_dict(d)
	_check(Progress.level == 5 and Progress.xp == 3 and int(Progress.spent["fuerza"]) == cap, "nivel, experiencia y puntos")

	_section("en el juego")
	Progress.new_game()
	var main: Main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	for i in 10:
		await process_frame
	var p: Player = main.player
	p.get_health().apply_damage(30, Vector2.ZERO)
	var ups: Array[int] = [0]
	main.level_up.connect(func(_l: int) -> void: ups[0] += 1)
	main.gain_xp(Progress.xp_to_next())
	_check_eq(ups[0], 1, "festeja una vez")
	_check(p.get_children().any(func(n: Node) -> bool: return n is LevelUpFx), "con el destello dorado")
	_check(p.get_health().is_full(), "y la vida llena")
	_check_eq(main.hud.shown_level(), 2, "el HUD dice nivel 2")
	_check(main.hud.shown_points() > 0, "el retrato del HUD avisa que hay puntos (R3.9a)")
	_check(not main.game_menu.get_node("MenuButton").text.contains("+"), "y el botón Menú ya no")
	var strength: float = float(p.stats["fuerza"])
	main.open_character()
	main.character.spend("fuerza")
	_check(float(p.stats["fuerza"]) > strength, "un punto en fuerza le llega al jugador")
	main.character.close()
	main.queue_free()
	await process_frame
	_finish()
