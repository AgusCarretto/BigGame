extends "res://tests/test_base.gd"
## @lento
## Mini-jefe del piso 5: avisa antes de cada golpe (y durante el aviso no pega), alejarse durante el aviso lo
## esquiva, usa más de un ataque, se enoja con poca vida, y al vencerlo deja el cofre y abre el portal.


func _initialize() -> void:
	var main: Main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _real(0.3)
	Progress.new_game()
	main.go_to("piso5")
	await _real(0.4)
	var boss: SkeletonBoss = get_nodes_in_group(&"enemies").filter(func(e: Node) -> bool: return e is SkeletonBoss)[0]
	var p: Player = main.player
	p.get_health().setup(100000)
	_check_eq(boss.get_visual().scale, Vector2(2, 2), "es el doble de grande")

	_section("aviso y golpe")
	# El jugador aparece lejos y el jefe lo ve: puede haber elegido ya una embestida, que va en línea y pega más
	# tarde. Este bloque prueba los golpes de cerca: se lo mantiene al lado hasta que empiece el aviso de uno.
	var end: int = Time.get_ticks_msec() + 5000
	while Time.get_ticks_msec() < end and not (boss.state == SkeletonBoss.State.WINDUP and boss.attack != SkeletonBoss.Attack.CHARGE):
		p.global_position = boss.global_position + Vector2(30, 0)
		await process_frame
	p.reset_physics_interpolation()
	var hp: int = p.get_health().hp
	_check(boss.state == SkeletonBoss.State.WINDUP, "se prepara para pegar")
	await _real(0.3)
	_check(boss.progress() > 0.0 and boss.progress() < 1.0, "el aviso se va llenando (%.2f)" % boss.progress())
	_check_eq(p.get_health().hp, hp, "durante el aviso no pega")
	var kind: int = boss.attack
	await _until(func() -> bool: return boss.state != SkeletonBoss.State.WINDUP, 2.0)
	print("    ataque %d, distancia %.0f, vida %d -> %d, invulnerable %s" % [kind, p.global_position.distance_to(boss.global_position), hp, p.get_health().hp, p.get_health().is_invulnerable()])
	await _real(0.1)
	_check(p.get_health().hp < hp, "al terminar el aviso, si seguís cerca, pega")

	_section("esquivar")
	await _until(func() -> bool: return boss.state == SkeletonBoss.State.WINDUP and boss.attack != SkeletonBoss.Attack.CHARGE, 4.0)
	hp = p.get_health().hp
	p.global_position = boss.global_position + Vector2(0, 150)
	p.reset_physics_interpolation()
	await _until(func() -> bool: return boss.state != SkeletonBoss.State.WINDUP, 2.0)
	await _real(0.1)
	_check_eq(p.get_health().hp, hp, "alejarse durante el aviso lo esquiva")

	_section("variedad y enojo")
	var seen: Dictionary = {}
	var start: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - start < 9000 and seen.size() < 3:
		if boss.state == SkeletonBoss.State.WINDUP:
			seen[boss.attack] = true
		# El jugador va y viene para provocar los tres ataques.
		var far: bool = (Time.get_ticks_msec() - start) / 1500 % 2 == 1
		p.global_position = boss.global_position + (Vector2(0, 160) if far else Vector2(28, 0))
		await process_frame
	_check(seen.size() >= 2, "usa más de un ataque (%d distintos)" % seen.size())
	_check(not boss.raging(), "con vida llena no está enojado")
	boss.get_health().set_hp(int(boss.get_health().max_hp * 0.4))
	_check(boss.raging(), "con menos de la mitad se enoja")

	_section("victoria")
	# El vaivén de arriba a veces deja al jugador sobre el portal (está 160 px debajo del jefe): al abrirse no cuenta.
	boss.apply_hit(999999, boss.global_position + Vector2.LEFT, 0)
	await _real(0.8)
	_check_eq(main.room_id, "piso5", "sigue en el piso 5")
	_check(main.room.get_node_or_null("Chest") != null, "deja un cofre")
	_check(main.exits.any(func(x: RoomExit) -> bool: return x.kind == RoomExit.Kind.PORTAL and x.is_open), "se abre el portal")
	_check(main.exits.all(func(x: RoomExit) -> bool: return x.kind != RoomExit.Kind.STAIRS), "no hay escalera (último piso)")
	_check(Progress.pending_milestones().any(func(m: Dictionary) -> bool: return m["id"] == "jefe"), "hazaña: vencer al Rey Esqueleto")
	await _real(1.6)
	_check(not is_instance_valid(main.boss_bar), "la barra se va")
	main.queue_free()
	await process_frame
	_finish()


func _until(cond: Callable, seconds: float) -> void:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end and not cond.call():
		await process_frame


func _real(seconds: float) -> void:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
