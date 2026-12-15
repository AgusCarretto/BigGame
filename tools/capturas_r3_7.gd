extends SceneTree
## Capturas de R3.7 (corazones, atributos y dash), en docs/capturas-r3/r3-7/<parte>/. Uso (abre ventana; no toca la
## partida guardada):
##   godot --path . --windowed --script res://tools/capturas_r3_7.gd -- <a|b|c>
## a: el HUD con 5, 12 y 20 corazones, un corazón que se completa, uno nuevo, el latido, la pestaña Equipo, la pared
##    del piso 3 con la pista y el aviso de partida vieja en el título.
## b: la pestaña Equipo con los atributos nuevos, la vista previa de un punto, el crítico y el cartel de puntos.
## c: los botones antes y después del dash y la escena en que se aprende.

var main: Main
var out: String = ""
var part: String = "a"
var _n: int = 0


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	part = args[0] if args.size() > 0 else "a"
	out = "docs/capturas-r3/r3-7/" + part
	if part == "a":
		await _title_old_save()
	Main.ask_for_hero = false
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
	var hp: Health = main.player.get_health()
	await _shot("hud_5_corazones")
	_hearts(12)
	hp.set_hp(hp.max_hp - 65)
	await _wait(0.8)
	await _shot("hud_12_corazones")
	_hearts(20)
	hp.set_hp(hp.max_hp - 35)
	await _wait(0.8)
	await _shot("hud_20_corazones")
	# Un corazón que se completa: de 3/4 a lleno (las chispas y el brillo).
	_hearts(5)
	hp.set_hp(55)
	await _wait(0.8)
	hp.set_hp(60)
	await _wait(0.12)
	await _shot("corazon_completo")
	# Perder un cuarto: destello blanco y temblor.
	await _wait(0.8)
	main.player.take_hit(5, main.player.global_position + Vector2(12, 0))
	await _wait(0.05)
	await _shot("corazon_pierde")
	# Un corazón nuevo (cuatro pedazos).
	await _wait(1.0)
	Progress.heart_pieces = ["z1_reina", "z1_gemelos", "z1_minas"]
	main.give_heart("z1_estanque")
	await _wait(0.6)
	await _shot("corazon_nuevo")
	# Con un corazón o menos, el último late.
	await _wait(1.5)
	hp.set_hp(15)
	await _until(func() -> bool: return main.hud.beating(), 1.0)
	await _wait(0.04)
	await _shot("latido")
	hp.set_hp(hp.max_hp)
	main.inventory.call("open_tab", "equipo")
	await _wait(0.5)
	await _shot("pestana_equipo")
	var t: Button = main.inventory.find_child("Tool_pedazos", true, false)
	if t:
		t.pressed.emit()
		await _wait(0.2)
		await _shot("equipo_pedazos")
	main.inventory.close()
	# La pared agrietada del polvorín (piso 3), con el latido rojo.
	main.call("_new_incursion", 3)
	await _until(func() -> bool: return main.room is DungeonFloor, 8.0)
	await _wait(1.0)
	var df: DungeonFloor = main.room as DungeonFloor
	for e: Node in root.get_tree().get_nodes_in_group(&"enemies"):
		(e as Node).queue_free()
	var r: Rect2 = df.room_rect("explosivos")
	_place(Vector2(r.end.x - 90, r.get_center().y + 20))
	await _wait(1.2)
	await _until(func() -> bool:
		for d: Node in df.doors.values():
			if (d as Door).beat and (d as Door).beat_level() > 0.85:
				return true
		return false, 2.0)
	await _shot("pared_latido")


## b: los atributos en Equipo, la vista previa de un punto, el punto confirmado, el cartel de puntos y el crítico.
func _part_b() -> void:
	Progress.spent = {"fuerza": 3, "agilidad": 2, "suerte": 1}
	Progress.points = 3
	main.player.refresh_stats()
	main.inventory.open_tab("puntos")
	await _wait(0.6)
	await _shot("equipo_atributos")
	(main.inventory.find_child("Plus_agilidad", true, false) as Button).pressed.emit()
	await _wait(0.3)
	await _shot("vista_previa_agilidad")
	(main.inventory.find_child("PointsCancel", true, false) as Button).pressed.emit()
	await _wait(0.1)
	(main.inventory.find_child("Plus_suerte", true, false) as Button).pressed.emit()
	await _wait(0.3)
	await _shot("vista_previa_suerte")
	(main.inventory.find_child("PointsConfirm", true, false) as Button).pressed.emit()
	await _wait(0.3)
	await _shot("punto_confirmado")
	main.inventory.close()
	await _wait(0.5)
	# El cartel de puntos: la primera vez que hay puntos, en un momento tranquilo (acá, en la plaza).
	Progress.story.erase("aviso_puntos")
	await _until(func() -> bool: return main.dialog.is_open(), 3.0)
	await _wait(0.4)
	main.dialog.skip_reveal()
	await _wait(0.2)
	await _shot("cartel_puntos")
	main.dialog.press(1)
	await _wait(0.3)
	# El crítico: un tajo al muñeco de la sala de pruebas con 100 % de crítico (número dorado con "!").
	main.go_to("pruebas")
	await _wait(1.2)
	var dummy: Node2D = null
	for e: Node in root.get_tree().get_nodes_in_group(&"enemies"):
		if e is Dummy:
			dummy = e
		else:
			e.queue_free()
	await _wait(0.2)
	if dummy:
		_place(dummy.global_position + Vector2(-26, 4))
		await _wait(0.5)
		main.player.stats["critico"] = 1.0
		main.player.last_crit = false
		main.player.try_attack()
		await _until(func() -> bool: return main.player.last_crit, 1.5)
		await _wait(0.1)
		await _shot("critico")


