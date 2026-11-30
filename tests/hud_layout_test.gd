extends "res://tests/test_base.gd"
## Nada de la interfaz fija se encima: el bloque del HUD (con números grandes), el cartel de llegada, un aviso
## largo, la barra del jefe, los botones Bolsa y Menú y los botones táctiles. Todo dentro de la pantalla.


func _initialize() -> void:
	var main: Main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _frames(3)
	main.go_to("piso5")
	await _frames(4)
	# Los peores casos: vida de 3 cifras, oro y oro de la bajada de 4, nombre largo y un aviso de dos renglones.
	main.hud.set_hero_name("Maximiliana")
	main.hud.set_gold(9999, 9999)
	main.player.get_health().setup(999)
	main.hud.set_place(tr("FLOOR_N") % 5)
	main.toast.show_text(tr("LEVEL_UP") % [12, 24])
	await _frames(2)
	var rects: Dictionary = {
		"HUD": main.hud.screen_rect(),
		"cartel de llegada": main.hud.banner_rect(),
		"aviso": main.toast.screen_rect(),
		"barra del jefe": main.boss_bar.screen_rect(),
		"Bolsa": (main.inventory.get_node("BagButton") as Control).get_global_rect(),
		"Menú": (main.menu.get_node("MenuButton") as Control).get_global_rect(),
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
	_check(main.hud.place_banner_visible(), "el cartel de llegada se ve al llegar")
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
