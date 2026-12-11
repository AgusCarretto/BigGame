extends SceneTree
## R3.3: muestra del salto gráfico. Arma tres encuadres del juego tal como está (una casa de la aldea con un pedazo
## de la plaza, de día y al atardecer, y una sala de la mazmorra con su pared), los captura, les aplica el camino A
## (tools/muestra/luz2d.gd: luz 2D en todo) y los vuelve a capturar con el mismo encuadre. Mide los FPS de cada uno y
## arma las capturas lado a lado. No toca el juego ni la partida guardada.
## Uso: godot --path . --windowed --resolution 1280x720 --script res://tools/muestra/muestra_grafica.gd -- [carpeta] [x y]
## (x y: celda de la región para el encuadre de la aldea; por defecto, la casa junto a la plaza)

const Luz2D: GDScript = preload("res://tools/muestra/luz2d.gd")

var out: String = "docs/capturas-muestra-grafica"
var fps: Array = []


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	var cell := Vector2(58, 47)
	if args.size() > 2:
		cell = Vector2(float(args[1]), float(args[2]))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	Main.ask_for_hero = false
	Weather.forced = "despejado"
	var main: Main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _wait(0.5)
	for shot: Array in [["aldea_dia", "dia", 14.0], ["aldea_atardecer", "atardecer", 19.2], ["mazmorra", "mazmorra", 12.0]]:
		var id: String = shot[0]
		if OS.get_environment("MUESTRA_SOLO") != "" and OS.get_environment("MUESTRA_SOLO") != id:
			continue
		Progress.hour = float(shot[2])
		for pass_: String in ["antes", "solo_a"]:
			_clear(main)
			if id == "mazmorra":
				main.go_to("zona1_piso1")
				await _wait(1.5)
				# La primera sala con pared al norte: el jugador un poco más abajo del centro.
				main.player.global_position += Vector2(0, -40)
			else:
				main.go_to("aldea")
				await _wait(1.5)
				main.player.global_position = cell * 32.0 + Vector2(16, 16)
			main.player.reset_physics_interpolation()
			main.player.facing = Vector2.DOWN
			main.camera.snap()
			await _wait(0.6)
			if pass_ == "solo_a":
				var info: Dictionary = Luz2D.apply(main, shot[1])
				print("A en %s: %s" % [id, info])
				await _wait(0.6)
			_ui(main, false)
			await _wait(0.3)
			_save("%s/%s_%s.png" % [out, pass_, id])
			fps.append([id, pass_, await _measure(2.5)])
			_ui(main, true)
		_side_by_side(id)
	var lines: PackedStringArray = []
	for f: Array in fps:
		lines.append("%s\t%s\t%.0f fps\tp95 %.2f ms" % [f[0], f[1], f[2][0], f[2][1]])
	print("\n".join(lines))
	var file := FileAccess.open("res://%s/fps.txt" % out, FileAccess.WRITE)
	file.store_string("\n".join(lines) + "\n")
	file.close()
	quit()


## Esconde la interfaz (todo lo de Main en otra capa, menos la viñeta) para comparar solo el mundo.
func _ui(main: Main, on: bool) -> void:
	for c: Node in main.get_children():
		if c is CanvasLayer and c.name != "Vignette":
			(c as CanvasLayer).visible = on


## Saca lo que dejó el camino A (el entorno vive en Main, no en el lugar).
func _clear(main: Main) -> void:
	var we: Node = main.get_node_or_null("MuestraEntorno")
	if we:
		main.remove_child(we)
		we.free()
	root.use_hdr_2d = false


func _measure(secs: float) -> Array:
	var times: Array[float] = []
	var end: int = Time.get_ticks_usec() + int(secs * 1000000.0)
	var last: int = Time.get_ticks_usec()
	while Time.get_ticks_usec() < end:
		await process_frame
		var now: int = Time.get_ticks_usec()
		times.append((now - last) / 1000.0)
		last = now
	times.sort()
	var avg: float = 0.0
	for t: float in times:
		avg += t
	avg /= maxf(1.0, times.size())
	return [1000.0 / avg, times[int(times.size() * 0.95)]]


func _side_by_side(id: String) -> void:
	var a := Image.load_from_file(ProjectSettings.globalize_path("res://%s/antes_%s.png" % [out, id]))
	var b := Image.load_from_file(ProjectSettings.globalize_path("res://%s/solo_a_%s.png" % [out, id]))
	if a == null or b == null:
		return
	a.convert(Image.FORMAT_RGBA8)
	b.convert(Image.FORMAT_RGBA8)
	var gap: int = 8
	var img := Image.create(a.get_width() + b.get_width() + gap, a.get_height(), false, Image.FORMAT_RGBA8)
	img.fill(Color(0.08, 0.07, 0.1))
	img.blit_rect(a, Rect2i(Vector2i.ZERO, a.get_size()), Vector2i.ZERO)
	img.blit_rect(b, Rect2i(Vector2i.ZERO, b.get_size()), Vector2i(a.get_width() + gap, 0))
	img.save_png(ProjectSettings.globalize_path("res://%s/lado_a_lado_%s.png" % [out, id]))


func _save(path: String) -> void:
	var img: Image = root.get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + path.get_base_dir()))
	img.save_png("res://" + path)
	print("captura: ", path)


func _wait(seconds: float) -> void:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
