extends "res://tests/touch_base.gd"
## @lento
## R3.11b, con toques de verdad (tests/touch_base.gd):
## - el objetivo es uno solo, arriba a la izquierda; el del centro sale solo al cambiar y se apaga en seguida;
## - el joystick se ve en reposo abajo a la izquierda y va al dedo al tocar;
## - los diálogos siguen con "▶";
## - un botón con algo importante debajo se vuelve transparente y sigue andando;
## - en la mazmorra la cámara deja la pared este a la izquierda de los botones;
## - al caer y volver, el oro guardado, las pociones, los pergaminos y las bombas quedan; se pierde lo de la bajada.

var main: Main


func _initialize() -> void:
	Main.ask_for_hero = false
	Main.fresh_start = true
	Main.awakening = false
	Main.points_hint = false
	Progress.new_game()
	Progress.hero = {"cuerpo": "chico", "nombre": "Agus"}
	Progress.story = {"etapa": "libre"}
	main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _real(0.8)

	await _goal()
	await _stick()
	await _next_button()
	await _see_through()
	await _dungeon_camera()
	await _death()

	main.queue_free()
	await _frames(2)
	_finish()


func _goal() -> void:
	_section("Un solo objetivo")
	var now_label: String = tr("NOW_LABEL") % Story.now_text()
	_check_eq(main.hud.shown_goal(), Story.now_text(true), "el objetivo está arriba a la izquierda")
	_check(main.toast.current_text() != now_label, "al empezar, el centro no lo repite")
	var before: String = Story.now_text()
	Progress.deepest += 1
	_check(Story.now_text() != before, "bajar un piso más cambia el objetivo")
	var label: String = tr("NOW_LABEL") % Story.now_text()
	var t0: int = Time.get_ticks_msec()
	var seen: bool = false
	var gone_at: int = -1
	while Time.get_ticks_msec() - t0 < 3000:
		await process_frame
		if main.toast.current_text() == label:
			seen = true
		elif seen and gone_at < 0:
			gone_at = Time.get_ticks_msec() - t0
	_check(seen, "al cambiar, el centro lo avisa")
	_check_eq(main.hud.shown_goal(), Story.now_text(true), "y arriba a la izquierda ya dice el nuevo")
	_check(gone_at > 0 and gone_at <= int((0.15 + 0.15 + StoryDirector.NOW_HOLD + 0.4 + 0.3) * 1000.0), "el aviso es breve: se apaga solo (%d ms)" % gone_at)
	await _real(0.6)
	_check_eq(main.toast.current_text(), "", "y no vuelve mientras el objetivo es el mismo")


func _stick() -> void:
	_section("Joystick en reposo")
	var c: TouchControls = main.controls
	var size: Vector2 = main.get_viewport().get_visible_rect().size
	_check(c.stick_resting(), "sin tocar, el joystick está en reposo")
	_check_eq(c.stick_center(), TouchControls.stick_rest(size), "abajo a la izquierda, a la vista")
	var rest: Vector2 = TouchControls.stick_rest(size)
	_check(rest.x - TouchControls.STICK_RADIUS >= 0.0 and rest.y + TouchControls.STICK_RADIUS <= size.y, "entero dentro de la pantalla")
	var at := Vector2(150, 250)
	var screen: Vector2 = root.get_final_transform() * at
	_touch(screen, true)
	await _real(0.05)
	_check(not c.stick_resting(), "al tocar la mitad izquierda, sale del reposo")
	_check(c.stick_center().distance_to(at) < 1.0, "y va donde está el dedo")
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = root.get_final_transform() * (at + Vector2(30, 0))
	Input.parse_input_event(drag)
	await _real(0.05)
	_check(main.player.move_input.x > 0.5, "arrastrar a la derecha camina a la derecha")
	_touch(drag.position, false)
	await _real(0.05)
	_check(c.stick_resting() and main.player.move_input == Vector2.ZERO, "al soltar, vuelve al reposo y el jugador frena")


func _next_button() -> void:
	_section("\"▶\" en los diálogos")
	var went: Array = [false]
	main.dialog.open(tr("NPC_SIMON"), "simon", tr("ROOM_CLEAR"), [{"text": tr("WAKE_NEXT"), "action": func() -> void: went[0] = true}])
	main.dialog.skip_reveal()
	await _frames(2)
	_check_eq(main.dialog.option_texts(), ["▶"] as Array[String], "el botón para seguir es \"▶\"")
	var b: Button = _dialog_button()
	await _tap(b, "▶")
	await _real(0.1)
	_check(went[0], "tocarlo sigue")
	if main.dialog.is_open():
		main.dialog.close()
	await _frames(2)


