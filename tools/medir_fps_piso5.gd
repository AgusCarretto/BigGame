extends SceneTree
## Mide los FPS en salas del piso 5 (M5.4a), sin vsync: la entrada, la guardia (pelea mezclada), los cristales
## (rayo largo y puente de luz), la sala del Caballero y la Sala del Rey (3 x 2, la más grande). Para comparar antes y después de un pulido; en el celu los
## números son más bajos. No toca la partida guardada.
## Uso: godot --path . --windowed --script res://tools/medir_fps_piso5.gd [-- segundos]

const SPOTS: Array = [["entrada", Vector2(0, 40)], ["guardia", Vector2(0, 40)], ["cristales", Vector2(-200, 60)], ["elite", Vector2(0, 140)], ["jefe", Vector2(0, 200)]]


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var secs: float = float(args[0]) if args.size() > 0 else 4.0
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
	main.call("_new_incursion", 5)
	await _wait(1.0)
	var df: DungeonFloor = main.room as DungeonFloor
	var total: Array[float] = []
	for s: Array in SPOTS:
		main.player.global_position = df.room_rect(s[0]).get_center() + (s[1] as Vector2)
		main.player.reset_physics_interpolation()
		main.camera.snap()
		await _wait(0.8)
		# Que no lo maten mientras mide.
		main.player.get_health().hp = main.player.get_health().max_hp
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
		print("FPS %-8s %6.0f fps   p95 %5.2f ms   (%d cuadros)" % [s[0], 1000.0 / avg, times[int(times.size() * 0.95)], times.size()])
	var mean: float = 0.0
	for f: float in total:
		mean += f
	print("FPS promedio %6.0f" % (mean / total.size()))
	quit()


func _wait(seconds: float) -> void:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
