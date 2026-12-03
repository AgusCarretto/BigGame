extends "res://tests/test_base.gd"
## @lento
## Mazmorra, hito M3: el piso 1 de verdad, Las Galerías (docs/diseno/mazmorra-zona1.md, §11). El plano (salas,
## puertas y llaves justas), la entrada desde la aldea, el Capitán Esqueleto, la fuente del descanso, la reja con
## cerrojo del cofre extra, la sala de la llave grande, la emboscada de las antorchas y la vuelta a pie.

const PLAN: String = "res://data/rooms/zona1/piso1.json"

var main: Main
var df: DungeonFloor


func _initialize() -> void:
	_section("el plano")
	var plan := FloorPlan.load_floor(PLAN)
	_check(plan.errors.is_empty(), "sin errores: %s" % ", ".join(plan.errors))
	_check_eq(plan.rooms.size(), 14, "doce salas y dos nichos")
	_check_eq(plan.doors.size(), 16, "dieciséis puertas")
	var keys: int = 0
	var big: int = 0
	var locks: int = 0
	for r: Dictionary in plan.rooms:
		for c: Dictionary in r["cfg"].get("cofres", []):
			keys += 1 if c["contenido"] == "llave" else 0
			big += 1 if c["contenido"] == "llave_grande" else 0
		for g: Variant in r["cfg"].get("rejas", []):
			locks += 1 if g is Dictionary and bool(g.get("cerrojo", false)) else 0
	for d: Dictionary in plan.doors:
		locks += 1 if d["tipo"] == "cerrojo" else 0
	_check_eq(keys, locks, "las llaves chicas justas para los cerrojos (con la de sobra para el cofre extra)")
	_check_eq(big, 1, "una llave grande")
	_check_eq(plan.doors.filter(func(d: Dictionary) -> bool: return d["tipo"] == "grande").size(), 1, "y una puerta grande")

	_section("bajar desde la aldea")
	main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _frames(3)
	Progress.new_game()
	Progress.hero = {"cuerpo": "chico", "nombre": "Agus"}
	main.go_to("aldea")
	await _real(0.6)
	main.call("_on_entrance")
	await _real(0.6)
	_check_eq(main.room_id, "zona1_piso1", "la entrada lleva al piso 1 nuevo")
	df = main.room as DungeonFloor
	_check(df != null and df.current == "entrada", "y arranca en la entrada")
	_check(main.exits.any(func(x: RoomExit) -> bool: return x.kind == RoomExit.Kind.STAIRS_UP and df.room_rect("entrada").has_point(x.global_position)), "con la escalera de subida")
	_check(main.exits.any(func(x: RoomExit) -> bool: return df.room_rect("descanso").has_point(x.global_position)), "y la de bajada en el descanso")
	_check_eq(Progress.floor_number, 1, "cuenta como piso 1 (oro y experiencia)")

	_section("enseñar antes de exigir (R2.3)")
	var tipo_de := func(a: String, b: String) -> String:
		for d: Dictionary in df.plan.doors:
			if (d["a"] == a and d["b"] == b) or (d["a"] == b and d["b"] == a):
				return str(d["tipo"])
		return ""
	_check_eq(tipo_de.call("entrada", "palancas"), "cerrojo", "la llave A abre el camino a las palancas")
	_check_eq(tipo_de.call("entrada", "antorchas"), "un_lado", "la puerta norte de la entrada es el atajo de vuelta")
	_check_eq(df.alive_in("barriles"), 0, "el barril explosivo se aprende solo (sin murciélagos)")
	_check_eq(df.alive_in("encrucijada"), 1, "la encrucijada, con un solo guardia")
	_check_eq(int(df.plan.room("palancas")["cfg"]["palancas"][0]["segundos"]), 12, "la palanca de tiempo da 12 s")
	for r: Dictionary in df.plan.rooms:
		_check(str(r["cfg"].get("identidad", "")) != "", "la sala %s tiene identidad" % r["id"])

	_section("las antorchas, sin emboscada (R2.3: el fuego se aprende solo)")
	await _goto("antorchas")
	var ap: RoomPuzzle = df.puzzles["antorchas"]
	var before: int = df.alive_in("antorchas")
	ap.torches[0].set_lit(true)
	ap.torches[1].set_lit(true)
	await _real(1.6)
	_check_eq(df.alive_in("antorchas"), 0, "sin enemigos al prender las antorchas (había %d)" % before)
	_kill("antorchas")
	ap.torches[2].set_lit(true)
	await _frames(2)
	_check(ap.is_solved() and df.doors["2,2,N"].is_open, "las tres abren la reja roja")

	_section("cofre extra con cerrojo")
	await _goto("encrucijada")
	_kill("encrucijada")
	var gate: InnerGate = (df.puzzles["encrucijada"] as RoomPuzzle).gates[0]
	_check(gate.locked and not gate.is_open, "la reja chica tiene cerrojo")
	gate.unlock.emit(gate)
	_check(not gate.is_open, "sin llave no se abre")
	DungeonState.add_key(df.floor_id)
	gate.unlock.emit(gate)
	_check(gate.is_open and DungeonState.keys(df.floor_id) == 0, "con la llave de sobra se abre y la llave se gasta")

	_section("la llave grande")
	await _goto("llave_grande")
	var lp: RoomPuzzle = df.puzzles["llave_grande"]
	var torch_gate: InnerGate = lp.gates[0]
	_check_eq(lp.plates.size(), 2, "R2.3: dos placas (antes tres), sin bloque pesado")
	_move(lp, Vector2i(5, 5), Vector2i(5, 8))
	main.player.global_position = _tile(lp, Vector2i(12, 8))
	await _frames(4)
	_check(torch_gate.is_open, "con el bloque en una placa y el jugador en la otra se abre la reja de la antorcha")
	main.player.global_position = _tile(lp, Vector2i(10, 6))
	await _frames(4)
	_check(torch_gate.is_open, "y queda abierta al bajarse de la placa")
	_check(not lp.is_solved(), "falta la antorcha")
	lp.levers[0].pull()
	await _frames(3)
	_check(not torch_gate.is_open and _block(lp, Vector2i(5, 5)) != null, "la palanca de reinicio vuelve todo a su lugar")
	_move(lp, Vector2i(5, 5), Vector2i(5, 8))
	main.player.global_position = _tile(lp, Vector2i(12, 8))
	await _frames(4)
	lp.torches[0].set_lit(true)
	await _real(0.6)
	_check(lp.is_solved() and df.chests.has("llave_grande:0"), "con la antorcha prendida aparece el cofre con brillo")

	_section("el Capitán Esqueleto")
	var captain: CaptainSkeleton = null
	for e: Variant in df.enemies_in("elite"):
		if e is CaptainSkeleton:
			captain = e
	_check(captain != null, "el élite está en su sala")
	await _goto("elite")
	_check(is_instance_valid(main.boss_bar), "al entrar aparece su barra")
	var hp: int = captain.get_health().hp
	captain.state = SkeletonBoss.State.RECOVER
	captain.call("_think", 0.0)
	var front: Vector2 = captain.global_position + Vector2.DOWN * 20.0
	captain.set("_aim", Vector2.DOWN)
	captain.apply_hit(40, front, 0)
	var blocked: int = hp - captain.get_health().hp
	_check(blocked == 0 and captain.last_blocked, "de frente, el escudo frena el golpe (%d)" % blocked)
	await _real(0.3)
	hp = captain.get_health().hp
	captain.apply_hit(40, captain.global_position + Vector2.UP * 20.0, 0)
	_check_eq(hp - captain.get_health().hp, 40, "de atrás le entra entero")
	await _real(0.3)
	captain.stunned = 1.0
	hp = captain.get_health().hp
	captain.apply_hit(40, front, 0)
	_check_eq(hp - captain.get_health().hp, 80, "aturdido recibe el doble")
	captain.stunned = 0.0
	var others: int = df.alive_in("elite")
	await _real(0.3)
	captain.apply_hit(captain.get_health().hp - captain.get_health().max_hp / 2 + 10, captain.global_position + Vector2.UP * 20.0, 0)
	await _real(1.2)
	_check_eq(df.alive_in("elite"), others + 2, "a media vida llama a dos esqueletos")

	_section("la fuente del descanso")
	main.player.get_health().set_hp(main.player.get_health().max_hp)
	await _goto("descanso")
	main.player.global_position = df.room_rect("descanso").position + Vector2(60, 300)
	main.player.reset_physics_interpolation()
	await _real(0.2)
	var fountain: DungeonBits.Fountain = df.get_node("Fountain_descanso")
	main.player.get_health().set_hp(10)
	main.player.global_position = fountain.global_position + Vector2(0, 40)
	main.player.reset_physics_interpolation()
	await _real(0.4)
	_check(main.player.get_health().is_full(), "al acercarse con poca vida, cura toda la vida (R2.3)")
	_check(fountain.spent, "y se gasta (una vez por entrada al piso)")

	_section("volver a pie")
	Progress.run_gold = 25
	var banked: int = Progress.banked
	main.call("_walk_home")
	await _real(0.6)
	_check_eq(main.room_id, "aldea", "la escalera de subida vuelve a la aldea")
	_check_eq(Progress.banked, banked + 25, "y se guarda el oro de la bajada")
	var mouth: Node2D = main.room.get_node("DungeonEntrance")
	_check(main.player.global_position.distance_to(mouth.global_position) < 80.0, "en la boca de la mazmorra")
	main.queue_free()
	await _frames(2)
	_finish()


# --- Ayudas ---

func _goto(id: String) -> void:
	main.player.global_position = df.room_rect(id).get_center() + Vector2(40, 60)
	main.player.reset_physics_interpolation()
	for i in 4:
		await physics_frame
	await _frames(2)


func _kill(room_id: String) -> void:
	for e: Variant in df.enemies_in(room_id):
		(e as Enemy).apply_hit(99999, main.player.global_position, 0)


func _tile(p: RoomPuzzle, local: Vector2i) -> Vector2:
	return Vector2(((p.room["rect"] as Rect2i).position + local) * 32) + Vector2(16, 18)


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
