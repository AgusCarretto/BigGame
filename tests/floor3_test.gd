extends "res://tests/test_base.gd"
## @lento
## Mazmorra, hito M5.2: el piso 3, Las Minas (docs/diseno/mazmorra-zona1.md, §12). El plano (salas, puertas y llaves
## justas, sin clones), la bajada desde el piso 2, la luz de los faroles y los rieles, el gusano enseñado solo, las
## bombas en la sala grande (después de dos tandas), las rocas que tapan sin enemigos, el atajo agrietado al cruce,
## las antorchas en islas que solo prende una bomba (llave grande), el pozo con el cofre fuera de alcance (gancho), la
## baba coronada, el élite y el descanso.

const PLAN: String = "res://data/rooms/zona1/piso3.json"

var main: Main
var df: DungeonFloor


func _initialize() -> void:
	_section("el plano")
	var plan := FloorPlan.load_floor(PLAN)
	_check(plan.errors.is_empty(), "sin errores: %s" % ", ".join(plan.errors))
	_check_eq(plan.rooms.size(), 15, "trece salas, la guarida de la baba coronada y un nicho")
	_check_eq(plan.doors.size(), 15, "quince puertas")
	var keys: int = 0
	var big: int = 0
	var bombs: Array = []
	for r: Dictionary in plan.rooms:
		for c: Dictionary in r["cfg"].get("cofres", []):
			keys += 1 if c["contenido"] == "llave" else 0
			big += 1 if c["contenido"] == "llave_grande" else 0
			if c["contenido"] == "bombas":
				bombs.append(r)
		_check(str(r["cfg"].get("identidad", "")) != "", "la sala %s tiene identidad" % r["id"])
	var by_type := func(t: String) -> int: return plan.doors.filter(func(d: Dictionary) -> bool: return d["tipo"] == t).size()
	_check_eq(keys, 2, "dos llaves chicas")
	_check_eq(by_type.call("cerrojo"), 2, "para dos cerrojos")
	_check_eq(big, 1, "una llave grande")
	_check_eq(by_type.call("grande"), 1, "y una puerta grande")
	_check_eq(bombs.size(), 1, "un cofre grande con las bombas")
	_check(bombs[0]["id"] == "emboscada" and (bombs[0]["cfg"]["oleadas"] as Array).size() >= 1 and str(bombs[0]["cfg"]["cofres"][0]["aparece"]) == "limpia", "detrás de la sala de combate grande (dos tandas)")
	var plantillas: Dictionary = {}
	var semillas: Dictionary = {}
	for r: Dictionary in plan.rooms:
		plantillas[r["plantilla"]] = true
		semillas[int(r["variante"].get("semilla", 0))] = true
	_check_eq(plantillas.size(), plan.rooms.size(), "ninguna sala repite plantilla (sin clones)")
	_check_eq(semillas.size(), plan.rooms.size(), "cada sala con su semilla de desgaste")
	_check_eq(plan.room("elite")["tam"], Vector2i(2, 2), "el élite en una sala L")

	_section("bajar desde el piso 2")
	main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _frames(3)
	Progress.new_game()
	Progress.hero = {"cuerpo": "chica", "nombre": "Alma"}
	main.go_to("aldea")
	await _real(0.5)
	_check_eq(main.floor_place(3), "zona1_piso3", "el piso 3 son las minas")
	main.call("_new_incursion", 3)
	await _real(0.6)
	_check_eq(main.room_id, "zona1_piso3", "se baja a las minas")
	df = main.room as DungeonFloor
	_check(df != null and df.current == "entrada", "y arranca en la entrada")
	_check(main.exits.any(func(x: RoomExit) -> bool: return x.kind == RoomExit.Kind.STAIRS_UP and df.room_rect("entrada").has_point(x.global_position)), "con la escalera de subida")
	_check(main.exits.any(func(x: RoomExit) -> bool: return x.kind != RoomExit.Kind.STAIRS_UP and df.room_rect("descanso").has_point(x.global_position)), "y la de bajada en el descanso")
	_check(df.get_node_or_null("Altar_descanso") != null and df.get_node_or_null("Fountain_descanso") != null, "altar y fuente en el descanso")
	_check_eq(Progress.floor_number, 3, "cuenta como piso 3")

	_section("faroles, rieles y puntales")
	var entrada: Room = df.rooms["entrada"]
	_check(entrada.find_children("Torch", "Sprite2D", false, false).size() >= 1, "faroles colgados en la pared")
	_check(str(df.recipe["antorcha"]["recorte"]) == "farol_pared" and str(df.recipe["columna"]["recorte"]) == "puntales", "faroles y puntales propios")
	_check(str(df.recipe["piso"]["recorte"]) == "suelo_mina", "suelo de tierra apisonada")
	var rails: Node = (df.rooms["cruce"] as Room).get_node_or_null("Rails")
	_check(rails != null and rails.get_child_count() >= 24, "las vías del cruce")
	var amb := Room.ambient_color(df.recipe)
	_check(amb.get_luminance() >= 0.6, "el ambiente no baja del 60%% (%.2f)" % amb.get_luminance())

	_section("el socavón enseña el gusano, solo")
	var sg: Array = df.enemies_in("gusano")
	_check(sg.size() == 1 and sg[0] is RockWorm, "un gusano y nada más")
	_check(df.enemy_table(df.room_rect("gusano").get_center()).is_empty(), "sin sorteo: siempre el gusano")
	_check(str(plan.room("gusano")["cfg"]["cofres"][0]["contenido"]) == "llave", "al vencerlo, la llave A")

	_section("la emboscada da las bombas")
	# El sorteo puede cambiar un gusano por un esqueleto: lo que se controla es que el plano los ponga.
	_check("\n".join(plan.room("emboscada")["texto"]).count("g") > 0, "gusanos entre los esqueletos")
	var chest_found: bool = false
	for c: Variant in df.chests.keys():
		if str(c).begins_with("emboscada"):
			chest_found = true
	_check(not chest_found, "el cofre aparece recién al limpiarla")
	_check(not Progress.has_bombs(), "antes no hay bombas")
	var got: Array = []
	df.special_found.connect(func(id: String) -> void: got.append(id))
	df.call("_on_chest", "emboscada:0", plan.room("emboscada")["cfg"]["cofres"][0])
	await _frames(3)
	_check(got == ["bombas"] and Progress.has_bombs(), "el cofre grande trae la bolsa")
	_check(main.player.bombs_enabled, "y el botón de bomba aparece")
	main.dialog.close()

	_section("las rocas: tapan, sin enemigos")
	_check(df.enemies_in("rocas").is_empty(), "la sala de las rocas no tiene enemigos (se aprende tranquilo)")
	var rp: RoomPuzzle = df.puzzles["rocas"]
	_check_eq(rp.rocks.size(), 11, "once rocas")
	var top: int = int(plan.room("rocas")["rect"].position.y)
	var south: Array = rp.rocks.filter(func(r: Rock) -> bool: return r.tile.y - top >= 9)
	var r0: Rock = south[0]
	r0.sword_hit(main.player, Vector2.DOWN, false)
	_check(not r0.broken, "la espada no la parte")
	var gap_s: Vector2 = df.room_rect("rocas").position + Vector2(10.0, 9.0) * 32.0
	df.explode(gap_s, "bomba")
	await _frames(2)
	_check(south.all(func(r: Rock) -> bool: return r.broken), "una bomba al lado rompe todas las de la salida sur")
	_check(DungeonState.is_open(df.floor_id, r0.key), "rotas para siempre")
	var east: Array = rp.rocks.filter(func(r: Rock) -> bool: return r.tile.y - top < 9)
	_check(east.size() == 6 and east.all(func(r: Rock) -> bool: return not r.broken), "las del este siguen")

	_section("el atajo: la pared agrietada de la vía muerta al cruce")
	var crack: Dictionary = {}
	for d: Dictionary in plan.doors:
		if d["tipo"] == "agrietada" and [d["a"], d["b"]].has("cruce"):
			crack = d
	_check(not crack.is_empty() and [crack["a"], crack["b"]].has("atajo"), "une la vía muerta con el cruce, al lado de la entrada")
	df.explode(FloorPlan.gap_px(crack).get_center() + Vector2(30, 0), "bomba")
	await _frames(2)
	_check((df.doors[crack["id"]] as Door).is_open, "con una bomba queda abierta")

	_section("los explosivos: antorchas que solo prende una bomba")
	var ep: RoomPuzzle = df.puzzles["explosivos"]
	_check_eq(ep.torches.size(), 2, "dos antorchas")
	for t: FirePiece in ep.torches:
		var around: int = 0
		for d: Vector2i in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 1), Vector2i(1, 1)]:
			around += 1 if ep.pits and ep.pits.has(t.tile + d) else 0
		_check_eq(around, 6, "la antorcha %s está en una isla de pozos" % t.tile)
	_check(not ep.is_solved(), "sin resolver")
	for t: FirePiece in ep.torches:
		# Desde el borde del pozo, a dos baldosas: la bomba a los pies del jugador.
		df.explode(t.global_position + Vector2(0, 52), "bomba")
	await _frames(3)
	_check(ep.torches.all(func(t: FirePiece) -> bool: return t.lit), "una bomba desde el borde las prende")
	_check(ep.is_solved(), "y la sala queda resuelta")
	await _real(0.3)
	_check(df.chests.has("explosivos:0"), "aparece el cofre de la llave grande")

	_section("el pozo: un cofre fuera de alcance (gancho)")
	var pc: Dictionary = plan.room("pozo")["cfg"]["cofres"][0]
	_check(bool(pc.get("gancho", false)), "marcado para el gancho")
	var pr: Dictionary = plan.room("pozo")
	var spot: Vector2i = FloorPlan.letters(pr, "C")[0]
	_check(not _walkable(pr, Vector2i(10, 10) + pr["rect"].position, spot), "no se llega caminando")

	_section("la baba coronada")
	var cr: Array = df.enemies_in("coronada")
	_check(cr.size() == 1 and cr[0] is CrownedSlime, "vive detrás del muro falso del pozo")
	_check(bool((plan.room("pozo")["cfg"]["pista"] as Dictionary).has("polvo")), "con polvo como pista")
	var slime: CrownedSlime = cr[0]
	var p: Player = main.player
	p.global_position = slime.global_position + Vector2(-40, 0)
	p.reset_physics_interpolation()
	var start: Vector2 = slime.global_position
	for i: int in 60:
		await physics_frame
	_check(slime.global_position.distance_to(p.global_position) > start.distance_to(p.global_position) - 1.0, "huye del jugador")
	slime.apply_hit(99, p.global_position, 0.0)
	await _frames(2)
	_check(Progress.cosmetics.has("corona_baba"), "alcanzada, suelta la corona (cosmético)")

	_section("el élite y el descanso")
	var el: Array = df.enemies_in("elite")
	_check(el.any(func(e: Variant) -> bool: return e is BigWorm), "el Gusano de Roca grande en su sala")
	_check(str(plan.room("elite")["cfg"]["cofres"][0]["objeto"]) == "cristal_mina", "con el Cristal de la Mina (R3.1)")
	_check_eq(str(Progress.item_def("coraza_cristal").get("ranura", "")), "armadura", "que es una armadura")
	_check(int(Progress.item_def("coraza_cristal")["defensa"]) > int(Progress.item_def("coraza_capitan")["defensa"]), "mejor que la del Capitán")

	_section("al volver, las rocas siguen rotas y la corona no vuelve")
	main.call("_new_incursion", 3)
	await _real(0.6)
	df = main.room as DungeonFloor
	_check((df.puzzles["rocas"] as RoomPuzzle).rocks.filter(func(r: Rock) -> bool: return r.broken).size() == south.size(), "las rocas rotas quedan rotas")
	_check(df.enemies_in("coronada").is_empty(), "la baba coronada ya no está")
	_finish()


## Búsqueda por baldosas del plano (paredes, columnas, rocas, pozos y cofres frenan; el destino no).
func _walkable(r: Dictionary, from: Vector2i, to: Vector2i) -> bool:
	var rect: Rect2i = r["rect"]
	var text: PackedStringArray = r["texto"]
	var seen: Dictionary = {from: true}
	var q: Array[Vector2i] = [from]
	while not q.is_empty():
		var c: Vector2i = q.pop_front()
		if c == to:
			return true
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n: Vector2i = c + d
			var l: Vector2i = n - rect.position
			if seen.has(n) or l.x < 0 or l.y < 0 or l.x >= rect.size.x or l.y >= rect.size.y:
				continue
			if n != to and "#TPrUC".contains(text[l.y][l.x]):
				continue
			seen[n] = true
			q.append(n)
	return false


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _real(seconds: float) -> void:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
