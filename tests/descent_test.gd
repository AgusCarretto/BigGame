extends "res://tests/test_base.gd"
## @lento
## Reglas de bajada en el juego (hito M4): incursión en el piso 1 de verdad (lo limpio sigue limpio en la misma
## incursión y vuelve en otra; cofres comunes y únicos), la pantalla de muerte (revivir con el costo justo, sin oro no
## deja), el pergamino (se corta con un golpe, no se usa contra el élite, el portal continúa la misma incursión y
## bajar por la boca lo cierra), los dos cofres de guardado, el selector de zonas, la escalera de subida y retomar al
## abrir el juego.

var main: Main
var df: DungeonFloor


func _initialize() -> void:
	main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _frames(3)
	Progress.new_game()
	Progress.hero = {"cuerpo": "chico", "nombre": "Agus"}
	main.go_to("aldea")
	await _real(0.5)

	_section("incursión: lo limpio sigue limpio y en otra bajada vuelve")
	main.call("_on_entrance")
	await _real(0.6)
	df = main.room as DungeonFloor
	var first: int = Incursion.id()
	_check(Incursion.active() and Incursion.place() == "zona1_piso1", "bajar por la boca empieza una incursión en el piso 1")
	# La sala de las babas ya se limpió en otra bajada (lo permanente): sus enemigos se pueden farmear.
	DungeonState.set_cleared(df.floor_id, "babas")
	main.go_to("zona1_piso1")
	await _real(0.6)
	df = main.room as DungeonFloor
	var in_babas: int = df.enemies_in("babas").size()
	_check(in_babas > 0, "la sala de las babas tiene enemigos (%d)" % in_babas)
	await _goto("babas")
	_kill("babas")
	await _real(0.3)
	main.go_to("zona1_piso1")
	await _real(0.6)
	df = main.room as DungeonFloor
	_check_eq(df.enemies_in("babas").size(), 0, "en la misma incursión, al volver a entrar al piso siguen muertos")
	_check_eq(Incursion.id(), first, "y es la misma incursión")
	# Cofres: uno común (se sortea en cada bajada) y uno único (la llave chica de las placas).
	var common: Chest = df.chests["palancas:0"]
	common.opened.emit()
	DungeonState.open_chest(df.floor_id, "placas:0")
	main.go_to("zona1_piso1")
	await _real(0.6)
	df = main.room as DungeonFloor
	_check((df.chests["palancas:0"] as Chest).is_open, "el cofre común sigue abierto en la misma incursión")
	Incursion.finish_safe()
	main.call("_new_incursion", 1)
	await _real(0.6)
	df = main.room as DungeonFloor
	_check_eq(Incursion.id(), first + 1, "bajar de nuevo es otra incursión")
	_check_eq(df.enemies_in("babas").size(), in_babas, "los enemigos vuelven")
	_check(not (df.chests["palancas:0"] as Chest).is_open, "el cofre común se vuelve a sortear")
	_check(DungeonState.chest_opened(df.floor_id, "placas:0") and DungeonState.is_cleared(df.floor_id, "babas"), "lo permanente queda")

	_section("revivir: costo justo y sin oro no deja")
	var cost: int = Incursion.revive_cost(1)
	Progress.banked = cost - 1
	Progress.run_gold = 0
	await _goto("entrada")
	main.player.take_hit(999999, main.player.global_position + Vector2.LEFT)
	await _real(1.8)
	_check(main.death.is_open(), "al morir aparece la pantalla de muerte")
	_check(not main.death.revive_enabled(), "sin oro suficiente, Revivir está apagado")
	main.death.press_revive()
	_check(not main.death.confirm_visible(), "y no pregunta")
	main.death.close()
	main.get_tree().paused = false
	main.go_to("zona1_piso1")
	await _real(0.6)
	df = main.room as DungeonFloor
	Progress.banked = cost + 40
	await _goto("entrada")
	main.player.take_hit(999999, main.player.global_position + Vector2.LEFT)
	await _real(1.8)
	_check(main.death.revive_enabled(), "con oro, Revivir está prendido")
	main.death.press_revive()
	_check(main.death.confirm_visible() and main.death.confirm_text().contains(str(cost)), "muestra el costo antes de confirmar (%s)" % main.death.confirm_text())
	main.death.answer(true)
	await _real(0.3)
	_check_eq(Progress.total_gold(), 40, "descuenta el costo exacto")
	_check(main.player.state != Player.State.DEAD and not main.player.get_health().is_dead(), "revive")
	_check_eq(main.player.get_health().hp, roundi(main.player.get_health().max_hp * float(Progress.econ()["revivir"]["vida"])), "con la mitad de la vida")
	_check(main.player.get_health().is_invulnerable(), "y un instante de invulnerabilidad")
	_check_eq(main.room_id, "zona1_piso1", "en el mismo piso")
	_check(not main.get_tree().paused, "y el juego sigue")
	await _real(2.2)

	_section("pergamino: un golpe lo corta y no se usa contra el élite")
	Progress.scrolls = 2
	main.use_scroll()
	await _real(0.3)
	_check_eq(main.player.state, Player.State.CHANNEL, "leer el pergamino deja quieto al jugador")
	main.player.take_hit(1, main.player.global_position + Vector2.LEFT)
	await _real(1.2)
	_check_eq(main.room_id, "zona1_piso1", "un golpe corta la lectura")
	_check_eq(Progress.scrolls, 2, "y el pergamino no se gasta")
	_check(main.player.state == Player.State.FREE, "el jugador se puede mover")
	await _goto("elite")
	_check(df.enemies_in("elite").any(func(e: Variant) -> bool: return e is CaptainSkeleton), "el Capitán está en su sala")
	_check_eq(main.scroll_block_reason(), TranslationServer.translate("SCROLL_BOSS"), "con el élite vivo en su sala no se puede")
	main.use_scroll()
	await _real(0.2)
	_check(main.player.state != Player.State.CHANNEL, "y ni empieza a leerlo")
	_kill("elite")
	await _real(0.5)
	_kill("elite")
	await _real(0.3)

	_section("pergamino: el portal continúa la misma incursión")
	await _goto("antorchas")
	var at: Vector2 = main.player.global_position
	var inc: int = Incursion.id()
	Progress.add_run_mat("hueso", 2)
	var bones: int = Progress.mat_count("hueso") + int(Progress.run_mats["hueso"])
	var dead_before: int = (Incursion.floor_data(df.floor_id)["muertos"] as Array).size()
	main.use_scroll()
	await _real(3.0)
	_check_eq(main.room_id, "aldea", "el portal lleva a la aldea")
	_check_eq(Progress.scrolls, 1, "se gasta un pergamino")
	_check(not Progress.portal.is_empty() and Incursion.active(), "el portal queda abierto y la incursión sigue")
	_check_eq(Progress.mat_count("hueso"), bones, "lo que traías queda a salvo")
	var rp: ReturnPortal = main.room.get_node_or_null("ReturnPortal")
	_check(rp != null and rp.is_open(), "el portal está en la plaza")
	_check(rp != null and rp.global_position.distance_to((main.room as Village).plaza_spawn()) < 120.0, "cerca de la fuente")
	await _use(rp.use_point())
	await _real(0.7)
	_check_eq(main.room_id, "zona1_piso1", "cruzarlo de vuelta lleva al mismo piso")
	df = main.room as DungeonFloor
	_check(main.player.global_position.distance_to(at) < 2.0, "al mismo lugar")
	_check_eq(df.current, "antorchas", "en la misma sala")
	_check_eq(Incursion.id(), inc, "en la misma incursión")
	_check_eq((Incursion.floor_data(df.floor_id)["muertos"] as Array).size(), dead_before, "con lo limpio igual de limpio")
	_check(Progress.portal.is_empty(), "y el portal se cierra")
	main.use_scroll()
	await _real(3.0)
	_check(not Progress.portal.is_empty(), "otro pergamino, otro portal")
	await _use(main.room.get_node("DungeonEntrance"))
	_check(main.choice.is_open(), "con un portal abierto, la boca pregunta")
	_check(main.choice.lines_text().contains(TranslationServer.translate("DESCEND_PORTAL_WARNING")), "y avisa que lo cierra")
	main.choice.press(0)
	await _real(0.6)
	_check(Progress.portal.is_empty(), "bajar por la boca cierra el portal")
	_check_eq(Incursion.id(), inc + 1, "y empieza otra incursión")

	_section("escalera de subida del piso 1")
	df = main.room as DungeonFloor
	Progress.run_gold = 35
	Progress.add_run_mat("ala", 3)
	var wings: int = Progress.mat_count("ala") + int(Progress.run_mats["ala"])
	var banked: int = Progress.banked + Progress.run_gold - 35
	var up: RoomExit = main.exits.filter(func(x: RoomExit) -> bool: return x.kind == RoomExit.Kind.STAIRS_UP)[0]
	_check(up.is_open, "la escalera de subida está abierta desde el principio")
	await _use(up.use_point())
	await _real(0.6)
	_check_eq(main.room_id, "aldea", "subir desde el piso 1 sale a la aldea")
	_check(main.player.global_position.distance_to(main.room.get_node("DungeonEntrance").global_position) < 80.0, "en la boca de la mazmorra")
	_check_eq(Progress.banked, banked + 35, "sin perder oro")
	_check_eq(Progress.mat_count("ala"), wings, "ni lo de la bolsa")
	_check(not Incursion.active(), "y la incursión termina")

	_section("cofres de guardado: dos cofres, un mismo almacén")
	var plaza_chest: StorageChest = main.room.get_node_or_null("StorageChest")
	_check(plaza_chest != null, "hay un cofre en la plaza")
	var chest_light: PointLight2D = plaza_chest.get_node_or_null("NightLight")
	_check(chest_light != null, "R3.6a: el cofre tiene su luz de noche")
	_check((main.room as Village).day_night.lamps.any(func(l: Array) -> bool: return l[0] == chest_light), "y se prende con los faroles")
	Progress.banked = 90
	await _use(plaza_chest.get_node("Use"))
	_check(main.storage.is_open(), "abre el cofre de guardado")
	main.storage.deposit_gold(60)
	var hueso_cell: int = (main.storage.cells(0) as Array).find_custom(func(c: Dictionary) -> bool: return c["tipo"] == "material" and c["id"] == "hueso")
	var carried_bones: int = Progress.mat_count("hueso")
	main.storage.tap(0, hueso_cell)
	_check(Storage.gold() == 60 and Storage.mat("hueso") == carried_bones and carried_bones > 0, "guarda oro y materiales")
	main.storage.close()
	main.go_to("casa")
	await _real(0.6)
	var home_chest: Interactable = main.room.get_node_or_null("StorageChest")
	_check(home_chest != null, "hay un cofre en tu casa")
	await _use(home_chest)
	_check(main.storage.is_open(), "abre la misma pantalla")
	_check((main.storage.cells(1) as Array).any(func(c: Dictionary) -> bool: return c["tipo"] == "material" and c["id"] == "hueso"), "con lo guardado en la plaza")
	main.storage.close()
	var d: Dictionary = Progress.to_dict()
	Progress.new_game()
	Progress.from_dict(d)
	_check(Storage.gold() == 60 and Storage.mat("hueso") == carried_bones, "y persiste al guardar y cargar")

	_section("selector de zonas")
	Zones.set_data([
		{"id": 1, "nombre": "ZONE_1", "piso_inicio": 1, "pisos": 5},
		{"id": 2, "nombre": "Z_PRUEBA_2", "piso_inicio": 6, "pisos": 5},
		{"id": 3, "nombre": "Z_PRUEBA_3", "piso_inicio": 11, "pisos": 5},
	])
	Progress.zones = [2]
	main.go_to("aldea")
	await _real(0.6)
	await _use(main.room.get_node("DungeonEntrance"))
	_check(main.choice.is_open(), "con más de una zona alcanzada, la boca deja elegir")
	var opts: Array[String] = main.choice.option_texts()
	_check(opts.size() == 2 and opts[0].contains("1") and opts[1].contains("6"), "muestra solo las alcanzadas: %s" % [opts])
	_check(not opts.any(func(t: String) -> bool: return t.contains("11")), "la zona 3 no aparece")
	main.choice.close()
	Zones.set_data([])
	Progress.zones = []

	_section("cerrar en medio de una pelea")
	main.call("_new_incursion", 1)
	await _real(0.6)
	df = main.room as DungeonFloor
	var full: int = df.enemies_in("babas").size()
	await _goto("babas")
	(df.enemies_in("babas")[0] as Enemy).apply_hit(99999, main.player.global_position, 0)
	await _real(0.3)
	_check_eq(df.enemies_in("babas").size(), full - 1, "en la pelea cae uno (%d de %d)" % [1, full])
	main._save()
	_check_eq(str(Incursion.fight().get("sala", "")), "babas", "al guardar queda anotada la pelea")
	# Se "cierra el juego": se carga lo guardado y se vuelve a abrir.
	var saved: Dictionary = Progress.to_dict()
	Progress.new_game()
	Progress.from_dict(saved)
	var back_to: String = main.start_place()
	_check_eq(back_to, "zona1_piso1", "al volver aparece en ese piso")
	main.go_to(back_to)
	await _real(0.6)
	df = main.room as DungeonFloor
	_check_eq(df.current, "entrada", "en la entrada")
	_check_eq(df.enemies_in("babas").size(), full, "y los enemigos de esa sala siguen todos vivos")
	_check(not Incursion.is_dead(df.floor_id, Incursion.enemy_key(Vector2.ZERO)) and Incursion.fight().is_empty(), "la pelea ya no cuenta")
	# Si la sala se limpia antes de cerrar, ya cuenta como limpia.
	await _goto("babas")
	_kill("babas")
	await _real(0.4)
	saved = Progress.to_dict()
	Progress.new_game()
	Progress.from_dict(saved)
	main.go_to(main.start_place())
	await _real(0.6)
	df = main.room as DungeonFloor
	_check_eq(df.enemies_in("babas").size(), 0, "una sala que se terminó de limpiar sigue limpia al volver")
	Incursion.finish_safe()

	_section("retomar al abrir el juego")
	Incursion.start()
	Incursion.set_place("zona1_piso1", 33)
	_check_eq(main.start_place(), "zona1_piso1", "en medio de una incursión se retoma en ese piso")
	Incursion.set_place("", 0)
	Progress.portal = {}
	_check_eq(main.start_place(), "aldea", "si no, en la aldea")
	_check(not Incursion.active(), "(una incursión colgada se termina)")
	main.queue_free()
	await process_frame
	_finish()


# --- Ayudas ---

func _goto(id: String) -> void:
	main.player.global_position = df.room_rect(id).get_center() + Vector2(40, 60)
	main.player.reset_physics_interpolation()
	for i in 4:
		await physics_frame
	await _frames(2)


func _kill(room_id: String) -> void:
	for e: Variant in df.enemies_in(room_id):
		(e as Enemy).apply_hit(99999, main.player.global_position, 0)


func _walk_to(pos: Vector2) -> void:
	var p: Player = main.player
	p.global_position = pos + Vector2(0, 24)
	p.reset_physics_interpolation()
	await _real(0.15)
	p = main.player
	p.global_position = pos
	p.reset_physics_interpolation()
	await _real(0.35)


func _use(it: Interactable) -> void:
	await _walk_to(it.global_position + Vector2(0, 10))
	_check(main.interaction.focused == it, "%s queda a tiro" % it.name)
	for pressed: bool in [true, false]:
		var e := InputEventAction.new()
		e.action = &"action"
		e.pressed = pressed
		Input.parse_input_event(e)
		await _real(0.12)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _real(seconds: float) -> void:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
