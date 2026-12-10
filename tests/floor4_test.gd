extends "res://tests/test_base.gd"
## @lento
## Mazmorra, hito M5.3: el piso 4, El Osario (docs/diseno/mazmorra-zona1.md, §12). El plano (salas, puertas y llaves
## justas, sin clones), la bajada, los candelabros y los nichos, el arquero enseñado solo, los arqueros detrás de una
## reja, los dos vitrales (1 y 2 cristales), la cripta de la bolsa grande (tres antorchas que se apagan: bombas), la
## Encapuchada (baja las rejas, llama esqueletos de los nichos, se desvanece; Simón lo comenta), el relicario de las
## antorchas en orden (llave grande), el pozo de los deseos, los Capitanes gemelos y el descanso.

const PLAN: String = "res://data/rooms/zona1/piso4.json"

var main: Main
var df: DungeonFloor


func _initialize() -> void:
	_section("el plano")
	var plan := FloorPlan.load_floor(PLAN)
	_check(plan.errors.is_empty(), "sin errores: %s" % ", ".join(plan.errors))
	_check_eq(plan.rooms.size(), 15, "trece salas, el pozo de los deseos y un nicho")
	_check_eq(plan.doors.size(), 14, "catorce puertas")
	var keys: int = 0
	var big: int = 0
	var bag: Array = []
	var fights: int = 0
	for r: Dictionary in plan.rooms:
		for c: Dictionary in r["cfg"].get("cofres", []):
			keys += 1 if c["contenido"] == "llave" else 0
			big += 1 if c["contenido"] == "llave_grande" else 0
			if c["contenido"] == "bolsa_grande":
				bag.append(r)
		_check(str(r["cfg"].get("identidad", "")) != "", "la sala %s tiene identidad" % r["id"])
		var tags: Array = r.get("etiquetas", [])
		fights += 1 if tags.has("combate") and not tags.has("elite") else 0
	var by_type := func(t: String) -> int: return plan.doors.filter(func(d: Dictionary) -> bool: return d["tipo"] == t).size()
	_check_eq(keys, 2, "dos llaves chicas")
	_check_eq(by_type.call("cerrojo"), 2, "para dos cerrojos")
	_check_eq(big, 1, "una llave grande")
	_check_eq(by_type.call("grande"), 1, "y una puerta grande")
	_check(fights >= 6, "seis salas de combate o más (%d): más pelea que puzzle" % fights)
	_check_eq(bag.size(), 1, "un cofre único con la bolsa grande")
	_check(bag[0]["id"] == "bolsa" and str(bag[0]["cfg"]["cofres"][0]["aparece"]) == "resuelta" and float(bag[0]["cfg"]["puzzle"].get("apagan", 0)) > 0.0, "detrás de un puzzle de antorchas que se apagan")
	var plantillas: Dictionary = {}
	var semillas: Dictionary = {}
	for r: Dictionary in plan.rooms:
		plantillas[r["plantilla"]] = true
		semillas[int(r["variante"].get("semilla", 0))] = true
	_check_eq(plantillas.size(), plan.rooms.size(), "ninguna sala repite plantilla (sin clones)")
	_check_eq(semillas.size(), plan.rooms.size(), "cada sala con su semilla de desgaste")
	_check_eq(plan.room("elite")["tam"], Vector2i(2, 2), "el élite en una sala grande")
	_check_eq(plan.room("pasillo")["tam"], Vector2i(2, 1), "el pasillo de las tumbas es largo")

	_section("bajar al osario")
	main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _frames(3)
	Progress.new_game()
	Progress.hero = {"cuerpo": "chica", "nombre": "Alma"}
	main.go_to("aldea")
	await _real(0.5)
	_check_eq(main.floor_place(4), "zona1_piso4", "el piso 4 es el osario")
	main.call("_new_incursion", 4)
	await _real(0.6)
	_check_eq(main.room_id, "zona1_piso4", "se baja al osario")
	df = main.room as DungeonFloor
	_check(df != null and df.current == "entrada", "y arranca en la entrada")
	_check(main.exits.any(func(x: RoomExit) -> bool: return x.kind == RoomExit.Kind.STAIRS_UP and df.room_rect("entrada").has_point(x.global_position)), "con la escalera de subida")
	_check(main.exits.any(func(x: RoomExit) -> bool: return x.kind != RoomExit.Kind.STAIRS_UP and df.room_rect("descanso").has_point(x.global_position)), "y la de bajada en el descanso")
	_check(df.get_node_or_null("Altar_descanso") != null and df.get_node_or_null("Fountain_descanso") != null, "altar y fuente en el descanso")
	Progress.unlock_bombs()
	main.call("_sync_bombs")

	_section("candelabros, nichos y velas")
	_check(str(df.recipe["antorcha"]["recorte"]) == "candelabro", "candelabros de tres velas en la pared")
	var amb := Room.ambient_color(df.recipe)
	_check(amb.get_luminance() >= 0.6, "el ambiente no baja del 60%% (%.2f)" % amb.get_luminance())
	var niches: int = df.get_children().filter(func(n: Node) -> bool: return n.name.begins_with("Niche")).size()
	_check(niches >= 7, "los nichos encima de los lugares de oleada (%d)" % niches)
	_check(df.get_children().any(func(n: Node) -> bool: return n.name.begins_with("Window")), "los vitrales rotos")

	_section("la capilla enseña el arquero, solo")
	var sa: Array = df.enemies_in("arquero")
	_check(sa.size() == 1 and sa[0] is ArcherSkeleton, "un arquero y nada más")
	_check(df.enemy_table(df.room_rect("arquero").get_center()).is_empty(), "sin sorteo: siempre el arquero")
	_check(str(plan.room("arquero")["cfg"]["cofres"][0]["contenido"]) == "llave", "al vencerlo, la llave A")

	_section("los arqueros detrás de la reja")
	var ap: RoomPuzzle = df.puzzles["arqueros"]
	_check(ap.gates.size() == 1 and not ap.gates[0].is_open, "una reja cerrada")
	var gate_y: float = ap.gates[0].global_position.y
	var archers: Array = df.enemies_in("arqueros").filter(func(e: Variant) -> bool: return e is ArcherSkeleton)
	_check(archers.size() == 2 and archers.all(func(e: Node2D) -> bool: return e.global_position.y < gate_y), "dos arqueros, del otro lado")
	_check(ap.levers.size() == 1, "una palanca de este lado")
	ap.levers[0].sword_hit(main.player, Vector2.UP, false)
	await _frames(3)
	_check(ap.gates[0].is_open, "la palanca abre la reja")

	_section("los vitrales: caminos de luz")
	for pair: Array in [["luz1", 1, "azul"], ["luz2", 2, "verde"]]:
		var lp: RoomPuzzle = df.puzzles[pair[0]]
		_check_eq(lp.light.crystals.size(), pair[1], "%s: %d cristal(es)" % [pair[0], pair[1]])
		_check(not lp.is_solved(), "%s: sin resolver" % pair[0])
		for c: Variant in lp.light.crystals.values():
			(c as LightPuzzle.Crystal).sword_hit(main.player, Vector2.UP, false)
		await _frames(3)
		_check(lp.is_solved(), "%s: girando los cristales llega al ojo" % pair[0])
		_check(_gem_door(plan, str(pair[2])).is_open, "%s: y se abre la reja %s" % [pair[0], pair[2]])

	_section("la cripta de la bolsa: bombas")
	var bp: RoomPuzzle = df.puzzles["bolsa"]
	_check_eq(bp.torches.size(), 3, "tres antorchas")
	for t: FirePiece in bp.torches:
		_check(bp.pits and bp.pits.has(t.tile + Vector2i(0, 1)) and bp.pits.has(t.tile + Vector2i(-1, 0)), "la antorcha %s está en una isla" % t.tile)
	var origin: Vector2 = df.room_rect("bolsa").position
	df.explode(origin + Vector2(6.5, 6.0) * 32.0, "bomba")
	await _frames(3)
	_check_eq(bp.torches.filter(func(t: FirePiece) -> bool: return t.lit).size(), 2, "una bomba en el medio prende las dos juntas")
	_check(bp.torches.all(func(t: FirePiece) -> bool: return not t.lit or t.burn_left > 0.0), "y se van a apagar solas")
	_check(not bp.is_solved(), "falta la tercera")
	df.explode(origin + Vector2(14.5, 6.0) * 32.0, "bomba")
	await _frames(3)
	_check(bp.is_solved(), "con la segunda bomba, las tres prendidas: resuelta")
	await _real(0.3)
	_check(df.chests.has("bolsa:0"), "aparece el cofre de la bolsa grande")
	var bag0: int = Progress.bomb_bag
	df.call("_on_chest", "bolsa:0", plan.room("bolsa")["cfg"]["cofres"][0])
	await _frames(3)
	_check_eq(Progress.bomb_bag, bag0 + int(Progress.econ()["bombas"]["bolsa_grande"]), "la bolsa grande: más bombas")
	main.dialog.close()

	_section("la Encapuchada")
	var hood: HoodedFigure = df.get_node_or_null("Hooded_encapuchada")
	_check(hood != null, "está en su capilla, de espaldas")
	var green: Door = _gem_door(plan, "verde")
	_check(green.is_open, "la reja verde está abierta (el segundo vitral)")
	var p: Player = main.player
	p.get_health().set("max_hp", 9999)
	p.get_health().set_hp(9999)
	p.global_position = hood.global_position + Vector2(0, 140)
	p.reset_physics_interpolation()
	await _real(0.5)
	_check(not hood.gone(), "de lejos no hace nada")
	p.global_position = hood.global_position + Vector2(0, 60)
	p.reset_physics_interpolation()
	await _real(0.8)
	_check(not green.is_open, "al acercarte levanta la mano: baja la reja de la entrada")
	_check_eq(int(Progress.story.get("encapuchada", 0)), 1, "queda anotado para la historia")
	await _real(2.2)
	var wave: Array = df.enemies_in("encapuchada")
	_check_eq(wave.size(), 3, "salen tres esqueletos de los nichos")
	_check(not is_instance_valid(hood) or hood.gone(), "y ella se desvanece")
	for k: int in 2:
		for e: Variant in df.enemies_in("encapuchada"):
			(e as Enemy).apply_hit(99999, (e as Node2D).global_position + Vector2(0, -30), 0.0)
		await _real(2.4)
	_check(df.enemies_in("encapuchada").is_empty() and DungeonState.is_cleared(df.floor_id, "encapuchada"), "dos oleadas y la sala queda limpia")
	_check(green.is_open, "la reja vuelve a subir")

	_section("el relicario: antorchas en orden")
	var op: RoomPuzzle = df.puzzles["orden"]
	_check_eq(op.torches.size(), 4, "cuatro antorchas")
	_check(op.host.get_children().any(func(n: Node) -> bool: return n is RoomPuzzle.Mural), "con el mural del orden")
	_check(str(plan.room("orden")["cfg"]["cofres"][0]["contenido"]) == "llave_grande", "da la llave grande")
	var grande: Dictionary = plan.doors.filter(func(d: Dictionary) -> bool: return d["tipo"] == "grande")[0]
	_check([grande["a"], grande["b"]].has("orden") and [grande["a"], grande["b"]].has("elite"), "la puerta grande está en el relicario")

	_section("el pozo de los deseos")
	var well: Array = df.get_children().filter(func(n: Node) -> bool: return n is WishingWell)
	_check(well.size() == 1 and df.room_rect("pozo").has_point((well[0] as Node2D).global_position), "en su capilla escondida")
	var fake: Array = plan.doors.filter(func(d: Dictionary) -> bool: return d["tipo"] == "muro_falso")
	_check(fake.size() == 1 and [fake[0]["a"], fake[0]["b"]].has("pozo"), "detrás de un muro falso")
	var cfg: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/secretos.json"))["pozo_deseos"]
	Progress.run_gold = 50
	var banked0: int = Progress.banked
	for i: int in int(cfg["monedas"]):
		main.call("_wish", well[0])
		main.dialog.close()
	_check_eq(Progress.run_gold, 50 - int(cfg["monedas"]) * int(cfg["costo"]), "cada deseo cuesta una moneda")
	_check_eq(Progress.banked, banked0 + int(cfg["premio"]), "y al final sube la moneda vieja")
	main.call("_wish", well[0])
	main.dialog.close()
	_check_eq(Progress.banked, banked0 + int(cfg["premio"]), "una sola vez")

	_section("los Capitanes gemelos")
	var twins: Array = df.enemies_in("elite").filter(func(e: Variant) -> bool: return e is TwinCaptain)
	_check(twins.size() == 2 and (twins[0] as TwinCaptain).partner == twins[1], "dos Capitanes, en pareja")
	_check(str(plan.room("elite")["cfg"]["cofres"][0]["objeto"]) == "hoja_gemela", "con la Hoja Gemela")
	_check_eq(str(Progress.item_def("hoja_gemela").get("ranura", "")), "arma", "que es un arma")
	_check(int(Progress.item_def("hoja_gemela")["dano"]) > int(Progress.item_def("hoja_reina")["dano"]), "mejor que la Hoja de la Reina")

	_section("Simón y la Encapuchada")
	main.go_to("aldea")
	await _real(0.6)
	main.talk("simon")
	await _frames(2)
	_check_eq(int(Progress.story.get("encapuchada", 0)), 2, "al volver, Simón lo comenta (una vez)")
	main.dialog.close()
	_finish()


## La reja de puzzle de ese color.
func _gem_door(plan: FloorPlan, gem: String) -> Door:
	for d: Dictionary in plan.doors:
		if d["tipo"] == "reja_puzzle" and str((d.get("cfg", {}) as Dictionary).get("gema", "")) == gem:
			return df.doors[d["id"]]
	return null


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _real(seconds: float) -> void:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
