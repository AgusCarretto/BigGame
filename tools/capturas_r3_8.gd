extends SceneTree
## Capturas de R3.8 en docs/capturas-r3/r3-8/<parte>/, en tamaño de celular. Uso (abre ventana; no toca la partida):
##   godot --path . --windowed --resolution 2340x1080 --script res://tools/capturas_r3_8.gd -- <a|b|c>
## a: errores e interfaz (Equipo con el daño real y su desglose, lo no descubierto, Diario, HUD con 5 y 20 corazones en
##    la aldea y la mazmorra, FPS debajo del menú, globos arriba, herrería y el cofre de la encrucijada).
## b: mundo (puentes, paredes falsas y de bomba, empujar piedras, esqueletos colgados).
## c: historia en la mazmorra (inscripciones, notas y el diario).
## d: ajuste de R3.8 (v0.19.7): las dos lecturas que ya no dicen que el once es un chico (piso 1 y 2), abiertas.
## e: último ajuste de textos (v0.19.8): la mochila y la nota del aventurero, los platos y Elías.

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
		"d":
			await _part_d()
		"e":
			await _part_e()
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


## Parte b. Con un segundo argumento, solo esa sección: puentes, paredes, golpes, empujar o colgados.
func _part_b() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var only: String = args[1] if args.size() > 1 else ""
	if only in ["", "puentes"]:
		await _b_bridges()
	if only in ["", "paredes"]:
		await _b_walls()
	if only in ["", "golpes"]:
		await _b_hits()
	if only in ["", "empujar"]:
		await _b_push()
	if only in ["", "colgados"]:
		await _b_hanging()


## Las dos puntas del puente de la plaza y las del puente de troncos.
func _b_bridges() -> void:
	var v: Village = main.room as Village
	for deck_name: String in ["Bridge", "LogBridge"]:
		var deck: Node2D = v.find_child(deck_name, true, false)
		if deck == null:
			continue
		var k: int = 0
		for e: Node in deck.get_children():
			if e is BridgeEnd:
				var at: Vector2 = (e as BridgeEnd).global_position
				var side: Vector2 = Vector2(40, 0) if (e as BridgeEnd).along.y != 0.0 else Vector2(0, 30)
				_place(at + side)
				await _wait(0.6)
				await _shot("%s_punta_%d" % ["puente" if deck_name == "Bridge" else "troncos", k])
				k += 1


## Cada muro falso y pared agrietada de la zona 1, desde la sala por la que se llega (la que no está escondida), y una
## sala con señuelos. Lista en la salida el aspecto de cada una.
func _b_walls() -> void:
	for n: int in range(1, 6):
		var df: DungeonFloor = await _floor(n)
		var hidden: Dictionary = df.hidden_rooms()
		var decoys: int = 0
		for r: Room in df.rooms.values():
			decoys += r.get_children().filter(func(c: Node) -> bool: return c is WallDetail).size()
		print("piso %d: %d señuelos" % [n, decoys])
		for d: Dictionary in df.plan.doors:
			if not d["tipo"] in ["muro_falso", "agrietada"]:
				continue
			var door: Door = df.doors[d["id"]]
			# Las secretas, desde la sala por la que se llega; las obligatorias, de los dos lados.
			var sides: Array = [d["a"], d["b"]] if door.look != "secreta" else [d["a"] if not hidden.has(d["a"]) else d["b"]]
			for rid: String in sides:
				print("  %s %s %s desde %s" % [d["id"], d["tipo"], door.look, rid])
				await _look_at_wall(df, d, rid)
				await _shot("p%d_%s_%s_%s" % [n, d["tipo"], door.look, rid])
				_crop("p%d_%s_%s_%s_cerca" % [n, d["tipo"], door.look, rid], FloorPlan.gap_px(d).grow(40))


## Golpes: un muro falso (polvo, suena hueco) y la pared maciza de al lado (chispa).
func _b_hits() -> void:
	var df: DungeonFloor = await _floor(1)
	for d: Dictionary in df.plan.doors:
		if d["tipo"] != "muro_falso":
			continue
		var rid: String = d["a"] if not df.hidden_rooms().has(d["a"]) else d["b"]
		await _look_at_wall(df, d, rid)
		var door: Door = df.doors[d["id"]]
		door.set("_last_from", main.player.global_position)
		df.call("_on_door_struck", door)
		await _wait(0.18)
		await _shot("golpe_muro_falso")
		await _wait(1.0)
		var g: Rect2 = FloorPlan.gap_px(d)
		var side: String = FloorPlan.side_from(d, rid)
		var dir: Vector2 = Vector2(FloorPlan.SIDES[side])
		var at: Vector2 = g.get_center() + Vector2(0, 96) if side in ["N", "S"] else g.get_center() + Vector2(0, 80)
		main.call("_on_wall_struck", at - dir * (16.0 if side in ["W", "E"] else 0.0), -dir)
		await _wait(0.06)
		await _shot("golpe_pared_maciza")
		return


