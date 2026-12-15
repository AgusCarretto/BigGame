extends "res://tests/test_base.gd"
## R2.2, claridad de pantalla y mapa: el HUD se vuelve transparente sobre lo importante, el cartel de llegada no se
## encima, las llaves (HUD, puertas, cofres y mapa), el élite vencido tachado, la leyenda con la brújula y el daño
## que recibe el jugador (rojo y con "-").


func _initialize() -> void:
	Main.ask_for_hero = false
	var main: Main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _real(0.4)

	_section("HUD")
	var hud: Hud = main.hud
	_check(not hud.banner_rect().intersects(hud.screen_rect()) and not hud.banner_rect().intersects(main.toast.screen_rect()), "el cartel de llegada no se encima con el HUD ni con el aviso")
	await _real(0.6)
	_check_eq(hud.see_through(), 1.0, "sin nada debajo, el HUD se ve entero")
	# Algo importante (un enemigo) justo debajo del bloque del HUD.
	var thing := Node2D.new()
	thing.add_to_group(&"enemies")
	main.room.add_child(thing)
	thing.global_position = main.get_viewport().get_canvas_transform().affine_inverse() * (hud.screen_rect().get_center() + Vector2(0, 30))
	await _real(0.6)
	_check(hud.see_through() < 0.7, "con un enemigo debajo, el HUD se ve a través (%.2f)" % hud.see_through())
	thing.queue_free()

	_section("Llaves")
	main.go_to("zona1_piso1")
	await _real(1.0)
	var df: DungeonFloor = main.room as DungeonFloor
	_check(df.has_big_key_chest(), "el piso 1 tiene llave grande")
	_check(hud._big_slot and not hud._big_key, "el HUD muestra el lugar de la llave grande, apagado")
	var locked: Door = null
	for d: Door in df.doors.values():
		if d.tipo == "cerrojo" and not d.is_open:
			locked = d
			break
	_check(locked != null and locked.key_sign != null, "la puerta con cerrojo muestra la llave que pide")
	if locked:
		locked.open(false)
		_check(locked.key_sign == null, "y la saca al abrirse")
	_check(df.key_waiting("placas"), "la sala de las placas guarda una llave")
	var key_chest: Chest = df._make_chest("placas", 0, false)
	await _real(0.1)
	_check(key_chest.get_node_or_null("KeyHint") != null, "el cofre con llave la muestra flotando")
	key_chest.open()
	_check(key_chest.get_node_or_null("KeyHint") == null or key_chest.get_node("KeyHint").is_queued_for_deletion(), "hasta abrirlo")

	_section("Mapa")
	var info: Dictionary = df.map_info()
	_check(info.has("llaves") and info.has("llave_grande"), "el mapa sabe las llaves del piso")
	var kinds: Array = info["brujula"].map(func(m: Dictionary) -> String: return m["tipo"])
	_check(kinds.has("elite") and not kinds.has("elite_vencido"), "el élite marcado mientras vive")
	_check(info["brujula"].all(func(m: Dictionary) -> bool: return m.has("sala")), "cada marca dice su sala (nada flota fuera de una sala)")
	DungeonState.set_cleared(df.floor_id, "elite")
	kinds = df.map_info()["brujula"].map(func(m: Dictionary) -> String: return m["tipo"])
	_check(kinds.has("elite_vencido") and not kinds.has("elite"), "vencido, tachado")
	main.toast.show_text("Bendición: Brisa")
	main.map.open()
	await _real(0.2)
	_check_eq(main.toast.current_text(), "", "el aviso no queda encima del mapa")
	_check(main.map.legend_texts().has(tr("MAP_COMPASS_SHOWS")) and main.map.legend_texts().has(tr("MAP_YOU")), "leyenda: vos y la brújula")
	main.map.close()

	_section("Daño recibido")
	main.player.get_health().make_invulnerable(0.0)
	main.player.take_hit(7, main.player.global_position + Vector2(10, 0))
	await _real(0.05)
	var found: bool = false
	for l: Node in main.find_children("*", "Label", true, false):
		if (l as Label).text == "-1/4":
			found = true
	_check(found, "lo que recibe el jugador sale con \"-\" y en corazones (R3.7a: -1/4)")

	main.queue_free()
	await _real(0.2)
	_finish()


func _real(seconds: float) -> void:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
