class_name DetailCard
extends Control
## R3.9a: el detalle de algo de la pantalla de personaje (lo puesto, una herramienta, los corazones o un total): una
## tarjeta en el medio, con ícono, título, el texto entero y "Listo"; lo puesto suma "Ver en la Bolsa". Tocar afuera,
## B o Esc la cierran.

signal closed
signal bag_requested(index: int)

const CARD: Vector2 = Vector2(420, 172)

var _dim: ColorRect
var _card: Panel
var _hole: Panel
var _icon: TextureRect
var _title: Label
var _body: Label
var _ok: Button
var _bag: Button
var _index: int = -1


func _init(area: Vector2) -> void:
	name = "Detail"
	size = area
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	_dim = ColorRect.new()
	_dim.name = "DetailDim"
	_dim.color = Color(0.03, 0.02, 0.05, 0.6)
	_dim.size = area
	_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_dim.gui_input.connect(func(e: InputEvent) -> void:
		if (e is InputEventMouseButton or e is InputEventScreenTouch) and not e.is_pressed():
			close())
	add_child(_dim)
	_card = Panel.new()
	_card.name = "Card"
	_card.add_theme_stylebox_override("panel", MenuArt.style("tarjeta"))
	_card.size = CARD
	_card.position = ((area - CARD) / 2.0).floor()
	add_child(_card)
	_hole = Panel.new()
	_hole.add_theme_stylebox_override("panel", MenuArt.style("hueco"))
	_hole.position = Vector2(12, 12)
	_hole.size = Vector2(44, 44)
	_hole.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_child(_hole)
	_icon = TextureRect.new()
	_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.position = Vector2(6, 6)
	_icon.size = Vector2(32, 32)
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hole.add_child(_icon)
	_title = UiText.label("", UiText.SIZE, UiKit.GOLD)
	_title.name = "Title"
	_title.position = Vector2(66, 14)
	_title.size = Vector2(CARD.x - 78, 18)
	_card.add_child(_title)
	_body = UiText.label("", UiText.SIZE, UiKit.TEXT)
	_body.name = "Body"
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.position = Vector2(66, 36)
	_body.size = Vector2(CARD.x - 78, 84)
	_card.add_child(_body)
	_ok = MenuArt.button(tr("CHAR_DETAIL_OK"), Vector2(110, 34), true)
	_ok.name = "DetailOk"
	_ok.position = Vector2(CARD.x - 12 - 110, CARD.y - 12 - 34)
	_ok.pressed.connect(close)
	_card.add_child(_ok)
	_bag = MenuArt.button(tr("CHAR_TO_BAG"), Vector2(150, 34))
	_bag.name = "DetailBag"
	_bag.position = Vector2(CARD.x - 12 - 110 - 8 - 150, CARD.y - 12 - 34)
	_bag.pressed.connect(func() -> void:
		var i: int = _index
		close()
		bag_requested.emit(i))
	_card.add_child(_bag)


## Muestra la tarjeta. `bag_index` >= -1 suma "Ver en la Bolsa" (-1: la Bolsa sin nada elegido); -2, sin ese botón.
func open(title: String, body: String, icon: Texture2D = null, bag_index: int = -2, unknown: bool = false) -> void:
	_title.text = title
	_body.text = body
	_icon.texture = icon
	for c: Node in _hole.get_children():
		if c.name == "Unknown":
			c.queue_free()
	if unknown:
		_hole.add_child(MenuArt.unknown_mark(_hole.size))
	_index = bag_index
	_bag.visible = bag_index >= -1
	visible = true
	_card.modulate.a = 0.0
	_card.position.y = (size.y - CARD.y) / 2.0 + 6.0
	var tw := create_tween().set_parallel().set_ignore_time_scale()
	tw.tween_property(_card, "modulate:a", 1.0, 0.1)
	tw.tween_property(_card, "position:y", floorf((size.y - CARD.y) / 2.0), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func is_open() -> bool:
	return visible


func title_text() -> String:
	return _title.text


func body_text() -> String:
	return _body.text


func focus_ok() -> void:
	_ok.grab_focus()


func close() -> void:
	if not visible:
		return
	visible = false
	closed.emit()