## Empujar en la sala de bloques del piso de prueba: el botón "Empujar", a mitad de un empuje en las cuatro
## direcciones (con un recorte de cerca) y la pesada que no se mueve.
func _b_push() -> void:
	main.go_to("mazmorra_prueba")
	await _wait(1.0)
	var df: DungeonFloor = main.room as DungeonFloor
	var p: RoomPuzzle = df.puzzles["bloques"]
	df.call("_enter", "bloques", false)
	_clear_enemies()
	var light: PushBlock = null
	var heavy: PushBlock = null
	for b: PushBlock in p.blocks:
		if b.kind == "liviano" and light == null:
			light = b
		elif b.kind == "pesado" and heavy == null:
			heavy = b
	_place(light.stand_point(Vector2i.DOWN) + Vector2(0, -4))
	await _wait(0.8)
	await _shot("empujar_boton")
	var names: Dictionary = {Vector2i.DOWN: "abajo", Vector2i.RIGHT: "derecha", Vector2i.UP: "arriba", Vector2i.LEFT: "izquierda"}
	for d: Vector2i in [Vector2i.DOWN, Vector2i.RIGHT, Vector2i.UP, Vector2i.LEFT]:
		_place(light.stand_point(d) - Vector2(d) * 3.0)
		await _wait(0.3)
		Input.action_press(&"action")
		light.call("_on_use")
		await _wait(0.42)
		await _shot("empujar_" + names[d])
		_crop("empujar_%s_cerca" % names[d], Rect2(light.global_position - Vector2(64, 72), Vector2(128, 104)))
		Input.action_release(&"action")
		var end: int = Time.get_ticks_msec() + 2000
		while light.busy and Time.get_ticks_msec() < end:
			await process_frame
	if heavy:
		_place(heavy.stand_point(Vector2i.RIGHT))
		await _wait(0.3)
		heavy.call("_on_use")
		await _wait(0.25)
		await _shot("empujar_pesada")
		_crop("empujar_pesada_cerca", Rect2(heavy.global_position - Vector2(64, 72), Vector2(128, 104)))


## Los esqueletos colgados del piso 1 (rotos, oscuros y pegados a la pared).
func _b_hanging() -> void:
	var df: DungeonFloor = await _floor(1)
	var k: int = 0
	for rid: String in df.rooms:
		var room: Room = df.rooms[rid]
		for s: Node in room.find_children("*", "Sprite2D", true, false):
			if (s as Sprite2D).region_enabled and (s as Sprite2D).region_rect.size == Vector2(32, Room.HANGING_CUT):
				df.call("_enter", rid, false)
				_place((s as Sprite2D).global_position + Vector2(16, 110))
				_clear_enemies()
				await _wait(0.8)
				await _shot("colgado_%s" % rid)
				k += 1
				break
		if k >= 2:
			return


## Va al piso n de la zona 1, sin enemigos.
func _floor(n: int) -> DungeonFloor:
	main.go_to("zona1_piso%d" % n)
	await _wait(1.0)
	_clear_enemies()
	return main.room as DungeonFloor


func _clear_enemies() -> void:
	for e: Node in root.get_tree().get_nodes_in_group(&"enemies"):
		e.queue_free()


## Entra a esa sala y para al jugador frente a esa pared, unos pasos adentro.
func _look_at_wall(df: DungeonFloor, d: Dictionary, rid: String) -> void:
	df.call("_enter", rid, false)
	var g: Rect2 = FloorPlan.gap_px(d)
	var inward: Vector2 = -Vector2(FloorPlan.SIDES[FloorPlan.side_from(d, rid)])
	var at: Vector2 = g.get_center() + inward * (g.size.abs().dot(inward.abs()) / 2.0 + 44.0)
	_place(at)
	_clear_enemies()
	await _wait(0.8)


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


## Un recorte de la última captura alrededor de ese rectángulo del mundo, al doble.
func _crop(name_: String, world: Rect2) -> void:
	var img: Image = root.get_texture().get_image()
	var k: float = float(img.get_height()) / 360.0
	var xf: Transform2D = main.get_viewport().get_canvas_transform()
	var r := Rect2i(Rect2((xf * world.position) * k, world.size * k)).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	if r.size.x < 8 or r.size.y < 8:
		return
	var part: Image = img.get_region(r)
	part.resize(r.size.x * 2, r.size.y * 2, Image.INTERPOLATE_NEAREST)
	_n += 1
	part.save_png("res://%s/%02d_%s.png" % [out, _n, name_])


func _wait(seconds: float) -> void:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame


## d: las once rayas (piso 1) y los platos (piso 2), con el texto nuevo, en su pared y abiertas.
func _part_d() -> void:
	for id: String in ["p1_rayas", "p2_platos"]:
		await _lore_shot(id)


## Abre esa lectura en su sala y saca el cuadro ("leer_<id>").
func _lore_shot(id: String) -> void:
	var e: Dictionary = Lore.find(id)
	var n: int = 0
	for f: int in Lore.floors():
		if Lore.of_floor(f).has(e):
			n = f
	var df: DungeonFloor = await _floor(n)
	var spot: LoreSpot = df.find_child("Lore_" + id, false, false) as LoreSpot
	spot.busy = func() -> bool: return false
	df.call("_enter", str(e["sala"]), false)
	_place(spot.global_position + Vector2(42, 50))
	_clear_enemies()
	await _wait(2.6)
	main.call("_read_lore", e)
	main.dialog.skip_reveal()
	await _wait(0.3)
	await _shot("leer_%s" % id)
	main.dialog.close()
	await _wait(0.3)


