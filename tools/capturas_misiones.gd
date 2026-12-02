extends SceneTree
## Capturas de las misiones: el tablero, el diario y un momento de cada una (no toca la partida guardada).
## Uso: godot --path . --windowed --script res://tools/capturas_misiones.gd -- <carpeta>

var main: Main
var out: String


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	out = args[0] if args.size() > 0 else "docs/capturas-v05/misiones"
	Main.ask_for_hero = false
	main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _wait(0.5)
	Progress.new_game()
	Progress.hero = {"cuerpo": "chico", "nombre": "Agus"}
	Progress.hour = 13.0
	# Sin la escena de Simón en el muelle (pausaría con su diálogo): ya tenés la caña de bambú.
	Progress.secrets["pesca_escena"] = true
	Progress.rods = ["bambu"]
	main.go_to("aldea")
	await _wait(1.2)
	# 1. Las gallinas: el ! sobre Doña Inés y su pedido.
	await _at(Vector2(82, 54))
	await _shot("1_gallinas_ines")
	main.talk("vecina")
	await _wait(0.3)
	main.dialog.press(0)
	await _wait(0.3)
	await _shot("1_gallinas_pedido")
	while main.dialog.is_open():
		main.dialog.press(0)
		await _wait(0.1)
	await _at(Vector2(26, 48))
	await _wait(0.5)
	await _shot("1_gallinas_muelle")
	# 2. El tablero de la plaza.
	await _at(Vector2(66, 48.5))
	await _wait(1.0)
	main.camera.snap()
	await _wait(0.3)
	(main.room.find_child("BoardRead", false, false) as Interactable).used.emit()
	await _wait(0.4)
	await _shot("2_tablero")
	main.dialog.press(0)
	await _wait(0.2)
	main.dialog.close()
	# 3. El Viejo Bigotes: de noche, en el muelle, la línea que se corta.
	Progress.rods = ["bambu", "ramiro"]
	Quests.start("bigotes")
	Progress.mats["gelatina"] = 1
	Quests.do_talk("bigotes")
	Progress.hour = 23.0
	await _at(Vector2(18, 46.6))
	main.player.facing = Vector2.LEFT
	await _wait(2.5)
	await _shot("3_bigotes_noche")
	Quests.do_talk("bigotes")
	main.call("_quest_finish", "bigotes")
	await _wait(0.4)
	await _shot("3_bigotes_ramiro")
	while main.dialog.is_open():
		main.dialog.press(0)
		await _wait(0.1)
	# 4. El fuelle de Bruno: la escena final.
	Progress.hour = 14.0
	Progress.deepest = 3
	Quests.start("fuelle")
	for i: int in 4:
		Progress.quests["fuelle"]["paso"] = i + 1
	main.go_to("herreria")
	await _wait(1.0)
	main.call("_quest_finish", "fuelle")
	await _wait(0.4)
	await _shot("4_fuelle_bruno")
	while main.dialog.is_open():
		main.dialog.press(0)
		await _wait(0.1)
	# 5. Las marcas de tiza en los troncos.
	main.go_to("aldea")
	await _wait(1.0)
	Quests.start("tiza")
	await _at(Vector2(57, 25))
	await _wait(0.5)
	await _shot("5_tiza_marcas")
	# 6. La flor de luna: de noche entre los juncos.
	Progress.kills["boss"] = 1
	Quests.start("flor")
	Progress.hour = 22.0
	await _at(Vector2(32, 53))
	await _wait(1.0)
	await _shot("6_flor_de_luna")
	# 7. El diario con las misiones activas y sus marcas.
	Progress.hour = 13.0
	main.inventory.open()
	main.inventory.show_tab("diario")
	await _wait(0.4)
	await _shot("7_diario")
	quit()


func _at(cell: Vector2) -> void:
	main.player.global_position = cell * 32.0 + Vector2(16, 16)
	main.player.reset_physics_interpolation()
	main.camera.snap()
	await _wait(0.5)


func _shot(name_: String) -> void:
	main.dialog.skip_reveal()
	await process_frame
	var img: Image = root.get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + out))
	img.save_png("res://%s/%s.png" % [out, name_])
	print("captura: ", name_)


func _wait(seconds: float) -> void:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
