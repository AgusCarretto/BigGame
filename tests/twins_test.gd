extends "res://tests/test_base.gd"
## @lento
## M5.3: los Capitanes gemelos, élite del piso 4 (docs/decisiones-m5.md). Se juntan de a dos, se turnan para embestir
## (el del turno lleva la marca), comparten una barra, sin refuerzos; al caer uno el otro se enoja, y al caer los dos
## sale el remate con su cartel.

var main: Main


func _frames(n: int) -> void:
	for i: int in n:
		await process_frame


func _real(s: float) -> void:
	await create_timer(s, true, false, true).timeout


func _kill(t: TwinCaptain) -> void:
	# De atrás, con el escudo partido para que entre todo.
	t.set("shield_hp", 0)
	for i: int in 40:
		if t.is_dead():
			return
		t.apply_hit(60, t.global_position - t.get("_aim") * 20.0, 0)
		await physics_frame


func _initialize() -> void:
	main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _frames(3)
	Progress.new_game()
	Progress.hero = {"cuerpo": "chica", "nombre": "Alma"}
	main.go_to("aldea")
	await _real(0.5)
	main.call("_new_incursion", 1)
	await _real(0.6)
	var p: Player = main.player
	p.get_health().set("max_hp", 9999)
	p.get_health().set_hp(9999)

	_section("la pareja")
	var a: TwinCaptain = main.call("_spawn", "t", p.global_position + Vector2(-110, 0))
	var b: TwinCaptain = main.call("_spawn", "t", p.global_position + Vector2(110, 0))
	await _frames(2)
	_check(a.partner == b and b.partner == a, "se juntan de a dos")
	_check(a.has_turn != b.has_turn, "uno solo tiene el turno")
	_check(not a.alone() and not a.raging(), "con pareja, tranquilos")
	_check_eq(a.get_health().hp, int(Difficulty.scaled(CombatData.enemy("gemelo"), "gemelo", Progress.floor_number)["max_hp"]), "vida del gemelo (data/enemies.json y la curva del piso)")

	_section("se turnan")
	var plain0: int = main.get_tree().get_nodes_in_group("enemies").filter(func(e: Variant) -> bool: return e is Skeleton and not e is SkeletonBoss).size()
	var first: TwinCaptain = a if a.has_turn else b
	var charged: Array = []
	for i: int in 900:
		await physics_frame
		for t: TwinCaptain in [a, b]:
			if t.state == SkeletonBoss.State.ACT and t.attack == SkeletonBoss.Attack.CHARGE:
				if charged.is_empty() or charged[-1] != t:
					charged.append(t)
		if charged.size() >= 2:
			break
	_check(charged.size() >= 1 and charged[0] == first, "embiste primero el del turno")
	_check(charged.size() >= 2 and charged[1] != charged[0], "y después el otro")
	_check_eq(main.get_tree().get_nodes_in_group("enemies").filter(func(e: Variant) -> bool: return e is Skeleton and not e is SkeletonBoss).size(), plain0, "sin refuerzos")

	_section("una barra para los dos")
	main.call("_twins_bar", [a, b])
	var bar: BossBar = main.boss_bar
	_check(bar != null and bar.group.size() == 2, "la barra lleva a los dos")

	_section("cae uno")
	await _kill(a)
	await _real(0.3)
	_check(a.is_dead(), "el primero cae")
	_check(b.alone() and b.raging(), "el otro queda solo y enojado")
	_check(b.has_turn, "y se queda con el turno")
	_check(is_instance_valid(bar) and not bar.is_queued_for_deletion(), "la barra sigue")

	_section("caen los dos")
	await _kill(b)
	await _real(0.4)
	_check(b.is_dead(), "el segundo cae")
	_check(main.hud.find_children("*", "VictoryBanner", true, false).size() > 0, "sale el cartel del remate")
	_finish()