## e: último ajuste de textos (v0.19.8): la mochila del aventurero al pie de la pared con su nota clavada al lado (la
## llegada, un recorte al doble y las dos líneas, en castellano e inglés), los platos y Elías con la narración nueva.
func _part_e() -> void:
	var df: DungeonFloor = await _floor(3)
	df.call("_enter", "elite", false)
	_place(df.room_rect("elite").get_center() + Vector2(-60, 120))
	await _wait(1.0)
	main.call("_teach_skill", "dash", main.player.global_position)
	while root.find_child("AdventurerPack", true, false) == null:
		await process_frame
	await _wait(0.9)
	await _shot("mochila_llega")
	var spot: Dictionary = df.pack_spot("elite")
	main.hud.visible = false
	await process_frame
	await process_frame
	_crop("mochila_cerca", Rect2((spot["mochila"] as Vector2) + Vector2(-40, -88), Vector2(112, 112)))
	main.hud.visible = true
	while not main.dialog.is_open():
		await process_frame
	for i: int in 2:
		main.dialog.skip_reveal()
		await _wait(0.3)
		await _shot("mochila_%d" % (i + 1))
		main.dialog.press(0)
	main.dialog.close()
	await _wait(0.3)
	TranslationServer.set_locale("en")
	for k: String in ["DASH_SCENE_1", "DASH_SCENE_2"]:
		main.dialog.open("", "", tr(k), [{"text": tr("SECRET_OK")}])
		main.dialog.skip_reveal()
		await _wait(0.3)
		await _shot("mochila_%s_en" % k.right(1))
		main.dialog.close()
		await _wait(0.3)
	TranslationServer.set_locale("es")
	await _lore_shot("p2_platos")
	main.go_to("aldea")
	await _wait(1.2)
	Progress.lore = []
	for e: Dictionary in Lore.all():
		Progress.lore.append(e["id"])
	Progress.story = {"etapa": "libre", "rey": 3}
	main.talk("anciano")
	for i: int in 3:
		main.dialog.skip_reveal()
		await _wait(0.3)
		await _shot("elias_once_%d" % (i + 1))
		main.dialog.press(0)


## c: cada lectura en su pared (con un recorte al doble), el cuadro al leer, Diario > Notas (con "?" lo que falta), una
## nota abierta y la línea nueva de Elías.
func _part_c() -> void:
	var df: DungeonFloor = null
	var at_floor: int = 0
	for e: Dictionary in Lore.all():
		var n: int = 0
		for f: int in Lore.floors():
			if Lore.of_floor(f).has(e):
				n = f
		if n != at_floor:
			df = await _floor(n)
			at_floor = n
		var spot: LoreSpot = df.find_child("Lore_" + str(e["id"]), false, false) as LoreSpot
		spot.busy = func() -> bool: return false
		df.call("_enter", str(e["sala"]), false)
		# A un costado (dentro del alcance), para que el cuerpo no tape la lectura.
		_place(spot.global_position + Vector2(42, 50))
		_clear_enemies()
		await _wait(2.6 if Lore.of_floor(n)[0] == e else 0.8)
		await _shot("lectura_%s" % e["id"])
		main.hud.visible = false
		await process_frame
		await process_frame
		_crop("lectura_%s_cerca" % e["id"], Rect2(spot.global_position + Vector2(-40, -40), Vector2(112, 128)))
		main.hud.visible = true
		if e["id"] in ["p1_lista", "p2_hueca", "p1_leo"]:
			main.call("_read_lore", e)
			main.dialog.skip_reveal()
			await _wait(0.3)
			await _shot("leer_%s" % e["id"])
			main.dialog.close()
			await _wait(0.3)
	Progress.lore = ["p1_lista", "p1_leo", "p2_raciones", "p2_hueca", "p3_turnos", "p4_nichos", "p5_manos"]
	main.go_to("aldea")
	await _wait(1.2)
	main.inventory.open()
	await _wait(0.3)
	main.inventory.show_tab("diario")
	await _wait(0.4)
	await _shot("diario_notas")
	var tap: Button = main.inventory.find_child("Note_p2_hueca", true, false).find_child("Read", false, false) as Button
	tap.pressed.emit()
	await _wait(0.3)
	await _shot("diario_nota_abierta")
	main.inventory.close()
	await _wait(0.4)
	Progress.lore = []
	for e: Dictionary in Lore.all():
		Progress.lore.append(e["id"])
	Progress.story = {"etapa": "libre", "rey": 3}
	main.talk("anciano")
	main.dialog.skip_reveal()
	await _wait(0.3)
	await _shot("elias_once_1")
	main.dialog.press(0)
	main.dialog.skip_reveal()
	await _wait(0.3)
	await _shot("elias_once_2")
