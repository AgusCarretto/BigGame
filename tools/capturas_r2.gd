extends SceneTree
## Capturas del hito R2 (rearmado antes del M5), en docs/capturas-r2/<sub-hito>/. Uso (abre ventana; no toca la
## partida guardada):
##   godot --path . --windowed --script res://tools/capturas_r2.gd -- <sub-hito> [prefijo]
##   sub-hito: 0 (menú y opciones), 1 (primer día), 2 (pantalla y mapa), 3 (mazmorra), 4 (movimiento y recompensa),
##   5 (últimos detalles: los "!", el HUD sobre lo claro, el "+N" y el "Ahora:" después del Capitán)
##   prefijo: "antes" o "despues" (por defecto "despues").

var main: Main
var out: String = ""
var prefix: String = "despues"


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var mode: String = args[0] if args.size() > 0 else "0"
	if args.size() > 1:
		prefix = args[1]
	out = "docs/capturas-r2/" + mode
	Main.ask_for_hero = false
	main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _wait(0.6)
	Progress.hero = {"cuerpo": "chica", "nombre": "Agus"}
	main.player.refresh_look()
	match mode:
		"0":
			await _menu()
		"1":
			await _first_day()
		"2":
			await _screen_and_map()
		"4":
			await _feel()
		"3":
			await _dungeon()
		"5":
			await _details()
	quit()


func _menu() -> void:
	Progress.hour = 10.0
	var v: Village = main.room as Village
	_place(v.plaza_spawn() + Vector2(0, 40))
	await _wait(1.0)
	await _shot("aldea_hud")
	main.game_menu.open()
	await _wait(0.4)
	await _shot("menu")
	main.game_menu.open_options()
	await _wait(0.4)
	await _shot("opciones")
	main.game_menu.close()
	var s: Node = root.get_node("Settings")
	s.set("show_fps", true)
	await _wait(1.2)
	await _shot("fps")
	s.set("show_fps", false)


## R2.1: el primer día guiado, de la salida de casa a las puertas abiertas.
func _first_day() -> void:
	Progress.hour = 9.0
	Story.begin()
	main.go_to("aldea")
	await _wait(1.2)
	await _shot("01_salida_simon")
	var front: Vector2 = main.story._statue_front()
	_place(front + Vector2(0, 260))
	await _wait(1.5)
	await _shot("02_plaza")
	_place(front + Vector2(0, 190))
	await _wait(1.4)
	await _shot("03_murcielago")
	var bat: Enemy = main.story.bat
	if bat and is_instance_valid(bat):
		bat.apply_hit(999, main.player.global_position, 0)
	await _wait(2.5)
	await _shot("04_elias_llega")
	main.talk("anciano")
	await _wait(0.5)
	await _shot("05_leyenda")
	for i: int in 6:
		main.dialog.press(0)
	await _wait(0.3)
	await _shot("06_promesa")
	main.dialog.press(0)
	while main.dialog.is_open():
		main.dialog.press(0)
		await _wait(0.1)
	var mouth: Vector2 = main.story._mouth_front()
	_place(mouth + Vector2(0, 330))
	await _wait(1.5)
	await _shot("07_camino_norte")
	_place(mouth + Vector2(0, 150))
	await _wait(1.0)
	await _shot("08_boca")
	Progress.hour = 21.0
	await _wait(1.0)
	await _shot("08b_boca_noche")
	Progress.hour = 9.0
	var simon: Villager = (main.room as Village).townsfolk.person("simon")
	if simon:
		simon.global_position = mouth + Vector2(-34, 4)
	_place(mouth + Vector2(0, 40))
	await _wait(0.8)
	await _shot("09_brujula")
	while main.dialog.is_open():
		main.dialog.press(0)
		await _wait(0.1)
	_place(main.story._statue_front() + Vector2(60, 80))
	await _wait(1.0)
	await _shot("10_aguja_hud")
	main.call("_on_entrance")
	await _wait(1.5)
	main.call("_walk_home")
	await _wait(3.5)
	await _shot("11_volviste")
	while main.dialog.is_open():
		main.dialog.press(0)
		await _wait(0.1)
	main.talk("anciano")
	while main.dialog.is_open():
		main.dialog.press(0)
		await _wait(0.1)
	await _wait(1.0)
	_place(main.story._statue_front() + Vector2(0, 120))
	await _wait(1.0)
	await _shot("12_libre_marcas")
	main.inventory.open()
	main.inventory.show_tab("diario")
	await _wait(0.4)
	await _shot("13_diario")
	main.inventory.close()


