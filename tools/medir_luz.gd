extends SceneTree
## R3.4a: FPS y capturas de la luz 2D de la mazmorra, piso por piso (sin vsync; no toca la partida guardada).
## Por cada piso: recorre todas las salas con la luz como antes (calidad baja) y elige la más cargada (la de menos
## FPS). En esa sala mide más tiempo con las dos calidades y la captura con cada una (sin interfaz).
## Uso: godot --path . --windowed --resolution 1280x720 --script res://tools/medir_luz.gd -- [carpeta] [pisos] [segundos]
## (pisos: por ejemplo 1,3; por defecto 1 a 5). Escribe <carpeta>/fps.txt.

var out: String = "docs/capturas-r3/r3-4a"
var lines: PackedStringArray = []


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	var floors: Array = [1, 2, 3, 4, 5]
	if args.size() > 1:
		floors = Array(args[1].split(",")).map(func(s: String) -> int: return int(s))
	var secs: float = float(args[2]) if args.size() > 2 else 3.0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	Main.ask_for_hero = false
	var main: Main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _wait(0.5)
	Progress.new_game()
	Progress.hero = {"cuerpo": "chico", "nombre": "Agus"}
	main.go_to("aldea")
	await _wait(0.5)
	for n: int in floors:
		# Recorrido con la luz de antes: la sala más cargada.
		Lighting.forced = "baja"
		main.call("_new_incursion", n)
		await _wait(1.5)
		var df: DungeonFloor = main.room as DungeonFloor
		var worst: String = ""
		var worst_fps: float = INF
		for r: Dictionary in df.plan.rooms:
			var id: String = str(r["id"])
			await _go(main, df, id)
			var f: Array = await _measure(main, 1.0)
			if f[0] < worst_fps:
				worst_fps = f[0]
				worst = id
		print("piso %d: la sala más cargada es %s (%.0f fps)" % [n, worst, worst_fps])
		var result: Dictionary = {}
		for q: String in ["baja", "alta"]:
			Lighting.forced = q
			main.call("_descend", n)
			await _wait(1.5)
			df = main.room as DungeonFloor
			await _go(main, df, worst)
			result[q] = await _measure(main, secs)
			var lit: PackedStringArray = []
			for l: Node in df.find_children("*", "PointLight2D", true, false):
				var pl := l as PointLight2D
				if pl.is_visible_in_tree() and pl.enabled and df.room_rect(worst).grow(64).has_point(pl.global_position):
					lit.append("%s(%.1f)" % [pl.get_parent().name + "/" + pl.name, pl.texture_scale])
			print("  %s: %d luces: %s" % [q, lit.size(), ", ".join(lit)])
			_ui(main, false)
			await _wait(0.2)
			_save("%s/%s_piso%d_%s.png" % [out, "antes" if q == "baja" else "despues", n, worst])
			_ui(main, true)
		var drop: float = 1.0 - float(result["alta"][0]) / float(result["baja"][0])
		lines.append("piso %d\t%s\tantes %.0f fps (p95 %.2f ms)\tluz 2D %.0f fps (p95 %.2f ms)\tcaída %.0f %%" % [n, worst, result["baja"][0], result["baja"][1], result["alta"][0], result["alta"][1], drop * 100.0])
		print(lines[lines.size() - 1])
	Lighting.forced = ""
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + out))
	var file := FileAccess.open("res://%s/fps.txt" % out, FileAccess.WRITE)
	file.store_string("\n".join(lines) + "\n")
	file.close()
	quit()


func _go(main: Main, df: DungeonFloor, id: String) -> void:
	main.player.global_position = df.room_rect(id).get_center() + Vector2(0, 24)
	main.player.reset_physics_interpolation()
	await _wait(0.7)
	main.camera.snap()
	await _wait(0.3)


func _measure(main: Main, secs: float) -> Array:
	var times: Array[float] = []
	var end: int = Time.get_ticks_usec() + int(secs * 1000000.0)
	var last: int = Time.get_ticks_usec()
	while Time.get_ticks_usec() < end:
		await process_frame
		# Que no lo maten mientras mide.
		main.player.get_health().hp = main.player.get_health().max_hp
		var now: int = Time.get_ticks_usec()
		times.append((now - last) / 1000.0)
		last = now
	times.sort()
	var avg: float = 0.0
	for t: float in times:
		avg += t
	avg /= maxf(1.0, times.size())
	return [1000.0 / avg, times[int(times.size() * 0.95)]]


func _ui(main: Main, on: bool) -> void:
	for c: Node in main.get_children():
		if c is CanvasLayer and c.name != "Vignette":
			(c as CanvasLayer).visible = on


func _save(path: String) -> void:
	var img: Image = root.get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + path.get_base_dir()))
	img.save_png("res://" + path)
	print("captura: ", path)


func _wait(seconds: float) -> void:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
