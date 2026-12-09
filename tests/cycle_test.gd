extends "res://tests/test_base.gd"
## @lento
## Prueba de humo del ciclo completo, como lo jugaría alguien (acercarse y apretar el botón de acción): aldea → entrada → pisos 1 a 5 (limpiar, juntar el
## oro, bajar por la escalera; en el 5, el jefe y su cofre) → portal a la aldea (el oro queda) → comprar una poción → descansar → bajar y
## morir (pantalla de muerte, volver: se pierde una parte del oro que llevás y despertás en tu casa) → guardado.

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
	await _use(main.room.get_node("DungeonEntrance"))
	_check_eq(main.room_id, "zona1_piso1", "la entrada lleva al piso 1 (el de salas)")
	# El recorrido del piso de salas lo prueba floor1_test; acá se sigue por los pisos de una sala.
	main.go_to("piso1")
	await _real(0.6)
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
				_check(not chest.is_open, "el cofre no se abre solo al pisarlo")
				await _use(chest.get_node("Use"))
				_check(chest.is_open, "se abre con el botón")
			_check(Progress.items.any(func(it: Dictionary) -> bool: return it["id"] == "espada_osea"), "trae la espada ósea")
		var stairs: Array = main.exits.filter(func(x: RoomExit) -> bool: return x.kind == RoomExit.Kind.STAIRS)
		if f < 5:
			_check_eq(stairs.size(), 1, "piso %d: hay escalera" % f)
			await _walk_to(stairs[0].global_position)
			_check_eq(main.room_id, "piso%d" % f, "piso %d: pisar la escalera no baja" % f)
			await _use(stairs[0].use_point())
			# M5.1: del 1 se baja a la gruta de salas (la prueba floor2_test); acá se sigue por los pisos de una sala.
			if main.room_id == "zona1_piso%d" % (f + 1):
				main.go_to("piso%d" % (f + 1))
				await _real(0.6)
		else:
			_check_eq(stairs.size(), 0, "el último piso no tiene escalera")
	_check(counts[3] > counts[0], "los enemigos aumentan (%s)" % [counts])
	_check_eq(Progress.deepest, 5, "piso más hondo: 5")

	_section("volver vivo")
	var run: int = Progress.run_gold
	var portal: RoomExit = main.exits.filter(func(x: RoomExit) -> bool: return x.kind == RoomExit.Kind.PORTAL)[0]
	await _use(portal.use_point())
	_check_eq(main.room_id, "aldea", "el portal vuelve a la aldea")
	_check_eq(Progress.banked, run, "se guarda todo el oro de la bajada")
	_check_eq(Progress.run_gold, 0, "bajada en cero")
	_check_eq(main.hud.shown_gold(), Progress.banked, "el HUD lo muestra")

	_section("tienda")
	var potions: int = Progress.potions
	var banked: int = Progress.banked
	# Volver de 5 pisos lleva el reloj a la tarde-noche; Rosa atiende la tienda de 9 a 17 (data/rutinas.json).
	Progress.hour = 10.0
	await _enter(main.room.get_node("ShopDoor"), "tienda")
	var rosa: Interactable = main.room.find_child("Talk_tendera", true, false)
	await _walk_to(rosa.global_position + Vector2(0, 12))
	_check(not main.shop.is_open() and not main.dialog.is_open(), "pasar cerca de la tendera no abre nada")
	_check(rosa.bubble_visible(), "aparece el globito")
	_check_eq(main.controls.interact_text, tr("VERB_TALK"), "el botón dice Hablar")
	await _use(rosa)
	_check(main.dialog.is_open(), "la tendera saluda")
	_check_eq(main.dialog.speaker(), tr("NPC_SHOP"), "con su nombre")
	main.dialog.press(main.dialog.option_texts().find(tr("OPT_SHOP")))
	_check(main.shop.is_open(), "y abre la tienda")
	main.shop._on_buy()
	if banked >= Progress.potion_price() and potions < int(Progress.econ()["pociones_max"]):
		_check_eq(Progress.potions, potions + 1, "compra una poción")
		_check_eq(Progress.banked, banked - Progress.potion_price(), "cobra el precio")
		_check_eq(main.player.potions, Progress.potions, "el jugador la lleva")
	main.shop.show_tab("vender")
	var gold_before_sale: int = Progress.banked
	var wings: int = Progress.mat_count("ala")
	if wings > 0:
		main.shop.sell("ala")
		_check_eq(Progress.mat_count("ala"), 0, "Rosa compra las alas")
		_check_eq(Progress.banked, gold_before_sale + wings * Progress.mat_price("ala"), "y las paga")
	main.shop.close()
	_check(not paused, "al cerrar sigue el juego")
	await _enter(main.room.get_node("ExitDoor"), "aldea")

	_section("anciano")
	var mats: int = 0
	for id: String in Progress.mats:
		mats += Progress.mat_count(id)
	_check(mats > 0, "los materiales de la bajada quedaron guardados (%d)" % mats)
	_check(not Progress.pending_milestones().is_empty(), "hay hazañas para cobrar")
	# Don Elías está en la plaza de 12 a 16 (data/rutinas.json).
	Progress.hour = 13.0
	main.go_to("aldea")
	await _real(0.3)
	while not (main.room as Village).people_ready():
		await process_frame
	var before: int = Progress.banked
	await _use(main.room.find_child("Talk_anciano", true, false))
	_check(main.dialog.is_open(), "el anciano saluda")
	main.dialog.press(main.dialog.option_texts().find(tr("OPT_ELDER")))
	_check(main.elder.is_open(), "el anciano muestra sus encargos")
	for id: String in main.elder.shown().duplicate():
		main.elder.claim(id)
	_check(Progress.pending_milestones().is_empty(), "cobra los encargos cumplidos")
	_check(Progress.banked > before, "y paga en oro (%d → %d)" % [before, Progress.banked])
	main.elder.close()

	_section("herrero")
	# Bruno trabaja adentro, en la fragua, de 13 a 17 (data/rutinas.json).
	Progress.hour = 14.0
	await _enter(main.room.get_node("SmithDoor"), "herreria")
	await _use(main.room.find_child("Talk_herrero", true, false))
	_check(main.dialog.is_open(), "el herrero saluda")
	main.dialog.press(main.dialog.option_texts().find(tr("OPT_SMITH")))
	_check(main.smith.is_open(), "el herrero abre su pantalla")
	Progress.banked += 500
	Progress.mats = {"hueso": 50, "ala": 50, "gelatina": 50}
	main.smith.select("arma")
	_check(main.smith.upgrade(), "Mejorar sube la espada")
	_check_eq(int(Progress.equipped_item("arma")["nivel"]), 1, "mejora la espada")
	_check(main.player.get_visual().glow_of("weapon") > 0.0, "y la espada brilla")
	main.smith.close()
	await _enter(main.room.get_node("ExitDoor"), "aldea")

	_section("descansar")
	main.player.get_health().apply_damage(40, Vector2.ZERO)
	await _walk_to(main.room.get_node("HomeDoor").global_position)
	_check_eq(main.room_id, "aldea", "pasar por la puerta no entra")
	await _enter(main.room.get_node("HomeDoor"), "casa")
	_check(not main.player.get_health().is_full(), "entrar no cura")
	await _use(main.room.get_node("Bed"))
	await _real(0.6)
	_check(main.player.get_health().is_full(), "dormir en la cama cura toda la vida")
	await _enter(main.room.get_node("ExitDoor"), "aldea")

	_section("morir")
	await _use(main.room.get_node("DungeonEntrance"))
	_check(not main.choice.is_open(), "con una sola zona alcanzada y sin portal, la entrada baja directo")
	await _real(0.3)
	_check_eq(main.room_id, "zona1_piso1", "vuelve a bajar")
	_check(not paused, "al bajar sigue el juego")
	Progress.run_gold = 30
	var carried: int = Progress.total_gold()
	main.player.take_hit(999999, main.player.global_position + Vector2.LEFT)
	await _real(1.8)
	_check(main.death.is_open(), "pantalla de muerte")
	_check(paused, "el momento queda congelado detrás")
	main.death.press_back()
	await _real(1.4)
	_check_eq(Progress.banked, carried - floori(carried * float(Progress.econ()["perdida_oro"])), "pierde una parte del oro que llevaba encima")
	_check_eq(Progress.run_gold, 0, "bajada en cero")
	_check_eq(main.room_id, "casa", "despierta en su casa")
	_check(main.player.get_health().is_full(), "con la vida llena")
	await _real(1.0)
	_check(main.dialog.is_open() and main.dialog.speaker() == TranslationServer.translate("NPC_NEIGHBOR"), "y Doña Inés lo reta")

	_section("guardado")
	var d: Dictionary = Progress.to_dict()
	_check(d["oro"] == Progress.banked and d["pociones"] == Progress.potions and d["piso_max"] == 5, "oro, pociones y piso más hondo")
	main.queue_free()
	await process_frame
	_finish()


## Pone al jugador en el lugar (como si hubiera caminado hasta ahí) y deja pasar unos pasos de física.
func _walk_to(pos: Vector2) -> void:
	var p: Player = main.player
	p.global_position = pos + Vector2(0, 24)
	p.reset_physics_interpolation()
	await _real(0.15)
	p = main.player
	p.global_position = pos
	p.reset_physics_interpolation()
	await _real(0.35)


## Se acerca a algo para usar y aprieta el botón de acción (el de ataque), como un toque de verdad.
func _use(it: Interactable) -> void:
	await _walk_to(it.global_position + Vector2(0, 10))
	_check(main.interaction.focused == it, "%s queda a tiro" % it.name)
	for pressed: bool in [true, false]:
		var e := InputEventAction.new()
		e.action = &"attack"
		e.pressed = pressed
		Input.parse_input_event(e)
		await _real(0.12)


## Usa una puerta y espera el fundido hasta estar en el lugar nuevo.
func _enter(door: Interactable, to: String) -> void:
	await _use(door)
	await _real(0.5)
	_check_eq(main.room_id, to, "la puerta lleva a %s" % to)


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
