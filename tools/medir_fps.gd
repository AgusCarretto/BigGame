extends SceneTree
## Mide los FPS de la región en seis puntos (plaza, bosque, lago, prado, huerta y el altar), sin vsync, para comparar antes y
## después de un cambio grande. En la PC los números son mucho más altos que en el celu: sirven para comparar.
## Uso: godot --path . --windowed --script res://tools/medir_fps.gd [-- segundos [clima]]
## (clima: despejado, nublado o lluvia; sin él, el del día).
## Imprime, por punto: FPS promedio y el cuadro lento (percentil 95) en ms.

const SPOTS: Array = [["plaza", Vector2(61, 50)], ["bosque", Vector2(60, 20)], ["lago", Vector2(24, 62)], ["prado", Vector2(110, 76)], ["huerta", Vector2(48, 50)], ["altar", Vector2(48, 28)]]


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var secs: float = float(args[0]) if args.size() > 0 else 4.0
	Weather.forced = args[1] if args.size() > 1 else ""
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	Main.ask_for_hero = false
	var main: Main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _wait(0.5)
	Progress.hour = 11.0
	main.go_to("aldea")
	await _wait(1.5)
	var total: Array[float] = []
	for s: Array in SPOTS:
		main.player.global_position = (s[1] as Vector2) * 32.0 + Vector2(16, 16)
		main.player.reset_physics_interpolation()
		main.camera.snap()
		await _wait(0.8)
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
		avg /= times.size()
		total.append(1000.0 / avg)
		print("FPS %-7s %6.0f fps   p95 %5.2f ms   (%d cuadros)" % [s[0], 1000.0 / avg, times[int(times.size() * 0.95)], times.size()])
	var mean: float = 0.0
	for f: float in total:
		mean += f
	print("FPS promedio %6.0f" % (mean / total.size()))
	quit()


func _wait(seconds: float) -> void:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
