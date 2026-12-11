extends SceneTree
## Capturas del minijuego de pesca en cada fase y del registro (abre una ventana; no toca la partida guardada).
## Uso: godot --path . --windowed --resolution 1280x720 --script res://tools/capturas_pesca.gd -- <carpeta> [prefijo]
## (prefijo: antes_ o despues_ para las rondas de pulido).

func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 else "docs/capturas-v05/pesca"
	_prefix = args[1] if args.size() > 1 else ""
	Weather.forced = "despejado"
	Main.ask_for_hero = false
	var main: Main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _wait(0.5)
	# Después de que Main cargó la partida guardada: estado limpio para las capturas.
	Progress.secrets = {}
	Progress.fish = {}
	Progress.fish_records = {}
	Progress.rods = []
	Progress.hour = 14.0
	main.go_to("aldea")
	await _wait(1.0)
	var v: Village = main.room
	var fz: Fishing = v.fishing
	var p: Player = main.player
	# La escena de Simón: la primera tarde en el muelle.
	p.global_position = Vector2(18, 46) * 32.0 + Vector2(16, 20)
	p.reset_physics_interpolation()
	p.facing = Vector2.LEFT
	main.camera.snap()
	await _wait(0.8)
	_save(out + "/0_simon.png")
	main.dialog.press(0)
	await _wait(0.3)
	# 1. Cargar
	fz._held_override = true
	fz.call("_begin")
	await _wait(0.6)
	_save(out + "/1_cargar.png")
	# 2. Esperar
	fz._held_override = false
	await _wait(1.0)
	_save(out + "/2_esperar.png")
	# 3. Picada
	fz.call("_bite")
	fz.set("_bite_left", 9.0)
	await _wait(0.25)
	_save(out + "/3_picada.png")
	# 4. Recoger
	fz.call("_start_reel")
	fz.set_process(false)
	fz.progress = 0.6
	fz.tension = 0.45
	fz.progress = 0.52
	fz.queue_redraw()
	await _wait(0.3)
	_save(out + "/4_recoger.png")
	# 4b. Tirón: la línea tensa y roja.
	fz.pulling = true
	fz.tension = 0.92
	fz.queue_redraw()
	await _wait(0.3)
	_save(out + "/4b_tiron.png")
	fz.pulling = false
	# 5. El pez sale
	fz.set_process(true)
	fz.fish_id = "trucha_arcoiris"
	fz.fish_cm = 41
	fz.tutorial = false
	fz.call("_land")
	await _wait(0.9)
	_save(out + "/5_sale.png")
	await _wait(1.5)
	main.dialog.close()
	# Registro con algunos peces
	for id: String in ["mojarra", "pejerrey", "carpa", "perca", "trucha_arcoiris"]:
		Progress.add_fish(id, 20)
	main.inventory.open()
	main.inventory.show_tab("pesca")
	await _wait(0.4)
	_save(out + "/6_registro.png")
	main.inventory.close()
	# De noche, el Viejo Bigotes bajo el muelle.
	Progress.hour = 23.0
	await _wait(2.5)
	_save(out + "/7_viejo_bigotes.png")
	# Lluvia de tarde, pescando en el arroyo.
	Progress.hour = 16.0
	Weather.forced = "lluvia"
	fz._held_override = true
	fz.call("_begin")
	await _wait(0.5)
	fz._held_override = false
	await _wait(1.2)
	_save(out + "/8_lluvia.png")
	quit()


var _prefix: String = ""


func _save(path: String) -> void:
	path = path.get_base_dir() + "/" + _prefix + path.get_file()
	var img: Image = root.get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + path.get_base_dir()))
	img.save_png("res://" + path)
	print("captura: ", path)


func _wait(seconds: float) -> void:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
