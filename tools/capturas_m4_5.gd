extends SceneTree
## Capturas del hito M4.5 (cerrar el piso 1). Modos:
## - salas <prefijo>: las 12 salas del piso 1 y la pelea con el Capitán (bloqueo, guardia abierta, aturdido y escudo
##   roto), para el pulido (antes_XX / despues_XX en docs/capturas-mazmorra/m4-5/pulido/).
## - pendientes: el escudo, la pieza del élite, el altar, el eco, la llama inclinada, la lectura del pergamino y el
##   cofre de la plaza (docs/capturas-mazmorra/m4-5/).
## - fps: FPS sin vsync en tres salas del piso 1 (entrada, babas con enemigos y élite).
## No toca la partida guardada. Uso: godot --path . --windowed --script res://tools/capturas_m4_5.gd -- <modo> [prefijo]

const ROOMS: Array = [
	["entrada", Vector2(-120, -40), "01_entrada"],
	["babas", Vector2(-300, -40), "02_babas"],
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
var df: DungeonFloor
var out: String = "docs/capturas-mazmorra/m4-5"


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var mode: String = args[0] if args.size() > 0 else "pendientes"
	Main.ask_for_hero = false
	main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _wait(0.5)
	Progress.new_game()
	Progress.hero = {"cuerpo": "chico", "nombre": "Agus"}
	Progress.banked = 300
	main.call("_new_incursion", 1)
	await _wait(1.0)
	df = main.room as DungeonFloor
	match mode:
		"salas":
			await _rooms(args[1] if args.size() > 1 else "antes")
		"fps":
			await _fps()
		_:
			await _pending()
	quit()


func _rooms(prefix: String) -> void:
	var dir: String = out + "/pulido"
	for s: Array in ROOMS:
		_place(df.room_rect(s[0]).get_center() + (s[1] as Vector2))
		await _wait(0.9)
		await _shot(dir, "%s_%s" % [prefix, s[2]])
	var cap: CaptainSkeleton = _captain()
	if cap == null:
		return
	# De frente con la guardia arriba, justo después de un bloqueo.
	_place(cap.global_position + Vector2(0, 46))
	cap.set("_aim", Vector2.DOWN)
	await _wait(0.6)
	cap.apply_hit(30, main.player.global_position, 0)
	await _wait(0.12)
	await _shot(dir, "%s_13_capitan_bloquea" % prefix)
	cap.attack = SkeletonBoss.Attack.SWEEP
	cap.call("_act", null)
	await _wait(0.25)
	await _shot(dir, "%s_14_capitan_guardia_abierta" % prefix)
	cap.stunned = 2.0
	await _wait(0.4)
	await _shot(dir, "%s_15_capitan_aturdido" % prefix)
	cap.stunned = 0.0
	cap.guard_open = 0.0
	while cap.has_shield():
		cap.state = SkeletonBoss.State.RECOVER
		cap.apply_hit(10, main.player.global_position, 0)
	await _wait(0.15)
	await _shot(dir, "%s_16_capitan_escudo_roto" % prefix)


func _pending() -> void:
	# Llama inclinada (sala de los murciélagos, muro falso al oeste).
	_place(df.room_rect("murcielagos").get_center() + Vector2(-120, 60))
	await _wait(0.9)
	await _shot(out, "01_llama_inclinada")
	# El escudo del Capitán: en guardia, bloqueando, abierto y roto.
	var cap: CaptainSkeleton = _captain()
	_place(cap.global_position + Vector2(0, 50))
	cap.set("_aim", Vector2.DOWN)
	await _wait(0.8)
	await _shot(out, "02_escudo_guardia")
	cap.apply_hit(30, main.player.global_position, 0)
	await _wait(0.1)
	await _shot(out, "03_escudo_bloquea")
	cap.attack = SkeletonBoss.Attack.SWEEP
	cap.call("_act", null)
	await _wait(0.3)
	await _shot(out, "04_escudo_guardia_abierta")
	cap.stunned = 2.0
	await _wait(0.4)
	await _shot(out, "05_escudo_aturdido")
	cap.stunned = 0.0
	cap.guard_open = 0.0
	while cap.has_shield():
		cap.state = SkeletonBoss.State.RECOVER
		cap.apply_hit(10, main.player.global_position, 0)
	await _wait(0.12)
	await _shot(out, "06_escudo_roto")
	# Pieza del élite.
	for e: Variant in df.enemies_in("elite"):
		(e as Enemy).apply_hit(99999, main.player.global_position, 0)
	await _wait(1.5)
	for e: Variant in df.enemies_in("elite"):
		(e as Enemy).apply_hit(99999, main.player.global_position, 0)
	await _wait(1.2)
	var chest: Chest = df.chests.get("elite:0")
	if chest:
		_place(chest.global_position + Vector2(0, 40))
		await _wait(0.6)
		chest.opened.emit()
		await _wait(0.5)
		await _shot(out, "07_coraza_del_capitan")
	main.inventory.open()
	await _wait(0.3)
	main.inventory.tap(main.inventory.cells().find_custom(func(c: Dictionary) -> bool: return c["tipo"] == "objeto" and Progress.items[int(c["indice"])]["id"] == "coraza_capitan"))
	await _wait(0.3)
	await _shot(out, "08_coraza_en_la_bolsa")
	main.inventory.close()
	# Altar.
	var altar: Altar = df.get_node("Altar_descanso")
	_place(altar.global_position + Vector2(30, 46))
	await _wait(0.9)
	await _shot(out, "09_altar")
	altar.used.emit(altar)
	await _wait(0.3)
	await _shot(out, "10_altar_elegir")
	main.blessing.pick(0)
	await _wait(0.5)
	await _shot(out, "11_bendicion_en_el_hud")
	# Eco.
	df.eco.still_needed = 0.5
	_place(df.room_rect("eco").get_center() + Vector2(10, 40))
	await _wait(2.0)
	await _shot(out, "12_eco_caja_de_musica")
	# Leer el pergamino.
	Progress.scrolls = 1
	_place(df.room_rect("entrada").get_center() + Vector2(-40, 30))
	await _wait(0.8)
	main.use_scroll()
	await _wait(0.7)
	await _shot(out, "13_leer_pergamino")
	await _wait(2.4)
	# Cofre de la plaza.
	var v: Village = main.room as Village
	Progress.hour = 11.0
	_place(v.plaza_spawn() + Vector2(-54, 0))
	await _wait(0.9)
	await _shot(out, "14_cofre_de_la_plaza")


func _fps() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	for id: String in ["entrada", "babas", "elite"]:
		_place(df.room_rect(id).get_center() + Vector2(0, 40))
		await _wait(0.8)
		var times: Array[float] = []
		var end: int = Time.get_ticks_usec() + 4000000
		var last: int = Time.get_ticks_usec()
		while Time.get_ticks_usec() < end:
			await process_frame
			var now: int = Time.get_ticks_usec()
			times.append((now - last) / 1000.0)
			last = now
		times.sort()
		var avg: float = 0.0
		for t: float in times:
			avg += t
		avg /= times.size()
		print("FPS %-9s %6.0f fps   p95 %5.2f ms" % [id, 1000.0 / avg, times[int(times.size() * 0.95)]])


func _captain() -> CaptainSkeleton:
	for e: Variant in df.enemies_in("elite"):
		if e is CaptainSkeleton:
			return e
	return null


func _place(at: Vector2) -> void:
	main.player.global_position = at
	main.player.reset_physics_interpolation()
	main.camera.snap()


func _shot(dir: String, name_: String) -> void:
	await process_frame
	var img: Image = root.get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + dir))
	img.save_png("res://%s/%s.png" % [dir, name_])
	print("captura: ", name_)


func _wait(seconds: float) -> void:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
