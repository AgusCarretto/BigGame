extends "res://tests/test_base.gd"
## @lento
## Prueba de humo del ciclo completo, como lo jugaría alguien: aldea → entrada → pisos 1 a 5 (limpiar, juntar el
## oro, bajar por la escalera; en el 5, el jefe y su cofre) → portal a la aldea (el oro queda) → comprar una poción → descansar → bajar y
## morir (se pierde el oro de la bajada y una parte del guardado) → guardado.

var main: Main


func _initialize() -> void:
	main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _real(0.4)
	Progress.new_game()
	main._refresh_hud()
	_check_eq(main.room_id, "aldea", "arranca en la aldea")
	_check(main.room is Village, "la aldea es su propia escena")
	_check_eq(get_nodes_in_group(&"enemies").size(), 0, "en la aldea no hay enemigos")

	_section("bajar")
	await _walk_to(main.room.get_node("DungeonEntrance").global_position)
	_check_eq(main.room_id, "piso1", "la entrada lleva al piso 1")
	var counts: Array[int] = []
	for f in range(1, 6):
		_check_eq(main.room_id, "piso%d" % f, "piso %d" % f)
		var enemies: Array = get_nodes_in_group(&"enemies")
		counts.append(enemies.size())
		var gold_before: int = Progress.run_gold
		if f == 5:
			_check(enemies.size() == 1 and enemies[0] is SkeletonBoss, "piso 5: el jefe solo")
			_check(is_instance_valid(main.boss_bar), "con su barra de vida arriba")
			(enemies[0] as Enemy).apply_hit(100, (enemies[0] as Enemy).global_position + Vector2.LEFT, 0)
			await _real(0.1)
			_check(main.boss_bar.fraction() < 1.0, "la barra baja al pegarle")
		for e: Enemy in enemies:
			e.apply_hit(999999, e.global_position, 0)
		await _real(0.6)
		_check(main.exits.all(func(x: RoomExit) -> bool: return x.is_open), "piso %d: al limpiarlo se abren las salidas" % f)
		await _collect_coins()
		_check(Progress.run_gold > gold_before, "piso %d: se junta oro (%d)" % [f, Progress.run_gold])
		if f == 5:
			var chest: Chest = main.room.get_node_or_null("Chest")
			_check(chest != null, "el jefe deja un cofre")
			if chest:
				await _walk_to(chest.global_position)
				_check(chest.is_open, "el cofre se abre al tocarlo")
			_check(Progress.items.any(func(it: Dictionary) -> bool: return it["id"] == "espada_osea"), "trae la espada ósea")
		var stairs: Array = main.exits.filter(func(x: RoomExit) -> bool: return x.kind == RoomExit.Kind.STAIRS)
		if f < 5:
			_check_eq(stairs.size(), 1, "piso %d: hay escalera" % f)
			await _walk_to(stairs[0].global_position)
		else:
			_check_eq(stairs.size(), 0, "el último piso no tiene escalera")
	_check(counts[3] > counts[0], "los enemigos aumentan (%s)" % [counts])
	_check_eq(Progress.deepest, 5, "piso más hondo: 5")

	_section("volver vivo")
	var run: int = Progress.run_gold
	var portal: RoomExit = main.exits.filter(func(x: RoomExit) -> bool: return x.kind == RoomExit.Kind.PORTAL)[0]
	await _walk_to(portal.global_position)
	_check_eq(main.room_id, "aldea", "el portal vuelve a la aldea")
	_check_eq(Progress.banked, run, "se guarda todo el oro de la bajada")
	_check_eq(Progress.run_gold, 0, "bajada en cero")
	_check_eq(main.hud.shown_gold(), Progress.banked, "el HUD lo muestra")

	_section("tienda")
	var potions: int = Progress.potions
	var banked: int = Progress.banked
	await _walk_to(main.room.get_node("ShopZone").global_position)
	_check(main.shop.is_open(), "la tendera abre la tienda")
	main.shop._on_buy()
	if banked >= Progress.potion_price() and potions < int(Progress.econ()["pociones_max"]):
		_check_eq(Progress.potions, potions + 1, "compra una poción")
		_check_eq(Progress.banked, banked - Progress.potion_price(), "cobra el precio")
		_check_eq(main.player.potions, Progress.potions, "el jugador la lleva")
	main.shop.close()
	_check(not paused, "al cerrar sigue el juego")

	_section("anciano")
	var mats: int = 0
	for id: String in Progress.mats:
		mats += Progress.mat_count(id)
	_check(mats > 0, "los materiales de la bajada quedaron guardados (%d)" % mats)
	_check(not Progress.pending_milestones().is_empty(), "hay hazañas para cobrar")
	var before: int = Progress.banked
	await _walk_to(main.room.get_node("ElderZone").global_position)
	_check(main.choice.is_open(), "el anciano abre su cartel")
	while not main.choice.option_texts().is_empty():
		main.choice.press(0)
	_check(Progress.pending_milestones().is_empty(), "cobra las hazañas")
	_check_eq(Progress.mat_count("hueso") + Progress.mat_count("ala") + Progress.mat_count("gelatina"), 0, "compra todos los materiales")
	_check(Progress.banked > before, "y paga en oro (%d → %d)" % [before, Progress.banked])
	main.choice.close()

	_section("herrero")
	await _walk_to(main.room.get_node("SmithZone").global_position)
	_check(main.choice.is_open(), "el herrero abre su cartel")
	_check_eq(main.choice.option_texts().size(), 2, "ofrece mejorar el arma y la armadura")
	Progress.banked += 500
	Progress.mats = {"hueso": 50, "ala": 50, "gelatina": 50}
	main.call("_open_smith")
	main.choice.press(0)
	_check_eq(int(Progress.equipped_item("arma")["nivel"]), 1, "mejora la espada")
	_check(main.player.get_visual().glow_of("weapon") > 0.0, "y la espada brilla")
	main.choice.close()

	_section("descansar")
	main.player.get_health().apply_damage(40, Vector2.ZERO)
	await _walk_to(main.room.get_node("HomeDoor").global_position)
	_check(main.player.get_health().is_full(), "la casa cura toda la vida")

	_section("morir")
	await _walk_to(main.room.get_node("DungeonEntrance").global_position)
	_check(main.choice.is_open(), "con un portal usado, la entrada pregunta desde dónde")
	_check_eq(main.choice.option_texts().size(), 2, "piso 1 o el del último portal")
	_check(main.choice.option_texts()[1].contains("5"), "el último portal es el del piso 5")
	main.choice.press(0)
	await _real(0.3)
	_check_eq(main.room_id, "piso1", "vuelve a bajar")
	_check(not paused, "al bajar sigue el juego")
	Progress.run_gold = 30
	var saved: int = Progress.banked
	main.player.take_hit(999999, main.player.global_position + Vector2.LEFT)
	await _real(1.8)
	_check(main.panel_visible(), "cartel de muerte")
	_check(main.panel.subtitle() != "", "dice cuánto oro se perdió")
	_check_eq(Progress.run_gold, 0, "pierde el oro de la bajada")
	_check_eq(Progress.banked, saved - floori(saved * float(Progress.econ()["perdida_guardado"])), "y una parte del guardado")
	main.panel.retry_pressed.emit()
	await _real(0.3)
	_check_eq(main.room_id, "aldea", "vuelve a la aldea")
	_check(main.player.get_health().is_full(), "con la vida llena")

	_section("guardado")
	var d: Dictionary = Progress.to_dict()
	_check(d["oro"] == Progress.banked and d["pociones"] == Progress.potions and d["piso_max"] == 5, "oro, pociones y piso más hondo")
	main.queue_free()
	await process_frame
	_finish()


## Pone al jugador en el lugar y espera a que la zona lo detecte (como si hubiera caminado hasta ahí).
func _walk_to(pos: Vector2) -> void:
	var p: Player = main.player
	p.global_position = pos + Vector2(0, 24)
	p.reset_physics_interpolation()
	await _real(0.15)
	p = main.player
	p.global_position = pos
	p.reset_physics_interpolation()
	await _real(0.35)


func _collect_coins() -> void:
	for i in 40:
		var coins: Array = main.room.get_children().filter(func(n: Node) -> bool: return n is Coin)
		if coins.is_empty():
			return
		main.player.global_position = coins[0].global_position
		main.player.reset_physics_interpolation()
		await _real(0.1)


func _real(seconds: float) -> void:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
