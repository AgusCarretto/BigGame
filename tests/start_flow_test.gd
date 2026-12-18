extends "res://tests/test_base.gd"
## @lento
## El inicio del juego: carga con barra → título (día o noche según la partida guardada, con partículas; Continuar
## solo si hay partida) → prólogo (5 cuadros con voz en los dos idiomas, subtítulos y "Saltar") → creación del
## personaje en tu casa → el despertar: piedritas y Simón en el cuadro de diálogo.


func _initialize() -> void:
	_section("carga")
	var boot: Boot = load("res://game/start/boot.tscn").instantiate()
	root.add_child(boot)
	await process_frame
	_check(boot.loading != null and boot.loading.find_child("Logo", true, false) != null, "pantalla de carga con el logo")
	await _until(func() -> bool: return boot.title != null, 8.0)
	_check(boot.title != null, "termina la carga y aparece el título")
	_check(boot.loading == null, "la carga se va")

	_section("título")
	var t: TitleScreen = boot.title
	_check(not t.night, "partida nueva: de día")
	_check(t.find_child("Pollen", true, false) is CPUParticles2D, "con polen")
	_check(not t.button(&"continue").visible, "sin partida guardada no hay Continuar")
	var night := TitleScreen.new()
	night.setup(22.0, true)
	root.add_child(night)
	await process_frame
	_check(night.night and night.find_child("Fireflies", true, false) is CPUParticles2D, "a las 22: de noche, con luciérnagas")
	_check(night.button(&"continue").visible, "con partida guardada aparece Continuar")
	night.button(&"new").pressed.emit()
	_check(night.is_confirming(), "Nueva partida con una guardada pide confirmación")
	night.queue_free()
	var plain := TitleScreen.new()
	_check_eq(plain.night, false, "y de día por defecto")
	plain.free()

	_section("opciones")
	var settings: Node = root.get_node_or_null("Settings")
	var opts: OptionsPanel = t.options()
	t.button(&"options").pressed.emit()
	_check(opts.visible, "Opciones abre el panel")
	if settings:
		var before: float = settings.music_volume
		opts.step(&"music_volume", -1)
		_check(is_equal_approx(settings.music_volume, maxf(0.0, before - 0.1)), "el - baja la música un 10%%")
		_check_eq(opts.value_text(&"music_volume"), "%d%%" % roundi(settings.music_volume * 100.0), "y lo muestra")
		settings.music_volume = before
	opts.close()
	_check(not opts.visible, "Volver lo cierra")

	_section("prólogo")
	boot.start_new()
	await process_frame
	var pr: Prologue = boot.prologue
	_check(pr != null, "Nueva partida empieza el prólogo")
	_check_eq(pr.frame_count(), 5, "5 planos")
	_check(pr.skip_visible(), "Saltar está a la vista")
	await _real(0.6)
	_check(pr.index == 0, "arranca en el primer plano")
	for i: int in pr.frame_count():
		for layer: Dictionary in pr.data["planos"][i]["capas"]:
			_check(ResourceLoader.exists(layer["imagen"]), "plano %d: imagen" % (i + 1))
	var ended: Array = [false]
	pr.finished.connect(func() -> void: ended[0] = true)
	pr.skip()
	# R3.11b: con el logo quieto, los shaders de la casa se compilan en una vista que no se ve (ShaderWarmup).
	await _until(func() -> bool: return not is_instance_valid(boot) or bool(boot.get("_warmed")), 1.1)
	_check(is_instance_valid(boot) and bool(boot.get("_warmed")), "durante el logo se precalientan los shaders de la casa")
	_check(is_instance_valid(boot) and boot.find_children("*", "ShaderWarmup", true, false).is_empty(), "y la vista del precalentado se suelta")
	await _until(func() -> bool: return ended[0], 1.4)
	_check(ended[0], "Saltar termina el prólogo con un fundido")
	# R3.11b: desde el último plano (o al saltar), Boot precarga de a poco las texturas de la casa.
	_check_eq(EntryPreload.place(), "casa", "mientras se ve el logo, la casa se precarga")
	_check(EntryPreload.held() > 0, "y ya hay texturas cargadas (%d)" % EntryPreload.held())

	_section("creación y despertar")
	Main.ask_for_hero = true
	await _until(func() -> bool: return root.get_children().any(func(n: Node) -> bool: return n is Main), 5.0)
	var main: Main = root.get_children().filter(func(n: Node) -> bool: return n is Main)[0]
	await _real(0.6)
	_check_eq(main.room_id, "casa", "se arranca en tu casa")
	_check(main.creation.is_open(), "con la creación de personaje abierta")
	_check_eq(Progress.level, 1, "partida nueva: nivel 1")
	main.creation.pick_body("chica")
	main.creation.set_hero_name("Agus")
	main.creation.confirm()
	await _until(func() -> bool: return main.dialog.is_open(), 6.0)
	_check(main.dialog.is_open(), "después de crearla, Simón habla")
	_check_eq(EntryPreload.held(), 0, "creado el personaje, la precarga se suelta (la casa ya las usa)")
	_check_eq(main.dialog.speaker(), tr("NPC_SIMON"), "es Simón")
	_check(main.dialog.has_portrait(), "con su retrato")
	_check_eq(main.dialog.text(), tr("WAKE_1_GIRL") % "Agus", "Dormilona, con el nombre")
	main.dialog.press(0)
	_check_eq(main.dialog.text(), tr("WAKE_2"), "segunda frase")
	main.dialog.press(0)
	_check_eq(main.dialog.text(), tr("WAKE_3"), "tercera frase")
	_check_eq(main.dialog.option_texts(), [tr("WAKE_GO")] as Array[String], "y termina con Dale")
	main.dialog.press(0)
	_check(not main.dialog.is_open() and not Main.awakening, "listo: a jugar")

	Main.ask_for_hero = false
	main.queue_free()
	await _real(0.2)
	_finish()


func _until(cond: Callable, seconds: float) -> void:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end and not cond.call():
		await process_frame


func _real(seconds: float) -> void:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
