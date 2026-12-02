extends SceneTree
## Capturas de los puzzles de la mazmorra (hito M2) en las salas de prueba del piso de prueba.
## No toca la partida guardada. Uso: godot --path . --windowed --script res://tools/capturas_puzzles.gd -- <carpeta>

var main: Main
var out: String
var df: DungeonFloor


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	out = args[0] if args.size() > 0 else "docs/capturas-mazmorra/m2"
	Main.ask_for_hero = false
	main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _wait(0.5)
	Progress.new_game()
	Progress.hero = {"cuerpo": "chico", "nombre": "Agus"}
	main.go_to("mazmorra_prueba")
	await _wait(1.0)
	df = main.room as DungeonFloor
	await _in("galeria", Vector2(0, 40))
	await _shot("01_galeria")
	# Oleadas: el humo avisa la segunda.
	await _in("oleadas", Vector2(0, 60))
	await _wait(0.6)
	_kill("oleadas")
	await _wait(1.0)
	await _shot("02_oleadas_humo")
	await _wait(1.0)
	await _shot("02_oleadas_segunda")
	_kill("oleadas")
	await _wait(2.2)
	_kill("oleadas")
	await _wait(1.0)
	# Palancas: la de tiempo tirada (marcas que se apagan) y las rejas que alternan.
	var lp: RoomPuzzle = df.puzzles["palancas"]
	await _in("palancas", Vector2(-170, -40))
	await _shot("03_palancas")
	lp.levers[0].pull()
	await _wait(2.5)
	await _shot("03_palancas_tiempo")
	lp.levers[2].pull()
	await _wait(0.6)
	await _shot("03_palancas_alternan")
	# Bloques y placas.
	await _in("bloques", Vector2(-120, 40))
	await _shot("04_bloques")
	var pp: RoomPuzzle = df.puzzles["placas"]
	for e: Variant in df.enemies_in("placas"):
		(e as Node).set_physics_process(false)
	await _in("placas", Vector2(0, 40))
	await _shot("05_placas")
	_move(pp, Vector2i(4, 5), Vector2i(4, 8))
	_move(pp, Vector2i(15, 5), Vector2i(15, 8))
	main.player.global_position = _tile(pp, Vector2i(10, 5))
	await _wait(1.0)
	await _shot("05_placas_resuelta")
	# Antorchas: la espada en llamas.
	var ap: RoomPuzzle = df.puzzles["antorchas"]
	await _in("antorchas", Vector2(0, 60))
	main.player.global_position = ap.braziers[0].global_position + Vector2(-20, 14)
	await _wait(0.3)
	ap.torches[0].set_lit(true)
	main.player.try_attack()
	await _wait(0.15)
	await _shot("06_antorchas_espada")
	var bp: RoomPuzzle = df.puzzles["antorchas2"]
	await _in("antorchas2", Vector2(0, 80))
	bp.torches[2].set_lit(true)
	await _wait(0.4)
	await _shot("07_antorchas_orden")
	# Luz: sin resolver y resuelta, con el puente.
	var lz: RoomPuzzle = df.puzzles["luz"]
	await _in("luz", Vector2(-180, 0))
	await _shot("08_luz")
	var o: Vector2i = (lz.room["rect"] as Rect2i).position
	(lz.light.crystals[o + Vector2i(8, 5)] as LightPuzzle.Crystal).turn()
	(lz.light.crystals[o + Vector2i(8, 9)] as LightPuzzle.Crystal).turn()
	await _wait(1.0)
	await _shot("08_luz_resuelta")
	# Barril: mecha, explosión y pared rota.
	var br: RoomPuzzle = df.puzzles["barril"]
	await _in("barril", Vector2(-160, 110))
	var bomb: ExplosiveBarrel = _block(br, Vector2i(8, 10)) as ExplosiveBarrel
	bomb.sword_hit(main.player, Vector2.DOWN, false)
	await _wait(1.2)
	await _shot("09_barril_mecha")
	await _wait(0.95)
	await _shot("09_barril_explota")
	await _wait(1.5)
	await _shot("09_barril_pared_rota")
	# Muro falso: dos golpes (rajaduras y polvo) y roto.
	var wall: Door = df.doors["4,4,N"]
	await _in("muro", Vector2(0, 40))
	wall.sword_hit(main.player, Vector2.DOWN, false)
	await _wait(0.4)
	wall.sword_hit(main.player, Vector2.DOWN, false)
	await _wait(0.12)
	await _shot("10_muro_golpes")
	await _wait(0.4)
	wall.sword_hit(main.player, Vector2.DOWN, false)
	await _wait(1.0)
	await _shot("10_muro_roto")
	main.map.open()
	await _wait(0.3)
	await _shot("11_mapa")
	main.map.close()
	quit()


func _tile(p: RoomPuzzle, local: Vector2i) -> Vector2:
	return Vector2(((p.room["rect"] as Rect2i).position + local) * 32) + Vector2(16, 18)


func _block(p: RoomPuzzle, local: Vector2i) -> PushBlock:
	var t: Vector2i = (p.room["rect"] as Rect2i).position + local
	for b: PushBlock in p.blocks:
		if b.tile == t:
			return b
	return null


func _move(p: RoomPuzzle, from: Vector2i, to: Vector2i) -> void:
	var b: PushBlock = _block(p, from)
	b.tile = (p.room["rect"] as Rect2i).position + to
	b.position = PushBlock.foot_of(b.tile)
	b.reset_physics_interpolation()


func _kill(room_id: String) -> void:
	for e: Variant in df.enemies_in(room_id):
		(e as Enemy).apply_hit(99999, main.player.global_position, 0)


func _in(id: String, offset: Vector2) -> void:
	var r: Rect2 = df.room_rect(id)
	main.player.global_position = r.get_center() + offset
	main.player.reset_physics_interpolation()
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
