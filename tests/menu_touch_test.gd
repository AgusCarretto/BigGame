extends "res://tests/test_base.gd"
## Arreglo urgente de la 0.19.2: el menú del jugador con el dedo. En el celular solo respondía el personaje de Equipo
## (prueba la espada al apretar); pestañas, Cerrar y los demás botones (que se aprietan al soltar) no hacían nada.
##
## Todo con toques de verdad: InputEventScreenTouch por Input, que (como en el celular) genera también el clic emulado,
## a la posición en pantalla de cada botón. Abrir con el botón Menú, recorrer las seis pestañas, el "+" con Cancelar y
## Confirmar, tomar una poción, cerrar desde cada pestaña y volver a moverse con el joystick. Recién empezada la
## partida, con puntos sin repartir y después de aprender el dash.
##
## En headless la ventana es fija; para verlo en tamaño de celular:
##   godot --path . --windowed --resolution 2340x1080 --script res://tests/menu_touch_test.gd

var main: Main
var inv: InventoryPanel


func _initialize() -> void:
	Main.ask_for_hero = false
	Main.fresh_start = true
	Main.awakening = false
	# El aviso de puntos se prueba aparte (sale solo cada medio segundo; en una ventana está prendido).
	Main.points_hint = false
	main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _real(0.6)
	inv = main.inventory
	print("  pantalla %s, escala %s" % [root.size, root.get_final_transform().get_scale()])

	_section("Recién empezada: abrir, las seis pestañas y cerrar")
	_check_eq(Progress.points, 0, "sin puntos")
	_check(not main.player.can_dash(), "sin el dash")
	await _open_by_touch()
	_check_eq(inv.current_tab(), "equipo", "abre en Equipo")
	var still: Vector2 = main.player.global_position
	await _tap(inv.find_child("Stage", true, false), "el personaje")
	_check(inv.is_open(), "tocar al personaje no cierra ni traba nada")
	for id: String in MenuArt.data()["pestanas"]:
		await _tap(inv.find_child("Tab_" + id, true, false), "la pestaña " + id)
		_check_eq(inv.current_tab(), id, "el toque cambia a " + id)
	_check(main.player.global_position == still and main.player.state == Player.State.FREE and main.player.move_input == Vector2.ZERO, "debajo del menú, el jugador no camina ni ataca con esos toques")
	await _close_by_touch()
	await _walks("recién empezada")

	_section("Cerrar desde cada pestaña")
	for id: String in MenuArt.data()["pestanas"]:
		await _open_by_touch()
		await _tap(inv.find_child("Tab_" + id, true, false), "la pestaña " + id)
		_check_eq(inv.current_tab(), id, "en " + id)
		await _close_by_touch()
	await _walks("después de cerrar desde cada pestaña")

	_section("Con puntos: el \"+\", Cancelar y Confirmar")
	Progress.points = 2
	inv.update_badge()
	await _open_by_touch()
	await _tap(inv.find_child("SpendPoints", true, false), "Repartir puntos")
	_check(inv.equip.points_view, "el toque abre la vista de puntos")
	await _tap(inv.find_child("Plus_fuerza", true, false), "el \"+\" de Fuerza")
	_check_eq(inv.equip.pending, "fuerza", "el \"+\" abre la vista previa")
	await _tap(inv.find_child("PointsCancel", true, false), "Cancelar")
	_check_eq(inv.equip.pending, "", "Cancelar vuelve a las tarjetas")
	_check_eq(Progress.points, 2, "y no gasta")
	await _tap(inv.find_child("Plus_fuerza", true, false), "el \"+\" de Fuerza otra vez")
	await _tap(inv.find_child("PointsConfirm", true, false), "Confirmar")
	_check_eq(int(Progress.spent["fuerza"]), 1, "Confirmar sube la Fuerza")
	_check_eq(Progress.points, 1, "y gasta un punto")
	await _tap(inv.find_child("PointsDone", true, false), "Listo")
	_check(not inv.equip.points_view, "Listo vuelve a lo puesto")
	await _tap(inv.find_child("Tab_bolsa", true, false), "la Bolsa")
	_check_eq(inv.current_tab(), "bolsa", "con puntos, las pestañas también andan")
	await _close_by_touch()
	await _walks("con un punto sin repartir")

	_section("El aviso de puntos sale justo mientras el dedo está en Menú")
	Main.points_hint = true
	Progress.story["aviso_puntos"] = 0
	var menu_b: Button = main.game_menu.get_node("MenuButton")
	var at: Vector2 = _screen_of(menu_b)
	_touch(at, true)
	await _real(0.05)
	main.check_points_hint()
	_check(main.dialog.is_open(), "el aviso sale con el dedo apoyado")
	_touch(at, false)
	await _real(0.1)
	_check(not inv.is_open(), "el menú no queda abierto debajo del cartel")
	var go: Button = null
	for b: Node in main.dialog.find_children("*", "Button", true, false):
		if (b as Button).text == tr("POINTS_HINT_GO"):
			go = b
	await _tap(go, "Repartir, en el aviso")
	_check(not main.dialog.is_open() and inv.is_open() and paused, "el aviso lleva al menú, con el juego en pausa")
	_check(inv.equip.points_view, "directo a los puntos")
	await _real(0.4)
	await _tap(inv.find_child("Tab_diario", true, false), "el Diario")
	_check_eq(inv.current_tab(), "diario", "las pestañas andan")
	await _close_by_touch()
	Main.points_hint = false
	await _walks("después del aviso")

	_section("Tomar una poción")
	Progress.potions = 2
	main.player.potions = 2
	main.player.get_health().apply_damage(Hearts.QUARTER * 2, main.player.global_position + Vector2.RIGHT)
	await _real(1.2)
	var hp: int = main.player.get_health().hp
	await _open_by_touch()
	await _tap(inv.find_child("Tab_bolsa", true, false), "la Bolsa")
	var cell: int = -1
	for i: int in inv.bag.cells.size():
		if str((inv.bag.cells[i] as Dictionary).get("tipo", "")) == "pocion":
			cell = i
	_check(cell >= 0, "la poción está en la Bolsa")
	await _tap(inv.find_child("Cell_%d" % cell, true, false), "la poción")
	await _tap(inv.find_child("DrinkPotion", true, false), "Tomar")
	await _real(0.3)
	_check(not inv.is_open() and not paused, "Tomar cierra el menú")
	_check_eq(main.player.potions, 1, "gasta una poción")
	_check(main.player.get_health().hp > hp, "y cura (%d → %d)" % [hp, main.player.get_health().hp])
	await _walks("después de la poción")

	_section("Después de aprender el dash")
	Progress.learn_skill("dash")
	main.player.refresh_stats()
	await _real(0.1)
	_check(main.player.can_dash(), "el dash aprendido")
	await _open_by_touch()
	for id: String in MenuArt.data()["pestanas"]:
		await _tap(inv.find_child("Tab_" + id, true, false), "la pestaña " + id)
		_check_eq(inv.current_tab(), id, "con el dash, el toque cambia a " + id)
	await _close_by_touch()
	await _walks("con el dash")
	var dodge: TouchScreenButton = null
	for b: Node in main.controls.get_children():
		if b is TouchScreenButton and (b as TouchScreenButton).action == &"dodge":
			dodge = b
	_check(dodge != null and dodge.visible, "el botón del dash se ve")
	if dodge:
		_touch(root.get_final_transform() * (main.controls.get_final_transform() * dodge.position), true, 1)
		await _real(0.05)
		_check_eq(main.player.state, Player.State.DODGE, "y tocarlo esquiva")
		_touch(root.get_final_transform() * (main.controls.get_final_transform() * dodge.position), false, 1)
		await _real(0.5)
	await _open_by_touch()
	await _close_by_touch()
	await _walks("después de esquivar")

	main.queue_free()
	await _real(0.1)
	_finish()


