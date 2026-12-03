extends "res://tests/test_base.gd"
## El escudo del Capitán Esqueleto (hito M4.5): bloquea de frente sin daño y se raja; la guardia se abre después de
## su tajo y cuando está aturdido; se parte al bloquear `escudo_aguante` golpes y desde ahí le entra todo.
## R2.3: cuenta un bloqueo por segundo como mucho, y con tres bloqueos seguidos te empuja con el escudo.

var cap: CaptainSkeleton


func _initialize() -> void:
	cap = CaptainSkeleton.new()
	root.add_child(cap)
	await process_frame
	var cfg: Dictionary = CombatData.enemy("capitan")
	var front: Vector2 = cap.global_position + Vector2.DOWN * 20.0
	var back: Vector2 = cap.global_position + Vector2.UP * 20.0
	cap.set("_aim", Vector2.DOWN)
	var blocks: Array = [0]
	cap.blocked.connect(func(_at: Vector2) -> void: blocks[0] += 1)
	var broke: Array = [false]
	cap.shield_broken.connect(func(_at: Vector2) -> void: broke[0] = true)

	_section("guardia arriba")
	_check(cap.has_shield() and cap.guard_up() and not cap.is_open(), "arranca con el escudo en guardia")
	var hp: int = cap.get_health().hp
	cap.apply_hit(40, front, 0)
	_check_eq(cap.get_health().hp, hp, "de frente no le hace daño")
	_check(cap.last_blocked and blocks[0] == 1, "rebota en el escudo (y avisa)")
	_check_eq(cap.shield_hp, int(cfg["escudo_aguante"]) - 1, "y el escudo se raja")
	cap.apply_hit(40, back, 0)
	_check_eq(cap.get_health().hp, hp - 40, "de atrás le entra entero")
	_check(not cap.last_blocked, "(sin bloqueo)")

	_section("guardia abierta después del tajo")
	cap.attack = SkeletonBoss.Attack.SWEEP
	cap.call("_act", null)
	_check(cap.guard_open > 0.0 and cap.is_open() and not cap.guard_up(), "al tirar el tajo baja el escudo")
	hp = cap.get_health().hp
	cap.apply_hit(30, front, 0)
	_check_eq(cap.get_health().hp, hp - 30, "con la guardia abierta, de frente le entra entero")
	cap.call("_think", float(cfg["guardia_tajo"]) + 0.05)
	_check(cap.guard_up(), "después vuelve a cubrirse")

	_section("aturdido")
	cap.stunned = 1.0
	_check(cap.is_open(), "aturdido se le puede pegar")
	hp = cap.get_health().hp
	cap.apply_hit(20, front, 0)
	_check_eq(cap.get_health().hp, hp - 40, "y recibe el doble")
	cap.stunned = 0.0

	_section("un bloqueo por segundo (R2.3)")
	cap.since_block = 99.0
	var before: int = cap.shield_hp
	for i: int in 5:
		cap.apply_hit(10, front, 0)
	_check(cap.last_blocked, "golpear sin parar sigue rebotando")
	_check_eq(cap.shield_hp, before - 1, "pero en un segundo el escudo se raja una sola vez")
	cap.call("_think", float(cfg["escudo_cuenta_cada"]) + 0.05)
	cap.apply_hit(10, front, 0)
	_check_eq(cap.shield_hp, before - 2, "al segundo siguiente cuenta otra vez")

	_section("empujón con el escudo (R2.3)")
	var pushed: Array = [false]
	cap.shield_pushed.connect(func(_at: Vector2) -> void: pushed[0] = true)
	cap.block_streak = 0
	cap.since_block = 99.0
	for i: int in int(cfg["escudo_empujon_tras"]):
		cap.state = SkeletonBoss.State.RECOVER
		cap.guard_open = 0.0
		cap.apply_hit(10, front, 0)
		cap.since_block = float(cfg["escudo_cuenta_cada"]) + 0.01
	_check(pushed[0], "con %d bloqueos seguidos empuja con el escudo" % int(cfg["escudo_empujon_tras"]))
	_check_eq(cap.block_streak, 0, "y la racha vuelve a cero")

	_section("se parte")
	var left: int = cap.shield_hp
	for i: int in left:
		cap.state = SkeletonBoss.State.RECOVER
		cap.stunned = 0.0
		cap.guard_open = 0.0
		cap.since_block = 99.0
		cap.apply_hit(10, front, 0)
	_check(broke[0] and not cap.has_shield(), "al bloquear %d golpes el escudo se parte" % int(cfg["escudo_aguante"]))
	_check(cap.stunned > 0.0, "y el Capitán se tambalea")
	cap.stunned = 0.0
	hp = cap.get_health().hp
	cap.apply_hit(25, front, 0)
	_check_eq(cap.get_health().hp, hp - 25, "sin escudo, de frente le entra entero")
	_check(cap.call("_speedup") >= float(cfg["sin_escudo_rapidez"]), "y pelea más rápido")
	cap.queue_free()
	await process_frame
	_finish()
