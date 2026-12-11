extends "res://tests/test_base.gd"
## @lento
## R3.0: cada enemigo y su sala. Con muchos sorteos por piso, ninguno aparece dentro de algo sólido ni pegado; ninguno
## sale de su sala (tampoco los murciélagos); al salir el jugador, vuelven a su lugar con la vida que tenían; y el que
## se traba pide un camino nuevo por la sala.

const SORTEOS: int = 3

var main: Main
var df: DungeonFloor


func _initialize() -> void:
	main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _frames(3)
	Progress.new_game()
	Progress.hero = {"cuerpo": "chica", "nombre": "Alma"}
	main.go_to("aldea")
	await _real(0.4)

	_section("ninguno aparece en algo sólido ni pegado (%d sorteos por piso)" % SORTEOS)
	var margin: float = float(Enemy.room_cfg().get("margen", 4))
	for n: int in range(1, 6):
		var bad: Array[String] = []
		var outside: Array[String] = []
		var total: int = 0
		for s: int in SORTEOS:
			main.call("_new_incursion", n)
			await _real(0.5)
			await _frames(3)
			df = main.room as DungeonFloor
			for e: Variant in df._enemies.keys():
				if not is_instance_valid(e):
					continue
				var en: Enemy = e
				total += 1
				var f: Array = DungeonFloor.feet_of(en)
				var rid: String = df._enemies[en]
				if not df.is_free(en.global_position + f[1], float(f[0]) + margin - 1.0, [en.get_rid()]):
					bad.append("%s en %s %s" % [en.enemy_id, rid, en.global_position])
				if not df.inner_rect(rid).has_point(en.global_position):
					outside.append("%s en %s" % [en.enemy_id, rid])
		_check(total > 0, "piso %d: hay enemigos (%d)" % [n, total])
		_check(bad.is_empty(), "piso %d: ninguno en algo sólido: %s" % [n, ", ".join(bad)])
		_check(outside.is_empty(), "piso %d: todos dentro de su sala: %s" % [n, ", ".join(outside)])

	_section("nadie sale de su sala, tampoco volando")
	Incursion.start()
	main.call("_descend", 1)
	await _real(0.5)
	df = main.room as DungeonFloor
	var bat_room: String = ""
	for e: Variant in df._enemies.keys():
		if e is Bat:
			bat_room = df._enemies[e]
			break
	_check(bat_room != "", "el piso 1 tiene murciélagos")
	var door: Dictionary = {}
	for d: Dictionary in df.plan.doors_of(bat_room):
		door = d
		break
	var gap: Rect2 = FloorPlan.gap_px(door)
	var inside: Vector2 = gap.get_center() + (df.room_rect(bat_room).get_center() - gap.get_center()).normalized() * 72.0
	main.player.global_position = inside
	main.player.reset_physics_interpolation()
	await _frames(2)
	df.call("_enter", bat_room, false)
	for e: Enemy in df.enemies_in(bat_room):
		# Despiertos, y uno empujado afuera a la fuerza: vuelve al borde de su sala.
		if e is Bat:
			(e as Bat).state = Bat.State.HOVER
	var pushed: Enemy = df.enemies_in(bat_room)[0]
	pushed.global_position = gap.get_center() + (gap.get_center() - df.room_rect(bat_room).get_center()).normalized() * 64.0
	await physics_frame
	await physics_frame
	var left: bool = false
	for i: int in 180:
		await physics_frame
		for e: Enemy in df.enemies_in(bat_room):
			if not df.inner_rect(bat_room).grow(1.0).has_point(e.global_position):
				if not left:
					print("  fuera: %s %s pm=%d rect=%s home=%s cur=%s" % [e.enemy_id, e.global_position, e.process_mode, df.inner_rect(bat_room), e.home_rect, df.current])
				left = true
	_check(not left, "en 3 s junto a la puerta, ningún enemigo de %s sale de ella" % bat_room)

	_section("al salir vuelven a su lugar, con su vida")
	var e0: Enemy = null
	for e: Enemy in df.enemies_in(bat_room):
		if not e is Dummy:
			e0 = e
			break
	e0.apply_hit(1, e0.global_position + Vector2(10, 0), 0.0)
	await _frames(2)
	var hp: int = e0.get_health().hp
	var home: Vector2 = e0.home_pos
	e0.global_position = home + Vector2(20, 10)
	var other: String = FloorPlan.other(door, bat_room)
	main.player.global_position = df.room_rect(other).get_center()
	main.player.reset_physics_interpolation()
	await _frames(3)
	_check_eq(df.current, other, "el jugador pasó a la sala de al lado")
	_check(e0.global_position.distance_to(home) < 1.0, "vuelve a su lugar")
	_check_eq(e0.get_health().hp, hp, "con la vida que tenía")
	_check_eq(int(e0.get("state")), 0, "y deja de perseguir (reposo)")
	_check_eq(e0.process_mode, Node.PROCESS_MODE_DISABLED, "y queda quieto mientras no estés")
	main.player.global_position = inside
	main.player.reset_physics_interpolation()
	await _frames(3)
	_check(is_instance_valid(e0) and not e0.is_dead() and e0.get_health().hp == hp, "al volver sigue ahí, con esa vida")

	_section("el que se traba busca otro camino")
	var area: Rect2 = df.inner_rect(bat_room)
	var path: PackedVector2Array = df.path_between(area.position + Vector2(8, 8), area.end - Vector2(8, 8), bat_room)
	_check(path.size() > 0, "hay camino de una punta a la otra de la sala")
	var all_free: bool = true
	for p: Vector2 in path:
		all_free = all_free and df.is_free(p, 6.0)
	_check(all_free, "y todo el camino está libre")
	var sk: Enemy = e0
	sk.set("_stuck_t", 10.0)
	sk.call("_watch_stuck", 0.1, sk.global_position, Vector2(60, 0))
	_check(not (sk.get("_detour") as PackedVector2Array).is_empty(), "trabado (quiere moverse y no avanza), pide un desvío")

	main.queue_free()
	_finish()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _real(seconds: float) -> void:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
