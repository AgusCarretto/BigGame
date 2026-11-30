extends "res://tests/test_base.gd"
## @lento
## Murciélago: duerme hasta ver al jugador, revolotea, avisa, se lanza, pega al tocarlo y se aleja.
## Baba: se agacha (aviso), salta hacia el jugador en arco y pega al caer si está cerca; muere en charco.

var room: Room
var player: Player


func _initialize() -> void:
	room = load("res://game/room/room.tscn").instantiate()
	room.layout_path = "res://data/rooms/pruebas.txt"
	root.add_child(room)
	player = load("res://game/player/player.tscn").instantiate()
	room.add_child(player)
	player.global_position = room.player_spawn()
	await _frames(2)

	_section("murciélago")
	var bat: Bat = load("res://game/enemies/bat.tscn").instantiate()
	room.add_child(bat)
	bat.global_position = player.global_position + Vector2(400, 0)
	await _frames(3)
	_check_eq(bat.state, Bat.State.SLEEP, "lejos: duerme colgado")
	bat.global_position = player.global_position + Vector2(90, -20)
	var states: Dictionary = {}
	var hp0: int = player.get_health().hp
	var max_height: float = 0.0
	for i in 60 * 5:
		await physics_frame
		states[bat.state] = true
		max_height = maxf(max_height, -bat.get_node("Visual").position.y)
		if player.get_health().hp < hp0:
			break
	_check(states.has(Bat.State.HOVER), "revolotea")
	_check(states.has(Bat.State.WINDUP), "avisa antes de lanzarse")
	_check(states.has(Bat.State.DIVE), "se lanza")
	_check_eq(player.get_health().hp, hp0 - int(bat.cfg["damage"]), "pega al tocarlo")
	_check(max_height > 8.0, "vuela por encima de su sombra (%.0f px)" % max_height)
	for i in 60:
		await physics_frame
		states[bat.state] = true
	_check(states.has(Bat.State.RETREAT), "después se aleja")
	var defeated: Array[int] = [0]
	bat.defeated.connect(func() -> void: defeated[0] += 1)
	bat.apply_hit(999, player.global_position, 0)
	_check_eq(defeated[0], 1, "muere")
	await _seconds(1.0)
	_check(not is_instance_valid(bat), "y se va")

	_section("baba")
	player.global_position = room.player_spawn()
	await _seconds(0.7) # que pase la invulnerabilidad del golpe del murciélago
	var slime: Slime = load("res://game/enemies/slime.tscn").instantiate()
	room.add_child(slime)
	slime.global_position = player.global_position + Vector2(70, 0)
	await _frames(1)
	var start: Vector2 = slime.global_position
	var saw: Dictionary = {}
	var peak: float = 0.0
	hp0 = player.get_health().hp
	for i in 60 * 4:
		await physics_frame
		saw[slime.state] = true
		peak = maxf(peak, -slime.get_node("Visual").position.y)
		if player.get_health().hp < hp0:
			break
	_check(saw.has(Slime.State.CROUCH), "se agacha antes de saltar")
	_check(saw.has(Slime.State.AIR), "salta")
	_check(peak > 8.0, "el salto hace arco (%.0f px)" % peak)
	_check(slime.global_position.distance_to(player.global_position) < start.distance_to(player.global_position), "se acerca a saltos")
	_check_eq(player.get_health().hp, hp0 - int(slime.cfg["damage"]), "pega al caer cerca")
	slime.apply_hit(999, player.global_position, 0)
	await _seconds(0.5)
	_check(is_instance_valid(slime), "el charco queda un rato")
	await _seconds(1.6)
	_check(not is_instance_valid(slime), "y se seca")
	room.queue_free()
	await _frames(2)
	_finish()


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _seconds(s: float) -> void:
	await _frames(ceili(s * Engine.physics_ticks_per_second))
