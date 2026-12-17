extends "res://tests/touch_base.gd"
## R3.9a: la pantalla de personaje, con toques de verdad (InputEventScreenTouch por Input, como en el celular).
## El retrato del HUD la abre (con "+N" si hay puntos); Equipo y Atributos; el detalle de lo puesto, de una
## herramienta y de un total; el "+": tocar muestra antes → después, mantener 0,5 s gasta, soltar antes no; el
## festejo del punto; cerrar y volver a caminar. También C y Select/View, el aviso de puntos y el menú de cinco
## pestañas que abre en la Bolsa.
##
## En ventana, tamaño de celular:
##   godot --path . --windowed --resolution 2340x1080 --script res://tests/character_screen_test.gd

var main: Main
var screen: CharacterScreen


func _initialize() -> void:
	Main.ask_for_hero = false
	Main.fresh_start = true
	Main.awakening = false
	Main.points_hint = false
	main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _real(0.6)
	screen = main.character
	Progress.items = [{"id": "espada_corta", "nivel": 2}]
	Progress.equipped = {"arma": 0}
	main.player.refresh_stats()
	main.call("_refresh_hud")

	_section("El retrato del HUD abre Personaje")
	var portrait: HudPortrait = main.hud.portrait
	_check(portrait != null and portrait.is_visible_in_tree(), "el retrato está en el HUD")
	var tr_: Rect2 = portrait.touch_rect()
	_check(tr_.size.x >= 44 and tr_.size.y >= 44, "su área de toque es cómoda (%s)" % tr_.size)
	await _tap(portrait, "el retrato")
	_check(screen.is_open() and paused, "el toque abre la pantalla y pausa")
	_check_eq(screen.current_view(), "equipo", "sin puntos, abre en Equipo")
	_check(not main.inventory.is_open(), "es su propia pantalla, fuera del Menú")

	_section("Equipo: detalle de lo puesto, de una herramienta y de los corazones")
	await _tap(screen.find_child("Slot_arma", true, false), "la fila del arma")
	_check(screen.detail.is_open(), "tocar el arma abre su detalle")
	_check(screen.detail.title_text().contains("+2"), "con el nombre y el nivel (%s)" % screen.detail.title_text())
	await _tap(screen.find_child("DetailOk", true, false), "Listo")
	_check(not screen.detail.is_open() and screen.is_open(), "Listo cierra el detalle y deja la pantalla")
	await _tap(screen.find_child("Tool_cana", true, false), "la caña (sin descubrir)")
	_check(screen.detail.is_open(), "lo no descubierto también se toca")
	await _hold_at(Vector2(40, 330), 0.05)
	await _real(0.1)
	_check(not screen.detail.is_open(), "tocar afuera cierra el detalle")
	await _tap(screen.find_child("Hearts", true, false), "los corazones")
	_check(screen.detail.is_open() and screen.detail.title_text() == tr("CHAR_HEARTS_TITLE") % Progress.max_hearts(), "los corazones explican los pedazos")
	await _tap(screen.find_child("DetailOk", true, false), "Listo")

	_section("Las dos vistas")
	await _tap(screen.find_child("View_atributos", true, false), "Atributos")
	_check_eq(screen.current_view(), "atributos", "el toque cambia a Atributos")
	await _tap(screen.find_child("View_equipo", true, false), "Equipo")
	_check_eq(screen.current_view(), "equipo", "y vuelve a Equipo")
	await _tap(screen.find_child("Close", true, false), "Cerrar")
	_check(not screen.is_open() and not paused, "Cerrar con el dedo cierra y despausa")
	await _walks("después de cerrar Personaje")

	_section("Con puntos: abre en Atributos y el retrato lo dice")
	Progress.points = 2
	main.call("_refresh_hud")
	await _real(0.2)
	_check_eq(main.hud.shown_points(), 2, "el HUD muestra +2 en el retrato")
	await _tap(portrait, "el retrato")
	_check_eq(screen.current_view(), "atributos", "con puntos, abre en Atributos")
	var hint: Label = screen.find_child("HoldHint", true, false)
	_check(hint != null and hint.visible, "la primera vez explica cómo gastar")

	_section("El \"+\": tocar muestra, soltar antes no gasta, mantener gasta")
	var plus: HoldButton = screen.find_child("Plus_fuerza", true, false)
	var before: int = int(Progress.spent.get("fuerza", 0))
	await _tap(plus, "el \"+\" de Fuerza")
	_check_eq(screen.stats.pending, "fuerza", "un toque muestra antes → después")
	_check(screen.stats.preview_text("fuerza").contains("→"), "con la flecha (%s)" % screen.stats.preview_text("fuerza"))
	_check_eq(Progress.points, 2, "y no gasta")
	await _hold(plus, 0.25)
	_check_eq(Progress.points, 2, "soltar a los 0,25 s no gasta")
	_check_eq(int(Progress.spent.get("fuerza", 0)), before, "ni sube la Fuerza")
	await _real(0.3)
	_check(plus.progress == 0.0, "y el anillo se vacía")
	await _hold(plus, 0.7, true)
	_check_eq(Progress.points, 1, "mantener 0,5 s gasta un punto")
	_check_eq(int(Progress.spent.get("fuerza", 0)), before + 1, "y sube la Fuerza")
	_check(not hint.visible, "la explicación ya no sale")
	_check(bool(Progress.story.get(StatsView.SEEN_KEY, false)), "y queda guardado que se vio")
	await _real(0.45)
	_check(screen.stats.counting(), "los números suben contando")
	var cap: Label = screen.stats.row_panel("fuerza").find_child("Cap", true, false)
	_check(cap.visible and cap.text.begins_with(str(before + 1)), "el tope se ve con el valor nuevo (%s)" % cap.text)
	await _real(1.4)
	_check(not screen.stats.counting(), "el festejo termina")
	_check(screen.stats.rows_bottom() <= StatsView.TOTALS_Y - 4, "las filas no se enciman con los totales")
	await _tap(screen.find_child("Plus_agilidad", true, false), "el \"+\" de Agilidad")
	_check(screen.stats.rows_bottom() <= StatsView.TOTALS_Y - 4, "ni con la vista previa de dos efectos (%.0f)" % screen.stats.rows_bottom())

	_section("Los totales: el desglose al tocar")
	await _tap(screen.find_child("Total_dano", true, false), "el total de daño")
	_check(screen.detail.is_open() and screen.detail.body_text().contains("%"), "abre el desglose (%s)" % screen.detail.body_text())
	await _tap(screen.find_child("DetailOk", true, false), "Listo")
	await _tap(screen.find_child("Close", true, false), "Cerrar")
	_check(not screen.is_open(), "cerrada")
	await _walks("después de gastar un punto")

	_section("Teclado y mando")
	_key(KEY_C)
	await _real(0.1)
	_check(screen.is_open(), "C la abre")
	_key(KEY_E)
	await _real(0.1)
	_check_eq(screen.current_view(), "equipo", "E cambia de vista")
	_key(KEY_ESCAPE)
	await _real(0.1)
	_check(not screen.is_open() and not paused, "Esc la cierra")
	_joy(JOY_BUTTON_BACK)
	await _real(0.1)
	_check(screen.is_open(), "Select/View del mando la abre")
	_joy(JOY_BUTTON_B)
	await _real(0.1)
	_check(not screen.is_open(), "B la cierra")
	Progress.points = 1
	main.call("_refresh_hud")
	_joy(JOY_BUTTON_BACK)
	await _real(0.2)
	_check_eq(screen.current_view(), "atributos", "con un punto, el mando abre en Atributos")
	var focused: Control = root.gui_get_focus_owner()
	_check(focused is HoldButton, "con el foco en un \"+\"")
	var spent0: int = Progress.points
	_joy_hold(JOY_BUTTON_A, 0.7)
	await _real(0.8)
	_check_eq(Progress.points, spent0 - 1, "mantener A gasta el punto")
	await _real(0.1)
	var f2: Control = root.gui_get_focus_owner()
	_check(f2 is Button and not (f2 is HoldButton), "sin puntos, el foco vuelve a la pestaña (%s)" % (f2.name if f2 else "nada"))
	_joy(JOY_BUTTON_B)
	await _real(0.2)
	_check(not screen.is_open(), "B la cierra")
	_section("Tocar Menú enseguida después de cerrar Personaje")
	main.open_character("equipo")
	await _real(0.3)
	await _tap(screen.find_child("Close", true, false), "Cerrar")
	await _tap(main.game_menu.get_node("MenuButton"), "el botón Menú, enseguida")
	_check(main.inventory.is_open(), "el menú abre (el desliz de salida ya no ataja el toque)")
	main.inventory.close()
	await _real(0.3)

	_section("El aviso de puntos lleva a Atributos")
	Main.points_hint = true
	Progress.points = 1
	Progress.story["aviso_puntos"] = 0
	main.check_points_hint()
	_check(main.dialog.is_open(), "sale el aviso")
	_check(tr("POINTS_HINT").length() > 0, "que dice dónde está el retrato")
	await _real(0.6)
	var go: Button = null
	for b: Node in main.dialog.find_children("*", "Button", true, false):
		if (b as Button).text == tr("POINTS_HINT_GO"):
			go = b
	await _tap(go, "Repartir, en el aviso")
	await _real(0.2)
	_check(screen.is_open() and screen.current_view() == "atributos", "el aviso abre Personaje en Atributos")
	await _tap(screen.find_child("Close", true, false), "Cerrar")
	Main.points_hint = false
	await _real(0.4)

	_section("El Menú: cinco pestañas, abre en la Bolsa")
	var inv: InventoryPanel = main.inventory
	await _tap(main.game_menu.get_node("MenuButton"), "el botón Menú")
	_check(inv.is_open(), "abre el menú")
	_check_eq(inv.current_tab(), "bolsa", "en la Bolsa")
	var tabs: Array = MenuArt.data()["pestanas"]
	_check_eq(tabs.size(), 5, "cinco pestañas")
	_check(not tabs.has("equipo"), "sin Equipo")
	for id: String in tabs:
		await _tap(inv.find_child("Tab_" + id, true, false), "la pestaña " + id)
		_check_eq(inv.current_tab(), id, "el toque cambia a " + id)
	inv.open_tab("puntos")
	await _real(0.2)
	_check(not inv.is_open() and screen.is_open() and screen.current_view() == "atributos", "un pedido viejo de \"puntos\" va a Personaje")
	screen.close()
	await _real(0.2)

	_section("Personaje se cierra al reiniciar")
	main.open_character("equipo")
	await _real(0.1)
	main.restart()
	await _real(0.3)
	_check(not screen.is_open() and not paused, "restart la cierra")

	main.queue_free()
	await _real(0.1)
	_finish()