# --- Toques ---

## Dónde está el centro de un control en la ventana: los píxeles en que llega el toque del celular.
func _screen_of(c: Control) -> Vector2:
	return root.get_final_transform() * (c.get_global_transform_with_canvas() * (c.size / 2.0))


func _touch(at: Vector2, pressed: bool, index: int = 0) -> void:
	var t := InputEventScreenTouch.new()
	t.index = index
	t.position = at
	t.pressed = pressed
	Input.parse_input_event(t)


## Apoya y levanta el dedo en el centro del control.
func _tap(c: Control, what: String) -> void:
	if c == null or not c.is_visible_in_tree():
		_check(false, "%s está a la vista" % what)
		return
	var at: Vector2 = _screen_of(c)
	_touch(at, true)
	await _real(0.05)
	# Diagnóstico: dónde cayó el dedo, si no es el control (en una ventana, el cursor del sistema también mueve el hover).
	var over: Control = root.gui_get_hovered_control()
	if over != c and not (over != null and c.is_ancestor_of(over)):
		print("    (el dedo en %s cayó en %s)" % [what, str(root.get_path_to(over)) if over else "nada"])
	_touch(at, false)
	await _real(0.08)


func _open_by_touch() -> void:
	var menu_b: Button = main.game_menu.get_node("MenuButton")
	await _tap(menu_b, "el botón Menú")
	_check(inv.is_open() and paused, "el toque en Menú abre el menú y pausa")
	await _real(0.4)


func _close_by_touch() -> void:
	var from: String = inv.current_tab()
	await _tap(inv.find_child("Close", true, false), "Cerrar")
	_check(not inv.is_open() and not paused, "Cerrar con el dedo cierra el menú desde %s" % from)
	await _real(0.3)


## El joystick: apoya el dedo en la mitad izquierda y lo arrastra; el jugador tiene que moverse en alguna dirección.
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
	_check(best > 8.0, "%s, el jugador vuelve a moverse con el joystick (%.0f px)" % [when, best])
	_check_eq(main.player.move_input, Vector2.ZERO, "y al soltar el dedo se queda quieto")


func _real(seconds: float) -> void:
	await create_timer(seconds, true, false, true).timeout
