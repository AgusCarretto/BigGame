extends "res://tests/test_base.gd"
## @lento
## Misiones (hito 7, data/misiones.json): el "!" sobre quien tiene algo, el tablero que rota cada día, las cinco
## misiones de ejemplo de punta a punta (con su escena y su premio), el diario con las marcas y el máximo de 5.


func _initialize() -> void:
	var main: Main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _frames(3)
	Progress.new_game()
	Progress.hero = {"cuerpo": "chico", "nombre": "Agus"}
	Progress.hour = 13.0
	main.go_to("aldea")
	await _real(0.9)
	var v: Village = main.room

	_section("el ! y las gallinas de Doña Inés")
	_check(Quests.has_something("vecina"), "Doña Inés tiene algo para vos desde el día 1")
	var ines: Villager = v.townsfolk.person("vecina")
	await _real(0.4)
	_check(ines != null and ines.get_node_or_null("QuestMark") != null, "y se ve el ! sobre su cabeza")
	main.talk("vecina")
	await _frames(1)
	_check(main.dialog.option_texts()[0] == tr("Q_ASK") % tr("Q_HENS"), "le preguntás qué pasa")
	await _scene_through(main, 0)
	_check(Quests.is_active("gallinas"), "la misión empieza")
	await _real(0.4)
	var hens: Array = v.get_children().filter(func(n: Node) -> bool: return n is QuestWorld.LostHen)
	_check_eq(hens.size(), 5, "cinco gallinas escapadas en el mundo")
	# Llegar corriendo la espanta (una vez); después se deja agarrar.
	main.player.velocity = Vector2(200, 0)
	var first: QuestWorld.LostHen = hens[0]
	_check(first.spooked(main.player), "si llegás corriendo, se espanta")
	main.player.velocity = Vector2.ZERO
	for h: Node in hens:
		for it: Node in h.get_children():
			if it is Interactable:
				(it as Interactable).used.emit()
	await _frames(2)
	_check_eq(Quests.step(("gallinas"))["tipo"], "hablar", "juntadas las cinco, a avisarle")
	await _close_all(main)
	main.talk("vecina")
	await _frames(1)
	_check(main.dialog.option_texts()[0] == tr("Q_HENS"), "le avisás")
	var gold: int = Progress.banked
	await _scene_through(main, 0)
	_check(Quests.is_done("gallinas") and Progress.cosmetics.has("bufanda") and Progress.banked > gold, "la escena, la bufanda y el oro")

	_section("el tablero de la plaza")
	var offers: Array = Quests.board_offers()
	_check_eq(offers.size(), int(Quests.data()["tablero"]["por_dia"]), "pedidos del día")
	Progress.day += 1
	var tomorrow: Array = Quests.board_offers()
	_check(offers != tomorrow, "rotan cada día")
	(v.find_child("BoardRead", false, false) as Interactable).used.emit()
	await _frames(1)
	_check(main.dialog.is_open() and main.dialog.speaker() == tr("BOARD_NAME"), "el tablero se lee")
	main.dialog.press(0)
	await _frames(1)
	_check(Quests.is_active(tomorrow[0]), "y se toma un pedido")
	await _close_all(main)

	_section("el Viejo Bigotes (Ramiro, después de 5 peces)")
	_check(not Quests.offers("ramiro").has("bigotes"), "antes de pescar 5, Ramiro no lo cuenta")
	for i: int in 5:
		Progress.add_fish("mojarra", 10)
	_check(Quests.offers("ramiro").has("bigotes"), "después sí")
	Quests.start("bigotes")
	Progress.mats["gelatina"] = 1
	_check(Quests.talk_steps("ramiro").has("bigotes"), "con la gelatina, se la llevás")
	Quests.do_talk("bigotes")
	Progress.rods.append("ramiro")
	Progress.hour = 23.0
	var fz: Fishing = v.fishing
	fz.spot = "muelle"
	fz.charge = 0.6
	fz.call("_pick_fish")
	_check_eq(fz.fish_id, "viejo_bigotes", "de noche, bajo el muelle, pica el Viejo Bigotes")
	fz.call("_start_reel")
	fz.phase = Fishing.Phase.REEL
	var t: float = 0.0
	while fz.phase == Fishing.Phase.REEL and t < 15.0:
		fz.step(0.05, fz.tension < 0.6 and not fz.pulling and not fz.pull_warning(), false)
		t += 0.05
	_check(not Progress.fish_records.has("viejo_bigotes"), "corta la línea: no se pesca")
	_check_eq(Quests.step("bigotes")["tipo"], "hablar", "a contarle a Ramiro")
	await _close_all(main)
	Quests.do_talk("bigotes")
	Quests.reward("bigotes")
	_check(Progress.rods.has("dorada"), "la caña dorada")
	Progress.hour = 13.0

	_section("el fuelle de Bruno (después del piso 3)")
	Progress.deepest = 3
	_check(Quests.offers("herrero").has("fuelle"), "Bruno pide ayuda")
	Quests.start("fuelle")
	_check(Quests.talk_steps("aldeano").has("fuelle"), "Julián tiene la tabla de roble")
	Quests.do_talk("fuelle")
	Progress.mats["ala"] = 3
	_check(Quests.talk_steps("fermin").has("fuelle"), "con las alas y la tabla, a Fermín")
	Quests.do_talk("fuelle")
	Quests.check_all()
	_check_eq(Quests.step("fuelle")["tipo"], "esperar", "Fermín necesita un día")
	Progress.day += 1
	Quests.check_all()
	_check_eq(Quests.step("fuelle")["tipo"], "hablar", "al otro día está listo")
	Quests.do_talk("fuelle")
	Quests.do_talk("fuelle")
	Quests.reward("fuelle")
	Progress.items[0]["nivel"] = 5
	Progress.equipped["arma"] = 0
	_check(not Progress.upgrade_cost("arma").is_empty(), "la herrería habilita el +6")

	_section("las marcas de tiza (Simón, después del piso 2)")
	Quests.start("tiza")
	await _real(0.4)
	_check(v.get_children().any(func(n: Node) -> bool: return n is QuestWorld.ChalkMark and n.visible), "las marcas en los troncos")
	Quests.on_position(Vector2i(50, 10))
	Progress.secrets["runas"] = true
	Quests.check_all()
	_check_eq(Quests.step("tiza")["tipo"], "ir", "con las runas resueltas, al estanque")
	Quests.on_position(Vector2i(44, 15))
	_check(Quests.is_done("tiza"), "en el estanque, la charla con Simón")

	_section("la flor de luna (Elías, después del jefe)")
	Progress.kills["boss"] = 1
	_check(Quests.offers("anciano").has("flor"), "Elías la pide")
	Quests.start("flor")
	Progress.hour = 12.0
	await _real(0.5)
	_check(not v.get_children().any(func(n: Node) -> bool: return n is QuestWorld.MoonFlower), "de día no se ve")
	Progress.hour = 22.0
	await _real(0.5)
	var flower: Array = v.get_children().filter(func(n: Node) -> bool: return n is QuestWorld.MoonFlower)
	_check_eq(flower.size(), 1, "de noche brilla entre los juncos")
	for it: Node in (flower[0] as Node).get_children():
		if it is Interactable:
			(it as Interactable).used.emit()
	await _frames(2)
	await _close_all(main)
	Quests.on_position(Vector2i(116, 38))
	_check(Quests.is_done("flor"), "llevada al cementerio de noche")

	_section("diario y máximo de 5")
	for id: String in Quests.data()["tablero"]["lista"].map(func(m: Dictionary) -> String: return m["id"]):
		Quests.start(id)
	_check_eq(Quests.active().size(), int(Quests.data()["max_activas"]), "como mucho 5 activas")
	main.inventory.open()
	main.inventory.show_tab("diario")
	await _frames(2)
	var journal: Node = main.inventory.find_child("Journal", true, false)
	_check(journal != null and journal.find_children("Quest_*", "", true, false).size() == 5, "el diario muestra las 5 con su paso")
	main.inventory.show_tab("mapa")
	await _frames(2)
	var jm: Node = main.inventory.find_child("RegionMap", true, false)
	_check(jm != null and (jm.get("marks") as Array).size() >= 1, "y sus marcas en el mapa")
	main.inventory.close()
	main.queue_free()
	await _frames(2)
	_finish()


## Aprieta la opción `opt` y sigue apretando "Seguir" hasta que se cierre el diálogo.
func _scene_through(main: Main, opt: int) -> void:
	main.dialog.press(opt)
	await _frames(1)
	var guard: int = 0
	while main.dialog.is_open() and guard < 12:
		main.dialog.press(0)
		await _frames(1)
		guard += 1


func _close_all(main: Main) -> void:
	main.dialog.close()
	await _frames(1)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _real(seconds: float) -> void:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
