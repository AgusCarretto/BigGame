extends "res://tests/test_base.gd"
## @lento
## M5.3: vasijas que se rompen en todos los pisos (docs/decisiones-m5.md). Se sortean contra la pared en las salas sin
## puzzle, la espada y las explosiones las rompen, sueltan un botín chico y quedan rotas en la bajada (y enteras en la
## siguiente).

var main: Main


func _initialize() -> void:
	main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _frames(3)
	Progress.new_game()
	Progress.hero = {"cuerpo": "chica", "nombre": "Alma"}
	main.go_to("aldea")
	await _real(0.5)

	_section("hay vasijas en los pisos")
	var counts: Dictionary = {}
	for n: int in [1, 2, 3]:
		main.call("_new_incursion", n)
		await _real(0.5)
		var df: DungeonFloor = main.room as DungeonFloor
		counts[n] = df.pots.size()
		_check(df.pots.size() >= 3, "el piso %d tiene vasijas (%d)" % [n, df.pots.size()])
		var bad: Array = df.pots.filter(func(p: Pot) -> bool:
			var r: Dictionary = df.plan.room_at(p.global_position)
			return (r.get("etiquetas", []) as Array).has("elite"))
		_check(bad.is_empty(), "ninguna en la sala del élite (piso %d)" % n)

	_section("la espada la rompe y suelta botín")
	var df: DungeonFloor = main.room as DungeonFloor
	var got: Array = []
	df.pot_broken.connect(func(at: Vector2, loot: Dictionary) -> void: got.append(loot))
	var pot: Pot = df.pots[0]
	_check(pot.is_in_group(&"golpeables") and not pot.broken, "entera, se le puede pegar")
	pot.sword_hit(main.player, Vector2.DOWN, false)
	await _frames(2)
	_check(pot.broken and got.size() == 1, "un tajo la rompe")
	_check(got[0].has("oro") and got[0].has("bombas") and got[0].has("pocion"), "botín chico: oro, a veces bomba o poción")
	_check(Incursion.chest_taken(df.floor_id, pot.key), "queda rota en esta bajada")
	pot.sword_hit(main.player, Vector2.DOWN, false)
	await _frames(2)
	_check_eq(got.size(), 1, "rota no da más")

	_section("una explosión rompe las de alrededor")
	var other: Pot = df.pots[1]
	df.explode(other.global_position + Vector2(10, 0), "bomba")
	await _frames(2)
	_check(other.broken, "la bomba la rompe")

	_section("al volver a armar el piso siguen rotas; en otra bajada, enteras")
	var key: String = pot.key
	main.call("_new_incursion", 3)
	await _real(0.5)
	df = main.room as DungeonFloor
	_check(not Incursion.chest_taken(df.floor_id, key), "la bajada nueva las trae enteras")
	_check(df.pots.all(func(p: Pot) -> bool: return not p.broken), "todas enteras")
	_finish()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _real(seconds: float) -> void:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
