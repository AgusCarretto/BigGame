extends "res://tests/test_base.gd"
## El globo de las frases de los aldeanos queda del tamaño de su texto: antes, el panel se medía antes de que la
## etiqueta supiera su ancho, cada palabra quedaba en un renglón y el globo era un rectángulo claro enorme.


func _initialize() -> void:
	UiText.setup()
	var b := SpeechBubble.new()
	b.position = Vector2(320, 200)
	root.add_child(b)
	await process_frame
	for phrase: String in ["Hola", "Dicen que en la cueva hay murciélagos que roban monedas de oro.", "Buen día"]:
		b.say(phrase)
		for i: int in 3:
			await process_frame
		var panel: PanelContainer = b.get_child(0)
		var lines: int = ceili(UiText.font().get_string_size(phrase, HORIZONTAL_ALIGNMENT_LEFT, -1, UiText.SIZE).x / SpeechBubble.WIDTH) + 1
		_check(panel.size.x <= SpeechBubble.WIDTH + 16.0, "'%s': el globo no es más ancho que el máximo (%.0f)" % [phrase, panel.size.x])
		_check(panel.size.y <= lines * 22.0 + 10.0, "'%s': el globo tiene la altura de su texto (%.0f px, hasta %d renglones)" % [phrase, panel.size.y, lines])
		_check(is_equal_approx(panel.position.y, -panel.size.y), "'%s': y queda apoyado sobre la cabeza" % phrase)
	# R3.8a: cerca de los bordes de arriba y de los costados, el globo se corre y queda entero en pantalla.
	var screen := Rect2(Vector2.ZERO, root.get_visible_rect().size)
	for at: Vector2 in [Vector2(320, 6), Vector2(4, 120), Vector2(screen.size.x - 4, 30)]:
		b.position = at
		b.say("Dicen que en la cueva hay murciélagos que roban monedas de oro.")
		for i: int in 3:
			await process_frame
		var panel: PanelContainer = b.get_child(0)
		_check(screen.encloses(panel.get_global_rect()), "con la cabeza en %s, el globo queda entero en pantalla (%s)" % [at, panel.get_global_rect()])
	var hud_like: Array[Rect2] = [Rect2(6, 6, 150, 62)]
	var moved: Rect2 = SpeechBubble.fit_on_screen(Rect2(40, 20, 120, 40), Vector2(640, 360), hud_like)
	_check(not moved.intersects(hud_like[0]) and Rect2(0, 0, 640, 360).encloses(moved), "y si cae sobre el HUD, se corre fuera de él (%s)" % moved)
	b.queue_free()
	await process_frame
	_finish()
