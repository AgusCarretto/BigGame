extends SceneTree
## Capturas del piso 3 de la mazmorra, Las Minas (M5.2): cada sala, los momentos que importan (el gusano que avisa
## con grietas y sale, la bomba encendida y la explosión que rompe las rocas, las antorchas prendidas con bombas, el
## Gusano de Roca grande con su aviso, sus piedras y el remate, la baba coronada) y el mapa. No toca la partida guardada.
## Uso: godot --path . --windowed --script res://tools/capturas_piso3.gd -- <carpeta> [prefijo]

const SHOTS: Array = [
	["entrada", Vector2(-120, -20), "01_entrada"],
	["gusano", Vector2(60, 40), "02_socavon"],
	["cruce", Vector2(-60, 60), "03_cruce"],
	["vagonetas", Vector2(40, 40), "04_vagonetas"],
	["pozo", Vector2(-40, 40), "05_pozo"],
	["antorchas", Vector2(0, 60), "06_antorchas"],
	["emboscada", Vector2(0, 70), "07_emboscada"],
	["rocas", Vector2(-80, 20), "08_rocas"],
	["derrumbe", Vector2(-40, 40), "09_derrumbe"],
	["atajo", Vector2(0, 60), "10_via_muerta"],
	["explosivos", Vector2(0, 60), "11_explosivos"],
	["elite", Vector2(0, 140), "12_gusano_grande"],
	["descanso", Vector2(-60, 60), "13_descanso"],
	["coronada", Vector2(60, 40), "14_coronada"],
]

var main: Main
var out: String
## Prefijo de los archivos ("antes_", "despues_"), para las rondas de pulido.
var prefix: String = ""
var df: DungeonFloor


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	out = args[0] if args.size() > 0 else "docs/capturas-mazmorra/m5-2"
	prefix = args[1] if args.size() > 1 else ""
	Main.ask_for_hero = false
	main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _wait(0.5)
	Progress.new_game()
	Progress.hero = {"cuerpo": "chica", "nombre": "Alma"}
	main.go_to("aldea")
	await _wait(0.5)
	main.call("_new_incursion", 3)
	await _wait(1.0)
	df = main.room as DungeonFloor
	Progress.unlock_bombs()
	main.call("_sync_bombs")
	for s: Array in SHOTS:
		await _goto(s[0], s[1])
		await _shot(s[2])
	# El gusano: grietas y salida.
	await _goto("gusano", Vector2(0, 40))
	var w: RockWorm = null
	for e: Variant in df.enemies_in("gusano"):
		if e is RockWorm:
			w = e
	if w:
		w.global_position = main.player.global_position + Vector2(10, 0)
		w.set("_timer", 0.0)
		await _wait(0.5)
		await _shot("02b_grietas")
		await _wait(0.45)
		await _shot("02c_sale")
	# La bomba encendida junto a las rocas y la explosión.
	await _goto("rocas", Vector2(60, 70))
	main.player.facing = Vector2.DOWN
	main.player.call("try_bomb")
	await _wait(0.6)
	await _shot("08b_bomba")
	await _wait(1.0)
	await _shot("08c_rocas_rotas")
	# Las antorchas de los explosivos, prendidas con bombas.
	await _goto("explosivos", Vector2(-160, 10))
	df.explode(df.room_rect("explosivos").position + Vector2(5.5, 5.6) * 32.0, "bomba")
	await _wait(0.8)
	await _shot("11b_antorcha_con_bomba")
	# El Gusano de Roca grande: aviso, salida y piedras.
	await _goto("elite", Vector2(-60, 100))
	var g: BigWorm = null
	for e: Variant in df.enemies_in("elite"):
		if e is BigWorm:
			g = e
	if g:
		g.global_position = main.player.global_position + Vector2(4, 0)
		g.set("_timer", 0.0)
		await _wait(0.55)
		await _shot("12b_aviso")
		await _wait(0.6)
		await _shot("12c_sale")
		await _wait(0.6)
		await _shot("12d_piedras")
		g.apply_hit(99999, main.player.global_position, 0.0)
		await _wait(0.4)
		await _shot("12e_remate")
		await _wait(1.8)
		await _shot("12f_cristales")
	await _goto("coronada", Vector2(-40, 20))
	await _wait(0.6)
	await _shot("14b_coronada_huye")
	for r: Dictionary in df.plan.rooms:
		DungeonState.visit(df.floor_id, r["id"])
	main.map.open()
	await _wait(0.3)
	await _shot("15_mapa")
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
