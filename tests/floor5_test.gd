extends "res://tests/test_base.gd"
## @lento
## Mazmorra, hito M5.4a: el piso 5, La Cámara del Juramento (docs/diseno/mazmorra-zona1.md, §12), sin el Rey todavía.
## El plano (llaves justas, sin clones), la bajada (más oscuro y más quieto, braseros de pared y el emblema en las
## puertas), la guardia mezclada, lo único nuevo (el bloque que corta el rayo), las placas de las babas, la palanca y
## los arqueros, las bombas, los gusanos, los cuatro cristales (llave grande), el Caballero, la antesala con la nota de
## Simón, la firma y la Sala del Rey (detrás de la puerta grande; el Rey, en king_test).

const PLAN: String = "res://data/rooms/zona1/piso5.json"

var main: Main
var df: DungeonFloor
var plan: FloorPlan


func _initialize() -> void:
	_section("el plano")
	plan = FloorPlan.load_floor(PLAN)
	_check(plan.errors.is_empty(), "sin errores: %s" % ", ".join(plan.errors))
	_check_eq(plan.rooms.size(), 13, "once salas, la antesala y la Sala del Rey")
	_check_eq(plan.doors.size(), 14, "catorce puertas")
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
	var plantillas: Dictionary = {}
	var semillas: Dictionary = {}
	for r: Dictionary in plan.rooms:
		plantillas[r["plantilla"]] = true
		semillas[int(r["variante"].get("semilla", 0))] = true
	_check_eq(plantillas.size(), plan.rooms.size(), "ninguna sala repite plantilla (sin clones)")
	_check_eq(semillas.size(), plan.rooms.size(), "cada sala con su semilla de desgaste")
	_check_eq(plan.room("elite")["tam"], Vector2i(2, 2), "el élite en una sala grande")
	_check_eq(plan.room("jefe")["tam"], Vector2i(3, 2), "la Sala del Rey, 3 x 2")
	_check_eq(plan.room("cristales")["tam"], Vector2i(2, 1), "la galería de los cristales es larga")
	var grande: Dictionary = plan.doors.filter(func(d: Dictionary) -> bool: return d["tipo"] == "grande")[0]
	_check([grande["a"], grande["b"]].has("jefe") and [grande["a"], grande["b"]].has("descanso"), "la puerta grande va de la antesala al Rey")
	var boss_letters: int = 0
	for row: String in plan.room("jefe")["texto"]:
		for ch: String in ["E", "M", "B", "a", "g", "j", "J", "W", "t", "I", "w"]:
			boss_letters += row.count(ch)
	_check_eq(boss_letters, 0, "en la Sala del Rey no hay otros enemigos")
	_check_eq("".join(plan.room("jefe")["texto"]).count("k"), 1, "solo el Rey (M5.4b)")

	_section("bajar a la Cámara")
	main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _frames(3)
	Progress.new_game()
	Progress.hero = {"cuerpo": "chica", "nombre": "Alma"}
	main.go_to("aldea")
	await _real(0.5)
	main.dialog.close()
	_check_eq(main.floor_place(5), "zona1_piso5", "el piso 5 es la Cámara")
	main.call("_new_incursion", 5)
	await _real(0.6)
	_check_eq(main.room_id, "zona1_piso5", "se baja a la Cámara")
	df = main.room as DungeonFloor
	_check(df != null and df.current == "entrada", "y arranca en la entrada")
	_check(main.exits.any(func(x: RoomExit) -> bool: return x.kind == RoomExit.Kind.STAIRS_UP and df.room_rect("entrada").has_point(x.global_position)), "con la escalera de subida")
	_check(not main.exits.any(func(x: RoomExit) -> bool: return x.kind != RoomExit.Kind.STAIRS_UP), "sin bajada: la zona 2 todavía no está")
	var audio: Node = main.get_node_or_null("/root/Audio")
	_check(audio == null or str(audio.call("current_music_id")) in ["camara", ""], "su propia música, más quieta")
	Progress.unlock_bombs()
	main.call("_sync_bombs")

	_section("más oscuro, más quieto y con intención")
	var amb := Room.ambient_color(df.recipe)
	var osario: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/rooms/zona1/recetas/osario.json"))
	_check(amb.get_luminance() >= 0.6, "el ambiente no baja del 60%% (%.2f)" % amb.get_luminance())
	_check(amb.get_luminance() < Room.ambient_color(osario).get_luminance(), "pero es el piso más oscuro de la zona")
	_check(amb.r >= amb.g and amb.g >= amb.b, "dorado, nada de violeta")
	_check_eq(str(df.recipe["antorcha"]["recorte"]), "brasero_pared", "braseros de bronce en la pared")
	_check(int(df.recipe["polvo"]["cantidad"]) < int(osario["polvo"]["cantidad"]), "menos polvo en el aire")
	var emblems: int = 0
	var bad_emblem: bool = false
	for d: Dictionary in plan.doors:
		var door: Door = df.doors[d["id"]]
		var has: bool = door.get_node_or_null("Emblem") != null
		emblems += 1 if has else 0
		if has and (d["tipo"] in ["grande", "agrietada"] or d["eje"] != "N"):
			bad_emblem = true
	_check(emblems >= 5, "el emblema de los Diez en las puertas (%d)" % emblems)
	_check(not bad_emblem, "pero no en la pared agrietada (tiene que parecer pared) ni en la grande (trae el suyo)")

	_section("la guardia: una pelea con todo")
	var guard: Array = df.enemies_in("guardia")
	_check(guard.any(func(e: Variant) -> bool: return e is RockWorm) or df.enemy_table(df.room_rect("guardia").get_center()).size() > 0, "un gusano bajo las losas")
	_check(guard.size() >= 4, "cuatro enemigos")

	_section("lo nuevo: el bloque que corta el rayo")
	var rp: RoomPuzzle = df.puzzles["rayo"]
	_check(rp.light != null and rp.light.crystals.is_empty(), "un rayo sin cristales")
	_check_eq(rp.blocks.size(), 1, "y un bloque")
	_check(not rp.is_solved(), "el bloque corta el rayo: no llega al ojo")
	await _slide(rp.blocks[0], Vector2i.RIGHT)
	_check(rp.is_solved(), "corrido el bloque, la luz llega al ojo")
	_check(_gem_door("azul").is_open, "y se abre la reja azul")

	_section("las placas de las babas")
	var bp: RoomPuzzle = df.puzzles["babas"]
	_check_eq(bp.plates.size(), 2, "dos placas")
	_check(bp.plates.any(func(q: PressurePlate) -> bool: return q.slime_only), "una de baba")
	_check_eq(bp.nests.size(), 1, "con su nido")
	_check_eq(bp.blocks.size(), 1, "y un bloque para la otra")

	_section("la galería de la palanca")
	var lp: RoomPuzzle = df.puzzles["palancas"]
	_check(lp.gates.size() == 1 and not lp.gates[0].is_open, "una reja cerrada")
	var gate_y: float = lp.gates[0].global_position.y
	var archers: Array = df.enemies_in("palancas").filter(func(e: Variant) -> bool: return e is ArcherSkeleton)
	_check(archers.size() == 2 and archers.all(func(e: Node2D) -> bool: return e.global_position.y < gate_y), "dos arqueros, del otro lado")
	lp.levers[0].sword_hit(main.player, Vector2.UP, false)
	await _frames(3)
	_check(lp.gates[0].is_open, "la palanca abre la reja")
	_check_eq(str(plan.room("palancas")["cfg"]["cofres"][0]["contenido"]), "llave", "al limpiarla, la llave A")

	_section("el pozo del gancho")
	_check(bool(plan.room("pozo")["cfg"]["cofres"][0].get("gancho", false)), "un cofre del otro lado del foso")

	_section("la sala de las bombas")
	var mp: RoomPuzzle = df.puzzles["bombas"]
	_check_eq(mp.torches.size(), 3, "tres antorchas")
	_check(mp.braziers.size() == 1 and mp.rocks.size() >= 4, "un brasero encerrado por rocas")
	var islands: int = mp.torches.filter(func(t: FirePiece) -> bool: return mp.pits and mp.pits.has(t.tile + Vector2i(0, 1)) and mp.pits.has(t.tile + Vector2i(0, -1))).size()
	_check_eq(islands, 2, "dos antorchas en islas del foso")
	var origin: Vector2 = df.room_rect("bombas").position
	df.explode(origin + Vector2(2.5, 7.5) * 32.0, "bomba")
	await _frames(3)
	_check(mp.rocks.any(func(r: Rock) -> bool: return not is_instance_valid(r) or r.broken), "una bomba abre el paso al brasero")
	var sword: FirePiece = mp.torches.filter(func(t: FirePiece) -> bool: return not mp.pits.has(t.tile + Vector2i(0, 1)))[0]
	sword.sword_hit(main.player, Vector2.UP, true)
	df.explode(origin + Vector2(12.5, 7.4) * 32.0, "bomba")
	df.explode(origin + Vector2(15.5, 7.4) * 32.0, "bomba")
	await _frames(3)
	_check(mp.is_solved(), "con la espada en llamas y dos bombas, las tres prendidas")
	_check(_gem_door("amarillo").is_open, "y se abre la reja amarilla")

	_section("la galería de los cristales: llave grande")
	var cp: RoomPuzzle = df.puzzles["cristales"]
	_check_eq(cp.light.crystals.size(), 4, "cuatro cristales: el puzzle de luz más largo")
	_check_eq(cp.blocks.size(), 1, "y un bloque que corta el rayo")
	for c: Variant in cp.light.crystals.values():
		(c as LightPuzzle.Crystal).sword_hit(main.player, Vector2.UP, false)
	await _frames(3)
	_check(not cp.is_solved(), "con los cristales bien, el bloque igual corta el rayo")
	await _slide(cp.blocks[0], Vector2i.DOWN)
	_check(cp.is_solved(), "corrido el bloque, llega al ojo")
	var trench: Vector2i = Vector2i(df.room_rect("cristales").position / 32.0) + Vector2i(26, 4)
	_check(cp.light.lit_tiles.has(trench), "y el puente de luz cruza el foso")
	await _real(0.3)
	_check(df.chests.has("cristales:0"), "aparece el cofre de la llave grande")

	_section("el Caballero del Juramento")
	var knights: Array = df.enemies_in("elite").filter(func(e: Variant) -> bool: return e is OathKnight)
	_check_eq(knights.size(), 1, "el Caballero espera en su sala")
	_check_eq(str(plan.room("elite")["cfg"]["cofres"][0]["objeto"]), "placa_juramento", "con la Placa del Juramento (R3.1)")
	_check(df.enemy_table(df.room_rect("elite").get_center()).is_empty(), "el élite no se sortea")

	_section("la antesala: la nota de Simón")
	_check(df.get_node_or_null("Altar_descanso") != null and df.get_node_or_null("Fountain_descanso") != null, "altar y fuente")
	var note: ReadingSpot = df.get_node_or_null("Read_nota_descanso")
	_check(note != null, "la mochila de Simón")
	var gdoor: Door = df.doors[grande["id"]]
	_check(note != null and note.global_position.distance_to(gdoor.global_position + Vector2(32, 128)) < 140.0, "frente a la puerta grande")
	main.call("_read_spot", "nota")
	_check(main.dialog.is_open() and main.dialog.text() == tr("SIMON_NOTE_INTRO"), "entre las manzanas, un papelito")
	main.dialog.press(0)
	_check(main.dialog.text() == tr("SIMON_NOTE"), "\"Vamos que se puede. Te guardo la caña.\"")
	_check_eq(int(Progress.story.get("nota_simon", 0)), 1, "queda anotado que la leíste")
	main.dialog.close()

	_section("la firma")
	var crack: Array = plan.doors.filter(func(d: Dictionary) -> bool: return d["tipo"] == "agrietada")
	_check(crack.size() == 1 and [crack[0]["a"], crack[0]["b"]].has("firma"), "detrás de la pared agrietada de la antesala")
	_check(df.get_node_or_null("Read_firma_firma") != null, "la piedra tallada")
	main.call("_read_spot", "firma")
	_check(main.dialog.is_open() and main.dialog.text().contains("Carretto Inc."), "\"Carretto Inc.\" y una baba dibujada")
	main.dialog.close()

	_section("la puerta grande y la Sala del Rey")
	_check(not gdoor.is_open, "la puerta grande está cerrada")
	df.call("_on_door_use", gdoor)
	await _frames(2)
	_check(not gdoor.is_open, "sin la llave grande no se abre")
	DungeonState.give_big_key(df.floor_id)
	df.call("_on_door_use", gdoor)
	await _frames(2)
	_check(gdoor.is_open, "con la llave grande se abre")
	_check(df.enemies_in("jefe").any(func(e: Variant) -> bool: return e is SkeletonKing), "y adentro espera el Rey (M5.4b)")

	_section("Ahora:")
	Progress.deepest = 5
	_check_eq(Story.now_text(true), tr("NOW_FLOOR5_SHORT"), "\"Llegar al fondo de las Cuevas\"")
	_finish()


## Corre el bloque un tile (como si el jugador lo empujara) y espera a que termine de deslizarse.
func _slide(b: PushBlock, dir: Vector2i) -> void:
	b.call("_slide", b.tile + dir)
	await _real(0.4)


## La reja de puzzle de ese color.
func _gem_door(gem: String) -> Door:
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
