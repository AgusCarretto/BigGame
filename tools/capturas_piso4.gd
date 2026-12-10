extends SceneTree
## Capturas del piso 4 de la mazmorra, El Osario (M5.3): cada sala, los momentos que importan (el arquero que apunta y
## tira, los rayos de luz por los vitrales, la Encapuchada que levanta la mano, los nichos, las antorchas de la bolsa
## prendidas con bombas, los Capitanes gemelos con su marca y el remate) y el mapa. No toca la partida guardada.
## Uso: godot --path . --windowed --script res://tools/capturas_piso4.gd -- <carpeta> [prefijo]

const SHOTS: Array = [
	["entrada", Vector2(-120, -20), "01_entrada"],
	["arquero", Vector2(100, 30), "02_arquero"],
	["nave", Vector2(-60, 60), "03_nave"],
	["luz1", Vector2(40, 50), "04_primer_vitral"],
	["arqueros", Vector2(0, 80), "05_arqueros"],
	["bolsa", Vector2(-60, 60), "06_bolsa"],
	["nichos", Vector2(0, 70), "07_nichos"],
	["pasillo", Vector2(-200, 30), "08_pasillo"],
	["luz2", Vector2(-40, -40), "09_segundo_vitral"],
	["encapuchada", Vector2(0, 110), "10_encapuchada"],
	["orden", Vector2(0, 80), "11_relicario"],
	["elite", Vector2(0, 140), "12_gemelos"],
	["descanso", Vector2(-60, 60), "13_descanso"],
	["pozo", Vector2(40, 60), "14_pozo"],
	["nicho", Vector2(60, 40), "15_nicho"],
]

var main: Main
var out: String
var prefix: String = ""
var df: DungeonFloor


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	out = args[0] if args.size() > 0 else "docs/capturas-mazmorra/m5-3"
	prefix = args[1] if args.size() > 1 else ""
	Main.ask_for_hero = false
	main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _wait(0.5)
	Progress.new_game()
	Progress.hero = {"cuerpo": "chica", "nombre": "Alma"}
	main.go_to("aldea")
	await _wait(0.5)
	main.call("_new_incursion", 4)
	await _wait(1.0)
	df = main.room as DungeonFloor
	Progress.unlock_bombs()
	main.call("_sync_bombs")
	main.player.get_health().set("max_hp", 99999)
	main.player.get_health().set_hp(99999)
	for s: Array in SHOTS:
		await _goto(s[0], s[1])
		await _shot(s[2])
	# El arquero apunta y tira.
	await _goto("arquero", Vector2(60, 40))
	await _wait(1.2)
	await _shot("02b_apunta")
	await _wait(0.5)
	await _shot("02c_flecha")
	# Los vitrales resueltos.
	var p1: RoomPuzzle = df.puzzles["luz1"]
	for c: Variant in p1.light.crystals.values():
		(c as LightPuzzle.Crystal).sword_hit(main.player, Vector2.UP, false)
	await _goto("luz1", Vector2(40, 50))
	await _wait(0.5)
	await _shot("04b_vitral_resuelto")
	# La bolsa: las antorchas prendidas con bombas.
	await _goto("bolsa", Vector2(0, 60))
	df.explode(df.room_rect("bolsa").position + Vector2(6.5, 6.0) * 32.0, "bomba")
	df.explode(df.room_rect("bolsa").position + Vector2(14.5, 6.0) * 32.0, "bomba")
	await _wait(0.8)
	await _shot("06b_bolsa_prendida")
	# La Encapuchada levanta la mano.
	await _goto("encapuchada", Vector2(0, 130))
	await _shot("10b_de_espaldas")
	main.player.global_position = df.room_rect("encapuchada").get_center() + Vector2(60, -30)
	main.player.reset_physics_interpolation()
	await _wait(0.75)
	await _shot("10c_mano")
	await _wait(1.0)
	await _shot("10d_se_desvanece")
	await _wait(1.6)
	await _shot("10e_esqueletos")
	# Los gemelos: la marca del turno, la embestida y el remate.
	await _goto("elite", Vector2(0, 60))
	await _wait(2.6)
	await _shot("12b_turno")
	await _wait(1.0)
	await _shot("12c_embestida")
	var twins: Array = df.enemies_in("elite").filter(func(e: Variant) -> bool: return e is TwinCaptain)
	if twins.size() == 2:
		(twins[0] as Enemy).apply_hit(99999, (twins[0] as Node2D).global_position + Vector2(0, -30), 0.0)
		await _wait(0.6)
		await _shot("12d_cae_uno")
		(twins[1] as Enemy).set("shield_hp", 0)
		(twins[1] as Enemy).apply_hit(99999, (twins[1] as Node2D).global_position + Vector2(0, -30), 0.0)
		await _wait(0.4)
		await _shot("12e_remate")
	for r: Dictionary in df.plan.rooms:
		DungeonState.visit(df.floor_id, r["id"])
	main.map.open()
	await _wait(0.3)
	await _shot("16_mapa")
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
