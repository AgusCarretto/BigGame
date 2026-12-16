extends "res://tests/test_base.gd"
## @lento
## Los pendientes del piso 1 (hito M4.5) en el juego: la pieza de equipo del élite (cofre permanente, fuera de la
## bolsa), el altar de bendiciones (una por piso por incursión, duran la incursión), el easter egg del eco y la llama
## inclinada que señala el muro falso.

var main: Main
var df: DungeonFloor


func _initialize() -> void:
	main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _frames(3)
	Progress.new_game()
	Progress.hero = {"cuerpo": "chico", "nombre": "Agus"}
	main.call("_new_incursion", 1)
	await _real(0.6)
	df = main.room as DungeonFloor

	_section("la llama inclinada")
	var bats: Room = df.rooms["murcielagos"]
	var lean: Sprite2D = bats.get_node_or_null("TorchLeaning")
	_check(lean != null and absf(lean.skew) > 0.1, "en la sala de los murciélagos una antorcha inclina la llama")
	_check(lean != null and lean.position.x < df.room_rect("murcielagos").size.x / 2.0, "es la del lado del muro falso (oeste)")
	_check(bats.get_node_or_null("DraftSmoke") != null, "con humo que se va hacia la pared")

	_section("la pieza del élite")
	DungeonState.set_cleared(df.floor_id, "elite")
	main.go_to("zona1_piso1")
	await _real(0.6)
	df = main.room as DungeonFloor
	var chest: Chest = df.chests.get("elite:0")
	_check(chest != null and chest.shiny, "el élite deja un cofre con brillo")
	var gold: int = Progress.total_gold()
	chest.opened.emit()
	await _real(0.2)
	# R3.1: el élite da la Placa del Capitán (material de la forja), no una coraza.
	_check_eq(Progress.mat_count("placa_capitan"), 1, "trae la Placa del Capitán")
	_check_eq(int(Progress.run_mats.get("placa_capitan", 0)), 0, "que no va a la bolsa (no se pierde al caer)")
	_check(Progress.total_gold() > gold, "y oro")
	var stats: Dictionary = Progress.item_stats({"id": "cota_hueso", "nivel": 0})
	_check(int(stats["defensa"]) > int(Progress.item_stats({"id": "jubon", "nivel": 0})["defensa"]), "con ella, la Cota de Hueso defiende más que el jubón (%d)" % int(stats["defensa"]))
	Incursion.lose()
	_check_eq(Progress.mat_count("placa_capitan"), 1, "morir no la saca")
	main.call("_new_incursion", 1)
	await _real(0.6)
	df = main.room as DungeonFloor
	_check((df.chests["elite:0"] as Chest).is_open, "el cofre del élite no se vuelve a sortear")

	_section("el altar de bendiciones")
	var altar: Altar = df.get_node_or_null("Altar_descanso")
	_check(altar != null and not altar.spent, "hay un altar encendido en el descanso")
	var hp_before: int = main.player.get_health().max_hp
	altar.used.emit(altar)
	await _frames(2)
	_check(main.blessing.is_open(), "tocarlo abre la elección")
	var offer: Array = main.blessing.offered()
	_check_eq(offer.size(), 3, "ofrece tres")
	_check_eq(Blessings.offer(df.floor_id), offer, "las mismas en toda la incursión")
	var pick: int = maxi(0, offer.find("vigor"))
	main.blessing.pick(pick)
	await _frames(2)
	var got: String = offer[pick]
	_check_eq(Blessings.active(), [got], "queda puesta (%s)" % got)
	_check(altar.spent, "y el altar se apaga")
	_check_eq(main.hud.shown_blessings(), [got], "el HUD la muestra")
	if got == "vigor":
		# R3.7a: vigor da corazones enteros (data/bendiciones.json); antes sumaba 25 de vida.
		_check_eq(main.player.get_health().max_hp, hp_before + Hearts.QUARTER * Hearts.PER_HEART, "vigor suma un corazón")
	main.go_to("zona1_piso1")
	await _real(0.6)
	df = main.room as DungeonFloor
	_check((df.get_node("Altar_descanso") as Altar).spent, "en la misma incursión el altar sigue usado")
	_check_eq(Blessings.active(), [got], "y la bendición sigue (también al volver a entrar al piso)")
	Progress.scrolls = 1
	await _goto("entrada")
	main.use_scroll()
	await _real(3.0)
	_check_eq(main.room_id, "aldea", "cruzando el portal del pergamino")
	_check_eq(Blessings.active(), [got], "la bendición sigue (la incursión no terminó)")
	Incursion.lose()
	_check(Blessings.active().is_empty(), "al caer se pierde")
	main.call("_new_incursion", 1)
	await _real(0.6)
	df = main.room as DungeonFloor
	_check(not (df.get_node("Altar_descanso") as Altar).spent, "en otra bajada el altar vuelve a encenderse")

	_section("el eco")
	var eco: EcoEgg = df.eco
	_check(eco != null, "la sala del eco tiene su charco y su hongo")
	_check_eq(eco.still_needed, 20.0, "pide 20 segundos quieto")
	eco.still_needed = 0.6
	var heard: Array = []
	eco.music_requested.connect(func(id: String) -> void: heard.append(id))
	await _goto("eco")
	await _real(1.2)
	_check(eco.active and heard == ["caja"], "quieto, suena la caja de música (%s)" % [heard])
	main.player.global_position += Vector2(20, 0)
	await _frames(3)
	_check(not eco.active and heard.back() == "mazmorra", "al moverse vuelve la música de la mazmorra")
	main.queue_free()
	await process_frame
	_finish()


func _goto(id: String) -> void:
	main.player.global_position = df.room_rect(id).get_center() + Vector2(40, 60)
	main.player.reset_physics_interpolation()
	for i in 4:
		await physics_frame
	await _frames(2)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _real(seconds: float) -> void:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
