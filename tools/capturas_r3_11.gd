extends SceneTree
## Capturas de R3.11 a tamaño de celular (no toca la partida guardada).
## Uso: godot --path . --windowed --resolution 1560x720 --script res://tools/capturas_r3_11.gd -- <modo> [carpeta]
##   a: las tres variantes del logo (node tools/arte/logo.js --variantes) sobre el título real, de día (y de noche la
##      que va en el juego), en español y en inglés; el título como queda y la pantalla de carga.
##   canon: las frases del canon de los sellos donde se ven (Elías, la piedra de la boca, el plano 4 del prólogo).
##   b: R3.11b: el objetivo arriba a la izquierda y su aviso al cambiar, el joystick en reposo, "▶" en un diálogo, la
##      cámara junto a una palanca contra la pared este (sin y con el margen), un botón transparente con un enemigo
##      debajo y la pantalla de muerte con las reglas nuevas (español e inglés).

const VARIANTS: Array[String] = ["a", "b", "c"]
const LOGOS_DIR: String = "res://docs/capturas-r3/r3-11/a/logos"

var out_dir: String = ""


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var mode: String = args[0] if args.size() > 0 else "a"
	out_dir = args[1] if args.size() > 1 else "docs/capturas-r3/r3-11/" + mode
	Main.ask_for_hero = false
	if mode == "a":
		await _logo_shots()
	elif mode == "b":
		await _b_shots()
	elif mode == "canon":
		out_dir = (args[1] if args.size() > 1 else "docs/capturas-r3/r3-11/a/canon")
		await _canon_shots()
	quit()


func _lang(l: String) -> void:
	TranslationServer.set_locale(l)
	var s: Node = root.get_node_or_null("Settings")
	if s:
		s.set("language", l)


func _logo_shots() -> void:
	for l: String in ["es", "en"]:
		_lang(l)
		# Cada variante sobre el título de día (el cielo claro es el caso difícil).
		for v: String in VARIANTS:
			var t := TitleScreen.new()
			t.setup(9.0, true)
			root.add_child(t)
			await _wait(1.8)
			_swap_logo(t, "%s/logo_%s_%s.png" % [LOGOS_DIR, v, l])
			await _shot("variante_%s_%s_dia" % [v, l])
			t.queue_free()
			await _wait(0.1)
		# El título como queda (la variante del juego), de día y de noche, con y sin partida.
		for night: bool in [false, true]:
			var t := TitleScreen.new()
			t.setup(22.0 if night else 9.0, night)
			root.add_child(t)
			await _wait(1.8)
			await _shot("titulo_%s_%s" % [l, "noche" if night else "dia"])
			t.queue_free()
			await _wait(0.1)
		var load_screen := LoadingScreen.new()
		root.add_child(load_screen)
		load_screen.progress = 0.6
		await _wait(0.6)
		await _shot("carga_%s" % l)
		load_screen.queue_free()
		await _wait(0.1)


## Las frases del canon (R3.11a) donde las ve el jugador: Elías con la profecía, el cartel de la piedra de la boca y
## el plano 4 del prólogo.
func _canon_shots() -> void:
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _wait(1.0)
	var dialog: DialogBox = main.get("dialog")
	for l: String in ["es", "en"]:
		_lang(l)
		for key: String in ["STORY_Z1_04", "STORY_Z1_05"]:
			dialog.open(tr("NPC_ELDER"), "anciano", tr(key), [{"text": tr("WAKE_NEXT"), "action": func() -> void: pass}])
			dialog.skip_reveal()
			await _wait(0.4)
			await _shot("elias_%s_%s" % [key.to_lower(), l])
			dialog.close()
		dialog.open("", "", tr("MOUTH_STONE_LOOK"), [{"text": tr("WAKE_NEXT"), "action": func() -> void: pass}])
		dialog.skip_reveal()
		await _wait(0.4)
		await _shot("piedra_boca_%s" % l)
		dialog.close()
	main.queue_free()
	await _wait(0.2)
	for l: String in ["es", "en"]:
		_lang(l)
		var p := Prologue.new()
		root.add_child(p)
		await _wait(0.3)
		var last: Dictionary = {}
		for c: Dictionary in p.cues():
			if int(c["plano"]) == 3:
				last = c
		p.seek(float(last["desde"]) + 0.3)
		await _wait(0.6)
		await _shot("prologo_plano4_%s" % l)
		p.queue_free()
		await _wait(0.2)


