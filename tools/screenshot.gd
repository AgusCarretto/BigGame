extends SceneTree
## Captura de la sala en pleno combate (abre una ventana; no toca la partida guardada).
## Uso: godot --path . --windowed --script res://tools/screenshot.gd -- docs/capturas-v01/etapa1.png

func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 else "docs/capturas-v01/etapa1.png"
	var main: Main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _wait(0.6)
	var player: Player = main.player
	var enemies: Array[Node] = get_nodes_in_group(&"enemies")
	# Un esqueleto cerca, en guardia, y el chico atacando a otro.
	var a: Node2D = enemies[0]
	var b: Node2D = enemies[1]
	player.global_position = main.room.player_spawn() + Vector2(-40, -20)
	a.global_position = player.global_position + Vector2(26, 6)
	b.global_position = player.global_position + Vector2(-70, 30)
	player.get_health().apply_damage(28, Vector2.ZERO)
	await _wait(0.5)
	player.try_attack()
	await _wait(0.2)
	main.fx.number(player, "28", HitFx.PLAYER_DAMAGE)
	await _wait(0.08)
	var img: Image = root.get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + out.get_base_dir()))
	img.save_png("res://" + out)
	print("captura: ", out)
	quit()


func _wait(seconds: float) -> void:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
