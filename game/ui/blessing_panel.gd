class_name BlessingPanel
extends CanvasLayer
## El altar de bendiciones: tres tarjetas grandes (ícono, nombre y qué hace) y se toca una para elegirla. Abajo, las
## que ya tenés y cuánto duran. Pausa el juego.

signal chosen(id: String)

const CARD: Vector2 = Vector2(180, 196)

var _dim: ColorRect
var _cards: HBoxContainer
var _have: Label
var _offer: Array = []


func _ready() -> void:
	layer = 9
	process_mode = Node.PROCESS_MODE_ALWAYS
	var parts: Array = UiKit.screen(self)
	_dim = parts[0]
	var panel: Panel = parts[1]
	var title := UiText.label(tr("ALTAR_TITLE"), UiText.SIZE, UiKit.GOLD)
	title.position = Vector2(14, 10)
	title.size = Vector2(UiKit.SCREEN.size.x - 28, 20)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(title)
	var sub := UiText.label(tr("ALTAR_SUB"), UiText.SIZE, UiKit.MUTED)
	sub.position = Vector2(14, 32)
	sub.size = Vector2(UiKit.SCREEN.size.x - 28, 20)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(sub)
	_cards = HBoxContainer.new()
	_cards.add_theme_constant_override("separation", 14)
	_cards.position = Vector2((UiKit.SCREEN.size.x - CARD.x * 3 - 28) / 2.0, 60)
	panel.add_child(_cards)
	_have = UiText.label("", UiText.SIZE, UiKit.TEXT)
	_have.position = Vector2(14, 266)
	_have.size = Vector2(UiKit.SCREEN.size.x - 140, 40)
	_have.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel.add_child(_have)
	var later := UiKit.button(tr("ALTAR_LATER"), Vector2(110, 34))
	later.position = Vector2(UiKit.SCREEN.size.x - 124, 280)
	later.pressed.connect(close)
	panel.add_child(later)
	_dim.visible = false


func is_open() -> bool:
	return _dim.visible


func offered() -> Array:
	return _offer


func open(offer: Array) -> void:
	_offer = offer
	UiKit.clear(_cards)
	for id: String in offer:
		_cards.add_child(_card(id))
	var have: Array = Blessings.active().map(func(id: String) -> String: return tr(str(Blessings.def(id)["nombre"])))
	_have.text = tr("ALTAR_HAVE") % ", ".join(have) if not have.is_empty() else tr("ALTAR_HAVE_NONE")
	_dim.visible = true
	get_tree().paused = true


func close() -> void:
	if not _dim.visible:
		return
	_dim.visible = false
	get_tree().paused = false


## Elegir la bendición i (lo mismo que tocar su tarjeta).
func pick(i: int) -> void:
	if i < 0 or i >= _offer.size():
		return
	var id: String = _offer[i]
	close()
	chosen.emit(id)


func _card(id: String) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = CARD
	var col: Color = Blessings.color(id)
	for st: String in ["normal", "hover", "pressed", "focus"]:
		var sb := UiKit.card_style(st == "hover" or st == "pressed")
		sb.border_color = col if st != "normal" else col.darkened(0.35)
		sb.set_border_width_all(2)
		b.add_theme_stylebox_override(st, sb)
	# Contenido en contenedores: así la descripción corta línea dentro de la tarjeta.
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.position = Vector2(10, 12)
	box.size = Vector2(CARD.x - 20, CARD.y - 24)
	box.add_theme_constant_override("separation", 8)
	b.add_child(box)
	var icon := Control.new()
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.custom_minimum_size = Vector2(CARD.x - 20, 48)
	icon.draw.connect(func() -> void:
		var c := Vector2(icon.size.x / 2.0, 24)
		icon.draw_circle(c, 23.0, Color(col, 0.12))
		Blessings.draw_icon(icon, c, id, 36.0))
	box.add_child(icon)
	var name_l := UiText.label(tr(str(Blessings.def(id)["nombre"])), UiText.SIZE, col.lightened(0.2))
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(name_l)
	var d := UiText.label(tr(str(Blessings.def(id)["texto"])), UiText.SIZE, UiKit.TEXT)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	d.custom_minimum_size = Vector2(CARD.x - 20, 0)
	box.add_child(d)
	b.pressed.connect(pick.bind(_offer.find(id)))
	return b
