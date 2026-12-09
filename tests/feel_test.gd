extends "res://tests/test_base.gd"
## R2.4, sensación de movimiento y recompensa: pasos según el piso, silbido al fallar, monedas que vuelan al contador
## y el remate del Capitán (huesos, cámara lenta, cartel, oro que salta).


func _initialize() -> void:
	Main.ask_for_hero = false
	var main: Main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _real(0.4)

	_section("Pasos")
	var steps: Array[String] = []
	main.go_to("zona1_piso1")
	await _real(0.6)
	main.player.footstep.connect(func(g: String) -> void: steps.append(g))
	Input.action_press(&"move_right")
	await _real(0.8)
	Input.action_release(&"move_right")
	_check(steps.size() >= 2, "caminando suenan pasos (%d)" % steps.size())
	_check(not steps.is_empty() and steps.all(func(g: String) -> bool: return g == "piedra"), "en la mazmorra, piedra")
	main.go_to("casa")
	await _real(0.6)
	_check_eq(main._ground_kind(main.player.global_position), "madera", "en la casa, madera")
	main.go_to("aldea")
	await _real(0.8)
	var v: Village = main.room as Village
	var kinds: Dictionary = {}
	for y: int in range(0, 96, 3):
		for x: int in range(0, 128, 3):
			kinds[main._ground_kind(v.global_position + Vector2(x * 32 + 16, y * 32 + 16))] = true
	_check(kinds.has("pasto") and kinds.has("tierra") and kinds.has("piedra"), "en la región, pasto, tierra y piedra (%s)" % ", ".join(kinds.keys()))
	for id: String in ["step_piedra", "step_tierra", "step_pasto", "step_madera", "swish", "victory"]:
		_check(get_root().get_node("/root/Audio").call("has_sfx", id), "sonido %s" % id)

	_section("Silbido")
	var whiffs: Array = [0]
	main.player.whiff.connect(func(_s: Dictionary) -> void: whiffs[0] += 1)
	Input.action_press(&"attack")
	await _real(0.35)
	Input.action_release(&"attack")
	await _real(0.5)
	_check(whiffs[0] >= 1, "un corte al aire silba")

	_section("Monedas")
	main.go_to("zona1_piso1")
	await _real(0.6)
	var gold_before: int = Progress.run_gold
	main._on_coin(5, main.player.global_position + Vector2(40, 0))
	_check_eq(Progress.run_gold, gold_before + 5, "el oro se suma enseguida")
	_check_eq(main.hud.coins_flying(), 1, "y la moneda vuela al contador")
	_check(main.hud.run_gold_shown() < Progress.run_gold, "el número espera a la moneda")
	var landed: Array = [0]
	main.hud.coin_landed.connect(func(_v: int) -> void: landed[0] += 1)
	await _real(0.9)
	_check_eq(landed[0], 1, "llega y suena")
	_check_eq(main.hud.run_gold_shown(), Progress.run_gold, "y el número sube hasta el total")

	_section("Remate del Capitán")
	main.go_to("zona1_piso1")
	await _real(0.6)
	var cap: CaptainSkeleton = main._spawn("W", main.player.global_position + Vector2(60, 0)) as CaptainSkeleton
	await _real(0.1)
	var coins_before: int = _coins(main.room)
	cap.get_health().set_hp(1)
	# Por la espalda: de frente lo frena el escudo.
	cap.apply_hit(50, cap.global_position * 2.0 - main.player.global_position, 0.0)
	await _real(0.25)
	_check(not cap.visible, "el Capitán se desarma (no queda su dibujo)")
	var bones: Array = main.room.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n is BoneBurst)
	_check(bones.size() == 1 and (bones[0] as BoneBurst).pieces() >= 10, "salen huesos")
	_check(Engine.time_scale < 1.0, "cámara lenta")
	_check(main.hud.get_node_or_null("VictoryBanner") != null, "cartel de victoria")
	_check_eq((main.hud.get_node("VictoryBanner") as VictoryBanner).text, tr("CAPTAIN_DEFEATED"), "que dice quién cayó")
	_check(_coins(main.room) - coins_before >= 6, "el oro salta")
	await _real(1.2)
	_check_eq(Engine.time_scale, 1.0, "y el tiempo vuelve a la normalidad")

	main.queue_free()
	await _real(0.2)
	_finish()


func _coins(n: Node) -> int:
	return n.find_children("*", "", true, false).filter(func(c: Node) -> bool: return c is Coin).size()


func _real(seconds: float) -> void:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