## Apoya el dedo en el control, lo deja `seconds` y lo levanta. Con `check_ring`, mira que el anillo se llene.
func _hold(c: Control, seconds: float, check_ring: bool = false) -> void:
	var at: Vector2 = _screen_of(c)
	_touch(at, true)
	await _real(minf(seconds, 0.3))
	if check_ring and c is HoldButton:
		_check((c as HoldButton).progress > 0.2, "el anillo se va llenando (%.2f)" % (c as HoldButton).progress)
	if seconds > 0.3:
		await _real(seconds - 0.3)
	_touch(at, false)
	await _real(0.08)


func _key(code: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = true
	Input.parse_input_event(e)
	var u := e.duplicate() as InputEventKey
	u.pressed = false
	Input.parse_input_event(u)


func _joy_hold(button: JoyButton, seconds: float) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = button
	e.pressed = true
	Input.parse_input_event(e)
	await _real(seconds)
	var u := e.duplicate() as InputEventJoypadButton
	u.pressed = false
	Input.parse_input_event(u)


func _joy(button: JoyButton) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = button
	e.pressed = true
	Input.parse_input_event(e)
	var u := e.duplicate() as InputEventJoypadButton
	u.pressed = false
	Input.parse_input_event(u)


## El joystick: apoya el dedo en la mitad izquierda y lo arrastra; el jugador tiene que moverse.
func _walks(when: String) -> void:
	var scale: float = root.get_final_transform().get_scale().x
	var vis: Vector2 = root.get_visible_rect().size
	var base: Vector2 = root.get_final_transform() * Vector2(vis.x * 0.22, vis.y * 0.62)
	var best: float = 0.0
	for dir: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.UP]:
		var from: Vector2 = main.player.global_position
		_touch(base, true)
		await _real(0.03)
		var d := InputEventScreenDrag.new()
		d.index = 0
		d.position = base + dir * 30.0 * scale
		d.relative = dir * 30.0 * scale
		Input.parse_input_event(d)
		await _real(0.35)
		_touch(base + dir * 30.0 * scale, false)
		await _real(0.15)
		best = maxf(best, main.player.global_position.distance_to(from))
		if best > 8.0:
			break
	_check(best > 8.0, "%s, el jugador vuelve a moverse (%.0f px)" % [when, best])
