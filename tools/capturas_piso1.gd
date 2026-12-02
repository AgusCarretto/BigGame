extends SceneTree
## Capturas del piso 1 de la mazmorra, Las Galerías (hito M3): cada sala y el mapa entero.
## No toca la partida guardada. Uso: godot --path . --windowed --script res://tools/capturas_piso1.gd -- <carpeta>

const SHOTS: Array = [
	["entrada", Vector2(-120, -40), "01_entrada"],
	["babas", Vector2(-300, -40), "02_babas_pozo"],
	["palancas", Vector2(0, 90), "03_palancas"],
	["placas", Vector2(0, 40), "04_placas"],
	["antorchas", Vector2(0, 60), "05_antorchas"],
	["barriles", Vector2(150, 40), "06_barriles"],
	["murcielagos", Vector2(0, 60), "07_murcielagos"],
	["encrucijada", Vector2(-150, -60), "08_encrucijada"],
	["llave_grande", Vector2(60, 0), "09_llave_grande"],
	["elite", Vector2(0, 60), "10_elite"],
	["descanso", Vector2(-60, 60), "11_descanso"],
	["eco", Vector2(0, 40), "12_eco"],
]

var main: Main
var out: String
var df: DungeonFloor


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	out = args[0] if args.size() > 0 else "docs/capturas-mazmorra/m3"
	Main.ask_for_hero = false
	main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _wait(0.5)
	Progress.new_game()
	Progress.hero = {"cuerpo": "chico", "nombre": "Agus"}
	main.go_to("zona1_piso1")
	await _wait(1.0)
	df = main.room as DungeonFloor
	for s: Array in SHOTS:
		var r: Rect2 = df.room_rect(s[0])
		main.player.global_position = r.get_center() + (s[1] as Vector2)
		main.player.reset_physics_interpolation()
		await _wait(0.2)
		main.camera.snap()
		await _wait(0.6)
		await _shot(s[2])
	# El Capitán a mitad de la embestida avisada.
	for e: Variant in df.enemies_in("elite"):
		if e is CaptainSkeleton:
			main.player.global_position = (e as Node2D).global_position + Vector2(-140, 10)
			main.player.reset_physics_interpolation()
			(e as CaptainSkeleton).call("_start", SkeletonBoss.Attack.CHARGE, Vector2(-140, 10))
	await _wait(0.5)
	await _shot("10_elite_embestida")
	for r: Dictionary in df.plan.rooms:
		DungeonState.visit(df.floor_id, r["id"])
	main.map.open()
	await _wait(0.3)
	await _shot("13_mapa")
	main.map.close()
	quit()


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
