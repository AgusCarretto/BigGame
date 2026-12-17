extends "res://tests/touch_base.gd"
## R3.9b: los momentos de premio, con toques de verdad.
## Pedazo: en pausa, el héroe lo alza, la música se agacha; un toque antes de 1 s no lo saltea y después sí; termina
## solo. Corazón (cuarto pedazo): la cámara se acerca, el HUD muestra el lugar nuevo recién al final y los llena uno a
## uno; todo vuelve a su lugar. Cerrar a mitad: el premio ya estaba guardado y no se repite. Nivel: varios juntos
## son un solo festejo, sin pausa, y el "+N" aparece cuando el punto llega al retrato.
##   godot --headless --path . --script res://tests/rewards_test.gd
## @tiempo 120

var main: Main


func _initialize() -> void:
	Main.ask_for_hero = false
	Main.fresh_start = true
	Main.awakening = false
	Main.points_hint = false
	main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _real(0.6)
	var save: Node = root.get_node("/root/Save")
	var audio: Node = root.get_node_or_null("/root/Audio")
	var hearts0: int = Progress.max_hearts()

	_section("Un pedazo: en pausa y se saltea recién después de 1 s")
	main.give_heart("z1_reina")
	await _frames(2)
	var r: RewardScene = main.reward
	_check(r != null and r.kind == RewardScene.Kind.PIECE, "empieza el festejo del pedazo")
	_check(paused, "el juego queda en pausa")
	_check(main.player.get_visual().anim == "spellcast", "el héroe lo alza")
	_check(audio == null or float(audio.call("ducked_db")) < -1.0, "la música se agacha")
	var saved: Dictionary = save.call("loaded_section", "partida")
	_check((saved.get("pedazos", []) as Array).has("z1_reina"), "ya está guardado antes de festejar")
	await _real(0.4)
	await _hold_at(Vector2(320, 200), 0.05)
	_check(is_instance_valid(r) and not r.is_done(), "un toque antes de 1 s no lo saltea")
	await _real(0.7)
	await _hold_at(Vector2(320, 200), 0.05)
	_check(not is_instance_valid(r) or r.is_done(), "después de 1 s, un toque lo saltea")
	_check(not paused, "y el juego sigue")
	_check(main.player.get_visual().process_mode == Node.PROCESS_MODE_INHERIT, "el héroe vuelve a pausarse con el juego")
	await _real(1.0)
	_check(audio == null or float(audio.call("ducked_db")) > -0.5, "la música vuelve")
	_check_eq(Progress.max_hearts(), hearts0, "un pedazo no suma corazón")

	_section("Un pedazo entero, sin saltear: termina solo")
	main.give_heart("z1_gemelos")
	await _frames(2)
	r = main.reward
	_check(r != null, "empieza")
	var length: float = r.length() if r else 0.0
	_check(length >= 2.0 and length <= 3.0, "dura unos 2,5 s (%.2f)" % length)
	await _real(length + 0.3)
	_check(not is_instance_valid(main.reward) and not paused, "termina solo y suelta la pausa")

	_section("Dos premios seguidos esperan su turno")
	main.give_heart("z1_estanque")
	main.give_heart("z1_minas")
	await _frames(2)
	r = main.reward
	_check(r != null and r.kind == RewardScene.Kind.PIECE, "primero el pedazo")
	_check_eq(main.hud.shown_hearts(), hearts0, "el HUD todavía no muestra el corazón nuevo")
	await _real(1.1)
	main.skip_reward()
	var heart: RewardScene = null
	for i: int in 20:
		await _real(0.1)
		if is_instance_valid(main.reward) and main.reward != r:
			heart = main.reward
			break
	_check(heart != null and heart.kind == RewardScene.Kind.HEART and heart.from_pieces, "después, el corazón (cuarto pedazo)")
	if heart:
		var hl: float = heart.length()
		_check(hl >= 4.0 and hl <= 5.6, "dura unos 5 s (%.2f)" % hl)
		await _real(1.0)
		_check(main.camera.zoom.x > 1.5, "la cámara se acerca (%.2f)" % main.camera.zoom.x)
		_check_eq(main.hud.shown_hearts(), hearts0, "el lugar nuevo aparece recién cuando llega")
		_check(main.player.get_health().max_hp == Hearts.hp_of(hearts0 + 1), "la vida ya es la nueva (se guardó)")
		await _real(hl - 1.0 + 0.3)
		_check(not is_instance_valid(heart), "termina solo")
		_check_eq(main.hud.shown_hearts(), hearts0 + 1, "el HUD muestra el corazón nuevo")
		_check_eq(main.hud.shown_quarters(), (hearts0 + 1) * Hearts.PER_HEART, "y todos llenos")
		_check_eq(main.camera.zoom.x, 1.0, "la cámara vuelve")
		_check(not main.hud.hearts_held(), "el HUD vuelve a seguir la vida")
		_check(not paused, "y el juego sigue")

	_section("El de un jefe espera al cartel del remate; cerrar a mitad no lo pierde ni lo repite")
	var hearts1: int = Progress.max_hearts()
	VictoryBanner.show_on(main.hud, "Zona 1 completada")
	main.give_heart("z1_rey", true)
	await _real(1.0)
	_check(not is_instance_valid(main.reward), "con el cartel a la vista, el festejo espera")
	for i: int in 40:
		await _real(0.1)
		if is_instance_valid(main.reward):
			break
	_check(main.hud.get_children().all(func(n: Node) -> bool: return not n is VictoryBanner), "el cartel ya se fue")
	r = main.reward
	_check(r != null and r.kind == RewardScene.Kind.HEART and not r.from_pieces, "el corazón entero de un jefe")
	await _real(1.5)
	saved = save.call("loaded_section", "partida")
	_check((saved.get("corazones_enteros", []) as Array).has("z1_rey"), "ya estaba guardado")
	main.queue_free()
	await _frames(3)
	_check(not paused, "cerrar en pleno festejo no deja la pausa puesta")
	main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _real(0.6)
	_check_eq(Progress.max_hearts(), hearts1 + 1, "al volver, el corazón está")
	_check_eq(Progress.heart_whole.count("z1_rey"), 1, "una sola vez")
	main.give_heart("z1_rey", true)
	await _frames(3)
	_check(not is_instance_valid(main.reward), "dárselo otra vez no festeja nada")
	_check_eq(main.hud.shown_hearts(), hearts1 + 1, "y el HUD lo muestra")

	_section("Nivel: varios juntos, un solo festejo, sin pausa")
	var lvl: int = Progress.level
	var pts: int = Progress.points
	main.gain_xp(Progress.xp_to_next() * 3 + 10)
	await _frames(2)
	var fxs: Array = main.player.get_children().filter(func(n: Node) -> bool: return n is LevelUpFx)
	_check_eq(fxs.size(), 1, "un solo festejo para %d niveles" % (Progress.level - lvl))
	_check(Progress.level >= lvl + 2, "subió varios niveles (%d → %d)" % [lvl, Progress.level])
	_check(not paused, "no pausa")
	_check_eq(main.hud.portrait.points, pts, "el \"+N\" espera al punto que vuela")
	saved = save.call("loaded_section", "partida")
	_check_eq(int(saved.get("nivel", 0)), Progress.level, "el nivel ya está guardado")
	await _real(0.5)
	main.gain_xp(Progress.xp_to_next() + 1)
	await _frames(2)
	fxs = main.player.get_children().filter(func(n: Node) -> bool: return n is LevelUpFx)
	_check_eq(fxs.size(), 1, "otro nivel mientras dura: el mismo festejo")
	_check_eq((fxs[0] as LevelUpFx).level if not fxs.is_empty() else 0, Progress.level, "con el número nuevo")
	await _real(1.6)
	_check_eq(main.hud.portrait.points, Progress.points, "el punto llegó: el retrato muestra +%d" % Progress.points)
	_check(main.player.get_children().filter(func(n: Node) -> bool: return n is LevelUpFx).is_empty(), "y el festejo terminó (≤ 1,5 s más)")

	_section("Reducir efectos: sin destellos")
	var settings: Node = root.get_node_or_null("/root/Settings")
	if settings:
		settings.set("reduce_effects", true)
	Progress.heart_whole.erase("z1_rey")
	main.give_heart("z1_rey", true)
	await _frames(2)
	r = main.reward
	_check(r != null and r.reduce_flashes, "el festejo sabe que no tiene que destellar")
	main.skip_reward()
	await _real(1.2)
	main.skip_reward()
	await _frames(3)
	if settings:
		settings.set("reduce_effects", false)
	_check(not paused, "todo vuelve")

	main.queue_free()
	await _frames(2)
	_finish()
