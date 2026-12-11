extends SceneTree
## Capturas del piso 5 de la mazmorra, La Cámara del Juramento (M5.4a): cada sala (las grandes, desde dos lados), los
## momentos que importan (el rayo cortado y libre, las bombas, los cristales con el puente de luz, el Caballero que
## bloquea, aturdido por una bomba y su remate, la nota de Simón, la firma) y el mapa. No toca la partida guardada.
## Uso: godot --path . --windowed --script res://tools/capturas_piso5.gd -- <carpeta> [prefijo]

const SHOTS: Array = [
	["entrada", Vector2(-120, -20), "01_entrada"],
	["guardia", Vector2(-60, 60), "02_guardia"],
	["rayo", Vector2(60, 40), "03_rayo"],
	["babas", Vector2(0, 60), "04_babas"],
	["palancas", Vector2(0, 80), "05_palancas"],
	["pozo", Vector2(-100, 40), "06_pozo"],
	["bombas", Vector2(0, 60), "07_bombas"],
	["gusanos", Vector2(0, 70), "08_gusanos"],
	["cristales", Vector2(-300, 60), "09_cristales_oeste"],
	["cristales", Vector2(300, 60), "09b_cristales_este"],
	["elite", Vector2(-200, 120), "10_caballero"],
	["elite", Vector2(220, -120), "10b_caballero_noreste"],
	["descanso", Vector2(-60, 60), "11_antesala"],
	["firma", Vector2(40, 60), "12_firma"],
	["jefe", Vector2(0, 200), "13_sala_del_rey"],
	["jefe", Vector2(-600, 0), "13b_sala_del_rey_oeste"],
]

var main: Main
var out: String
var prefix: String = ""
var df: DungeonFloor


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	out = args[0] if args.size() > 0 else "docs/capturas-mazmorra/m5-4"
	prefix = args[1] if args.size() > 1 else ""
	Main.ask_for_hero = false
	main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _wait(0.5)
	Progress.new_game()
	Progress.hero = {"cuerpo": "chica", "nombre": "Alma"}
	main.go_to("aldea")
	await _wait(0.5)
	main.call("_new_incursion", 5)
	await _wait(1.0)
	df = main.room as DungeonFloor
	Progress.unlock_bombs()
	main.call("_sync_bombs")
	main.player.get_health().set("max_hp", 99999)
	main.player.get_health().set_hp(99999)
	for s: Array in SHOTS:
		await _goto(s[0], s[1])
		await _shot(s[2])
	# El rayo libre: el bloque corrido.
	await _goto("rayo", Vector2(60, 40))
	var rp: RoomPuzzle = df.puzzles["rayo"]
	rp.blocks[0].call("_slide", rp.blocks[0].tile + Vector2i.RIGHT)
	await _wait(0.5)
	await _shot("03b_rayo_libre")
	# Las bombas: el paso al brasero y las islas prendidas.
	await _goto("bombas", Vector2(-40, 60))
	var o: Vector2 = df.room_rect("bombas").position
	df.explode(o + Vector2(2.5, 7.5) * 32.0, "bomba")
	df.explode(o + Vector2(12.5, 7.4) * 32.0, "bomba")
	df.explode(o + Vector2(15.5, 7.4) * 32.0, "bomba")
	await _wait(0.9)
	await _shot("07b_bombas_prendidas")
	# Los cristales resueltos: el puente de luz cruza el foso.
	# Primero se entra (entrar a una sala sin resolver la reinicia) y después se resuelve.
	await _goto("cristales", Vector2(0, 40))
	var cp: RoomPuzzle = df.puzzles["cristales"]
	for c: Variant in cp.light.crystals.values():
		(c as LightPuzzle.Crystal).sword_hit(main.player, Vector2.UP, false)
	cp.blocks[0].call("_slide", cp.blocks[0].tile + Vector2i.DOWN)
	await _wait(0.6)
	await _shot("09c_cristales_puente")
	# El Caballero: bloquea, la bomba lo aturde y el remate.
	await _goto("elite", Vector2(0, 90))
	await _wait(1.5)
	await _shot("10c_caballero_cerca")
	var ks: Array = df.enemies_in("elite").filter(func(e: Variant) -> bool: return e is OathKnight)
	if ks.size() == 1:
		var k: OathKnight = ks[0]
		k.bombed(k.global_position)
		df.explode(k.global_position + Vector2(10, 10), "bomba")
		await _wait(0.5)
		await _shot("10d_caballero_aturdido")
		k.set("shield_hp", 0)
		k.apply_hit(99999, k.global_position + Vector2(0, -30), 0.0)
		await _wait(0.4)
		await _shot("10e_remate")
		# Que termine el remate y se vaya el cartel antes de seguir (si no, queda detrás del texto de la firma).
		await _wait(6.0)
	# La nota de Simón y la firma.
	await _goto("descanso", Vector2(40, -30))
	main.call("_read_spot", "nota")
	main.dialog.press(0)
	await _wait(0.4)
	await _shot("11b_nota_de_simon")
	main.dialog.close()
	await _goto("firma", Vector2(0, 30))
	main.call("_read_spot", "firma")
	await _wait(0.4)
	await _shot("12b_la_firma")
	main.dialog.close()
	for r: Dictionary in df.plan.rooms:
		DungeonState.visit(df.floor_id, r["id"])
	main.map.open()
	await _wait(0.3)
	await _shot("14_mapa")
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
