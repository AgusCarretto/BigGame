extends "res://tests/touch_base.gd"
## R3.12b: los botones táctiles nuevos (ButtonArt). Cada botón tiene su cuerpo (normal y apretado) y su ícono; cada
## verbo del botón de acción, el suyo; todo entra en la hoja y tiene volumen (luz arriba, sombra abajo). Con toques de
## verdad: apretar el botón lo hunde y pega; sin pociones, el botón se apaga.

var main: Main


func _initialize() -> void:
	_pieces()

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
	await _press()

	main.queue_free()
	await _frames(2)
	_finish()


func _pieces() -> void:
	_section("Cada botón y cada verbo tienen su dibujo")
	var sheet: Image = ButtonArt.TEX.get_image()
	var all := Rect2(Vector2.ZERO, Vector2(sheet.get_size()))
	var names: Array[String] = ["palanca_base", "palanca_perilla", "chapa", "carrete", "pescar"]
	for action: StringName in ButtonArt.BODY:
		names.append(str(ButtonArt.BODY[action]))
		names.append(str(ButtonArt.BODY[action]) + "_apretado")
	for action: StringName in ButtonArt.ICON:
		names.append(str(ButtonArt.ICON[action]))
	for verb: String in Interactable.Verb:
		_check(ButtonArt.VERB_ICON.has(Interactable.Verb[verb]), "el verbo %s tiene ícono" % verb)
		names.append(ButtonArt.verb_icon(Interactable.Verb[verb]))
	var missing: Array[String] = []
	for piece: String in names:
		var r: Rect2 = ButtonArt.rect(piece)
		if not r.has_area() or not all.encloses(r):
			missing.append(piece)
	_check_eq(missing, [] as Array[String], "todas las piezas están en la hoja")

	_section("Con volumen")
	var sizes: Dictionary = TouchControls.button_layout(Vector2(640, 360))
	for action: StringName in ButtonArt.BODY:
		var r: Rect2 = ButtonArt.rect(str(ButtonArt.BODY[action]))
		_check(r.size.x >= float(sizes[action][1]) * 2.0 - 4.0, "el cuerpo de %s llena su área de toque (%d px)" % [action, r.size.x])
		var top: float = _light(sheet, r, 0.02, 0.22)
		var low: float = _light(sheet, r, 0.78, 0.98)
		_check(top > low * 1.15, "el aro de %s recibe la luz de arriba (%.2f contra %.2f)" % [action, top, low])


## La luz media de una franja de la pieza (de `from` a `to` de su alto), sin contar lo transparente.
func _light(sheet: Image, r: Rect2, from: float, to: float) -> float:
	var sum: float = 0.0
	var n: int = 0
	for y: int in range(int(r.position.y + r.size.y * from), int(r.position.y + r.size.y * to)):
		for x: int in range(int(r.position.x), int(r.end.x)):
			var c: Color = sheet.get_pixel(x, y)
			if c.a > 0.5:
				sum += c.get_luminance()
				n += 1
	return sum / maxf(n, 1.0)


func _press() -> void:
	_section("Con el dedo")
	var touch: TouchControls = get_first_node_in_group(&"touch_controls")
	var attack: TouchScreenButton = touch._buttons[&"attack"]
	var at: Vector2 = root.get_final_transform() * touch.attack_button_center()
	_touch(at, true)
	await _real(0.06)
	_check(attack.is_pressed(), "el botón de la espada se hunde")
	_check_eq(main.player.state, Player.State.ATTACK, "y pega")
	_touch(at, false)
	await _real(0.06)
	_check(not attack.is_pressed(), "al soltar, vuelve")
	main.player.potions = 0
	_check_eq(touch._stock(&"item"), 0, "sin pociones, el botón se dibuja apagado")
	main.player.potions = 3
	_check_eq(touch._stock(&"item"), 3, "con tres, la chapita dice 3")
