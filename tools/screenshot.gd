extends SceneTree
## Capturas de la sala (abre una ventana; no toca la partida guardada).
## Uso: godot --path . --windowed --script res://tools/screenshot.gd -- <archivo.png> [combate|norte]
##   combate: el chico en pleno espadazo entre esqueletos (por defecto)
##   norte:   el chico junto a la pared con antorchas, para ver escenario y luces
##   creacion[:chico|chica]: la pantalla de creación de personaje, con colores de ejemplo

func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 else "docs/capturas-v01/etapa1.png"
	var mode: String = args[1] if args.size() > 1 else "combate"
	# La creación solo se abre en el modo "creacion" (aunque la partida local no tenga personaje).
	Main.ask_for_hero = false
	# Inicio del juego: titulo[:noche], prologo[:N] (cuadro N, 1..5).
	if mode.begins_with("titulo") or mode.begins_with("prologo"):
		var screen: CanvasLayer
		if mode.begins_with("titulo"):
			var t := TitleScreen.new()
			t.setup(22.0 if mode.ends_with(":noche") else 9.0, true)
			screen = t
		else:
			var p := Prologue.new()
			screen = p
		root.add_child(screen)
		var frame: int = int(mode.get_slice(":", 1)) if mode.contains(":") and mode.begins_with("prologo") else 1
		if screen is Prologue:
			(screen as Prologue).seek((screen as Prologue).frame_start(frame - 1) + 1.0)
		await _wait(3.2)
		_save_shot(out)
		return
	if mode == "mapa":
		# La región entera, para revisar la distribución (la cámara deja de seguir al jugador).
		var mm: Main = load("res://game/main.tscn").instantiate()
		root.add_child(mm)
		await _wait(1.0)
		var cam: Camera2D = mm.camera
		cam.set_process(false)
		cam.set_physics_process(false)
		for side: int in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
			cam.set_limit(side, 10000000 if side >= SIDE_RIGHT else -10000000)
		var b: Rect2 = mm.room.bounds()
		var view: Vector2 = root.get_visible_rect().size
		var k: float = minf(view.x / b.size.x, view.y / b.size.y)
		cam.position_smoothing_enabled = false
		cam.zoom = Vector2(k, k)
		cam.global_position = b.get_center()
		cam.offset = Vector2.ZERO
		for c: CanvasLayer in mm.find_children("*", "CanvasLayer", true, false):
			c.visible = false
		await _wait(0.6)
		_save_shot(out)
		return
	if mode == "despertar":
		Main.awakening = true
		Main.fresh_start = false
		var m: Main = load("res://game/main.tscn").instantiate()
		root.add_child(m)
		await _wait(0.6)
		Progress.hero = {"cuerpo": "chico", "nombre": "Agus"}
		m.player.refresh_look()
		m.wake_line(0)
		await _wait(1.5)
		_save_shot(out)
		return
	var main: Main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _wait(0.4)
	if mode.begins_with("creacion"):
		var cp: CreationPanel = main.creation
		cp.open()
		var girl: bool = not mode.ends_with(":chico")
		cp.pick_body("chica" if girl else "chico")
		for pick: Array in ([["piel", "amber"], ["pelo", "ginger"], ["ropa", "navy"]] if girl else [["piel", "olive"], ["pelo", "black"], ["ropa", "red"]]):
			cp.pick_color(pick[0], pick[1])
		cp.set_hero_name("Agus")
		await _wait(1.25)
		var img_c: Image = root.get_texture().get_image()
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + out.get_base_dir()))
		img_c.save_png("res://" + out)
		print("captura: ", out)
		quit()
		return
	if mode.begins_with("lugar:"):
		# Un lugar cualquiera (lugar:aldea, lugar:piso2...) con el jugador en un punto del plano (x,y en tiles).
		var parts: PackedStringArray = mode.split(":")
		# lugar:aldea@21:x,y = a las 21 (sirve para ver la noche y las rutinas).
		if parts[1].contains("@"):
			Progress.hour = float(parts[1].get_slice("@", 1))
			parts[1] = parts[1].get_slice("@", 0)
		main.go_to(parts[1])
		await _wait(0.6)
		if parts.size() > 2:
			var xy: PackedStringArray = parts[2].split(",")
			main.player.global_position = Vector2(float(xy[0]) * 32 + 16, float(xy[1]) * 32 + 16)
			main.player.reset_physics_interpolation()
			main.camera.snap()
		if parts.size() > 3 and parts[3].begins_with("hablar"):
			# lugar:aldea:x,y:hablar=tendera abre el diálogo de ese NPC.
			await _wait(0.3)
			main.talk(parts[3].get_slice("=", 1))
		if parts.size() > 3 and parts[3] == "abrir":
			for ex: RoomExit in main.exits:
				ex.open()
		if parts.size() > 3 and parts[3] in ["bolsa", "anciano", "herrero", "forja", "brillo", "nivel", "tienda", "vender", "puntos", "detalle"]:
			# Una partida de ejemplo para ver los carteles con contenido.
			Progress.banked = 240
			Progress.mats = {"hueso": 7, "ala": 3, "gelatina": 5}
			Progress.add_kill("skeleton")
			Progress.items[0]["nivel"] = 4 if parts[3] == "brillo" else 2
			Progress.add_item("amuleto_marta")
			if parts[3] == "forja":
				Progress.mats["placa_capitan"] = 1
				Progress.mats["hueso"] = 9
			Progress.level = 3
			Progress.points = 2
			Progress.spent = {"fuerza": 2, "agilidad": 1, "suerte": 0}
			main.player.refresh_stats()
			match parts[3]:
				"bolsa": main.inventory.open()
				"puntos":
					main.inventory.open()
					main.inventory.show_tab("puntos")
				"detalle":
					main.inventory.open()
					main.inventory.tap(1)
				"tienda": main.shop.open()
				"vender": main.shop.open("vender")
				"anciano": main.call("_open_elder")
				"herrero": main.call("_open_smith")
				"forja":
					main.call("_open_smith")
					main.smith.select("forja")
				"nivel": create_timer(0.72).timeout.connect(func() -> void: main.gain_xp(Progress.xp_to_next()))
		await _wait(1.0)
		var img2: Image = root.get_texture().get_image()
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + out.get_base_dir()))
		img2.save_png("res://" + out)
		print("captura: ", out)
		quit()
		return
	if mode == "pruebas":
		# Sala de pruebas con las áreas de golpe a la vista, pegándole al muñeco.
		main.go_to("pruebas")
		HitboxDebug.enabled = true
		await _wait(1.2)
		var dummy: Node2D = get_nodes_in_group(&"enemies").filter(func(n: Node) -> bool: return n is Dummy)[0]
		main.player.global_position = dummy.global_position + Vector2(-22, 4)
		main.player.reset_physics_interpolation()
		main.player.get_visual().facing = CharacterVisual.RIGHT
		main.camera.snap()
		await _wait(0.3)
		for i in 3:
			main.player.attack_pressed.emit()
			main.player.try_attack()
			await _wait(0.3)
		var shot: Image = root.get_texture().get_image()
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + out.get_base_dir()))
		shot.save_png("res://" + out)
		print("captura: ", out)
		quit()
		return
	# Combate y norte: en el piso 1 (el juego arranca en la aldea, donde no hay enemigos).
	main.go_to("piso1")
	await _wait(0.6)
	var player: Player = main.player
	var enemies: Array[Node] = get_nodes_in_group(&"enemies")
	var a: Node2D = enemies[0]
	var b: Node2D = enemies[1]
	if mode == "norte":
		player.global_position = Vector2(main.room.bounds().get_center().x - 40, 5.5 * 32)
		a.global_position = player.global_position + Vector2(70, 40)
		b.global_position = player.global_position + Vector2(-90, 60)
	else:
		player.global_position = main.room.player_spawn() + Vector2(-40, -20)
		a.global_position = player.global_position + Vector2(26, 6)
		b.global_position = player.global_position + Vector2(-70, 30)
	for n: Node2D in [player, a, b]:
		n.reset_physics_interpolation()
	main.camera.snap()
	await _wait(0.5)
	if mode != "norte":
		player.get_health().apply_damage(28, Vector2.ZERO)
		player.try_attack()
		await _wait(0.22)
	var img: Image = root.get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + out.get_base_dir()))
	img.save_png("res://" + out)
	print("captura: ", out)
	quit()


func _wait(seconds: float) -> void:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame


func _save_shot(out: String) -> void:
	var img: Image = root.get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + out.get_base_dir()))
	img.save_png("res://" + out)
	print("captura: ", out)
	quit()
