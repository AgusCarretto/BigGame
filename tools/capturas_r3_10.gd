extends SceneTree
## Capturas de R3.10 a tamaño de celular (no toca la partida guardada).
## Uso: godot --path . --windowed --resolution 1560x720 --script res://tools/capturas_r3_10.gd -- <a|b> [carpeta]
##   a: título (es y en, de día y de noche, con y sin partida, la confirmación) y la pantalla de carga.
##   b: el prólogo (cada plano con su subtítulo, el aviso de tocar, los puntitos y el logo del final).

var out_dir: String = ""


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var mode: String = args[0] if args.size() > 0 else "a"
	out_dir = args[1] if args.size() > 1 else "docs/capturas-r3/r3-10/" + mode
	Main.ask_for_hero = false
	if mode == "a":
		await _title_shots()
	elif mode == "b":
		await _prologue_shots()
	quit()


func _lang(l: String) -> void:
	TranslationServer.set_locale(l)
	var s: Node = root.get_node_or_null("Settings")
	if s:
		s.set("language", l)


func _title_shots() -> void:
	for l: String in ["es", "en"]:
		_lang(l)
		for night: bool in [false, true]:
			var t := TitleScreen.new()
			t.setup(22.0 if night else 9.0, l == "es")
			root.add_child(t)
			await _wait(1.8)
			await _shot("titulo_%s_%s%s" % [l, "noche" if night else "dia", "_seguir" if l == "es" else ""])
			if not night and l == "es":
				t.button(&"new").pressed.emit()
				await _wait(0.2)
				await _shot("titulo_es_confirmar")
			t.queue_free()
			await _wait(0.1)
		var old := TitleScreen.new()
		old.setup(9.0, false)
		old.old_save = true
		root.add_child(old)
		await _wait(1.8)
		await _shot("titulo_%s_partida_vieja" % l)
		old.queue_free()
		var load_screen := LoadingScreen.new()
		root.add_child(load_screen)
		load_screen.progress = 0.6
		await _wait(0.6)
		await _shot("carga_%s" % l)
		load_screen.queue_free()
		await _wait(0.1)


func _prologue_shots() -> void:
	for l: String in ["es", "en"]:
		_lang(l)
		var s: Node = root.get_node_or_null("Settings")
		if s:
			s.call("forget_seen", Prologue.TIP_ID)
		var p := Prologue.new()
		root.add_child(p)
		await process_frame
		await _shot("prologo_%s_0_cargando" % l)
		for i: int in p.frame_count():
			# La última frase del plano, ya con el subtítulo entero (en el plano 1 también se ve "Tocá para seguir").
			var last: Dictionary = {}
			for c: Dictionary in p.cues():
				if int(c["plano"]) == i:
					last = c
			p.seek(float(last["desde"]) + 0.3)
			await _wait(0.6)
			await _shot("prologo_%s_%d" % [l, i + 1])
		p.seek(p.length() + 0.8)
		await _wait(0.4)
		await _shot("prologo_%s_6_logo" % l)
		p.next()
		await process_frame
		await _shot("prologo_%s_7_cargando_casa" % l)
		p.queue_free()
		await _wait(0.2)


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
