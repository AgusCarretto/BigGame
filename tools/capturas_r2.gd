extends SceneTree
## Capturas del hito R2 (rearmado antes del M5), en docs/capturas-r2/<sub-hito>/. Uso (abre ventana; no toca la
## partida guardada):
##   godot --path . --windowed --script res://tools/capturas_r2.gd -- <sub-hito> [prefijo]
##   sub-hito: 0 (menú y opciones), 1 (primer día), 2 (pantalla y mapa), 3 (mazmorra), 4 (movimiento y recompensa)
##   prefijo: "antes" o "despues" (por defecto "despues").

var main: Main
var out: String = ""
var prefix: String = "despues"


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var mode: String = args[0] if args.size() > 0 else "0"
	if args.size() > 1:
		prefix = args[1]
	out = "docs/capturas-r2/" + mode
	Main.ask_for_hero = false
	main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _wait(0.6)
	Progress.hero = {"cuerpo": "chica", "nombre": "Agus"}
	main.player.refresh_look()
	match mode:
		"0":
			await _menu()
	quit()


func _menu() -> void:
	Progress.hour = 10.0
	var v: Village = main.room as Village
	_place(v.plaza_spawn() + Vector2(0, 40))
	await _wait(1.0)
	await _shot("aldea_hud")
	main.game_menu.open()
	await _wait(0.4)
	await _shot("menu")
	main.game_menu.open_options()
	await _wait(0.4)
	await _shot("opciones")
	main.game_menu.close()
	var s: Node = root.get_node("Settings")
	s.set("show_fps", true)
	await _wait(1.2)
	await _shot("fps")
	s.set("show_fps", false)


func _place(at: Vector2) -> void:
	main.player.global_position = at
	main.player.reset_physics_interpolation()
	main.camera.snap()


func _shot(name_: String) -> void:
	await process_frame
	await process_frame
	var img: Image = root.get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + out))
	img.save_png("res://%s/%s_%s.png" % [out, prefix, name_])
	print("captura: ", name_)


func _wait(seconds: float) -> void:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