## R2.2: el HUD sobre la estatua, el cartel de llegada, el golpe recibido, los murciélagos, llaves, puertas y mapa.
func _screen_and_map() -> void:
	Progress.hour = 10.0
	var v: Village = main.room as Village
	var statue: Node2D = v.find_child("LookStatue", true, false)
	_place(statue.global_position + Vector2(250, 150))
	await _wait(1.5)
	await _shot("01_estatua_bajo_hud")
	main.go_to("aldea")
	await _wait(0.5)
	await _shot("02_cartel_de_llegada")
	main.go_to("zona1_piso1")
	await _wait(1.0)
	var df: DungeonFloor = main.room as DungeonFloor
	await _room(df, "murcielagos", Vector2(0, 40))
	await _shot("03_murcielagos_dormidos")
	for e: Variant in df.enemies_in("murcielagos"):
		(e as Enemy).state = 1
	await _wait(1.2)
	await _shot("04_murcielagos_volando")
	await _room(df, "encrucijada", Vector2(-90, 30))
	await _shot("05_encrucijada_puerta_con_llave")
	main.player.take_hit(10, main.player.global_position + Vector2(20, 0))
	await _wait(0.08)
	await _shot("06_golpe_recibido")
	await _room(df, "placas", Vector2(0, 30))
	df.call("_on_solved", "placas")
	await _wait(1.2)
	await _shot("07_cofre_con_llave")
	for r: Dictionary in df.plan.rooms:
		if not str(r["id"]).begins_with("nicho") and r["id"] != "elite":
			DungeonState.visit(df.floor_id, r["id"])
	DungeonState.add_key(df.floor_id, 1)
	main.call("_refresh_hud")
	main.toast.show_text(tr("BLESSED") % "Brisa")
	await _room(df, "encrucijada", Vector2(0, 30))
	await _shot("08_hud_llaves")
	main.map.open()
	await _wait(0.5)
	await _shot("09_mapa")
	main.map.close()
	DungeonState.set_cleared(df.floor_id, "elite")
	DungeonState.visit(df.floor_id, "elite")
	DungeonState.give_big_key(df.floor_id)
	main.map.open()
	await _wait(0.3)
	await _shot("10_mapa_elite_vencido")
	main.map.close()


## R2.3: cada sala del piso 1 (identidad, piso, antorchas), la explosión y el escudo del Capitán.
const ROOMS_1: Array = [["entrada", Vector2(0, 40)], ["babas", Vector2(80, 30)], ["placas", Vector2(0, 40)],
	["palancas", Vector2(0, 50)], ["barriles", Vector2(-40, 40)], ["nicho", Vector2(0, 40)], ["antorchas", Vector2(0, 50)],
	["encrucijada", Vector2(0, 50)], ["murcielagos", Vector2(0, 50)], ["llave_grande", Vector2(0, 50)],
	["nicho_grieta", Vector2(0, 40)], ["elite", Vector2(-120, 40)], ["descanso", Vector2(0, 50)], ["eco", Vector2(0, 40)]]


func _dungeon() -> void:
	main.go_to("zona1_piso1")
	await _wait(1.0)
	var df: DungeonFloor = main.room as DungeonFloor
	var i: int = 1
	for r: Array in ROOMS_1:
		await _room(df, r[0], r[1])
		await _shot("%02d_%s" % [i, r[0]])
		i += 1
	# La explosión, en sus primeros cuadros.
	await _room(df, "barriles", Vector2(-80, 40))
	var at: Vector2 = main.player.global_position + Vector2(70, -10)
	df.explode(at)
	await process_frame
	await process_frame
	await _shot("%02d_explosion_cuadro_1" % i)
	await _wait(0.1)
	await _shot("%02d_explosion_despues" % (i + 1))


