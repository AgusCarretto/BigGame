class_name ShopPanel
extends CanvasLayer
## Tienda de pociones de la aldea: precio, cuántas llevás, Comprar (gris si no alcanza o estás lleno) y Cerrar.
## Pausa el juego mientras está abierta. Compra con Progress y avisa con `bought`.

signal bought
signal closed

var _dim: ColorRect
var _price: Label
var _owned: Label
var _reason: Label
var _buy: Button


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
	panel.add_theme_stylebox_override("panel", panel_style())
	_dim.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	box.custom_minimum_size = Vector2(210, 0)
	panel.add_child(box)
	var title := Label.new()
	title.text = tr("SHOP_TITLE")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", UiText.SIZE)
	title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.55))
	box.add_child(title)
	var icon := TextureRect.new()
	icon.texture = preload("res://assets/propio/pocion.png")
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(0, 32) # el ícono de 16 px, al doble
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	box.add_child(icon)
	_price = _label(box, UiText.SIZE)
	_owned = _label(box, UiText.SIZE)
	_reason = _label(box, UiText.SIZE)
	_reason.add_theme_color_override("font_color", Color(1.0, 0.6, 0.55))
	_buy = Button.new()
	_buy.text = tr("SHOP_BUY")
	_buy.custom_minimum_size = Vector2(0, 36)
	_buy.pressed.connect(_on_buy)
	box.add_child(_buy)
	var close_b := Button.new()
	close_b.text = tr("MENU_CLOSE")
	close_b.custom_minimum_size = Vector2(0, 32)
	close_b.pressed.connect(close)
	box.add_child(close_b)
	_dim.visible = false


func _label(box: VBoxContainer, size: int) -> Label:
	var l := Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	box.add_child(l)
	return l


func is_open() -> bool:
	return _dim.visible


func open() -> void:
	_dim.visible = true
	get_tree().paused = true
	_refresh()


func close() -> void:
	if not _dim.visible:
		return
	_dim.visible = false
	get_tree().paused = false
	closed.emit()


func _on_buy() -> void:
	if Progress.buy_potion():
		bought.emit()
	_refresh()


func _refresh() -> void:
	var e: Dictionary = Progress.econ()
	_price.text = tr("SHOP_PRICE") % Progress.potion_price()
	_owned.text = tr("SHOP_OWNED") % [Progress.potions, int(e["pociones_max"])]
	var full: bool = Progress.potions >= int(e["pociones_max"])
	_buy.disabled = not Progress.can_buy_potion()
	_reason.text = tr("SHOP_FULL") if full else ("" if Progress.can_buy_potion() else tr("SHOP_NO_GOLD") % (Progress.potion_price() - Progress.banked))


## Fondo de los carteles: oscuro y opaco, con borde dorado (lo usa también el menú).
static func panel_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.11, 0.09, 0.15, 0.97)
	sb.border_color = Color(0.79, 0.66, 0.42)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(4)
	sb.set_content_margin_all(12)
	return sb
