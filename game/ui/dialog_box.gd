class_name DialogBox
extends CanvasLayer
## Cuadro de diálogo abajo de la pantalla: a la izquierda, el retrato del NPC (su paper doll a ×3, respirando, en un
## marco); al lado, su nombre en dorado y el texto con aire, que aparece de a poco (tocar el cuadro lo completa).
## Abajo a la derecha, las opciones como botones grandes; la última siempre cierra. Pausa el juego.
## Cada opción es {"text": String, "action": Callable}; la acción corre después de cerrar el cuadro.

signal closed

const GOLD: Color = Color(1.0, 0.88, 0.55)
const BOX: Rect2 = Rect2(14, 214, 612, 134)
const PORTRAIT: Rect2 = Rect2(28, 228, 84, 84)
const TEXT_X: float = 128.0
## Letras por segundo al aparecer el texto.
const REVEAL_SPEED: float = 60.0

var _root: Control
var _frame: Panel
var _panel: Panel
var _portrait_clip: Control
var _portrait: CharacterVisual
var _name: Label
var _text: Label
var _options_box: HBoxContainer
var _options: Array = []
var _reveal: Tween


func _ready() -> void:
	layer = 12
	add_to_group(&"dialog_box")
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed:
			skip_reveal())
	add_child(_root)
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.05, 0.35)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(dim)
	var panel := Panel.new()
	_panel = panel
	panel.position = BOX.position
	panel.size = BOX.size
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# R3.6a: opaca, para que no se vean el HUD ni los botones a través.
	var box_style: StyleBoxFlat = ShopPanel.panel_style()
	box_style.bg_color.a = 1.0
	panel.add_theme_stylebox_override("panel", box_style)
	_root.add_child(panel)

	# Retrato: marco oscuro con borde dorado y el NPC recortado de los hombros para arriba.
	_frame = Panel.new()
	var frame := _frame
	frame.position = PORTRAIT.position - Vector2(3, 3)
	frame.size = PORTRAIT.size + Vector2(6, 6)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fs := StyleBoxFlat.new()
	fs.bg_color = Color(0.2, 0.15, 0.24)
	fs.border_color = Color(0.79, 0.66, 0.42)
	fs.set_border_width_all(2)
	fs.set_corner_radius_all(3)
	frame.add_theme_stylebox_override("panel", fs)
	_root.add_child(frame)
	_portrait_clip = Control.new()
	_portrait_clip.position = PORTRAIT.position
	_portrait_clip.size = PORTRAIT.size
	_portrait_clip.clip_contents = true
	_portrait_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_portrait_clip)
	_portrait = CharacterVisual.new()
	_portrait.scale = Vector2(3, 3)
	# Los pies quedan abajo, afuera del recorte: se ve la cabeza y los hombros.
	_portrait.position = Vector2(PORTRAIT.size.x / 2.0, PORTRAIT.size.y / 2.0 + 35 * 3)
	_portrait_clip.add_child(_portrait)

	_name = UiText.label("", UiText.SIZE, GOLD)
	_name.position = Vector2(TEXT_X, BOX.position.y + 12)
	_root.add_child(_name)
	_text = UiText.label("", UiText.SIZE, Color(0.96, 0.93, 0.86))
	_text.position = Vector2(TEXT_X, BOX.position.y + 36)
	_text.size = Vector2(BOX.end.x - TEXT_X - 16, 50)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.add_theme_constant_override("line_spacing", 4)
	_root.add_child(_text)
	_options_box = HBoxContainer.new()
	_options_box.alignment = BoxContainer.ALIGNMENT_END
	_options_box.add_theme_constant_override("separation", 8)
	_options_box.position = Vector2(TEXT_X, BOX.end.y - 44)
	_options_box.size = Vector2(BOX.end.x - TEXT_X - 14, 34)
	_root.add_child(_options_box)
	_root.visible = false


func is_open() -> bool:
	return _root.visible


## Abre el cuadro. `character` es el id del paper doll del NPC ("" = sin retrato).
func open(speaker: String, character: String, text: String, options: Array) -> void:
	_name.text = speaker
	_text.text = text
	_portrait.visible = character != ""
	_frame.visible = character != ""
	if character != "":
		_portrait.build(character)
		_portrait.play("idle", Vector2.DOWN)
	# Se mide con el texto entero: el renglón se cuenta con lo que se ve, y si el cuadro anterior se cerró antes de
	# terminar de aparecer, se medía con eso (y un texto de 3 renglones no crecía).
	_text.visible_ratio = 1.0
	_fit(character != "")
	for c: Node in _options_box.get_children():
		_options_box.remove_child(c)
		c.queue_free()
	_options = options
	for i: int in options.size():
		var b := Button.new()
		b.text = options[i]["text"]
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(92, 32)
		UiText.style(b, UiText.SIZE, GOLD if i < options.size() - 1 else Color(0.85, 0.82, 0.76), 0)
		b.pressed.connect(press.bind(i))
		_options_box.add_child(b)
	_root.visible = true
	get_tree().call_group(&"speech_bubbles", &"hide_now")
	get_tree().paused = true
	# El texto aparece de a poco.
	_text.visible_ratio = 0.0
	if _reveal:
		_reveal.kill()
	_reveal = create_tween()
	_reveal.tween_property(_text, "visible_ratio", 1.0, maxf(0.15, text.length() / REVEAL_SPEED))


## R3.8c: sin retrato, el texto arranca a la izquierda (todo el ancho); con 3 renglones o más, el cuadro crece para
## arriba lo que haga falta, así el texto nunca queda debajo de los botones.
func _fit(portrait: bool) -> void:
	var x: float = TEXT_X if portrait else PORTRAIT.position.x
	_name.position.x = x
	_text.position.x = x
	_text.size = Vector2(BOX.end.x - x - 16, 50)
	var line: float = _text.get_line_height() + _text.get_theme_constant("line_spacing")
	var extra: float = maxf(0.0, _text.get_line_count() - 2) * line
	_panel.position.y = BOX.position.y - extra
	_panel.size.y = BOX.size.y + extra
	_name.position.y = BOX.position.y + 12 - extra
	_text.position.y = BOX.position.y + 36 - extra
	_text.size.y = 50 + extra


## Dónde termina el texto y dónde empiezan los botones (para los tests).
func text_bottom() -> float:
	return _text.position.y + _text.get_line_count() * (_text.get_line_height() + _text.get_theme_constant("line_spacing")) - _text.get_theme_constant("line_spacing")


func options_top() -> float:
	return _options_box.position.y


func skip_reveal() -> void:
	if _reveal and _reveal.is_running():
		_reveal.kill()
		_text.visible_ratio = 1.0


func close() -> void:
	if not _root.visible:
		return
	_root.visible = false
	get_tree().paused = false
	closed.emit()


## Para los tests y los botones: elige la opción i (cierra el cuadro y corre su acción).
func press(i: int) -> void:
	var action: Callable = _options[i].get("action", Callable())
	close()
	if action.is_valid():
		action.call()


func option_texts() -> Array[String]:
	var out: Array[String] = []
	for o: Dictionary in _options:
		out.append(o["text"])
	return out


func speaker() -> String:
	return _name.text


func text() -> String:
	return _text.text


func has_portrait() -> bool:
	return _portrait.visible and not _portrait.layers().is_empty()


func portrait() -> CharacterVisual:
	return _portrait
