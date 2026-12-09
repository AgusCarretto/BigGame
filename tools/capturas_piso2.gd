extends SceneTree
## Capturas del piso 2 de la mazmorra, La Gruta de los Hongos (M5.1): cada sala, los momentos que importan (la baba
## pegada en su placa, el polvo del muro falso, el apagón, el salto grande de la Reina con su aviso, las babitas y el
## remate) y el mapa. No toca la partida guardada.
## Uso: godot --path . --windowed --script res://tools/capturas_piso2.gd -- <carpeta> [prefijo]

const SHOTS: Array = [
	["entrada", Vector2(-120, -20), "01_entrada"],
	["placa_baba", Vector2(60, 40), "02_placa_baba"],
	["murcielagos", Vector2(0, 60), "03_murcielagos"],
	["charcos", Vector2(-60, 70), "04_charcos"],
	["polvo", Vector2(0, 70), "05_polvo"],
	["bloques", Vector2(0, 100), "06_bloques"],
	["apagon", Vector2(0, 70), "07_apagon"],
	["combinado", Vector2(60, 60), "08_combinado"],
	["elite", Vector2(0, 140), "09_reina"],
	["descanso", Vector2(-60, 60), "10_descanso"],
	["hongal", Vector2(60, 40), "11_hongal"],
]

var main: Main
var out: String
## Prefijo de los archivos ("antes_", "despues_"), para las rondas de pulido.
var prefix: String = ""
var df: DungeonFloor


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	out = args[0] if args.size() > 0 else "docs/capturas-mazmorra/m5-1"
	prefix = args[1] if args.size() > 1 else ""
	Main.ask_for_hero = false
	main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _wait(0.5)
	Progress.new_game()
	Progress.hero = {"cuerpo": "chica", "nombre": "Alma"}
	main.go_to("aldea")
	await _wait(0.5)
	main.call("_new_incursion", 2)
	await _wait(1.0)
	df = main.room as DungeonFloor
	for s: Array in SHOTS:
		await _goto(s[0], s[1])
		await _shot(s[2])
	# La baba pegada en su placa.
	await _goto("placa_baba", Vector2(80, 50))
	await _wait(3.4)
	var pb: RoomPuzzle = df.puzzles["placa_baba"]
	for e: Variant in df.enemies_in("placa_baba"):
		(e as Node2D).global_position = pb.plates[0].global_position + Vector2(10, 4)
	await _wait(1.2)
	await _shot("02b_baba_pegada")
	# El apagón a oscuras.
	await _goto("apagon", Vector2(0, 70))
	for i: int in 60:
		await _wait(0.1)
		if df.blackout_on():
			break
	await _wait(0.4)
	await _shot("07b_apagon_oscuro")
	# La Reina: salto grande avisado y babitas.
	await _goto("elite", Vector2(-60, 100))
	var q: QueenSlime = null
	for e: Variant in df.enemies_in("elite"):
		if e is QueenSlime:
			q = e
	if q:
		q.set("_hops", int(CombatData.enemy("reina")["salto_grande_cada"]) - 1)
		q.state = QueenSlime.State.REST
		q.call("_begin_crouch", main.player)
		await _wait(0.55)
		await _shot("09b_reina_salto_grande")
		await _wait(1.6)
		await _shot("09c_reina_onda")
		q.apply_hit(10, q.global_position + Vector2(0, 30), 170.0)
		await _wait(0.5)
		await _shot("09d_babitas")
		q.apply_hit(99999, main.player.global_position, 0.0)
		await _wait(0.5)
		await _shot("09e_remate")
		await _wait(1.5)
		await _shot("09f_corona")
	for r: Dictionary in df.plan.rooms:
		DungeonState.visit(df.floor_id, r["id"])
	main.map.open()
	await _wait(0.3)
	await _shot("12_mapa")
	main.map.close()
	quit()


func _goto(id: String, offset: Vector2) -> void:
	var r: Rect2 = df.room_rect(id)
	main.player.global_position = r.get_center() + offset
	main.player.reset_physics_interpolation()
	await _wait(0.2)
	main.camera.snap()
	await _wait(0.6)


func _shot(name_: String) -> void:
	await process_frame
	var img: Image = root.get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + out))
	img.save_png("res://%s/%s%s.png" % [out, prefix, name_])
	print("captura: ", name_)


func _wait(seconds: float) -> void:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
