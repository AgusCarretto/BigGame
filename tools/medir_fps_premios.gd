extends SceneTree
## R3.9b: FPS durante los festejos (sin vsync), contra el mismo lugar sin festejo. En la PC los números son mucho más
## altos que en el celu: sirven para comparar. No toca la partida guardada.
##   godot --path . --windowed --resolution 1280x720 --script res://tools/medir_fps_premios.gd
## Imprime, por caso: FPS promedio y el cuadro lento (percentil 95) en ms.

var main: Main


func _initialize() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	Main.ask_for_hero = false
	Main.points_hint = false
	Main.fresh_start = true
	main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _wait(1.5)
	await _measure("plaza sin festejo", 3.0)
	main.gain_xp(Progress.xp_to_next() - Progress.xp)
	await _measure("nivel", 1.3)
	await _wait(0.5)
	main.give_heart("z1_reina")
	await _measure("pedazo", 2.3)
	await _wait(0.8)
	Progress.heart_pieces.append_array(["z1_gemelos", "z1_minas"])
	main.give_heart("z1_estanque")
	await _measure("corazón (cerca y oscuro)", 4.5)
	await _wait(1.0)
	await _measure("plaza después", 3.0)
	quit()


func _measure(what: String, secs: float) -> void:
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
	print("%-26s %6.0f FPS   p95 %5.2f ms" % [what, 1000.0 / avg, times[int(times.size() * 0.95)]])


func _wait(seconds: float) -> void:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
