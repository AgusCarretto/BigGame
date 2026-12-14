extends SceneTree
## R3.5: capturas de antes y después (no toca la partida guardada).
## Uso: godot --path . --windowed --resolution 1280x720 --script res://tools/capturas_r3_5.gd -- <modo> <etiqueta> [carpeta] [calidad]
## (calidad: "alta" o "baja" de la luz 2D; por defecto la de fábrica).
## Modos:
##  - luz: una sala por piso de la zona 1 con la luz 2D (columnas, centro y puertas de las minas).
##  - interiores: tres interiores (casa, tienda y posada) de noche y de día.
##  - plaza: la plaza de cerca (de mañana y a la tarde), el sur de la aldea y la aldea entera de lejos.
##  - fps_interiores: FPS de los nueve interiores sin y con luz 2D (sin vsync); escribe <carpeta>/fps_interiores.txt.
## Escribe <carpeta>/<etiqueta>_<nombre>.png (por defecto docs/capturas-r3/r3-5).

const ROOMS: Array = [[1, "encrucijada"], [2, "murcielagos"], [3, "emboscada"], [4, "arqueros"], [4, "nave"], [1, "elite"], [5, "palancas"]]
const INTERIORS: Array = ["casa", "tienda", "posada"]
## Capturas de la plaza (ronda de pulido de R3.5): nombre, hora, centro (celdas de la región), zoom y si el jugador
## queda en escena (junto al centro). Con tiempo despejado.
const PLAZA_SHOTS: Array = [
	["01_plaza_dia", 12.0, [63.5, 49.5], 1.0, true],
	["02_plaza_tarde", 18.6, [63.5, 49.5], 1.0, false],
	["03_plaza_noche", 22.0, [63.5, 49.5], 1.0, true],
	["04_entrada_norte", 10.0, [63.0, 45.0], 1.0, false],
	["05_plazoleta_dia", 9.0, [66.5, 61.0], 1.0, true],
	["06_plazoleta_noche", 22.0, [66.5, 61.0], 1.0, false],
	["07_casas_sur", 12.0, [70.0, 65.0], 0.75, false],
	["08_aldea", 12.0, [64.0, 52.0], 0.36, false],
]
const ALL_INTERIORS: Array = ["casa", "tienda", "herreria", "posada", "casa_elias", "carpinteria", "casa_simon", "casa_ines", "cabana"]

var out: String = "docs/capturas-r3/r3-5"


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var mode: String = args[0] if args.size() > 0 else "luz"
	var tag: String = args[1] if args.size() > 1 else "despues"
	if args.size() > 2 and args[2] != "":
		out = args[2]
	if args.size() > 3:
		Lighting.forced = args[3]
	Main.ask_for_hero = false
	var main: Main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _wait(0.5)
	Progress.new_game()
	Progress.hero = {"cuerpo": "chico", "nombre": "Agus"}
	main.go_to("aldea")
	await _wait(0.5)
	if mode == "luz":
		for pair: Array in ROOMS:
			main.call("_descend", int(pair[0]))
			await _wait(1.5)
			var df: DungeonFloor = main.room as DungeonFloor
			var id: String = str(pair[1])
			if not df.rooms.has(id):
				id = str(df.plan.rooms[0]["id"])
			main.player.global_position = df.room_rect(id).get_center() + Vector2(0, 24)
			main.player.reset_physics_interpolation()
			await _wait(0.7)
			main.camera.snap()
			await _wait(0.4)
			_ui(main, false)
			await _wait(0.2)
			_save("%s/%s_piso%d_%s.png" % [out, tag, pair[0], id])
			_ui(main, true)
	elif mode == "interiores":
		for id: String in INTERIORS:
			for hour: float in [21.5, 12.0]:
				Clock.set_hour(hour)
				main.travel(id)
				await _wait(1.6)
				main.camera.snap()
				await _wait(0.4)
				_ui(main, false)
				await _wait(0.2)
				_save("%s/%s_%s_%s.png" % [out, tag, id, "noche" if hour > 20.0 else "dia"])
				_ui(main, true)
	elif mode == "plaza":
		Weather.forced = "despejado"
		for shot: Array in PLAZA_SHOTS:
			Clock.set_hour(float(shot[1]))
			main.go_to("aldea")
			await _wait(1.2)
			_frame(main, Vector2(shot[2][0], shot[2][1]) * 32.0, float(shot[3]))
			if bool(shot[4]):
				main.player.global_position = Vector2(shot[2][0], shot[2][1]) * 32.0 + Vector2(40, 60)
				main.player.reset_physics_interpolation()
			await _wait(0.6)
			_save("%s/%s_%s.png" % [out, tag, shot[0]])
	elif mode == "fps_interiores":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		Engine.max_fps = 0
		Clock.set_hour(21.5)
		var lines: PackedStringArray = []
		for id: String in ALL_INTERIORS:
			var res: Dictionary = {}
			for q: String in ["baja", "alta"]:
				Lighting.forced = q
				main.travel(id)
				await _wait(1.6)
				res[q] = await _measure(2.5)
			var drop: float = 1.0 - res["alta"] / res["baja"]
			lines.append("%s\tsin luz 2D %.0f fps\tcon luz 2D %.0f fps\tcaída %.0f %%" % [id, res["baja"], res["alta"], drop * 100.0])
			print(lines[lines.size() - 1])
		Lighting.forced = ""
		var file := FileAccess.open("res://%s/fps_interiores.txt" % out, FileAccess.WRITE)
		file.store_string("\n".join(lines) + "\n")
		file.close()
	quit()


## La cámara fija en `at` (px) con ese zoom, sin interfaz; el jugador queda lejos para no tapar.
func _frame(main: Main, at: Vector2, zoom: float) -> void:
	var cam: Camera2D = main.camera
	cam.set_process(false)
	cam.set_physics_process(false)
	for side: int in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		cam.set_limit(side, 10000000 if side >= SIDE_RIGHT else -10000000)
	cam.position_smoothing_enabled = false
	cam.zoom = Vector2(zoom, zoom)
	cam.offset = Vector2.ZERO
	cam.global_position = at
	cam.reset_physics_interpolation()
	main.player.global_position = at + Vector2(0, 2000)
	main.player.reset_physics_interpolation()
	_ui(main, false)


func _measure(secs: float) -> float:
	var frames: int = 0
	var start: int = Time.get_ticks_usec()
	var end: int = start + int(secs * 1000000.0)
	while Time.get_ticks_usec() < end:
		await process_frame
		frames += 1
	return frames / ((Time.get_ticks_usec() - start) / 1000000.0)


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
