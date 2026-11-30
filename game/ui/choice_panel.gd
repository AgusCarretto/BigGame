class_name ChoicePanel
extends CanvasLayer
## Cartel genérico de la aldea: título, unas líneas de texto (con ícono opcional) y botones grandes, más Cerrar.
## Lo usan la bajada a la mazmorra, el anciano y el herrero. Pausa el juego mientras está abierto.
## Cada opción es {"text": String, "action": Callable, "disabled": bool (opcional), "note": String (opcional)}.

signal closed

var _dim: ColorRect
var _box: VBoxContainer
var _options: Array = []


func _ready() -> void:
	layer = 9
	process_mode = Node.PROCESS_MODE_ALWAYS
	_dim = ColorRect.new()
	_dim.color = Color(0.05, 0.02, 0.08, 0.55)
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_dim)
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.add_theme_stylebox_override("panel", ShopPanel.panel_style())
	_dim.add_child(panel)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 4)
	_box.custom_minimum_size = Vector2(250, 0)
	panel.add_child(_box)
	_dim.visible = false


func is_open() -> bool:
	return _dim.visible


## Abre (o rearma, si ya está abierto) el cartel con ese contenido.
func open(title: String, lines: Array, options: Array, icon: Texture2D = null) -> void:
	for c: Node in _box.get_children():
		_box.remove_child(c)
		c.queue_free()
	_options = options
	var t := Label.new()
	t.text = title
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", UiText.SIZE)
	t.add_theme_color_override("font_color", Color(1.0, 0.88, 0.55))
	_box.add_child(t)
	if icon:
		var r := TextureRect.new()
		r.texture = icon
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		r.custom_minimum_size = Vector2(0, icon.get_height() * 2)
		r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_box.add_child(r)
	for line: Variant in lines:
		var l := Label.new()
		l.text = str(line)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_font_size_override("font_size", UiText.SIZE)
		_box.add_child(l)
	for o: Dictionary in options:
		var b := Button.new()
		b.text = o["text"]
		b.custom_minimum_size = Vector2(0, 30)
		b.disabled = bool(o.get("disabled", false))
		b.pressed.connect(o["action"])
		_box.add_child(b)
		if str(o.get("note", "")) != "":
			var n := Label.new()
			n.text = o["note"]
			n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			n.add_theme_font_size_override("font_size", UiText.SIZE)
			n.add_theme_color_override("font_color", Color(1.0, 0.6, 0.55))
			_box.add_child(n)
	var close_b := Button.new()
	close_b.text = tr("MENU_CLOSE")
	close_b.custom_minimum_size = Vector2(0, 30)
	close_b.pressed.connect(close)
	_box.add_child(close_b)
	_dim.visible = true
	get_tree().paused = true


func close() -> void:
	if not _dim.visible:
		return
	_dim.visible = false
	get_tree().paused = false
	closed.emit()


## Para los tests: textos de las opciones y apretar una.
func option_texts() -> Array[String]:
	var out: Array[String] = []
	for o: Dictionary in _options:
		out.append(o["text"])
	return out


func press(i: int) -> void:
	var o: Dictionary = _options[i]
	if not bool(o.get("disabled", false)):
		(o["action"] as Callable).call()


func lines_text() -> String:
	var out: String = ""
	for c: Node in _box.get_children():
		if c is Label:
			out += (c as Label).text + "\n"
	return out
