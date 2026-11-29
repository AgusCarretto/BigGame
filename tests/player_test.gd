extends "res://tests/test_base.gd"
## Jugador: esquive (paredes e invulnerabilidad), poción, ataque con apuntado y dos dedos a la vez.


class Dummy extends Node2D:
	var health := Health.new()
	var hits: Array[int] = []
	func _init() -> void:
		health.setup(100)
		add_to_group(&"enemies")
	func get_health() -> Health:
		return health
	func apply_hit(damage: int, _from: Vector2, _knockback: float) -> void:
		hits.append(damage)
		health.apply_damage(damage, _from)


var room: Room
var player: Player
var cfg: Dictionary


func _initialize() -> void:
	cfg = CombatData.player()
	room = load("res://game/room/room.tscn").instantiate()
	root.add_child(room)
	player = load("res://game/player/player.tscn").instantiate()
	room.add_child(player)
	await _frames(2)

	_section("esquive contra la pared")
	player.global_position = Vector2(32 * 1.5 + 12, room.bounds().get_center().y)
	await _frames(1)
	player.move_input = Vector2.LEFT
	player.try_dodge()
	player.move_input = Vector2.ZERO
	await _seconds(cfg["dodge"]["duration"] + 0.1)
	_check(player.global_position.x >= 32.0, "no atraviesa la pared (x=%.1f)" % player.global_position.x)

	_section("invulnerable durante el esquive")
	player.global_position = room.player_spawn()
	await _seconds(cfg["dodge"]["cooldown"])
	var hp0: int = player.get_health().hp
	player.move_input = Vector2.RIGHT
	player.try_dodge()
	player.move_input = Vector2.ZERO
	player.take_hit(10, player.global_position + Vector2.LEFT * 10)
	_check_eq(player.get_health().hp, hp0, "durante el esquive no recibe daño")
	await _seconds(cfg["dodge"]["invuln"] + 0.05)
	player.take_hit(10, player.global_position + Vector2.LEFT * 10)
	_check_eq(player.get_health().hp, hp0 - 10, "después sí")

	_section("poción")
	var full_player: Player = load("res://game/player/player.tscn").instantiate()
	room.add_child(full_player)
	await _frames(1)
	_check(not full_player.try_potion(), "con la vida llena no se toma")
	_check_eq(full_player.potions, int(cfg["potion"]["count"]), "no gasta poción")
	full_player.get_health().apply_damage(50, Vector2.ZERO)
	_check(full_player.try_potion(), "herido: se toma")
	_check_eq(full_player.get_health().hp, full_player.get_health().max_hp - 50 + int(cfg["potion"]["heal"]), "cura lo de data")
	_check(not full_player.try_potion(), "en recarga: no")
	full_player.potions = 0
	await _seconds(cfg["potion"]["cooldown"] + 0.05)
	_check(not full_player.try_potion(), "sin pociones: no")
	full_player.queue_free()

	_section("ataque con apuntado automático")
	player.global_position = room.player_spawn()
	var dummy := Dummy.new()
	room.add_child(dummy)
	dummy.global_position = player.global_position + Vector2(0, 20)
	player.get_visual().facing = CharacterVisual.UP
	await _seconds(0.5)
	player.try_attack()
	_check_eq(player.get_visual().facing, CharacterVisual.DOWN, "gira hacia el enemigo")
	await _seconds(1.0)
	_check_eq(dummy.hits, [int(cfg["attack"]["damage"][0])], "le saca damage[0] una vez")
	dummy.queue_free()

	_section("dos dedos: joystick y ataque a la vez")
	var controls: TouchControls = load("res://game/ui/touch_controls.tscn").instantiate()
	root.add_child(controls)
	controls.player = player
	await _frames(1)
	_touch(0, Vector2(100, 250), true)
	_drag(0, Vector2(140, 250))
	_touch(1, controls.attack_button_center(), true)
	await _frames(1)
	_check(player.move_input.x > 0.5, "el joystick mueve (%.2f)" % player.move_input.x)
	_check(Input.is_action_pressed(&"attack"), "el botón de ataque está apretado")
	_touch(1, controls.attack_button_center(), false)
	_touch(0, Vector2(140, 250), false)
	await _frames(1)
	_check_eq(player.move_input, Vector2.ZERO, "al soltar se frena")
	controls.queue_free()
	room.queue_free()
	await _frames(2)
	_finish()


func _touch(index: int, pos: Vector2, pressed: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = index
	e.position = pos
	e.pressed = pressed
	root.push_input(e, true)


func _drag(index: int, pos: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = index
	e.position = pos
	root.push_input(e, true)


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _seconds(s: float) -> void:
	await _frames(ceili(s * Engine.physics_ticks_per_second))
