extends "res://tests/test_base.gd"
## @lento
## Mazmorra, hito M1 (docs/diseno/mazmorra-zona1.md): el plano del piso de prueba (grilla de 20 × 12, puertas en el
## centro de cada borde, los nueve tipos), la luz cálida, la cámara que se desliza de sala en sala, cada tipo de puerta,
## las llaves del piso en el HUD, el mapa con la brújula y que lo resuelto quede guardado.

const PLAN: String = "res://data/rooms/zona1/prueba.json"


func _initialize() -> void:
	_section("el plano del piso de prueba")
	var plan := FloorPlan.load_floor(PLAN)
	_check(plan.errors.is_empty(), "sin errores (%s)" % ", ".join(plan.errors))
	_check(plan.rooms.size() == 18, "las seis salas del M1 y las doce de prueba de los puzzles (M2)")
	var types: Dictionary = {}
	for d: Dictionary in plan.doors:
		types[d["tipo"]] = true
	_check(FloorPlan.DOOR_TYPES.all(func(t: String) -> bool: return types.has(t)), "usa los nueve tipos de puerta")
	var sizes: Dictionary = {}
	var texts_ok: bool = true
	var torches_ok: bool = true
	for r: Dictionary in plan.rooms:
		var tam: Vector2i = r["tam"]
		sizes[tam] = true
		var text: PackedStringArray = r["texto"]
		texts_ok = texts_ok and text.size() == tam.y * FloorPlan.CELL.y and text[0].length() == tam.x * FloorPlan.CELL.x
		torches_ok = torches_ok and FloorPlan.letters(r, "T").size() >= 2 * tam.x * tam.y / maxi(1, tam.y)
		var def: Dictionary = r["def"]
		_check(def.has("puertas") and def.has("etiquetas") and (def.get("variantes", []) as Array).size() >= 2, "%s: puertas, etiquetas y variantes" % r["plantilla"])
	_check(texts_ok, "cada plano mide 20 × 12 por celda")
	_check(sizes.has(Vector2i(1, 1)) and (sizes.has(Vector2i(2, 1)) or sizes.has(Vector2i(1, 2))), "salas S y M")
	_check(torches_ok, "al menos dos antorchas por celda de ancho")
	var centered: bool = true
	var carved: bool = true
	for d: Dictionary in plan.doors:
		var g: Rect2i = d["gap"]
		if d["eje"] == "N":
			centered = centered and posmod(g.position.x, 20) == 9 and posmod(g.position.y + 1, 12) == 0
		else:
			centered = centered and posmod(g.position.y, 12) == 6 and posmod(g.position.x + 1, 20) == 0
		for rid: String in [d["a"], d["b"]]:
			var r: Dictionary = plan.room(rid)
			var rect: Rect2i = r["rect"]
			for y: int in range(g.position.y, g.end.y):
				for x: int in range(g.position.x, g.end.x):
					if rect.has_point(Vector2i(x, y)):
						carved = carved and (r["texto"] as PackedStringArray)[y - rect.position.y][x - rect.position.x] == "."
	_check(centered, "las puertas van en el centro del borde de cada celda")
	_check(carved, "el hueco de cada puerta está tallado en las dos salas")
	_check(FloorPlan.load_floor("res://data/rooms/zona1/no_existe.json").errors.size() > 0, "un piso que no existe da error")

	_section("luz cálida")
	var recipe: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(plan.data["receta"]))
	var amb: Color = Room.ambient_color(recipe)
	_check(amb.get_luminance() >= 0.6, "el ambiente nunca baja del 60%% de brillo (%.2f)" % amb.get_luminance())
	_check(amb.r >= amb.g and amb.g >= amb.b, "ámbar: nada de violeta ni gris azulado")
	var torch := Color(recipe["antorcha"]["luz"]["color"])
	_check(torch.r > torch.b + 0.3, "antorchas naranjas")

	_section("el piso armado y la cámara")
	var main: Main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _frames(3)
	Progress.new_game()
	Progress.hero = {"cuerpo": "chico", "nombre": "Agus"}
	main.go_to("mazmorra_prueba")
	await _real(0.6)
	var df: DungeonFloor = main.room as DungeonFloor
	_check(df != null and df.rooms.size() == plan.rooms.size(), "una sala por plantilla")
	_check(df.current == "entrada", "empieza en la entrada")
	_check(main.camera.area == df.camera_rect("entrada") and main.camera.area.encloses(df.room_rect("entrada")), "la cámara queda en la sala (con el margen de los botones, R3.11b)")
	_check(main.map.button().visible, "el botón del mapa está en el HUD")
	_check_eq(main.hud.shown_keys(), 0, "el HUD muestra las llaves del piso")
	await _goto_room(main, df, "cruce")
	_check(df.current == "cruce" and main.camera.is_sliding(), "al cruzar la puerta, la cámara se desliza")
	await _real(0.4)
	_check(not main.camera.is_sliding() and main.camera.area == df.camera_rect("cruce"), "en 0,3 s queda en la sala nueva")
	_check(df.room_rect("cruce").grow(1).has_point(main.camera.global_position), "y dentro de ella")

	_section("cerrojo sin llave")
	var lock: Door = df.doors["2,1,W"]
	lock.use_requested.emit(lock)
	_check(not lock.is_open, "sin llave chica no se abre")

	_section("reja de combate")
	var gate: Door = df.doors["1,1,W"]
	_check(gate.is_open, "la reja de combate arranca levantada")
	await _goto_room(main, df, "combate")
	await _frames(3)
	_check(not gate.is_open and gate.blocks(), "al entrar a la sala con enemigos, baja")
	_check(df.alive_in("combate") >= 3, "los enemigos de la sala")
	var others_still: bool = true
	for e: Node in main.get_tree().get_nodes_in_group(&"enemies"):
		if df.plan.room_at((e as Node2D).global_position).get("id", "") != "combate":
			others_still = others_still and e.process_mode == Node.PROCESS_MODE_DISABLED
	_check(others_still, "solo se mueven los enemigos de la sala actual")
	for e: Node in main.get_tree().get_nodes_in_group(&"enemies"):
		if df.plan.room_at((e as Node2D).global_position).get("id", "") == "combate" and e is Enemy:
			(e as Enemy).apply_hit(9999, main.player.global_position, 0)
	await _real(0.6)
	_check(gate.is_open, "al matar a todos, sube")
	_check(DungeonState.is_cleared(df.floor_id, "combate"), "la sala queda limpia (guardado)")
	_check(df.chests.has("combate:0"), "y aparece el cofre de la llave")
	(df.chests["combate:0"] as Chest).open()
	await _frames(2)
	_check_eq(DungeonState.keys(df.floor_id), 1, "una llave chica")
	_check_eq(main.hud.shown_keys(), 1, "el HUD la cuenta")

	_section("cerrojo con llave")
	_check(lock.uses().size() == 2, "el cerrojo se usa de los dos lados")
	lock.use_requested.emit(lock)
	await _frames(2)
	_check(lock.is_open and not lock.blocks(), "con la llave se abre")
	_check(DungeonState.keys(df.floor_id) == 0 and DungeonState.is_open(df.floor_id, "2,1,W"), "la llave se gasta y queda abierto")

	_section("palanca y reja de puzzle")
	var puzzle: Door = df.doors["2,1,N"]
	_check(not puzzle.is_open and puzzle.gem_color() == Door.GEMS["azul"], "reja con la gema azul")
	var plever: DungeonBits.Lever = (df.puzzles["palanca"] as RoomPuzzle).levers[0]
	_check(plever.color_id == "azul" and plever.mode == "fija", "la palanca del mismo color")
	plever.pull()
	await _frames(2)
	_check(puzzle.is_open and DungeonState.is_open(df.floor_id, "2,1,N"), "la palanca la abre (guardado)")

	_section("llave grande y puerta grande")
	var big: Door = df.doors["1,1,N"]
	big.use_requested.emit(big)
	_check(not big.is_open, "sin la llave grande no se abre")
	(df.chests["tesoro:0"] as Chest).open()
	await _frames(2)
	_check(DungeonState.has_big_key(df.floor_id), "la llave grande del cofre que brilla")
	big.use_requested.emit(big)
	await _frames(2)
	_check(big.is_open, "abre la puerta grande")

	_section("de un solo lado")
	var oneway: Door = df.doors["2,0,W"]
	_check_eq(oneway.uses().size(), 1, "se usa de un solo lado")
	_check(oneway.uses()[0].global_position.x < oneway.global_position.x + 32.0, "del lado del élite")
	oneway.use_requested.emit(oneway)
	await _frames(2)
	_check(oneway.is_open and DungeonState.is_open(df.floor_id, "2,0,W"), "el atajo queda abierto")

	_section("brújula y disparador de prueba")
	var chimes: Array[String] = []
	df.compass_chime.connect(func(id: String) -> void: chimes.append(id))
	await _goto_room(main, df, "cruce")
	await _goto_room(main, df, "entrada")
	_check(not chimes.has("entrada") and not chimes.has("cruce"), "R3.8b: la brújula no delata las paredes secretas")
	for id: String in ["1,2,W", "2,2,W"]:
		_check(not df.doors[id].is_open, "%s cerrada" % df.doors[id].tipo)
	_check_eq(df.debug_open_room(), 2, "el disparador abre la pared agrietada y el pozo")
	_check(df.doors["1,2,W"].is_open and df.doors["2,2,W"].is_open, "abiertas")
	_check(not df.has_secret("entrada"), "sin secreto, ya no tintinea")
	await _goto_room(main, df, "combate")
	df.debug_open_room()
	_check(df.doors["0,1,N"].is_open, "y el muro falso")

	_section("mapa")
	var info: Dictionary = df.map_info()
	var visited: int = (info["salas"] as Array).filter(func(r: Dictionary) -> bool: return r["visitada"]).size()
	_check_eq(visited, 3, "las salas visitadas (entrada, cruce y combate)")
	_check((info["brujula"] as Array).any(func(m: Dictionary) -> bool: return m["tipo"] == "elite"), "la brújula marca el élite")
	_check((info["brujula"] as Array).any(func(m: Dictionary) -> bool: return m["tipo"] == "cofre"), "y los cofres sin abrir")
	_check_eq((info["cofres"] as Array).size(), 2, "los cofres abiertos")
	main.map.open()
	await _frames(2)
	_check(main.map.is_open() and main.get_tree().paused, "el mapa se abre y pausa")
	main.map.close()
	_check(not main.get_tree().paused, "y se cierra")

	_section("lo resuelto queda resuelto")
	var saved: Dictionary = Progress.to_dict()
	Progress.new_game()
	Progress.from_dict(saved)
	main.go_to("mazmorra_prueba")
	await _real(0.6)
	df = main.room as DungeonFloor
	var all_open: bool = true
	for id: String in ["2,1,W", "2,1,N", "1,1,N", "2,0,W", "1,2,W", "2,2,W", "0,1,N"]:
		all_open = all_open and df.doors[id].is_open
	_check(all_open, "puertas, cerrojos y atajos siguen abiertos")
	_check((df.chests["combate:0"] as Chest).is_open, "los cofres siguen abiertos")
	await _goto_room(main, df, "cruce")
	await _goto_room(main, df, "combate")
	await _frames(3)
	_check(df.alive_in("combate") >= 3 and df.doors["1,1,W"].is_open, "los enemigos vuelven, pero la reja ya no baja")

	_section("las llaves son de su piso")
	DungeonState.add_key("otro_piso", 2)
	_check_eq(DungeonState.keys(df.floor_id), 0, "las de otro piso no cuentan acá")
	main.go_to("aldea")
	await _real(0.6)
	_check_eq(main.hud.shown_keys(), -1, "fuera de la mazmorra no se ven")
	_check(not main.map.button().visible, "ni el botón del mapa")
	main.queue_free()
	await _frames(2)
	_finish()


## Pone al jugador en el medio del piso de esa sala (fuera de los huecos) y espera unos cuadros de física.
func _goto_room(main: Main, df: DungeonFloor, id: String) -> void:
	var r: Rect2 = df.room_rect(id)
	main.player.global_position = r.position + Vector2(r.size.x / 2.0 + 48.0, r.size.y / 2.0 + 40.0)
	main.player.reset_physics_interpolation()
	for i in 3:
		await physics_frame


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _real(seconds: float) -> void:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
