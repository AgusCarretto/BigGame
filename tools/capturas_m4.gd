extends SceneTree
## Capturas del hito M4, reglas de bajada: la pantalla de muerte, la de revivir, el portal abierto en la mazmorra y en
## la aldea, el cofre de guardado, el selector de zonas, la escalera de subida y la bolsa con lo que está en riesgo.
## No toca la partida guardada. Uso: godot --path . --windowed --script res://tools/capturas_m4.gd -- <carpeta>

var main: Main
var out: String
var df: DungeonFloor


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	out = args[0] if args.size() > 0 else "docs/capturas-mazmorra/m4"
	Main.ask_for_hero = false
	main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _wait(0.5)
	Progress.new_game()
	Progress.hero = {"cuerpo": "chico", "nombre": "Agus"}
	Progress.banked = 260
	main.go_to("aldea")
	await _wait(0.6)
	main.call("_on_entrance")
	await _wait(1.0)
	df = main.room as DungeonFloor

	# Escalera de subida, en la entrada del piso 1.
	var up: RoomExit = main.exits.filter(func(x: RoomExit) -> bool: return x.kind == RoomExit.Kind.STAIRS_UP)[0]
	_place(up.global_position + Vector2(40, 44))
	await _wait(0.8)
	await _shot("01_escalera_subida")

	# Bolsa: lo juntado en la bajada, con el borde de "en riesgo".
	Progress.add_run_mat("hueso", 3)
	Progress.add_run_mat("ala", 2)
	Progress.mats = {"gelatina": 4}
	Progress.add_item("espada_osea", true)
	Progress.scrolls = 2
	Incursion.add_to_bag("pergamino", 1)
	main.inventory.open()
	await _wait(0.4)
	await _shot("02_bolsa_en_riesgo")
	main.inventory.close()

	# Muerte y revivir, en la sala de las babas con los enemigos cerca.
	_place(df.room_rect("babas").get_center() + Vector2(60, 40))
	await _wait(0.8)
	main.player.take_hit(999999, main.player.global_position + Vector2.LEFT)
	await _wait(0.6)
	await _shot("03_muerte_camara_lenta")
	await _wait(1.6)
	await _shot("04_muerte")
	main.death.press_revive()
	await _wait(0.4)
	await _shot("05_revivir_confirmar")
	main.death.answer(true)
	await _wait(0.25)
	await _shot("06_revivir_luz")
	await _wait(2.2)

	# Portal del pergamino en la mazmorra: leyendo y abierto.
	_place(df.room_rect("entrada").get_center() + Vector2(-40, 30))
	await _wait(0.8)
	main.use_scroll()
	await _wait(0.8)
	await _shot("07_pergamino_leyendo")
	await _wait(0.75)
	await _shot("08_portal_mazmorra")
	await _wait(1.8)
	# En la aldea: el portal en la plaza y el cofre de guardado.
	var v: Village = main.room as Village
	_place(v.plaza_spawn() + Vector2(20, 40))
	Progress.hour = 11.0
	await _wait(0.8)
	await _shot("09_portal_aldea")
	main.open_storage()
	Storage.deposit_gold(120)
	Storage.deposit_mat("ala", 2)
	Storage.deposit("pergaminos", 1)
	main.storage.refresh()
	await _wait(0.4)
	await _shot("10_cofre_guardado")
	main.storage.close()

	# Selector de zonas (con una segunda zona de prueba alcanzada) y el aviso del portal abierto.
	Zones.set_data([
		{"id": 1, "nombre": "ZONE_1", "piso_inicio": 1, "pisos": 5},
		{"id": 2, "nombre": "Zona 2 (de prueba)", "piso_inicio": 6, "pisos": 5},
	])
	Progress.zones = [2]
	main.call("_on_entrance")
	await _wait(0.4)
	await _shot("11_selector_zonas")
	main.choice.close()
	Zones.set_data([])
	quit()


func _place(at: Vector2) -> void:
	main.player.global_position = at
	main.player.reset_physics_interpolation()
	main.camera.snap()


func _shot(name_: String) -> void:
	await process_frame
	var img: Image = root.get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + out))
	img.save_png("res://%s/%s.png" % [out, name_])
	print("captura: ", name_)


func _wait(seconds: float) -> void:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
