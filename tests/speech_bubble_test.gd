extends "res://tests/test_base.gd"
## El globo de las frases de los aldeanos queda del tamaño de su texto: antes, el panel se medía antes de que la
## etiqueta supiera su ancho, cada palabra quedaba en un renglón y el globo era un rectángulo claro enorme.


func _initialize() -> void:
	UiText.setup()
	var b := SpeechBubble.new()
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
	b.queue_free()
	await process_frame
	_finish()
