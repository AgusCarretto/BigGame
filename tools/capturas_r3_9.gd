extends SceneTree
## Capturas de R3.9 en tamaño de celular (ventana de 1280×720: base 640×360 al doble). Sirve antes y después del
## cambio: lo nuevo se usa si existe (has_method), si no, lo de antes. No toca la partida guardada.
##   godot --path . --windowed --resolution 1280x720 --script res://tools/capturas_r3_9.gd -- <a|b> <antes|despues> [ronda] [en]
## Con "en", en inglés (los nombres de archivo llevan "_en"). Para el tamaño de un celular: --resolution 2340x1080.
## a (docs/capturas-pulido/personaje/ronda-N/): el HUD con 5 y 20 corazones y con puntos, la pantalla de personaje
##    (Equipo, Atributos, un detalle, la vista previa de un punto, el anillo a medio llenar y el festejo del punto) y
##    el menú de 5 pestañas.
## b (docs/capturas-pulido/premios/ronda-N/): una secuencia de cuadros de cada festejo (subir de nivel, pedazo de
##    corazón y corazón entero) y el de varios niveles juntos.

var main: Main
var out: String = ""
var prefix: String = "antes"
var _n: int = 0


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var part: String = args[0] if args.size() > 0 else "a"
	prefix = args[1] if args.size() > 1 else "antes"
	var ronda: String = args[2] if args.size() > 2 else "1"
	out = "docs/capturas-pulido/%s/ronda-%s" % ["personaje" if part == "a" else "premios", ronda]
	if args.size() > 3 and args[3] == "en":
		TranslationServer.set_locale("en")
		prefix += "_en"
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
	if part == "a":
		await _part_a()
	else:
		await _part_b()
	quit()


func _part_a() -> void:
	var hp: Health = main.player.get_health()
	_hearts(5)
	hp.set_hp(hp.max_hp - 25)
	Progress.points = 0
	main.call("_refresh_hud")
	await _wait(0.8)
	await _shot("hud_5_corazones")
	_hearts(20)
	hp.set_hp(hp.max_hp - 35)
	await _wait(0.8)
	await _shot("hud_20_corazones")
	_hearts(7)
	Progress.points = 2
	main.call("_refresh_hud")
	await _wait(0.9)
	await _shot("hud_con_puntos")
	# En la mazmorra (llaves, oro de la bajada y sin hora).
	main.call("_new_incursion", 1)
	await _until(func() -> bool: return main.room is DungeonFloor, 8.0)
	await _wait(1.0)
	for e: Node in root.get_tree().get_nodes_in_group(&"enemies"):
		(e as Node).queue_free()
	Progress.run_gold = 35
	main.call("_refresh_hud")
	await _wait(1.0)
	await _shot("hud_mazmorra")
	# La pantalla de personaje.
	Progress.points = 0
	main.call("_refresh_hud")
	_open_character("equipo")
	await _wait(0.6)
	await _shot("personaje_equipo")
	_detail()
	await _wait(0.4)
	await _shot("personaje_detalle")
	_close_detail()
	Progress.points = 2
	main.call("_refresh_hud")
	_open_character("atributos")
	await _wait(0.6)
	await _shot("personaje_atributos")
	_preview("fuerza")
	await _wait(0.3)
	await _shot("punto_vista_previa")
	var screen: Variant = _screen()
	if screen != null and screen.has_method("hold_progress_for_shot"):
		screen.call("hold_progress_for_shot", "fuerza", 0.5)
		await _wait(0.05)
		await _shot("punto_anillo")
		screen.call("hold_progress_for_shot", "fuerza", 1.0)
		await _wait(0.12)
		await _shot("punto_gastado_1")
		await _wait(0.35)
		await _shot("punto_gastado_2")
		await _wait(0.8)
		await _shot("punto_gastado_3")
		# Con el mando: el foco en el primer "+".
		var jb := InputEventJoypadButton.new()
		jb.button_index = JOY_BUTTON_DPAD_DOWN
		jb.pressed = true
		Input.parse_input_event(jb)
		await _wait(0.2)
		await _shot("mando_foco")
		# Sin puntos.
		screen.call("spend", "agilidad")
		await _wait(1.6)
		await _shot("atributos_sin_puntos")
	_close_character()
	await _wait(0.4)
	# El aviso de puntos (en un momento tranquilo).
	Progress.points = 1
	Progress.story.erase("aviso_puntos")
	Main.points_hint = true
	main.call("_refresh_hud")
	main.check_points_hint()
	await _wait(0.8)
	await _shot("aviso_puntos")
	Main.points_hint = false
	main.dialog.close()
	await _wait(0.4)
	main.inventory.open()
	await _wait(0.6)
	await _shot("menu_abre")
	main.inventory.close()


