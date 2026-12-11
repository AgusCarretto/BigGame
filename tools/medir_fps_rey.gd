extends SceneTree
## Mide los FPS de la pelea con el Rey Esqueleto (M5.4b), sin vsync, en cada fase con su carga más alta: la fase 1
## (el Rey y su escudo), la fase 2 (dos esqueletos de las tumbas y el abanico de huesos sin parar) y la fase 3 (saltos
## seguidos con sus piedras). Para comparar antes y después de un pulido; en el celu los números son más bajos. No toca
## la partida guardada.
## Uso: godot --path . --windowed --script res://tools/medir_fps_rey.gd [-- segundos]

var main: Main
var df: DungeonFloor
var king: SkeletonKing


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var secs: float = float(args[0]) if args.size() > 0 else 5.0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	Main.ask_for_hero = false
	main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _wait(0.5)
	Progress.new_game()
	Progress.hero = {"cuerpo": "chico", "nombre": "Agus"}
	main.go_to("aldea")
	await _wait(0.5)
	main.dialog.close()
	main.call("_new_incursion", 5)
	await _wait(1.0)
	df = main.room as DungeonFloor
	main.player.get_health().set("max_hp", 99999)
	main.player.get_health().set_hp(99999)
	king = df.enemies_in("jefe").filter(func(e: Variant) -> bool: return e is SkeletonKing)[0]
	var r: Rect2 = df.room_rect("jefe")
	main.player.global_position = Vector2(r.get_center().x, r.end.y - 200.0)
	main.player.reset_physics_interpolation()
	main.camera.snap()
	await _wait(3.0)
	await _measure("fase 1", secs, Callable())
	king.apply_hit(99999, king.global_position - Vector2(king.get("_aim")) * 20.0, 0)
	await _wait(4.0)
	await _measure("fase 2", secs, func() -> void:
		if king.special() == SkeletonKing.Special.NONE and not king.in_transition():
			king.call("_start_special", SkeletonKing.Special.BONES))
	for e: Node in main.get_tree().get_nodes_in_group("rey_esbirros"):
		(e as Enemy).apply_hit(99999, (e as Node2D).global_position + Vector2(0, -1), 0)
	king.apply_hit(99999, king.global_position - Vector2(king.get("_aim")) * 20.0, 0)
	await _wait(4.0)
	await _measure("fase 3", secs, func() -> void:
		if king.special() == SkeletonKing.Special.NONE and not king.in_transition():
			main.player.global_position = king.global_position + Vector2(140, 60)
			main.player.reset_physics_interpolation()
			king.call("_start_special", SkeletonKing.Special.LEAP))
	quit()


func _measure(label: String, secs: float, each: Callable) -> void:
	var times: Array[float] = []
	var end: int = Time.get_ticks_usec() + int(secs * 1000000.0)
	var last: int = Time.get_ticks_usec()
	while Time.get_ticks_usec() < end:
		if each.is_valid():
			each.call()
		main.player.get_health().set_hp(99999)
		await process_frame
		var now: int = Time.get_ticks_usec()
		times.append((now - last) / 1000.0)
		last = now
	times.sort()
	var avg: float = 0.0
	for t: float in times:
		avg += t
	avg /= times.size()
	print("FPS %-7s %6.0f fps   p95 %5.2f ms   (%d cuadros)" % [label, 1000.0 / avg, times[int(times.size() * 0.95)], times.size()])


func _wait(seconds: float) -> void:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
