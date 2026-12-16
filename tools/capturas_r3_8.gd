extends SceneTree
## Capturas de R3.8 en docs/capturas-r3/r3-8/<parte>/, en tamaño de celular. Uso (abre ventana; no toca la partida):
##   godot --path . --windowed --resolution 2340x1080 --script res://tools/capturas_r3_8.gd -- <a|b|c>
## a: errores e interfaz (Equipo con el daño real y su desglose, lo no descubierto, Diario, HUD con 5 y 20 corazones en
##    la aldea y la mazmorra, FPS debajo del menú, globos arriba, herrería y el cofre de la encrucijada).
## b: mundo (puentes, paredes falsas y de bomba, empujar piedras, esqueletos colgados).
## c: historia en la mazmorra (inscripciones, notas y el diario).

var main: Main
var out: String = ""
var part: String = "a"
var _n: int = 0


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	part = args[0] if args.size() > 0 else "a"
	out = "docs/capturas-r3/r3-8/" + part
	Main.ask_for_hero = false
	Main.points_hint = false
	main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _wait(0.6)
	_sample_save()
	main.player.refresh_look()
	main.player.refresh_stats()
	main.call("_refresh_hud")
	Progress.hour = 10.0
	var v: Village = main.room as Village
	_place(v.plaza_spawn() + Vector2(0, 40))
	await _wait(1.0)
	match part:
		"a":
			await _part_a()
		"b":
			if has_method("_part_b"):
				await call("_part_b")
		"c":
			if has_method("_part_c"):
				await call("_part_c")
	quit()


func _part_a() -> void:
	var inv: InventoryPanel = main.inventory
	# Equipo con un punto de Fuerza: el daño de verdad (10,3 → con la espada +2, 18,5) y su desglose al tocarlo.
	inv.open_tab("equipo")
	await _wait(0.5)
	(inv.find_child("Stat_dano", true, false) as Button).pressed.emit()
	await _shot("equipo_dano_real")
	(inv.find_child("Stat_defensa", true, false) as Button).pressed.emit()
	await _shot("equipo_defensa")
	inv.close()
	await _wait(0.3)
	# Lo no descubierto: sin caña, sin accesorio y sin peces.
	var keep: Dictionary = Progress.to_dict()
	Progress.items = [{"id": "espada_corta", "nivel": 0}, {"id": "jubon", "nivel": 0}]
	Progress.equipped = {"arma": 0, "armadura": 1}
	Progress.rods = []
	Progress.fish_records = {"mojarra": 9}
	Progress.trophies = []
	inv.open_tab("equipo")
	await _wait(0.5)
	(inv.find_child("Tool_cana", true, false) as Button).pressed.emit()
	await _shot("equipo_no_descubierto")
	inv.show_tab("pesca")
	await _wait(0.3)
	(inv.find_child("Fish_lucio", true, false) as Button).pressed.emit()
	await _shot("coleccion_peces")
	inv.show_sub("trofeos")
	await _wait(0.3)
	await _shot("coleccion_trofeos")
	inv.show_tab("diario")
	await _wait(0.3)
	await _shot("diario_sin_mapa")
	inv.close()
	Progress.from_dict(keep)
	main.player.refresh_stats()
	await _wait(0.3)
	# HUD: aldea con 5 y 20 corazones y la hora.
	main.call("_refresh_hud")
	await _wait(0.4)
	await _shot("hud_aldea_5")
	_hearts(20)
	Progress.banked = 9999
	main.call("_refresh_hud")
	await _wait(0.6)
	await _shot("hud_aldea_20")
	# FPS prendidos: en el juego se ven; con el menú abierto, quedan debajo.
	var s: Node = OptionsPanel.settings()
	s.set("show_fps", true)
	await _wait(0.8)
	await _shot("fps_en_el_juego")
	inv.open_tab("opciones")
	await _wait(0.6)
	await _shot("fps_debajo_del_menu")
	inv.close()
	s.set("show_fps", false)
	# Un globo con la cabeza contra el borde de arriba.
	var b := SpeechBubble.new()
	main.add_child(b)
	var cam: Camera2D = main.get_viewport().get_camera_2d()
	b.global_position = cam.get_screen_center_position() + Vector2(-250, -176)
	b.say("Mas. Bueno, una es tuya. Dicen que en la cueva hay murciélagos.", 6.0)
	await _wait(0.5)
	await _shot("globo_arriba_y_hud")
	b.queue_free()
	# Herrería: la espada y la coraza.
	_hearts(5)
	Progress.items = [{"id": "espada_corta", "nivel": 0}, {"id": "jubon", "nivel": 0}]
	Progress.equipped = {"arma": 0, "armadura": 1}
	Progress.banked = 120
	Progress.mats = {"ala": 3, "gelatina": 1, "placa_capitan": 1}
	main.smith.open()
	main.smith.select("arma")
	await _wait(0.3)
	await _shot("herreria_espada")
	main.smith.select("armadura")
	await _wait(0.3)
	await _shot("herreria_coraza")
	main.smith.close()
	Progress.from_dict(keep)
	main.player.refresh_stats()
	# La mazmorra: HUD con 20 corazones, oro de la bajada y llaves; y el cofre de la encrucijada.
	main.go_to("zona1_piso1")
	await _wait(0.8)
	var df := main.room as DungeonFloor
	_hearts(20)
	main.hud.set_gold(Progress.banked, 134)
	await _wait(0.6)
	await _shot("hud_mazmorra_20")
	_hearts(5)
	var room: Rect2 = df.room_rect("encrucijada")
	df.call("_enter", "encrucijada", false)
	_place(room.position + Vector2(3.5 * 32, 4.6 * 32))
	await _wait(1.0)
	await _shot("cofre_encrucijada_costado")
	_place(room.position + Vector2(2.5 * 32, 5.6 * 32))
	await _wait(0.8)
	await _shot("cofre_encrucijada_reja")


## Corazones para la muestra: pedazos de relleno (solo para la captura) hasta tener n.
func _hearts(n: int) -> void:
	Progress.heart_pieces = []
	Progress.heart_whole = []
	for i: int in (n - Hearts.start()) * Hearts.pieces_per_heart():
		Progress.heart_pieces.append("muestra_%d" % i)
	main.player.refresh_stats()
	main.player.get_health().set_hp(main.player.get_health().max_hp)


## Una partida de muestra: personaje, nivel, equipo de la mitad de la zona 1, un punto en Fuerza y un pedazo.
func _sample_save() -> void:
	Progress.hero = {"cuerpo": "chica", "nombre": "Agus"}
	Progress.level = 6
	Progress.xp = 40
	Progress.points = 1
	Progress.spend("fuerza")
	Progress.banked = 640
	Progress.potions = 3
	Progress.unlock_bombs()
	Progress.bombs = 6
	Progress.rods = ["bambu"]
	Progress.items = [{"id": "espada_corta", "nivel": 2}, {"id": "cota_hueso", "nivel": 0}, {"id": "amuleto_marta", "nivel": 0}]
	Progress.equipped = {"arma": 0, "armadura": 1, "accesorio": 2}
	Progress.heart_pieces = ["z1_reina", "z1_minas"]
	Progress.story = {"etapa": "libre", "aviso_puntos": 1}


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
	img.save_png("res://%s/%02d_%s.png" % [out, _n, name_])
	print("captura: ", name_)


func _wait(seconds: float) -> void:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
