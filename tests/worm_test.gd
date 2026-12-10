extends "res://tests/test_base.gd"
## @lento
## M5.2, gusanos de roca: el chico (letra g) va bajo tierra, avisa con grietas, sale debajo de donde estaba el jugador,
## muerde y se vuelve a meter; el grande (letra w, élite del piso 3) va justo debajo del jugador, sale con onda,
## escupe piedras con aviso, se enoja a media vida (llama a dos chicos) y al morir se desarma en piedras y cristales.

var main: Main
var df: DungeonFloor


func _initialize() -> void:
	main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _frames(3)
	Progress.new_game()
	Progress.hero = {"cuerpo": "chico", "nombre": "Agus"}
	main.go_to("aldea")
	await _real(0.5)
	main.call("_new_incursion", 2)
	await _real(0.6)
	df = main.room as DungeonFloor
	var p: Player = main.player
	var center: Vector2 = df.room_rect("entrada").get_center()
	p.global_position = center + Vector2(0, 40)
	p.reset_physics_interpolation()
	await _frames(3)
	var cfg: Dictionary = CombatData.enemy("gusano")

	_section("el gusano chico, bajo tierra")
	var w: RockWorm = main.call("_spawn", "g", center + Vector2(-90, 0))
	await _frames(2)
	_check(w.burrowed and not w.get_visual().visible, "empieza escondido")
	_check(not p.call("_enemies").has(w), "bajo tierra no se lo puede apuntar")
	_check(w.collision_layer == 0, "ni choca")
	var d0: float = w.global_position.distance_to(p.global_position)
	for i: int in 30:
		w.call("_think", 1.0 / 60.0)
		w.move_and_slide()
	_check(w.global_position.distance_to(p.global_position) < d0, "se acerca al jugador por abajo")

	_section("el aviso: grietas donde está el jugador")
	w.global_position = p.global_position + Vector2(20, 0)
	w.set("_timer", 0.0)
	w.call("_think", 1.0 / 60.0)
	_check_eq(w.state, RockWorm.State.WARN, "cerca, empieza el aviso")
	_check(w.spot.distance_to(p.global_position) < 1.0, "las grietas salen donde estaba el jugador")
	var k0: float = w.progress()
	w.call("_think", 0.2)
	_check(w.progress() > k0, "las grietas crecen")
	var hp: int = p.get_health().hp
	for i: int in 80:
		w.call("_think", 1.0 / 60.0)
		if w.state != RockWorm.State.WARN:
			break
	_check_eq(w.state, RockWorm.State.EMERGE, "al terminar el aviso, sale")
	_check(not w.burrowed and w.get_visual().visible, "y se lo ve")
	_check(p.get_health().hp < hp, "pega al que quedó encima")

	_section("afuera: muerde y se vuelve a meter")
	for i: int in 40:
		w.call("_think", 1.0 / 60.0)
	_check(w.state in [RockWorm.State.UP, RockWorm.State.BITE], "queda afuera")
	p.get_health().set_hp(p.get_health().max_hp)
	p.get_health().set("_invuln_left", 0.0)
	p.global_position = w.global_position + Vector2(0, 16)
	w.state = RockWorm.State.UP
	w.set("_bite_cd", 0.0)
	w.call("_think", 1.0 / 60.0)
	_check_eq(w.state, RockWorm.State.BITE, "con el jugador cerca, muerde")
	var hp2: int = p.get_health().hp
	for i: int in 50:
		w.call("_think", 1.0 / 60.0)
	_check(p.get_health().hp < hp2, "la mordida lastima")
	p.global_position = w.global_position + Vector2(200, 0)
	w.state = RockWorm.State.UP
	w.set("_timer", 0.0)
	w.call("_think", 1.0 / 60.0)
	_check_eq(w.state, RockWorm.State.DIVE, "pasado su rato, se mete")
	for i: int in 30:
		w.call("_think", 1.0 / 60.0)
	_check(w.burrowed and w.state == RockWorm.State.UNDER, "y vuelve abajo")
	w.burrowed = false
	w.apply_hit(9999, w.global_position, 0.0)
	_check(w.is_dead(), "afuera se lo puede matar")

	_section("el Gusano de Roca grande")
	var gcfg: Dictionary = CombatData.enemy("gusano_grande")
	p.get_health().set_hp(p.get_health().max_hp)
	p.global_position = center + Vector2(0, 40)
	p.reset_physics_interpolation()
	var g: BigWorm = main.call("_spawn", "w", center + Vector2(-100, -20))
	await _frames(2)
	_check(g.get_visual().scale == Vector2.ONE and g.sheet == "gusano_grande", "dibujado al doble (no escalado)")
	_check(g.get_node_or_null("Aura") != null, "con aura")
	_check(g.burrowed, "empieza abajo")
	g.global_position = p.global_position + Vector2(4, 0)
	g.set("_timer", 0.0)
	g.call("_think", 1.0 / 60.0)
	_check_eq(g.state, RockWorm.State.WARN, "llega debajo del jugador y avisa")
	_check(g.spot.distance_to(p.global_position) < 1.0, "justo donde está")
	var emerged: Array = []
	g.emerged.connect(func(_at: Vector2, r: float) -> void: emerged.append(r))
	for i: int in 120:
		g.call("_think", 1.0 / 60.0)
		if g.state != RockWorm.State.WARN:
			break
	_check(emerged.size() == 1 and float(emerged[0]) == float(gcfg["sale_radio"]), "sale con el golpe grande")
	await _frames(2)
	_check(df.find_children("Shockwave", "", true, false).size() >= 1, "se ve la onda en el piso")

	_section("escupe piedras")
	p.global_position = g.global_position + Vector2(120, 0)
	p.reset_physics_interpolation()
	g.state = RockWorm.State.EMERGE
	g.set("_timer", 0.0)
	g.call("_think", 1.0 / 60.0)
	for i: int in 50:
		g.call("_think", 1.0 / 60.0)
	await _frames(2)
	var shots: Array = df.get_children().filter(func(n: Node) -> bool: return n is RockShot)
	_check_eq(shots.size(), int(gcfg["piedras"]), "tres piedras en abanico")
	_check(shots.all(func(s: RockShot) -> bool: return s.to.distance_to(p.global_position) < 80.0), "hacia el jugador")
	await _real(1.0)
	_check(df.get_children().filter(func(n: Node) -> bool: return n is RockShot).is_empty(), "caen")

	_section("enojado a media vida")
	g.get_health().set_hp(int(g.get_health().max_hp * 0.4))
	_check(g.raging(), "a media vida se enoja")
	var smalls: int = get_nodes_in_group(&"enemies").filter(func(e: Node) -> bool: return e is RockWorm and not e is BigWorm).size()
	g.call("_on_up")
	await _frames(2)
	var smalls2: int = get_nodes_in_group(&"enemies").filter(func(e: Node) -> bool: return e is RockWorm and not e is BigWorm).size()
	_check_eq(smalls2 - smalls, 2, "llama a dos gusanos chicos")
	g.call("_on_up")
	await _frames(2)
	_check_eq(get_nodes_in_group(&"enemies").filter(func(e: Node) -> bool: return e is RockWorm and not e is BigWorm).size(), smalls2, "una sola vez")
	_check(float(gcfg["aviso_enojado"]) < float(gcfg["aviso"]), "y avisa menos tiempo")

	_section("el remate")
	g.burrowed = false
	g.state = RockWorm.State.UP
	g.apply_hit(9999, g.global_position + Vector2(0, 20), 0.0)
	await _real(0.3)
	var bursts: Array = df.get_children().filter(func(n: Node) -> bool: return n is RockBurst)
	_check_eq(bursts.size(), 1, "se desarma en piedras")
	_check((bursts[0] as RockBurst).pieces() >= 8, "muchas")
	_check(main.hud.find_children("*", "VictoryBanner", true, false).size() >= 1, "cartel de victoria")
	_check(get_nodes_in_group(&"enemies").filter(func(e: Node) -> bool: return e is RockWorm).is_empty(), "los chicos se hunden con él")
	await _real(2.5)
	_check((bursts[0] as RockBurst).gems_resting(), "los cristales quedan en el piso")
	_finish()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _real(seconds: float) -> void:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