func _part_b() -> void:
	var hp: Health = main.player.get_health()
	_hearts(5)
	hp.set_hp(hp.max_hp - 30)
	Progress.points = 0
	main.call("_refresh_hud")
	await _wait(0.8)
	# Subir de nivel: un cuadro cada 0,12 s.
	main.gain_xp(Progress.xp_to_next() - Progress.xp)
	await _at("nivel", "level_fx", [0.05, 0.15, 0.3, 0.45, 0.6, 0.75, 0.9, 1.05, 1.2, 1.35])
	await _wait(1.0)
	# Varios niveles juntos: un solo festejo.
	var need: int = 0
	var lv: int = Progress.level
	var xp: int = Progress.xp
	for i: int in 3:
		need += roundi(float(Progress.prog()["experiencia"]["base"]) * pow(float(Progress.prog()["experiencia"]["factor"]), lv - 1 + i)) - (xp if i == 0 else 0)
	main.gain_xp(need)
	await _at("varios_niveles", "level_fx", [0.2, 0.5, 0.8, 1.1, 1.3])
	await _wait(1.5)
	# Pedazo de corazón (el segundo de cuatro), con 5 corazones.
	_hearts(5)
	Progress.heart_pieces.append("z1_reina")
	main.player.refresh_stats()
	main.give_heart("z1_gemelos")
	await _at("pedazo", "reward", [0.1, 0.3, 0.6, 0.9, 1.05, 1.2, 1.4, 1.6, 1.8, 2.1, 2.3, 2.45])
	await _wait(1.0)
	_skip()
	# Corazón nuevo: el cuarto pedazo, de 5 a 6.
	_hearts(5)
	Progress.heart_pieces.append_array(["z1_reina", "z1_gemelos", "z1_minas"])
	main.player.refresh_stats()
	hp.set_hp(hp.max_hp - 45)
	await _wait(0.5)
	main.give_heart("z1_estanque")
	await _at("corazon", "reward", [0.15, 0.4, 0.7, 1.0, 1.2, 1.35, 1.5, 1.75, 2.0, 2.3, 2.6, 2.8, 3.0, 3.2, 3.5, 3.8, 4.1, 4.4, 4.6])
	await _wait(1.0)
	_skip()
	await _wait(0.5)
	await _shot("corazon_despues")
	# Corazón entero de un jefe, de 19 a 20: el llenado en dos filas.
	_hearts(19)
	hp.set_hp(hp.max_hp - 120)
	await _wait(0.8)
	main.give_heart("z1_rey", true)
	await _at("corazon20", "reward", [0.3, 1.0, 1.6, 2.2, 2.8, 3.2, 3.5, 3.8, 4.1, 4.4, 4.7, 5.0])
	await _wait(1.0)
	_skip()
	await _wait(0.5)
	await _shot("corazon20_despues")


## Cuadros de un festejo en tiempos exactos (segundos desde que empezó: main.<what>.elapsed()). Mientras se saca
## la foto el reloj sigue: el nombre lleva el tiempo de verdad (en centésimas).
func _at(what: String, node: String, times: Array) -> void:
	await _until(func() -> bool: return is_instance_valid(main.get(node)), 3.0)
	var fx: Node = main.get(node)
	for at: float in times:
		if not is_instance_valid(fx):
			return
		await _until(func() -> bool: return not is_instance_valid(fx) or float(fx.call("elapsed")) >= at, 6.0)
		if not is_instance_valid(fx):
			return
		await _shot("%s_%03d" % [what, roundi(float(fx.call("elapsed")) * 100.0)])


## Cuadros seguidos de un festejo.
func _frames(what: String, count: int, every: float) -> void:
	for i: int in count:
		await _shot("%s_%02d" % [what, i])
		await _wait(every)


func _skip() -> void:
	if main.has_method("skip_reward"):
		main.call("skip_reward")


func _screen() -> Variant:
	return main.get("character") if "character" in main else null


func _open_character(view: String) -> void:
	if main.has_method("open_character"):
		main.call("open_character", view)
	else:
		main.inventory.open_tab("equipo" if view == "equipo" else "puntos")


func _close_character() -> void:
	var s: Variant = _screen()
	if s != null:
		s.call("close")
	else:
		main.inventory.close()


func _detail() -> void:
	var s: Variant = _screen()
	if s != null:
		s.call("show_detail", "arma")
	else:
		var b: Button = main.inventory.find_child("Stat_dano", true, false)
		if b:
			b.pressed.emit()


func _close_detail() -> void:
	var s: Variant = _screen()
	if s != null:
		s.call("close_detail")


func _preview(stat: String) -> void:
	var s: Variant = _screen()
	if s != null:
		(s.get("stats") as Object).call("preview", stat)
	else:
		var b: Button = main.inventory.find_child("Plus_" + stat, true, false)
		if b:
			b.pressed.emit()


## Corazones para la muestra: pedazos de relleno (solo para la captura) hasta tener n.
func _hearts(n: int) -> void:
	Progress.heart_pieces = []
	Progress.heart_whole = []
	for i: int in (n - Hearts.start()) * Hearts.pieces_per_heart():
		Progress.heart_pieces.append("muestra_%d" % i)
	main.player.refresh_stats()
	main.player.get_health().set_hp(main.player.get_health().max_hp)


## Una partida de muestra: personaje, nivel y equipo de la mitad de la zona 1.
func _sample_save() -> void:
	Progress.hero = {"cuerpo": "chica", "nombre": "Agus"}
	Progress.level = 6
	Progress.xp = 40
	Progress.points = 0
	Progress.spent = {"fuerza": 3, "agilidad": 2, "suerte": 1}
	Progress.banked = 640
	Progress.potions = 3
	Progress.unlock_bombs()
	Progress.bombs = 6
	Progress.items = [{"id": "espada_corta", "nivel": 2}, {"id": "cota_hueso", "nivel": 1}, {"id": "amuleto_marta", "nivel": 0}]
	Progress.equipped = {"arma": 0, "armadura": 1, "accesorio": 2}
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