func _b_shots() -> void:
	Main.fresh_start = true
	Main.awakening = false
	Main.points_hint = false
	Progress.new_game()
	Progress.hero = {"cuerpo": "chico", "nombre": "Agus"}
	Progress.story = {"etapa": "libre"}
	var main: Main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _wait(1.2)
	Progress.story = {"etapa": "libre"}
	await _wait(2.5)
	for l: String in ["es", "en"]:
		_lang(l)
		await _wait(0.3)
		await _shot("aldea_objetivo_%s" % l)
	_lang("es")
	await _wait(0.3)
	Progress.deepest += 1
	await _wait(0.5)
	await _shot("aviso_objetivo_al_cambiar_es")
	await _wait(2.0)
	for l: String in ["es", "en"]:
		_lang(l)
		main.dialog.open(tr("NPC_SIMON"), "simon", tr("RETURN_SAY_1"), [{"text": tr("WAKE_NEXT"), "action": func() -> void: pass}])
		main.dialog.skip_reveal()
		await _wait(0.4)
		await _shot("dialogo_seguir_%s" % l)
		main.dialog.close()
	_lang("es")
	# La mazmorra: la palanca de la sala de las palancas que queda contra la pared este.
	Progress.learn_skill("dash")
	main.go_to("zona1_piso1")
	await _wait(1.0)
	var df: DungeonFloor = main.room as DungeonFloor
	var lever := Vector2i(-1, -1)
	for r: Dictionary in df.plan.rooms:
		if r["id"] == "palancas":
			for t: Vector2i in FloorPlan.letters(r, "L"):
				if t.x > lever.x:
					lever = t
	var at := Vector2(lever * FloorPlan.TILE) + Vector2(16, 16)
	main.player.get_health().make_invulnerable(4.0)
	main.player.global_position = at + Vector2(-8, 34)
	main.player.reset_physics_interpolation()
	await _wait(0.8)
	var id: String = df.current
	for e: Enemy in df.enemies_in(id):
		e.queue_free()
	main.camera.area = df.room_rect(id)
	main.camera.snap()
	await _wait(0.4)
	await _shot("mazmorra_palanca_sin_margen")
	main.camera.area = df.camera_rect(id)
	main.camera.snap()
	await _wait(0.4)
	await _shot("mazmorra_palanca_con_margen")
	# Una vasija debajo del botón de ataque (algo para golpear): el botón se vuelve transparente.
	var c: TouchControls = main.controls
	var pot := Pot.new()
	pot.key = "captura"
	df.add_child(pot)
	pot.global_position = main.get_viewport().get_canvas_transform().affine_inverse() * (c.attack_button_center() + Vector2(0, 8))
	await _wait(0.5)
	await _shot("boton_transparente")
	pot.queue_free()
	await _wait(0.3)
	for l: String in ["es", "en"]:
		_lang(l)
		Progress.banked = 120
		Progress.run_gold = 50
		Progress.potions = 2
		Progress.scrolls = 1
		Progress.add_run_mat("hueso", 2)
		main.player.get_health().set("_invuln_left", 0.0)
		main.player.take_hit(999999, main.player.global_position + Vector2.LEFT)
		await _wait(2.2)
		await _shot("muerte_%s" % l)
		main.death.press_back()
		await _wait(2.6)
		await _shot("despertar_%s" % l)
		main.dialog.close()
		main.go_to("zona1_piso1")
		await _wait(1.0)
	main.queue_free()
	await _wait(0.2)


## Cambia el logo del título por el PNG de una variante (fuera de assets/: se lee sin importar).
func _swap_logo(t: TitleScreen, path: String) -> void:
	var img := Image.load_from_file(ProjectSettings.globalize_path(path))
	var logo := t.find_child("Logo", true, false) as TextureRect
	logo.texture = ImageTexture.create_from_image(img)
	logo.offset_left = -floorf(img.get_width() / 2.0)
	logo.offset_right = logo.offset_left + img.get_width()
	logo.offset_bottom = logo.offset_top + img.get_height()


func _shot(name: String) -> void:
	await process_frame
	await process_frame
	var img: Image = root.get_texture().get_image()
	var path: String = out_dir.path_join(name + ".png")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + out_dir))
	img.save_png("res://" + path)
	print("captura: ", path, " ", img.get_size())


func _wait(seconds: float) -> void:
	var t: float = 0.0
	while t < seconds:
		await process_frame
		t += root.get_process_delta_time()
