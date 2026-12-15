extends "res://tests/test_base.gd"
## R3.7c: el dash aprendido (data/habilidades.json, docs/decisiones-r3.7.md). Bloqueado al empezar (ni el botón ni los
## textos lo nombran), se aprende al vencer al enemigo del dato (el Gusano de Roca), con su escena y su práctica; los
## números (0,15 s invulnerable, 1 s de recarga, sin encadenar) y que encadenarlos no evita todo el daño; la Agilidad
## acorta la recarga; y una partida de antes de R3.7c se descarta.


func _initialize() -> void:
	_section("datos")
	var d: Dictionary = CombatData.player()["dodge"]
	_check(is_equal_approx(float(d["invuln"]), 0.15), "invulnerable 0,15 s")
	_check(is_equal_approx(float(d["cooldown"]), 1.0), "recarga de 1 s")
	_check(float(d["invuln"]) < float(d["duration"]), "la invulnerabilidad dura menos que el dash")
	_check_eq(Skills.taught_by("gusano_grande"), "dash", "lo enseña el Gusano de Roca")
	var cfg: Dictionary = Skills.cfg()
	cfg["dash"]["aprende_al_vencer"] = "capitan"
	_check_eq(Skills.taught_by("capitan"), "dash", "el momento se cambia desde el dato")
	_check_eq(Skills.taught_by("gusano_grande"), "", "y deja de ser el gusano")
	cfg["dash"]["aprende_al_vencer"] = "gusano_grande"

	_section("textos de antes: no lo nombran")
	for key: String in ["NOW_BAT", "STORY_BAT_HINT", "STORY_Z1_17", "NOW_BAT_SHORT"]:
		for loc: String in ["es", "en"]:
			TranslationServer.set_locale(loc)
			var t: String = tr(key).to_lower()
			_check(not t.contains("esquiv") and not t.contains("dodg") and not t.contains("dash"), "%s (%s) no nombra el esquive" % [key, loc])
	TranslationServer.set_locale("es")

	_section("partida de antes del dash")
	Progress.new_game()
	Progress.discarded_old = false
	Progress.from_dict({"oro": 30, "habilidades": [], "personaje": {"cuerpo": "chica", "nombre": "Ana"}, "v": 3})
	_check(Progress.discarded_old, "una partida v3 se descarta con aviso")
	Progress.discarded_old = false
	Progress.new_game()
	Progress.learn_skill("dash")
	Progress.from_dict(Progress.to_dict())
	_check(Progress.has_skill("dash"), "lo aprendido se guarda")
	Progress.from_dict({"habilidades": ["dash", "volar", 3], "v": Progress.PARTIDA_V})
	_check_eq(Progress.skills, ["dash"], "solo habilidades que existen")

	_section("bloqueado al empezar")
	Progress.new_game()
	Progress.hero = {"cuerpo": "chico", "nombre": "Agus"}
	Progress.story = {"etapa": "libre", "aviso_puntos": 1}
	var main: Main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _frames(4)
	main.go_to("aldea")
	await _real(0.8)
	main.dialog.close()
	var p: Player = main.player
	# En la plaza: lugar abierto para las marcas de la práctica.
	p.global_position = (main.room as Village).plaza_spawn() + Vector2(0, 40)
	p.reset_physics_interpolation()
	await _real(0.2)
	_check(not p.can_dash(), "no se sabe")
	p.try_dodge()
	_check(p.state != Player.State.DODGE, "el botón no hace nada")
	await _frames(2)
	_check(not main.controls.button_rects().has(&"dodge"), "y su botón táctil no se ve")
	_check(not Progress.player_stats()["dash"], "ni figura en las stats")
	_check(Attributes.effects("agilidad").size() == 2, "la Agilidad no nombra la recarga del dash")

	_section("la escena: la mochila, la nota y la práctica")
	main.call("_teach_skill", "dash", p.global_position + Vector2(30, 0))
	await _until(func() -> bool: return main.dialog.is_open(), 3.0)
	_check(main.dialog.is_open() and main.dialog.text() == tr("DASH_SCENE_1"), "sale la escena")
	_check(main.room.find_child("AdventurerPack", true, false) != null, "con la mochila vieja en el piso")
	_check(not Progress.has_skill("dash"), "todavía no lo sabe")
	main.dialog.press(0)
	main.dialog.press(0)
	_check_eq(main.dialog.text(), tr("DASH_SCENE_3"), "tres líneas")
	main.dialog.press(0)
	await _frames(2)
	_check(Progress.has_skill("dash"), "aprendido")
	_check(p.can_dash(), "el jugador lo tiene")
	_check(main.controls.button_rects().has(&"dodge"), "el botón aparece")
	await physics_frame
	await physics_frame
	var lesson: DashLesson = main.lesson
	_check(lesson != null and is_instance_valid(lesson) and lesson.marks.size() == 3, "y tres marcas para practicar")
	var dir: Vector2 = (lesson.marks[1] - lesson.marks[0]).normalized()
	var all_lit: Array = [false]
	lesson.finished.connect(func() -> void: all_lit[0] = lesson.lit_count() == 3)
	for i: int in 3:
		if all_lit[0]:
			break
		# Un dash de verdad que cruza la marca: desde un poco antes, hacia donde siguen las marcas.
		await _until(func() -> bool: return p.dodge_cooldown().ready() and p.state == Player.State.FREE, 1.5)
		p.global_position = lesson.to_global(lesson.marks[i]) - dir * 20.0
		p.reset_physics_interpolation()
		p.move_input = dir
		p.try_dodge()
		p.move_input = Vector2.ZERO
		await _real(0.3)
	_check(all_lit[0], "cruzarlas con el dash las enciende")
	_check_eq(int(Progress.story.get("dash_practica", 0)), 1, "y la práctica queda hecha")

	_section("números: invulnerable, recarga, sin encadenar")
	await _real(1.1)
	p.get_health().set_hp(p.get_health().max_hp)
	p.get_health().make_invulnerable(0.0)
	await _real(0.1)
	p.try_dodge()
	_check(p.state == Player.State.DODGE, "sale el dash")
	_check(not p.take_hit(10, p.global_position + Vector2.LEFT), "al empezar, invulnerable")
	_check(p.dodge_cooldown().progress() < 0.2, "la recarga se ve en el botón (progreso %.2f)" % p.dodge_cooldown().progress())
	await _real(0.25)
	p.try_dodge()
	_check(p.state != Player.State.DODGE, "sin encadenar: otro dash recién con la recarga")
	_check(p.take_hit(10, p.global_position + Vector2.LEFT), "pasado 0,15 s, el golpe entra")
	await _real(1.0)
	p.try_dodge()
	_check(p.state == Player.State.DODGE, "al segundo, otro")

	_section("encadenar no evita todo el daño")
	await _real(1.1)
	p.get_health().set_hp(p.get_health().max_hp)
	var hits: int = 0
	var end: int = Time.get_ticks_msec() + 3000
	while Time.get_ticks_msec() < end:
		p.try_dodge()
		if p.take_hit(5, p.global_position + Vector2.LEFT):
			hits += 1
			p.get_health().set_hp(p.get_health().max_hp)
			p.get_health().make_invulnerable(0.0)
		await physics_frame
	_check(hits >= 3, "apretando el dash sin parar, en 3 s igual entran %d golpes" % hits)

	_section("la Agilidad acorta la recarga")
	var base: float = p.dash_cooldown()
	Progress.points = 10
	for i: int in 10:
		Progress.spend("agilidad")
	p.refresh_stats()
	_check(p.dash_cooldown() < base, "con Agilidad, menos recarga (%.2f s)" % p.dash_cooldown())
	_check(p.dash_cooldown() >= base * (1.0 - float(Attributes.effect("recarga_dash")["tope"])) - 0.001, "con tope")
	_check(Attributes.effects("agilidad").size() == 3, "y la Agilidad ya nombra la recarga del dash")
	main.queue_free()
	await _frames(2)
	_finish()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _real(seconds: float) -> void:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame


func _until(cond: Callable, seconds: float) -> void:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end and not cond.call():
		await process_frame
