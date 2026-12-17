extends "res://tests/test_base.gd"
## @lento
## @tiempo 150
## M5.4a: la reja de la entrada que baja la Encapuchada (piso 4) nunca deja trabado al jugador. Se prueba en los tres
## casos en que la pelea queda a medias: cerrar el juego, irse con el pergamino y morir (volver a casa o revivir).

const PLAN: String = "res://data/rooms/zona1/piso4.json"

var main: Main
var df: DungeonFloor
var plan: FloorPlan
var green_id: String = ""


func _initialize() -> void:
	plan = FloorPlan.load_floor(PLAN)
	for d: Dictionary in plan.doors:
		if d["tipo"] == "reja_puzzle" and str((d.get("cfg", {}) as Dictionary).get("gema", "")) == "verde":
			green_id = str(d["id"])
	_check(green_id != "", "la reja verde (entrada de la capilla) existe")

	main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _frames(3)
	Progress.new_game()
	Progress.hero = {"cuerpo": "chica", "nombre": "Alma"}
	Progress.scrolls = 2
	main.go_to("aldea")
	await _real(0.5)
	main.dialog.close()
	main.call("_new_incursion", 4)
	await _real(0.6)
	df = main.room as DungeonFloor
	# El segundo vitral ya se resolvió: la reja verde quedó abierta para siempre.
	DungeonState.set_open(df.floor_id, green_id)
	main.go_to("zona1_piso4")
	await _real(0.6)
	df = main.room as DungeonFloor

	_section("cerrar el juego en medio de la emboscada")
	await _ambush()
	main._save()
	_check_eq(str(Incursion.fight().get("sala", "")), "encapuchada", "queda anotada la pelea")
	var saved: Dictionary = Progress.to_dict()
	Progress.new_game()
	Progress.from_dict(saved)
	main.go_to(main.start_place())
	await _real(0.6)
	df = main.room as DungeonFloor
	_check(DungeonState.is_open(df.floor_id, green_id), "la reja verde sigue abierta en lo guardado")
	_check(_green().is_open, "y al volver está arriba")
	_check(df.get_node_or_null("Hooded_encapuchada") != null, "la Encapuchada vuelve a esperar")
	await _ambush()
	await _clear()

	_section("pergamino en medio de la emboscada")
	(DungeonState.floor_state(df.floor_id)["limpias"] as Array).erase("encapuchada")
	main.go_to("zona1_piso4")
	await _real(0.6)
	df = main.room as DungeonFloor
	await _ambush()
	main.player.get_health().make_invulnerable(30.0)
	main.use_scroll()
	await _real(3.2)
	_check_eq(main.room_id, "aldea", "el pergamino saca de la emboscada")
	var rp: ReturnPortal = main.room.get_node_or_null("ReturnPortal")
	_check(rp != null and rp.is_open(), "el portal queda abierto")
	main.call("_enter_return_portal")
	await _real(0.8)
	df = main.room as DungeonFloor
	_check_eq(main.room_id, "zona1_piso4", "el portal vuelve al osario")
	_check(_green().is_open, "con la reja verde arriba")
	await _ambush()
	await _clear()

	_section("morir en la emboscada")
	(DungeonState.floor_state(df.floor_id)["limpias"] as Array).erase("encapuchada")
	main.go_to("zona1_piso4")
	await _real(0.6)
	df = main.room as DungeonFloor
	await _ambush()
	Progress.banked = 0
	Progress.run_gold = 0
	main.player.take_hit(999999, main.player.global_position + Vector2.LEFT)
	await _real(1.8)
	_check(main.death.is_open(), "aparece la pantalla de muerte")
	main.death.press_back()
	await _real(1.5)
	main.get_tree().paused = false
	_check(main.room_id != "zona1_piso4", "volver a casa saca del osario")
	_check(DungeonState.is_open("zona1_piso4", green_id), "la reja verde no quedó cerrada en lo guardado")
	main.call("_new_incursion", 4)
	await _real(0.6)
	df = main.room as DungeonFloor
	_check(_green().is_open, "al volver a bajar está arriba")
	await _ambush()
	Progress.banked = 99999
	main.player.take_hit(999999, main.player.global_position + Vector2.LEFT)
	await _real(1.8)
	main.death.press_revive()
	main.death.answer(true)
	await _real(0.4)
	_check(not main.player.get_health().is_dead(), "revivir en el lugar")
	_check(not _green().is_open, "la emboscada sigue: la reja abajo")
	await _clear()

	_section("sin oleadas que salir, la reja no queda abajo")
	(DungeonState.floor_state(df.floor_id)["limpias"] as Array).erase("encapuchada")
	main.go_to("zona1_piso4")
	await _real(0.6)
	df = main.room as DungeonFloor
	df.set("_waves", {"encapuchada": 99})
	await _ambush(false)
	_check(DungeonState.is_cleared(df.floor_id, "encapuchada"), "la sala se da por limpia")
	await _real(0.6)
	_check(_green().is_open, "una emboscada sin enemigos limpia la sala y sube la reja")
	_finish()


## Se acerca a la Encapuchada hasta que levanta la mano.
func _ambush(waves: bool = true) -> void:
	var hood: HoodedFigure = df.get_node_or_null("Hooded_encapuchada")
	_check(hood != null, "la Encapuchada está")
	if hood == null:
		return
	var p: Player = main.player
	p.get_health().set("max_hp", 9999)
	p.get_health().set_hp(9999)
	p.global_position = hood.global_position + Vector2(0, 60)
	p.reset_physics_interpolation()
	await _real(0.8)
	if waves:
		_check(not _green().is_open, "levanta la mano: baja la reja verde")
		await _real(2.2)
		_check(not df.enemies_in("encapuchada").is_empty(), "y salen esqueletos")


## Termina la emboscada: dos oleadas.
func _clear() -> void:
	for k: int in 3:
		for e: Variant in df.enemies_in("encapuchada"):
			(e as Enemy).apply_hit(99999, (e as Node2D).global_position + Vector2(0, -30), 0.0)
		await _real(2.4)
	_check(DungeonState.is_cleared(df.floor_id, "encapuchada"), "la sala queda limpia")
	_check(_green().is_open, "y la reja verde sube")


func _green() -> Door:
	return df.doors[green_id]


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _real(seconds: float) -> void:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
