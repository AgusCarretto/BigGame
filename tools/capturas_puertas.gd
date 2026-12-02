extends SceneTree
## Capturas de las puertas del piso de prueba vistas desde cada lado: cada sala dibuja su puerta entera en su pared.
## No toca la partida guardada. Uso: godot --path . --windowed --script res://tools/capturas_puertas.gd -- <carpeta>

var main: Main
var out: String
var df: DungeonFloor


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	out = args[0] if args.size() > 0 else "docs/capturas-mazmorra/puertas"
	Main.ask_for_hero = false
	main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _wait(0.5)
	Progress.new_game()
	Progress.hero = {"cuerpo": "chico", "nombre": "Agus"}
	main.go_to("mazmorra_prueba")
	await _wait(1.0)
	df = main.room as DungeonFloor
	# La reja de combate arranca levantada: se baja para verla cerrada de los dos lados.
	(df.doors["1,1,W"] as Door).close(false)
	# Cruce: reja de combate (oeste, del lado derecho), cerrojo (este, del lado izquierdo), puerta grande (norte, de
	# abajo) y arco (sur, de arriba; con la cámara abajo).
	await _in("cruce", Vector2(0, -60))
	await _shot("cruce_arriba")
	await _in("cruce", Vector2(0, 150))
	await _shot("cruce_abajo")
	# Del otro lado: la reja de combate desde la sala de combate y el cerrojo desde la palanca.
	await _in("combate", Vector2(200, -250))
	await _shot("combate_este_reja")
	await _in("palanca", Vector2(-200, -250))
	await _shot("palanca_oeste_cerrojo_y_norte_reja")
	# El élite: puerta grande y muro falso al sur (de arriba) y la reja de un lado al este (con manija).
	await _in("elite", Vector2(300, 150))
	await _shot("elite_sur_grande_este_un_lado")
	await _in("elite", Vector2(-330, 150))
	await _shot("elite_sur_muro_falso")
	# El tesoro: la reja de un lado al oeste (sin manija) y la reja de puzzle al sur (de arriba).
	await _in("tesoro", Vector2(0, 150))
	await _shot("tesoro_oeste_un_lado_sur_reja")
	# La entrada: arco al norte (de abajo), pared agrietada al oeste y pozo al este.
	await _in("entrada", Vector2(0, -60))
	await _shot("entrada_agrietada_pozo")
	# La agrietada y el pozo del otro lado.
	await _in("combate", Vector2(200, 150))
	await _shot("combate_este_agrietada")
	quit()


func _in(id: String, offset: Vector2) -> void:
	var r: Rect2 = df.room_rect(id)
	main.player.global_position = r.get_center() + offset
	main.player.reset_physics_interpolation()
	await _wait(0.2)
	main.camera.snap()
	await _wait(0.5)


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