func _part_c() -> void:
	# Antes: sin el dash no hay botón (ataque, poción y, en la mazmorra, bomba).
	await _shot("botones_antes")
	# La escena: en la entrada del piso 3, como si el Gusano de Roca acabara de caer ahí.
	main.go_to("zona1_piso3")
	await _wait(1.6)
	for e: Node in root.get_tree().get_nodes_in_group(&"enemies"):
		e.queue_free()
	main.dialog.close()
	await _wait(0.4)
	await _shot("botones_antes_mazmorra")
	main.call("_teach_skill", "dash", main.player.global_position + Vector2(34, -6))
	await _until(func() -> bool: return root.find_child("AdventurerPack", true, false) != null, 3.0)
	await _wait(0.5)
	await _shot("mochila")
	for i: int in 3:
		await _until(func() -> bool: return main.dialog.is_open(), 3.0)
		await _wait(0.3)
		main.dialog.skip_reveal()
		await _wait(0.2)
		await _shot("escena_dash_%d" % (i + 1))
		main.dialog.press(0)
		await _wait(0.1)
	await _wait(0.5)
	await _shot("dash_aprendido")
	await _wait(2.6)
	await _shot("practica_marcas")
	# Un dash de verdad por la primera marca: la estela y la recarga en el botón.
	var lesson: DashLesson = main.lesson
	if lesson and is_instance_valid(lesson) and lesson.marks.size() > 1:
		var dir: Vector2 = (lesson.marks[1] - lesson.marks[0]).normalized()
		_place(lesson.to_global(lesson.marks[0]) - dir * 20.0)
		await _wait(0.4)
		main.player.move_input = dir
		main.player.try_dodge()
		main.player.move_input = Vector2.ZERO
		await _wait(0.08)
		await _shot("dash_estela")
		await _wait(0.25)
		await _shot("botones_despues_recarga")
	await _wait(1.2)
	await _shot("botones_despues")


## El título con una partida de una versión anterior: el aviso y solo Nueva partida.
func _title_old_save() -> void:
	var t := TitleScreen.new()
	t.setup(10.0, false)
	t.old_save = true
	root.add_child(t)
	await _wait(1.4)
	await _shot("titulo_partida_vieja")
	t.queue_free()
	await _wait(0.1)


## Corazones para la muestra: pedazos de relleno (solo para la captura) hasta tener n.
func _hearts(n: int) -> void:
	Progress.heart_pieces = []
	Progress.heart_whole = []
	for i: int in (n - Hearts.start()) * Hearts.pieces_per_heart():
		Progress.heart_pieces.append("muestra_%d" % i)
	main.player.refresh_stats()
	main.player.get_health().set_hp(main.player.get_health().max_hp)


## Una partida de muestra: personaje, nivel, equipo de la mitad de la zona 1 y un pedazo.
func _sample_save() -> void:
	Progress.hero = {"cuerpo": "chica", "nombre": "Agus"}
	Progress.level = 6
	Progress.xp = 40
	Progress.points = 2
	Progress.banked = 640
	Progress.potions = 3
	Progress.unlock_bombs()
	Progress.bombs = 6
	Progress.items = [{"id": "espada_corta", "nivel": 2}, {"id": "cota_hueso", "nivel": 1}, {"id": "amuleto_marta", "nivel": 0}]
	Progress.equipped = {"arma": 0, "armadura": 1, "accesorio": 2}
	Progress.heart_pieces = ["z1_reina", "z1_minas"]
	# El aviso de puntos ya visto (si no, sale solo en medio de las capturas); la parte b lo muestra a propósito.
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


func _until(cond: Callable, seconds: float) -> void:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end and not cond.call():
		await process_frame
