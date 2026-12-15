extends "res://tests/test_base.gd"
## Jugador: esquive (paredes e invulnerabilidad), poción, ataque con apuntado y dos dedos a la vez.


class FakeEnemy extends Node2D:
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
	# R3.7c: el dash se aprende en el juego; acá se prueba ya aprendido.
	Progress.learn_skill("dash")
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
	_check_eq(full_player.get_health().hp, mini(full_player.get_health().max_hp, full_player.get_health().max_hp - 50 + Hearts.hp_of(int(cfg["potion"]["corazones"]))), "cura los corazones de data")
	_check(not full_player.try_potion(), "en recarga: no")
	full_player.potions = 0
	await _seconds(cfg["potion"]["cooldown"] + 0.05)
	_check(not full_player.try_potion(), "sin pociones: no")
	full_player.queue_free()

	var steps: Array = cfg["attack"]["steps"]
	_section("ataque: apuntado y cuadro activo")
	player.global_position = room.player_spawn()
	var dummy := FakeEnemy.new()
	room.add_child(dummy)
	dummy.global_position = player.global_position + Vector2(0, 20)
	player.get_visual().facing = CharacterVisual.UP
	await _seconds(0.5)
	var before: Vector2 = player.global_position
	player.try_attack()
	_check_eq(player.get_visual().facing, CharacterVisual.DOWN, "sin nadie enfrente, gira hacia el que está cerca")
	await _frames(2)
	_check(dummy.hits.is_empty(), "no pega al arrancar el espadazo (espera el cuadro activo)")
	await _seconds(1.0)
	_check_eq(dummy.hits, [int(steps[0]["damage"])], "pega en el cuadro activo, una vez")
	_check(player.global_position.y > before.y + 0.5 and player.global_position.y < dummy.global_position.y, "avanza un poco hacia el enemigo sin pasarlo")
	dummy.queue_free()
	await _seconds(0.5)

	_section("prioridad al de enfrente y blanco fijo en el combo")
	player.global_position = room.player_spawn()
	var front := FakeEnemy.new()
	var back := FakeEnemy.new()
	room.add_child(front)
	room.add_child(back)
	front.global_position = player.global_position + Vector2(60, 0)
	back.global_position = player.global_position + Vector2(-25, 0)
	player.get_visual().facing = CharacterVisual.RIGHT
	await _frames(3)
	_check(player.current_target() == front, "elige al de enfrente aunque el de atrás esté más cerca")
	_check(player.marker.target() == front, "la marca está debajo del elegido")
	player.try_attack()
	await _frames(2)
	back.global_position = player.global_position + Vector2(18, 10)
	player.try_attack() # encola el segundo paso
	await _seconds(0.6)
	_check(player.current_target() == front, "durante el combo mantiene el blanco")
	front.queue_free()
	back.queue_free()
	await _seconds(0.8)

	_section("aceleración y frenado")
	player.global_position = room.player_spawn()
	await _seconds(0.3)
	var speed: float = float(cfg["player"]["speed"])
	player.move_input = Vector2.RIGHT
	await _frames(2)
	_check(player.velocity.length() < speed * 0.6, "arranca acelerando (%.0f)" % player.velocity.length())
	await _seconds(0.3)
	_check(absf(player.velocity.length() - speed) < 1.0, "llega a la velocidad de data")
	_check_eq(player.get_visual().anim, "walk", "camina")
	player.move_input = Vector2.ZERO
	await _frames(2)
	_check(player.velocity.length() > 1.0, "frena de a poco, no en seco")
	await _seconds(0.3)
	_check(player.velocity.length() < 0.5, "y se detiene")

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
