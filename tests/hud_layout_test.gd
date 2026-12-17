extends "res://tests/test_base.gd"
## Nada de la interfaz fija se encima: el bloque del HUD (con números grandes), el cartel de llegada, un aviso
## largo, la barra del jefe, los botones Bolsa y Menú y los botones táctiles. Todo dentro de la pantalla.


func _initialize() -> void:
	var main: Main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _frames(3)
	main.go_to("piso5")
	await _frames(4)
	# Los peores casos: 20 corazones (dos filas, R3.9a), oro y oro de la bajada de 4, nombre largo y un aviso de dos
	# renglones.
	main.hud.set_hero_name("Maximiliana")
	main.hud.set_gold(9999, 9999)
	main.player.get_health().setup(Hearts.HEART * 20)
	main.hud.set_place(tr("FLOOR_N") % 5)
	main.toast.show_text(tr("LEVEL_UP") % [12, 24])
	await _frames(2)
	var rects: Dictionary = {
		"HUD": main.hud.screen_rect(),
		"cartel de llegada": main.hud.banner_rect(),
		"aviso": main.toast.screen_rect(),
		"barra del jefe": main.boss_bar.screen_rect(),
		"Menú": (main.game_menu.get_node("MenuButton") as Control).get_global_rect(),
		# El botón Mapa (en la mazmorra): la barra del jefe va debajo de los dos.
		"Mapa": main.map.button().get_global_rect(),
	}
	# Los botones táctiles se anclan abajo a la derecha. En headless la ventana no es de 640×360: se los lleva a
	# donde quedan en la pantalla base, el peor caso (la menos alta).
	var shift: Vector2 = Vector2(640, 360) - root.get_visible_rect().size
	var touch: Dictionary = main.controls.button_rects()
	for action: StringName in touch:
		rects["botón " + String(action)] = Rect2((touch[action] as Rect2).position + shift, (touch[action] as Rect2).size)
	var screen := Rect2(Vector2.ZERO, Vector2(640, 360))
	var names: Array = rects.keys()
	for i: int in names.size():
		var a: Rect2 = rects[names[i]]
		_check(screen.encloses(a), "%s entra en la pantalla (%s)" % [names[i], a])
		for j: int in range(i + 1, names.size()):
			var b: Rect2 = rects[names[j]]
			_check(not a.intersects(b), "%s no se encima con %s" % [names[i], names[j]])
	# El retrato es parte del HUD; su área de toque (más grande que el dibujo) no pisa lo demás.
	var pr: Rect2 = main.hud.portrait.touch_rect()
	for n: String in names:
		if n != "HUD":
			_check(not pr.intersects(rects[n]), "el toque del retrato no pisa %s" % n)
	_check(main.hud.place_banner_visible(), "el cartel de llegada se ve al llegar")

	_section("los textos del mundo se esconden debajo de los botones")
	var spots: Dictionary = {
		"Menú": (main.game_menu.get_node("MenuButton") as Control).get_global_rect(),
		"botón de ataque": touch[&"attack"],
		"lejos de todo": Rect2(Vector2(250, 200), Vector2(60, 16)),
	}
	for spot: String in spots:
		var l := UiText.label("Mazmorra")
		l.size = Vector2(60, 16)
		# Los carteles están en el mundo: se lo pone donde la cámara lo muestra en ese punto de la pantalla.
		var screen_pos: Vector2 = (spots[spot] as Rect2).get_center() - l.size / 2.0
		l.position = main.get_viewport().get_canvas_transform().affine_inverse() * screen_pos
		main.add_child(l)
		for i: int in 30:
			Hud.fade_under_ui(l, 0.1)
		var hidden: bool = spot != "lejos de todo"
		_check_eq(l.modulate.a, 0.0 if hidden else 1.0, "un cartel sobre %s %s" % [spot, "desaparece del todo" if hidden else "se ve entero"])
		l.queue_free()

	await _real(3.5)
	_check(not main.hud.place_banner_visible(), "y se va solo")
	main.queue_free()
	await _frames(2)
	_finish()


func _frames(n: int) -> void:
	for i: int in n:
		await process_frame


func _real(seconds: float) -> void:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
