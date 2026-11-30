class_name UiKit
## Piezas comunes de las pantallas (tienda, herrero, encargos, personaje): fondo, tarjetas, botones grandes,
## pestañas, íconos al doble y la moneda. Todo con la letra de UiText, pensado para tocarse con el dedo.

const GOLD: Color = Color(1.0, 0.85, 0.35)
const MUTED: Color = Color(0.78, 0.75, 0.82)
const GOOD: Color = Color(0.55, 0.95, 0.55)
const BAD: Color = Color(1.0, 0.5, 0.45)
const TEXT: Color = Color(0.96, 0.93, 0.86)
const SCREEN: Rect2 = Rect2(16, 14, 608, 332)
const COIN_TEX: Texture2D = preload("res://assets/propio/moneda.png")


static func panel_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.11, 0.09, 0.15, 0.97)
	sb.border_color = Color(0.79, 0.66, 0.42)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(4)
	sb.set_content_margin_all(12)
	return sb


static func card_style(selected: bool = false) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.17, 0.14, 0.21) if not selected else Color(0.24, 0.19, 0.27)
	sb.border_color = GOLD if selected else Color(0.36, 0.3, 0.4)
	sb.set_border_width_all(2 if selected else 1)
	sb.set_corner_radius_all(4)
	sb.set_content_margin_all(8)
	return sb


## Fondo oscuro de pantalla completa (atrapa los toques) con el panel encima. Devuelve [fondo, panel].
static func screen(parent: Node) -> Array:
	var dim := ColorRect.new()
	dim.color = Color(0.04, 0.02, 0.07, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	parent.add_child(dim)
	var panel := Panel.new()
	panel.position = SCREEN.position
	panel.size = SCREEN.size
	panel.add_theme_stylebox_override("panel", panel_style())
	dim.add_child(panel)
	return [dim, panel]


static func button(text: String, min_size: Vector2 = Vector2(110, 36), color: Color = TEXT) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = min_size
	UiText.style(b, UiText.SIZE, color, 0)
	b.add_theme_color_override("font_disabled_color", Color(0.5, 0.47, 0.52))
	return b


## Pestaña: botón que se marca en dorado cuando está elegida.
static func tab(text: String) -> Button:
	var b := button(text, Vector2(120, 32))
	b.toggle_mode = true
	var on := card_style(true)
	for st: String in ["pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(st, on)
	for c: String in ["font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(c, GOLD)
	return b


## Ícono agrandado `scale` veces (píxeles nítidos).
static func icon(tex: Texture2D, scale: int = 2) -> TextureRect:
	var r := TextureRect.new()
	r.texture = tex
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var s: Vector2 = tex.get_size() if tex else Vector2(16, 16)
	r.custom_minimum_size = s * scale
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


static func coin(scale: int = 2) -> TextureRect:
	var at := AtlasTexture.new()
	at.atlas = COIN_TEX
	at.region = Rect2(0, 0, 10, 10)
	return icon(at, scale)


## Moneda y cantidad, en dorado, o en rojo si no alcanza.
static func price(amount: int, enough: bool = true) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(coin())
	row.add_child(UiText.label(str(amount), UiText.SIZE, GOLD if enough else BAD))
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return row


## Ícono de material con la cantidad: "tenés/pide" con ✓ en verde si alcanza o ✗ en rojo si no.
static func need(tex: Texture2D, have: int, want: int) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	var ok: bool = have >= want
	var ic := icon(tex, 2)
	ic.modulate = Color.WHITE if ok else Color(1, 1, 1, 0.55)
	box.add_child(ic)
	var l := UiText.label("%s %d/%d" % ["✓" if ok else "✗", have, want], UiText.SIZE, GOOD if ok else BAD)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(l)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return box


static func clear(node: Node) -> void:
	for c: Node in node.get_children():
		node.remove_child(c)
		c.queue_free()
