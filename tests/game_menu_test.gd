extends "res://tests/test_base.gd"
## Menú del jugador (R2.0; desde R3.6b es uno solo, con pestañas): el botón Menú lo abre en la Bolsa (R3.9a: Equipo
## pasó a la pantalla de personaje), Cerrar lo cierra,
## la pestaña Opciones (música, efectos, vibración, FPS) y Volver al título con guardado.
## El menú de desarrollo no tiene botón y solo se abre con DevMode (nunca en el juego exportado).


func _initialize() -> void:
	var main: Main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _frames(3)
	var gm: GameMenu = main.game_menu
	var settings: Node = root.get_node("Settings")

	_section("Menú del jugador")
	_check(gm.get_node_or_null("MenuButton") != null, "botón Menú arriba a la derecha")
	_check(main.menu.find_child("MenuButton", true, false) == null, "el menú de desarrollo ya no tiene botón")
	(gm.get_node("MenuButton") as Button).pressed.emit()
	_check(gm.is_open() and paused, "Menú abre el menú del jugador y pausa")
	_check_eq(main.inventory.current_tab(), "bolsa", "abre en la Bolsa")
	for id: String in ["Close", "Tab_opciones", "Title", "Version"]:
		_check(gm.button(id) != null, "tiene el botón %s" % id)
	gm.button("Close").pressed.emit()
	_check(not gm.is_open() and not paused, "Cerrar cierra y despausa")

	_section("Opciones")
	gm.open()
	gm.button("Tab_opciones").pressed.emit()
	_check(gm.options.is_visible_in_tree(), "la pestaña Opciones muestra las opciones")
	for key: String in ["music_volume", "sfx_volume", "vibration", "show_fps"]:
		_check(gm.options.find_child(key + ("_up" if key.ends_with("volume") else ""), true, false) != null, "opción %s" % key)
	var sfx_before: float = settings.sfx_volume
	gm.options.step(&"sfx_volume", -1)
	_check(is_equal_approx(settings.sfx_volume, maxf(0.0, sfx_before - 0.1)), "el - baja los efectos")
	settings.sfx_volume = sfx_before
	var vib: bool = settings.vibration
	gm.options.toggle(&"vibration")
	_check(settings.vibration != vib, "la vibración se prende y apaga")
	_check(not Haptics.allowed() if not settings.vibration else Haptics.allowed() or settings.reduce_effects, "y Haptics la respeta")
	settings.vibration = vib
	_check(not gm.fps.visible, "los FPS empiezan ocultos")
	gm.options.toggle(&"show_fps")
	_check(gm.fps.visible, "Mostrar FPS los prende")
	gm.options.toggle(&"show_fps")
	_check(not gm.fps.visible, "y los apaga")
	gm.button("Tab_bolsa").pressed.emit()
	_check(gm.is_open() and not gm.options.is_visible_in_tree(), "otra pestaña esconde las opciones y el menú sigue abierto")
	gm.close()
	gm.open_options()
	_check(gm.is_open() and main.inventory.current_tab() == "opciones", "open_options abre directo en Opciones")
	gm.close()

	_section("Menú de desarrollo")
	DevMode.forced = false
	main.menu.open()
	_check(not main.menu.is_open(), "sin DevMode no se abre")
	gm.open()
	for i: int in GameMenu.DEV_TAPS:
		gm.tap_version()
	_check(not main.menu.is_open(), "ni con el gesto oculto")
	gm.close()
	DevMode.forced = true
	gm.open()
	for i: int in GameMenu.DEV_TAPS:
		gm.tap_version()
	_check(main.menu.is_open(), "con DevMode, 5 toques en la versión lo abren")
	main.menu.close()
	DevMode.forced = null
	_check(DevMode.enabled() == OS.has_feature("editor"), "de verdad depende del binario del editor (el exportado no lo tiene)")
	var preset: String = FileAccess.get_file_as_string("res://export_presets.cfg")
	_check(not preset.contains("--dev"), "el export no pasa --dev")

	_section("Volver al título")
	Progress.banked = 4321
	gm.open()
	gm.button("Title").pressed.emit()
	await _frames(4)
	var saved: Dictionary = root.get_node("Save").call("loaded_section", Progress.SAVE_SECTION)
	_check_eq(int(saved.get("oro", -1)), 4321, "guarda antes de salir (la partida queda como la última leída)")
	var boot: Node = null
	for c: Node in root.get_children():
		if c is Boot:
			boot = c
	_check(boot != null, "vuelve a la pantalla de inicio")
	_check(not paused, "sin pausa")
	if boot:
		await _until(func() -> bool: return (boot as Boot).title != null, 8.0)
		_check((boot as Boot).title != null and (boot as Boot).title.button(&"continue").visible == (not Progress.hero.is_empty()), "el título ofrece Continuar si hay personaje")
		boot.queue_free()
	if is_instance_valid(main):
		main.queue_free()
	await _frames(2)
	_finish()


func _frames(n: int) -> void:
	for i: int in n:
		await process_frame


func _until(cond: Callable, seconds: float) -> void:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end and not cond.call():
		await process_frame
