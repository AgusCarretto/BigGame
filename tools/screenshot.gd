extends SceneTree
## Capturas de la sala (abre una ventana; no toca la partida guardada).
## Uso: godot --path . --windowed --script res://tools/screenshot.gd -- <archivo.png> [combate|norte]
##   combate: el chico en pleno espadazo entre esqueletos (por defecto)
##   norte:   el chico junto a la pared con antorchas, para ver escenario y luces

func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 else "docs/capturas-v01/etapa1.png"
	var mode: String = args[1] if args.size() > 1 else "combate"
	var main: Main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _wait(0.4)
	var player: Player = main.player
	var enemies: Array[Node] = get_nodes_in_group(&"enemies")
	var a: Node2D = enemies[0]
	var b: Node2D = enemies[1]
	if mode == "norte":
		player.global_position = Vector2(main.room.bounds().get_center().x - 40, 5.5 * 32)
		a.global_position = player.global_position + Vector2(70, 40)
		b.global_position = player.global_position + Vector2(-90, 60)
	else:
		player.global_position = main.room.player_spawn() + Vector2(-40, -20)
		a.global_position = player.global_position + Vector2(26, 6)
		b.global_position = player.global_position + Vector2(-70, 30)
	for n: Node2D in [player, a, b]:
		n.reset_physics_interpolation()
	main.camera.snap()
	await _wait(0.5)
	if mode != "norte":
		player.get_health().apply_damage(28, Vector2.ZERO)
		player.try_attack()
		await _wait(0.22)
	var img: Image = root.get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + out.get_base_dir()))
	img.save_png("res://" + out)
	print("captura: ", out)
	quit()


func _wait(seconds: float) -> void:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
