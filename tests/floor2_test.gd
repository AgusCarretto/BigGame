extends "res://tests/test_base.gd"
## @lento
## Mazmorra, hito M5.1: el piso 2, La Gruta de los Hongos (docs/diseno/mazmorra-zona1.md, §12). El plano (salas,
## puertas y llaves justas), la bajada, las dos mecánicas nuevas enseñadas solas (la placa de baba con su nido y el muro
## falso con polvo), la penumbra, el apagón, el puzzle largo de bloques (8 empujones, con las reglas del juego), la
## combinación y el descanso.

const PLAN: String = "res://data/rooms/zona1/piso2.json"

var main: Main
var df: DungeonFloor


func _initialize() -> void:
	_section("el plano")
	var plan := FloorPlan.load_floor(PLAN)
	_check(plan.errors.is_empty(), "sin errores: %s" % ", ".join(plan.errors))
	_check_eq(plan.rooms.size(), 13, "diez salas, la gruta secreta y dos nichos")
	_check_eq(plan.doors.size(), 15, "quince puertas")
	var keys: int = 0
	var big: int = 0
	for r: Dictionary in plan.rooms:
		for c: Dictionary in r["cfg"].get("cofres", []):
			keys += 1 if c["contenido"] == "llave" else 0
			big += 1 if c["contenido"] == "llave_grande" else 0
		_check(str(r["cfg"].get("identidad", "")) != "", "la sala %s tiene identidad" % r["id"])
	var by_type := func(t: String) -> int: return plan.doors.filter(func(d: Dictionary) -> bool: return d["tipo"] == t).size()
	_check_eq(keys, 2, "dos llaves chicas")
	_check_eq(by_type.call("cerrojo"), 2, "para dos cerrojos")
	_check_eq(big, 1, "una llave grande")
	_check_eq(by_type.call("grande"), 1, "y una puerta grande")
	_check_eq(by_type.call("agrietada"), 2, "dos paredes agrietadas sin barril (para volver con bombas)")
	_check_eq(by_type.call("muro_falso"), 2, "dos muros falsos")
	var keyrooms: Array = []
	for r: Dictionary in plan.rooms:
		for c: Dictionary in r["cfg"].get("cofres", []):
			if c["contenido"] == "llave":
				keyrooms.append(r)
	_check(keyrooms.all(func(r: Dictionary) -> bool: return "combate" in r["etiquetas"] and str(r["cfg"]["cofres"][0].get("aparece", "")) == "limpia"), "las llaves chicas las dan salas de pelea al limpiarlas")
	var plantillas: Dictionary = {}
	for r: Dictionary in plan.rooms:
		plantillas[r["plantilla"]] = true
	_check_eq(plantillas.size(), plan.rooms.size(), "ninguna sala repite plantilla (sin clones)")
	var semillas: Dictionary = {}
	for r: Dictionary in plan.rooms:
		semillas[int(r["variante"].get("semilla", 0))] = true
	_check_eq(semillas.size(), plan.rooms.size(), "cada sala con su semilla de desgaste")

	_section("bajar desde el piso 1")
	main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _frames(3)
	Progress.new_game()
	Progress.hero = {"cuerpo": "chica", "nombre": "Alma"}
	main.go_to("aldea")
	await _real(0.5)
	main.call("_new_incursion", 2)
	await _real(0.6)
	_check_eq(main.room_id, "zona1_piso2", "el piso 2 es la gruta")
	df = main.room as DungeonFloor
	_check(df != null and df.current == "entrada", "y arranca en la entrada")
	_check(main.exits.any(func(x: RoomExit) -> bool: return x.kind == RoomExit.Kind.STAIRS_UP and df.room_rect("entrada").has_point(x.global_position)), "con la escalera de subida")
	_check(main.exits.any(func(x: RoomExit) -> bool: return x.kind != RoomExit.Kind.STAIRS_UP and df.room_rect("descanso").has_point(x.global_position)), "y la de bajada en el descanso")
	_check_eq(Progress.floor_number, 2, "cuenta como piso 2")
	_check(df.get_node_or_null("Altar_descanso") != null and df.get_node_or_null("Fountain_descanso") != null, "altar y fuente en el descanso")
	_check(Incursion.active(), "con su incursión")

	_section("la luz de la gruta")
	var entrada: Room = df.rooms["entrada"]
	_check(entrada.find_children("Torch", "Sprite2D", false, false).size() >= 1, "hongos de pared en vez de antorchas")
	_check(df.rooms.values().any(func(r: Room) -> bool: return r.find_children("Glow", "Sprite2D", false, false).size() > 0), "hongos del piso que brillan")
	_check(is_equal_approx((df.rooms["murcielagos"] as Room).light_level, 0.55), "los murciélagos, en penumbra")
	var amb := Room.ambient_color(df.recipe)
	_check(amb.get_luminance() >= 0.6, "el ambiente no baja del 60%% (%.2f)" % amb.get_luminance())

	_section("la placa de baba se enseña sola")
	var tipo_de := func(a: String, b: String) -> String:
		for d: Dictionary in df.plan.doors:
			if (d["a"] == a and d["b"] == b) or (d["a"] == b and d["b"] == a):
				return str(d["tipo"])
		return ""
	for safe: String in ["placa_baba", "polvo"]:
		_check(df.plan.doors_of(safe).all(func(d: Dictionary) -> bool: return d["tipo"] != "reja_combate"), "%s: sin rejas de pelea" % safe)
	_check_eq(df.alive_in("placa_baba"), 0, "sin enemigos al llegar")
	await _goto("placa_baba")
	var pb: RoomPuzzle = df.puzzles["placa_baba"]
	_check(pb.plates.size() == 1 and pb.plates[0].slime_only, "una placa de baba")
	_check_eq(pb.nests.size(), 1, "y un nido")
	main.player.global_position = pb.plates[0].global_position
	await _real(0.3)
	_check(not pb.plates[0].down, "el jugador no la aprieta")
	main.player.global_position = df.room_rect("placa_baba").get_center() + Vector2(0, 60)
	await _real(3.2)
	_check_eq(df.alive_in("placa_baba"), 1, "el nido larga una baba")
	var gold_before: int = Progress.run_gold
	_kill("placa_baba")
	await _real(1.5)
	_check_eq(Progress.run_gold, gold_before, "la baba del nido no da oro (no se puede juntar con el nido)")
	await _real(2.6)
	_check_eq(df.alive_in("placa_baba"), 1, "muerta la baba, el nido larga otra (el puzzle nunca se traba)")
	var slime: Slime = df.enemies_in("placa_baba")[0]
	for i: int in 60:
		if slime.grounded():
			break
		await process_frame
	slime.global_position = pb.plates[0].global_position + Vector2(12, 4)
	await _real(0.8)
	_check(slime.is_stuck(), "la baba que cae cerca se pega encima")
	_check(pb.is_solved() and df.doors[_door_id("placa_baba", "murcielagos")].is_open, "y abre la reja verde para siempre")

	_section("el muro falso con polvo (sin antorcha)")
	_check_eq(tipo_de.call("polvo", "bloques"), "muro_falso", "la salida de la sala del polvo es un muro falso")
	var dust: Array = df.find_children("DustHint_*", "CPUParticles2D", false, false)
	_check_eq(dust.size(), 2, "cae polvo en los dos muros falsos")
	for p: Node in dust:
		_check(df.room_rect("polvo").grow(8).has_point((p as Node2D).position) or df.room_rect("murcielagos").grow(8).has_point((p as Node2D).position), "el polvo cae del lado de la sala")
	_check(df.find_children("DustPile_*", "", false, false).size() == 2, "con su montoncito al pie")
	_check(df.rooms["polvo"].find_children("Torch", "Sprite2D", false, false).all(func(t: Node) -> bool: return t.name != "TorchLeaning"), "ninguna llama inclinada en la gruta")

	_section("el apagón")
	await _goto("apagon")
	var ap: Room = df.rooms["apagon"]
	var went_dark: bool = false
	for i: int in 80:
		await _real(0.1)
		if df.blackout_on():
			went_dark = true
			break
	_check(went_dark, "con pelea, los hongos se apagan")
	await _real(0.5)
	_check(ap.light_level < 0.5, "y la sala queda oscura (%.2f)" % ap.light_level)
	_kill("apagon")
	await _real(2.0)
	_kill("apagon")
	await _real(2.5)
	_check(not df.blackout_on() and ap.light_level > 0.95, "sin pelea vuelve la luz")
	_check(df.chests.has("apagon:0"), "y aparece la llave B")

	_section("los bloques: 8 empujones con las reglas del juego")
	await _goto("bloques")
	var bp: RoomPuzzle = df.puzzles["bloques"]
	_check_eq(bp.blocks.size(), 2, "dos bloques")
	_check_eq(bp.plates.size(), 2, "dos placas")
	var path: Array = [[Vector2i(6, 7), Vector2i(5, 7)], [Vector2i(5, 7), Vector2i(5, 6)], [Vector2i(5, 6), Vector2i(5, 5)], [Vector2i(5, 5), Vector2i(5, 4)],
		[Vector2i(13, 8), Vector2i(14, 8)], [Vector2i(14, 8), Vector2i(15, 8)], [Vector2i(15, 8), Vector2i(15, 7)], [Vector2i(15, 7), Vector2i(15, 6)]]
	main.player.global_position = df.room_rect("bloques").get_center() + Vector2(0, 110)
	await _frames(2)
	var ok: bool = true
	for step: Array in path:
		var b: PushBlock = _block(bp, step[0])
		var to: Vector2i = (bp.room["rect"] as Rect2i).position + step[1]
		if b == null or not bp.call("_can_move", b, to):
			ok = false
			_check(false, "se puede empujar de %s a %s" % [step[0], step[1]])
			break
		_move(bp, step[0], step[1])
		await _frames(1)
	_check(ok, "la solución de 8 empujones vale con las reglas del juego")
	await _frames(3)
	_check(bp.is_solved() and df.chests.has("bloques:0"), "resuelto, aparece la llave grande")
	bp.levers[0].pull()
	await _frames(2)
	_check(bp.is_solved(), "ya resuelto, la palanca de reinicio no lo deshace")

	_section("la combinación")
	await _goto("combinado")
	var cp: RoomPuzzle = df.puzzles["combinado"]
	_check(cp.plates.any(func(p: PressurePlate) -> bool: return p.slime_only) and cp.plates.any(func(p: PressurePlate) -> bool: return not p.slime_only), "una placa de baba y una de piedra")
	_check_eq(cp.blocks.size(), 1, "con un bloque")
	_check_eq(tipo_de.call("combinado", "elite"), "grande", "detrás, la puerta grande de la Reina")
	_check(not cp.gates[0].is_open, "la reja amarilla, cerrada")
	_move(cp, Vector2i(13, 7), Vector2i(13, 4))
	await _real(3.5)
	var babas: Array = df.enemies_in("combinado").filter(func(e: Variant) -> bool: return e is Slime)
	_check(babas.size() >= 1, "el nido larga una baba")
	if not babas.is_empty():
		for i: int in 60:
			if (babas[0] as Slime).grounded():
				break
			await process_frame
		var sp: PressurePlate = cp.plates.filter(func(p: PressurePlate) -> bool: return p.slime_only)[0]
		(babas[0] as Node2D).global_position = sp.global_position + Vector2(-10, 6)
	await _real(0.8)
	_check(cp.is_solved() and cp.gates[0].is_open, "baba en su placa y bloque en la otra: se abre la reja")

	_section("guardado: cerrar en medio")
	main.save()
	_check(DungeonState.is_open(df.floor_id, "resuelta:bloques") and DungeonState.is_open(df.floor_id, "resuelta:placa_baba"), "lo resuelto queda guardado")

	main.queue_free()
	await _frames(2)
	_finish()


func _door_id(a: String, b: String) -> String:
	for d: Dictionary in df.plan.doors:
		if (d["a"] == a and d["b"] == b) or (d["a"] == b and d["b"] == a):
			return str(d["id"])
	return ""


func _goto(id: String) -> void:
	main.player.global_position = df.room_rect(id).get_center() + Vector2(40, 60)
	main.player.reset_physics_interpolation()
	for i in 4:
		await physics_frame
	await _frames(2)


func _kill(room_id: String) -> void:
	for e: Variant in df.enemies_in(room_id):
		(e as Enemy).apply_hit(99999, main.player.global_position, 0)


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
	b.moved.emit(b)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _real(seconds: float) -> void:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