func _see_through() -> void:
	_section("Botones transparentes sobre lo importante")
	var c: TouchControls = main.controls
	_check(c.button_alpha(&"attack") > 0.95, "sin nada debajo, el botón de ataque se ve entero")
	# Algo para golpear justo debajo del botón de ataque (en pantalla).
	var under := Node2D.new()
	under.add_to_group(&"golpeables")
	main.room.add_child(under)
	var screen_to_world: Transform2D = main.get_viewport().get_canvas_transform().affine_inverse()
	under.global_position = screen_to_world * (c.attack_button_center() + Vector2(0, 8))
	await _real(0.5)
	_check(c.button_alpha(&"attack") <= TouchControls.SEE_THROUGH + 0.05, "con algo debajo, se vuelve transparente (%.2f)" % c.button_alpha(&"attack"))
	_check(c.button_alpha(&"item") > 0.95, "los otros botones no cambian")
	var at: Vector2 = root.get_final_transform() * c.attack_button_center()
	_touch(at, true)
	await _real(0.05)
	_check(Input.is_action_pressed(&"attack"), "y sigue andando con el dedo")
	_touch(at, false)
	await _real(0.05)
	under.queue_free()
	await _real(0.5)
	_check(c.button_alpha(&"attack") > 0.95, "sin nada debajo, vuelve a verse entero")


func _dungeon_camera() -> void:
	_section("Cámara en la mazmorra")
	Progress.learn_skill("dash")
	main.go_to("zona1_piso1")
	await _real(0.8)
	var df: DungeonFloor = main.room as DungeonFloor
	_check(df != null, "en el piso 1")
	if df == null:
		return
	var room: Rect2 = df.room_rect(df.current)
	var margin: Vector2 = DungeonFloor.button_margin()
	_check_eq(main.camera.area, room.grow_individual(0, 0, margin.x, margin.y), "el área de la cámara suma el margen a la derecha y abajo")
	main.player.global_position = Vector2(room.end.x - 52, room.get_center().y)
	main.player.reset_physics_interpolation()
	main.camera.snap()
	await _real(0.4)
	var wall_x: float = (main.get_viewport().get_canvas_transform() * Vector2(room.end.x, 0)).x
	var c: TouchControls = main.controls
	var left_of_buttons: float = c.attack_button_center().x - TouchControls.ATTACK_RADIUS
	_check(wall_x <= left_of_buttons + 1.0, "junto a la pared este, la pared queda a la izquierda del botón de ataque (%d ≤ %d)" % [int(wall_x), int(left_of_buttons)])


func _death() -> void:
	_section("Al caer")
	Progress.banked = 120
	Progress.run_gold = 50
	Progress.potions = 2
	Progress.scrolls = 1
	Progress.bombs = 0
	Progress.add_run_mat("hueso", 2)
	main.player.potions = Progress.potions
	var saved: int = Progress.banked
	main.player.take_hit(999999, main.player.global_position + Vector2.LEFT)
	await _real(1.8)
	_check(main.death.is_open(), "pantalla de muerte")
	var info: Dictionary = main.death_info()
	var lose: int = floori(50 * float(Progress.econ()["perdida_oro"]))
	_check_eq(int(info["perdida"]), lose, "dice que se pierde solo una parte del oro de la bajada (%d de 50)" % lose)
	_check_eq(int(info["bolsa"]), 2, "y lo juntado en la bajada (2 huesos), sin las pociones ni el pergamino")
	var back: Button = main.death.find_child("BackButton", true, false) as Button
	var view: Rect2 = main.get_viewport().get_visible_rect()
	for l: String in ["en", "es"]:
		TranslationServer.set_locale(l)
		main.death.open(main.death_info())
		await _real(1.2)
		back = main.death.find_child("BackButton", true, false) as Button
		_check(view.encloses(back.get_global_rect()), "%s: el botón Volver a la aldea queda entero en pantalla (%s)" % [l, back.get_global_rect()])
	await _tap(back, "Volver a la aldea")
	await _real(1.6)
	_check_eq(main.room_id, "casa", "tocar Volver a la aldea te despierta en tu casa")
	_check_eq(Progress.banked, saved + 50 - lose, "el oro guardado queda entero")
	_check(Progress.potions == 2 and Progress.scrolls == 1, "las pociones y el pergamino quedan")
	_check_eq(Progress.run_mats.size(), 0, "lo juntado en la bajada se pierde")


func _dialog_button() -> Button:
	for b: Node in main.dialog.find_children("*", "Button", true, false):
		if (b as Button).is_visible_in_tree():
			return b
	return null


## Espera con el reloj de la PC, cuadro a cuadro: el temporizador de reloj real de touch_base a veces se cumple en un
## cuadro después de un cuadro largo (al armar Main), y acá importa cuánto dura el aviso.
func _real(seconds: float) -> void:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