## R2.4: monedas volando al contador y el remate del Capitán (pausa, destello, huesos, cartel, oro que salta).
func _feel() -> void:
	main.go_to("zona1_piso1")
	await _wait(1.0)
	var df: DungeonFloor = main.room as DungeonFloor
	await _room(df, "babas", Vector2(0, 30))
	for k: int in 4:
		# Dinámico: así la misma captura corre en la versión de antes (que no recibía de dónde salía la moneda).
		if main._on_coin.get_argument_count() >= 2:
			main.callv("_on_coin", [3, main.player.global_position + Vector2(60 + k * 14, 40 - k * 10)])
		else:
			main.callv("_on_coin", [3])
	await _wait(0.2)
	await _shot("01_monedas_volando")
	await _wait(0.9)
	await _shot("02_monedas_contadas")
	await _room(df, "elite", Vector2(-60, 40))
	var cap: CaptainSkeleton = null
	for e: Node in main.get_tree().get_nodes_in_group(&"enemies"):
		if e is CaptainSkeleton:
			cap = e
	if cap == null:
		cap = main._spawn("W", main.player.global_position + Vector2(70, 0)) as CaptainSkeleton
	cap.global_position = main.player.global_position + Vector2(70, 0)
	await _wait(0.2)
	cap.get_health().set_hp(1)
	# Por la espalda: de frente lo frena el escudo.
	cap.apply_hit(50, cap.global_position * 2.0 - main.player.global_position, 0.0)
	await process_frame
	await process_frame
	await _shot("03_remate_destello")
	await _wait(0.35)
	await _shot("04_remate_huesos")
	await _wait(1.2)
	await _shot("05_remate_cartel")
	await _wait(3.0)
	await _shot("06_remate_despues")


func _details() -> void:
	# 1. El "!" de la historia (Elías frente a la estatua, como en el recorrido 14 y 40).
	Progress.hour = 12.0
	Progress.story = {"etapa": "leyenda"}
	main.go_to("aldea")
	await _wait(1.5)
	var front: Vector2 = main.story._statue_front()
	_place(front + Vector2(40, 70))
	await _wait(1.2)
	await _shot("01_marca_historia")
	# 2. El "!" secundario (juego abierto): un vecino con misión, y el diario.
	Progress.story = {"etapa": "libre"}
	main.go_to("aldea")
	await _wait(1.5)
	var v: Village = main.room as Village
	for id: String in v.townsfolk.people:
		var who: Node2D = v.townsfolk.people[id]
		if who.get_node_or_null("QuestMark") != null:
			_place(who.global_position + Vector2(-50, 30))
			break
	await _wait(1.2)
	await _shot("02_marca_secundaria")
	for id: String in ["gallinas", "tiza"]:
		Quests.start(id)
	main.inventory.open()
	main.inventory.show_tab("diario")
	await _wait(0.5)
	await _shot("03_diario")
	main.inventory.close()
	# 3. El HUD sobre lo más claro de la aldea (la plaza al mediodía), con el jugador debajo.
	Progress.story = {"etapa": "contale"}
	main.go_to("aldea")
	await _wait(1.2)
	v = main.room as Village
	var statue: Node2D = v.find_child("LookStatue", true, false)
	_place(statue.global_position + Vector2(220, 120))
	await _wait(0.4)
	var xf: Transform2D = main.get_viewport().get_canvas_transform()
	_place(xf.affine_inverse() * (main.hud.screen_rect().get_center() + Vector2(0, 40)))
	await _wait(1.2)
	await _shot("04_hud_sobre_lo_claro")
	# 4. El "+N" explicado la primera vez.
	Progress.story = {"etapa": "piso1"}
	Progress.deepest = maxi(1, Progress.deepest)
	main.go_to("zona1_piso1")
	await _wait(1.0)
	var df: DungeonFloor = main.room as DungeonFloor
	await _room(df, "babas", Vector2(0, 30))
	main._on_coin(3, main.player.global_position + Vector2(60, 30))
	await _wait(1.4)
	await _shot("05_oro_de_la_bajada")
	# 5. El "Ahora:" después del Capitán.
	await _room(df, "elite", Vector2(-60, 40))
	var cap: CaptainSkeleton = null
	for e: Node in main.get_tree().get_nodes_in_group(&"enemies"):
		if e is CaptainSkeleton:
			cap = e
	if cap == null:
		cap = main._spawn("W", main.player.global_position + Vector2(70, 0)) as CaptainSkeleton
	cap.global_position = main.player.global_position + Vector2(70, 0)
	await _wait(0.2)
	cap.get_health().set_hp(1)
	cap.apply_hit(50, cap.global_position * 2.0 - main.player.global_position, 0.0)
	await _wait(float(Story.data()["capitan"]["espera"]) + 1.0)
	await _shot("06_ahora_despues_del_capitan")


func _room(df: DungeonFloor, id: String, off: Vector2) -> void:
	_place(df.room_rect(id).get_center() + off)
	await _wait(0.3)
	main.camera.snap()
	await _wait(0.6)


func _place(at: Vector2) -> void:
	main.player.global_position = at
	main.player.reset_physics_interpolation()
	main.camera.snap()


func _shot(name_: String) -> void:
	await process_frame
	await process_frame
	var img: Image = root.get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + out))
	img.save_png("res://%s/%s_%s.png" % [out, prefix, name_])
	print("captura: ", name_)


func _wait(seconds: float) -> void:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
