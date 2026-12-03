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
		"1":
			await _first_day()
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


## R2.1: el primer día guiado, de la salida de casa a las puertas abiertas.
func _first_day() -> void:
	Progress.hour = 9.0
	Story.begin()
	main.go_to("aldea")
	await _wait(1.2)
	await _shot("01_salida_simon")
	var front: Vector2 = main.story._statue_front()
	_place(front + Vector2(0, 260))
	await _wait(1.5)
	await _shot("02_plaza")
	_place(front + Vector2(0, 190))
	await _wait(1.4)
	await _shot("03_murcielago")
	var bat: Enemy = main.story.bat
	if bat and is_instance_valid(bat):
		bat.apply_hit(999, main.player.global_position, 0)
	await _wait(2.5)
	await _shot("04_elias_llega")
	main.talk("anciano")
	await _wait(0.5)
	await _shot("05_leyenda")
	for i: int in 6:
		main.dialog.press(0)
	await _wait(0.3)
	await _shot("06_promesa")
	main.dialog.press(0)
	while main.dialog.is_open():
		main.dialog.press(0)
		await _wait(0.1)
	var mouth: Vector2 = main.story._mouth_front()
	_place(mouth + Vector2(0, 330))
	await _wait(1.5)
	await _shot("07_camino_norte")
	_place(mouth + Vector2(0, 150))
	await _wait(1.0)
	await _shot("08_boca")
	Progress.hour = 21.0
	await _wait(1.0)
	await _shot("08b_boca_noche")
	Progress.hour = 9.0
	var simon: Villager = (main.room as Village).townsfolk.person("simon")
	if simon:
		simon.global_position = mouth + Vector2(-34, 4)
	_place(mouth + Vector2(0, 40))
	await _wait(0.8)
	await _shot("09_brujula")
	while main.dialog.is_open():
		main.dialog.press(0)
		await _wait(0.1)
	_place(main.story._statue_front() + Vector2(60, 80))
	await _wait(1.0)
	await _shot("10_aguja_hud")
	main.call("_on_entrance")
	await _wait(1.5)
	main.call("_walk_home")
	await _wait(3.5)
	await _shot("11_volviste")
	while main.dialog.is_open():
		main.dialog.press(0)
		await _wait(0.1)
	main.talk("anciano")
	while main.dialog.is_open():
		main.dialog.press(0)
		await _wait(0.1)
	await _wait(1.0)
	_place(main.story._statue_front() + Vector2(0, 120))
	await _wait(1.0)
	await _shot("12_libre_marcas")
	main.inventory.open()
	main.inventory.show_tab("diario")
	await _wait(0.4)
	await _shot("13_diario")
	main.inventory.close()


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
