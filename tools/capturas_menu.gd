extends SceneTree
## Capturas del menú del jugador (R3.6b), en docs/capturas-pulido/menu/<ronda>/. Uso (abre ventana; no toca la
## partida guardada):
##   godot --path . --windowed --script res://tools/capturas_menu.gd -- <ronda> [antes|despues]
## Arma una partida de muestra (equipo con tier, accesorio, peces, misiones, la Corona del Rey) y saca cada pestaña;
## después baja al piso 1 y saca el mapa.

const TABS: Array = ["equipo", "bolsa", "diario", "mapa", "coleccion", "opciones"]

var main: Main
var out: String = ""
var prefix: String = "despues"
var _n: int = 0


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	out = "docs/capturas-pulido/menu/" + (args[0] if args.size() > 0 else "ronda-1")
	if args.size() > 1:
		prefix = args[1]
	Main.ask_for_hero = false
	main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _wait(0.6)
	_sample_save()
	main.player.refresh_look()
	main.call("_refresh_hud")
	Progress.hour = 10.0
	var v: Village = main.room as Village
	_place(v.plaza_spawn() + Vector2(0, 40))
	await _wait(1.0)
	await _shot("juego")
	if main.inventory.has_method("open_tab"):
		for t: String in TABS:
			main.inventory.call("open_tab", t)
			await _wait(0.5)
			await _shot("pestana_" + t)
			if t == "bolsa":
				main.inventory.tap(0)
				await _wait(0.3)
				await _shot("bolsa_detalle")
				var pot: int = main.inventory.cells().find({"tipo": "pocion"})
				if pot >= 0:
					var hp: Health = main.player.get_health()
					hp.set_hp(hp.hp - 30)
					main.inventory.tap(pot)
					await _wait(0.3)
					await _shot("bolsa_pocion")
			if t == "equipo" and main.inventory.find_child("Tool_bombas", true, false):
				(main.inventory.find_child("Tool_bombas", true, false) as Button).pressed.emit()
				main.inventory.equip.try_sword()
				await _wait(0.2)
				await _shot("equipo_toques")
			if t == "coleccion":
				if main.inventory.find_child("Fish_trucha_arcoiris", true, false):
					(main.inventory.find_child("Fish_trucha_arcoiris", true, false) as Button).pressed.emit()
					await _wait(0.2)
					await _shot("coleccion_pez")
				main.inventory.call("show_sub", "trofeos")
				await _wait(0.3)
				await _shot("coleccion_trofeos")
		main.inventory.close()
	else:
		main.game_menu.open()
		await _wait(0.4)
		await _shot("menu")
		main.game_menu.open_options()
		await _wait(0.4)
		await _shot("opciones")
		main.game_menu.close()
		for t: String in ["personaje", "puntos", "diario", "pesca"]:
			main.inventory.open()
			main.inventory.show_tab(t)
			await _wait(0.4)
			await _shot("inventario_" + t)
			if t == "personaje":
				main.inventory.tap(0)
				await _wait(0.3)
				await _shot("inventario_detalle")
			main.inventory.close()
	# La mazmorra: el mapa.
	main.call("_new_incursion", 1)
	await _until(func() -> bool: return main.room is DungeonFloor, 8.0)
	await _wait(1.5)
	var df: DungeonFloor = main.room as DungeonFloor
	for id: String in ["entrada", "babas"]:
		_place(df.room_rect(id).get_center())
		await _wait(0.4)
	main.map.open()
	await _wait(0.6)
	await _shot("mapa_mazmorra")
	main.map.close()
	quit()


## Una partida de muestra a media zona: equipo con tier y mejoras, accesorio, peces, misiones y la Corona.
func _sample_save() -> void:
	Progress.hero = {"cuerpo": "chica", "nombre": "Agus"}
	Progress.level = 7
	Progress.xp = 40
	Progress.points = 2
	Progress.banked = 1240
	Progress.potions = 3
	Progress.scrolls = 1
	Progress.unlock_bombs()
	Progress.bombs = 6
	Progress.items = [{"id": "hoja_juramento", "nivel": 2}, {"id": "cota_hueso", "nivel": 1}, {"id": "amuleto_marta", "nivel": 0}, {"id": "espada_osea", "nivel": 0}]
	Progress.equipped = {"arma": 0, "armadura": 1, "accesorio": 2}
	Progress.mats = {"gelatina": 4, "hueso": 7}
	Progress.rods = ["bambu"]
	Progress.fish_records = {"mojarra": 12, "carpa": 34, "tararira": 51, "trucha_arcoiris": 28}
	Progress.fish = {"mojarra": 4, "carpa": 3, "tararira": 1, "trucha_arcoiris": 1}
	Progress.trophies = ["corona_rey"]
	Progress.story = {"etapa": "libre"}
	for id: String in ["b_pescar", "b_huesos"]:
		if Quests.def(id).size() > 0:
			Quests.start(id)


func _place(at: Vector2) -> void:
	main.player.global_position = at
	main.player.reset_physics_interpolation()
	main.camera.snap()


func _shot(name_: String) -> void:
	if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_MINIMIZED:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	await process_frame
	await process_frame
	var img: Image = root.get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + out))
	_n += 1
	img.save_png("res://%s/%s_%02d_%s.png" % [out, prefix, _n, name_])
	print("captura: ", name_)


func _wait(seconds: float) -> void:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame


func _until(cond: Callable, seconds: float) -> void:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end and not cond.call():
		await process_frame
