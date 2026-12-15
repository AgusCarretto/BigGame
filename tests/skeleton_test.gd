extends "res://tests/test_base.gd"
## Esqueleto: persigue, avisa antes de pegar, se lo puede esquivar, retrocede según su resistencia y muere una vez.

var room: Room
var player: Player
var cfg: Dictionary


func _initialize() -> void:
	cfg = CombatData.enemy("skeleton")
	room = load("res://game/room/room.tscn").instantiate()
	root.add_child(room)
	# R3.7c: el dash se aprende en el juego; acá se prueba ya aprendido.
	Progress.learn_skill("dash")
	player = load("res://game/player/player.tscn").instantiate()
	room.add_child(player)
	player.global_position = room.player_spawn()

	_section("persigue")
	var sk := _spawn(player.global_position + Vector2(100, 0))
	await _frames(2)
	var d0: float = sk.global_position.distance_to(player.global_position)
	await _seconds(0.5)
	_check(sk.global_position.distance_to(player.global_position) < d0 - 10.0, "se acerca")
	sk.queue_free()

	_section("avisa antes de pegar")
	sk = _spawn(player.global_position + Vector2(22, 0))
	await _frames(3)
	_check_eq(sk.state, Skeleton.State.WINDUP, "en rango: prepara el golpe")
	var hp0: int = player.get_health().hp
	await _seconds(cfg["windup"] * 0.6)
	_check_eq(player.get_health().hp, hp0, "no pega antes del aviso")
	await _seconds(cfg["windup"] * 0.6)
	_check_eq(player.get_health().hp, hp0 - int(cfg["damage"]), "después del aviso pega damage")
	sk.queue_free()
	await _seconds(1.0)

	_section("esquivar durante el aviso")
	player.global_position = room.player_spawn()
	sk = _spawn(player.global_position + Vector2(22, 0))
	await _frames(3)
	hp0 = player.get_health().hp
	player.move_input = Vector2.LEFT
	player.try_dodge()
	player.move_input = Vector2.ZERO
	await _seconds(cfg["windup"] + 0.2)
	_check_eq(player.get_health().hp, hp0, "esquivó: sin daño")
	sk.queue_free()

	_section("retroceso y muerte")
	sk = _spawn(room.player_spawn() + Vector2(0, 120))
	await _frames(1)
	var defeated: Array[int] = [0]
	sk.defeated.connect(func() -> void: defeated[0] += 1)
	sk.apply_hit(1, sk.global_position + Vector2(-10, 0), 100.0)
	_check_near(sk.knock.x, 100.0 * (1.0 - float(cfg["knockback_resist"])), "retrocede por la resistencia", 0.01)
	sk.apply_hit(9999, sk.global_position, 0.0)
	sk.apply_hit(9999, sk.global_position, 0.0)
	_check_eq(defeated[0], 1, "defeated una vez")
	_check(not sk.is_in_group(&"enemies"), "sale del grupo de enemigos")
	await _seconds(0.8)
	_check(not is_instance_valid(sk), "se borra después del fundido")
	room.queue_free()
	await _frames(2)
	_finish()


func _spawn(pos: Vector2) -> Skeleton:
	var sk: Skeleton = load("res://game/enemies/skeleton.tscn").instantiate()
	room.add_child(sk)
	sk.global_position = pos
	return sk


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _seconds(s: float) -> void:
	await _frames(ceili(s * Engine.physics_ticks_per_second))
