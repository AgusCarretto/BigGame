extends SceneTree
## Capturas del motor de salas de la mazmorra (hito M1) en el piso de prueba: cada sala con sus puertas, la reja de
## combate bajada, la cámara a mitad de deslizamiento, las puertas abiertas, el HUD con las llaves y el mapa.
## No toca la partida guardada. Uso: godot --path . --windowed --script res://tools/capturas_mazmorra.gd -- <carpeta>

var main: Main
var out: String
var df: DungeonFloor


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	out = args[0] if args.size() > 0 else "docs/capturas-mazmorra/m1"
	Main.ask_for_hero = false
	main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _wait(0.5)
	Progress.new_game()
	Progress.hero = {"cuerpo": "chico", "nombre": "Agus"}
	main.go_to("mazmorra_prueba")
	await _wait(1.0)
	df = main.room as DungeonFloor
	# 1. La entrada: arco abierto al norte, pared agrietada al oeste y el pozo (gancho) al este.
	await _in("entrada", Vector2(0, 30))
	await _shot("1_entrada")
	# 2. El cruce: reja de combate levantada, cerrojo y puerta grande. A mitad del deslizamiento.
	_place("cruce", Vector2(0, 40))
	await _wait(0.12)
	await _shot("2_deslizando")
	await _wait(0.5)
	await _shot("2_cruce")
	# 3. La sala de combate con la reja bajada.
	await _in("combate", Vector2(40, -120))
	await _wait(0.8)
	await _shot("3_combate_reja")
	for e: Node in main.get_tree().get_nodes_in_group(&"enemies"):
		if df.plan.room_at((e as Node2D).global_position).get("id", "") == "combate":
			(e as Enemy).apply_hit(9999, main.player.global_position, 0)
	await _wait(1.6)
	await _shot("3_combate_limpia")
	(df.chests["combate:0"] as Chest).open()
	await _wait(0.6)
	await _shot("4_hud_llave")
	# 5. La palanca y la reja de puzzle con la gema azul.
	(df.doors["2,1,W"] as Door).use_requested.emit(df.doors["2,1,W"])
	await _in("palanca", Vector2(0, -250))
	await _shot("5_palanca")
	df.levers[0].pull()
	await _wait(0.8)
	await _shot("5_palanca_abierta")
	# 6. El tesoro: cofre que brilla, portal y la reja de un lado (vista del lado sin manija).
	await _in("tesoro", Vector2(-60, 30))
	await _shot("6_tesoro")
	(df.chests["tesoro:0"] as Chest).open()
	await _wait(0.5)
	# 7. El élite: muro falso y puerta grande al sur, reja de un lado con la manija al este.
	(df.doors["1,1,N"] as Door).use_requested.emit(df.doors["1,1,N"])
	await _in("elite", Vector2(180, 20))
	await _wait(0.4)
	await _shot("7_elite")
	# 8. Las puertas abiertas con el disparador de prueba (entrada).
	await _in("entrada", Vector2(0, 30))
	df.debug_open_room()
	await _wait(0.8)
	await _shot("8_entrada_abiertas")
	# 9. El mapa con la brújula.
	main.map.open()
	await _wait(0.3)
	await _shot("9_mapa")
	main.map.close()
	quit()


func _place(id: String, offset: Vector2) -> void:
	var r: Rect2 = df.room_rect(id)
	main.player.global_position = r.get_center() + offset
	main.player.reset_physics_interpolation()


func _in(id: String, offset: Vector2) -> void:
	_place(id, offset)
	await _wait(0.2)
	main.camera.snap()
	await _wait(0.4)


func _shot(name_: String) -> void:
	await process_frame
	var img: Image = root.get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + out))
	img.save_png("res://%s/%s.png" % [out, name_])
	print("captura: ", name_)


func _wait(seconds: float) -> void:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
