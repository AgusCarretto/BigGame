extends "res://tests/test_base.gd"
## @lento
## M5.1, la Baba Reina (élite del piso 2): aviso de dónde cae cada salto, el salto grande cada tantos (aviso largo,
## onda y sacudida), las babitas que le arrancan los golpes fuertes (hasta un máximo), el enojo a media vida, la barra
## con su nombre, el remate (gotas, corona y cartel), el cofre con la Hoja de la Reina y que no vuelve.

var main: Main
var df: DungeonFloor
var q: QueenSlime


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
	var cfg: Dictionary = CombatData.enemy("reina")

	_section("la sala de la Reina")
	await _goto("elite")
	var list: Array = df.enemies_in("elite").filter(func(e: Variant) -> bool: return e is QueenSlime)
	_check_eq(list.size(), 1, "la Reina está en su sala (sala L)")
	q = list[0]
	_check_eq(df.plan.room("elite")["tam"], Vector2i(2, 2), "desde el piso 2 los élites usan salas L")
	_check(is_instance_valid(main.boss_bar) and main.boss_bar.visible, "su barra aparece al entrar")
	_check(main.boss_bar.boss == q, "atada a ella")
	_check(q.get_node_or_null("Aura") != null, "con aura")
	_check_eq(q.get_visual().scale, Vector2.ONE, "dibujada al doble (no escalada)")

	_section("cada salto avisa dónde cae")
	var p: Player = main.player
	q.set("_hops", 0)
	q.call("_begin_crouch", p)
	_check(not q.big and q.state == QueenSlime.State.CROUCH, "el salto común empieza agachándose")
	var spot: Vector2 = q.landing_spot()
	_check(spot.distance_to(q.global_position) <= float(cfg["hop_distance"]) + 0.5, "y cae a un salto de distancia")
	var k0: float = q.progress()
	q.call("_think", 0.2)
	_check(q.progress() > k0, "el aviso se llena mientras se agacha")

	_section("el salto grande")
	q.state = QueenSlime.State.REST
	q.set("_hops", int(cfg["salto_grande_cada"]) - 1)
	p.global_position = q.global_position + Vector2(30, 20)
	q.call("_begin_crouch", p)
	_check(q.big, "cada %d saltos, el grande" % int(cfg["salto_grande_cada"]))
	_check(q.landing_spot() == p.global_position, "cae donde estaba el jugador")
	_check(float(cfg["salto_grande_aviso"]) > float(cfg["crouch"]), "con un aviso más largo que el común")
	var slams: Array = []
	q.slammed.connect(func(at: Vector2, r: float) -> void: slams.append(r))
	var hp: int = p.get_health().hp
	for i: int in 200:
		q.call("_think", 1.0 / 60.0)
		if q.state == QueenSlime.State.LAND:
			break
	_check(slams.size() == 1 and float(slams[0]) == float(cfg["salto_grande_radio"]), "al caer, la onda grande")
	_check(p.get_health().hp < hp, "y lastima al que quedó adentro")
	await _frames(2)
	_check(df.find_children("Shockwave", "", true, false).size() + main.room.find_children("Shockwave", "", true, false).size() >= 1, "se ve la onda en el piso")

	_section("las babitas")
	q.state = QueenSlime.State.REST
	_check_eq(get_nodes_in_group(&"babitas").size(), 0, "arranca sin babitas")
	q.apply_hit(10, q.global_position + Vector2(0, 20), 50.0)
	await _frames(2)
	_check_eq(get_nodes_in_group(&"babitas").size(), 0, "un golpe común no la divide")
	q.apply_hit(10, q.global_position + Vector2(0, 20), 170.0)
	await _frames(2)
	_check_eq(get_nodes_in_group(&"babitas").size(), int(cfg["babitas_por_golpe"]), "el remate le arranca babitas")
	var b: Slime = get_nodes_in_group(&"babitas")[0]
	_check(b.enemy_id == "babita" and b.get_health().max_hp == int(CombatData.enemy("babita")["max_hp"]), "son babitas (poca vida)")
	_check(b.get_node("Visual").scale.x < 1.0, "y más chicas")
	for i: int in 4:
		q.apply_hit(10, q.global_position + Vector2(0, 20), 170.0)
		await _frames(2)
	_check(get_nodes_in_group(&"babitas").size() <= int(cfg["babitas_max"]), "nunca más de %d vivas" % int(cfg["babitas_max"]))

	_section("el enojo")
	_check(not q.raging(), "con vida, tranquila")
	q.get_health().hp = int(q.get_health().max_hp * 0.4)
	_check(q.raging(), "a media vida se enoja")
	q.set("_hops", int(cfg["salto_grande_cada_enojada"]) - 1)
	q.state = QueenSlime.State.REST
	q.call("_begin_crouch", p)
	_check(q.big, "y el salto grande viene más seguido")
	q.state = QueenSlime.State.REST

	_section("el remate")
	var gold: int = Progress.run_gold
	q.apply_hit(99999, p.global_position, 0.0)
	await _frames(3)
	_check(main.room.find_children("*", "GooBurst", true, false).size() == 1, "revienta en gotas (con la corona)")
	_check(main.hud.find_children("*", "VictoryBanner", true, false).size() >= 1, "y el cartel grande")
	await _real(2.5)
	_check(get_nodes_in_group(&"babitas").filter(func(n: Node) -> bool: return not (n as Enemy).is_dead()).is_empty(), "las babitas se derriten con ella")
	await _real(1.5)
	_check(Progress.run_gold > gold, "suelta oro")
	_check(DungeonState.is_cleared(df.floor_id, "elite"), "la sala queda limpia")
	var chest: Chest = df.chests.get("elite:0")
	_check(chest != null and chest.shiny, "y aparece el cofre con brillo")
	if chest:
		chest.opened.emit()
		await _real(0.2)
	var idx: int = Progress.items.find_custom(func(it: Dictionary) -> bool: return it["id"] == "hoja_reina")
	_check(idx >= 0 and not Progress.is_bag_item(idx), "trae la Hoja de la Reina, fuera de la bolsa")
	var st: Dictionary = Progress.item_stats({"id": "hoja_reina", "nivel": 0})
	_check(int(st["dano"]) > int(Progress.item_stats({"id": "espada_osea", "nivel": 0})["dano"]), "pega más que la espada ósea")

	_section("no vuelve")
	main.save()
	main.call("_new_incursion", 2)
	await _real(0.6)
	df = main.room as DungeonFloor
	_check(df.enemies_in("elite").filter(func(e: Variant) -> bool: return e is QueenSlime).is_empty(), "vencida, la Reina no vuelve en la próxima bajada")
	_check((df.chests["elite:0"] as Chest).is_open, "y su cofre no se vuelve a sortear")

	main.queue_free()
	await _frames(2)
	_finish()


func _goto(id: String) -> void:
	main.player.global_position = df.room_rect(id).get_center() + Vector2(80, 60)
	main.player.reset_physics_interpolation()
	for i in 4:
		await physics_frame
	await _frames(2)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _real(seconds: float) -> void:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
