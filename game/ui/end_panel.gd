class_name EndPanel
extends CanvasLayer
## Cartel de fin de sala: "Caíste" con Reintentar, o "¡Sala limpia!" con Jugar de nuevo. Ambos reinician.

signal retry_pressed
signal next_pressed

var _dim: ColorRect
var _title: Label
var _button: Button
var _next: Button
var _sub: Label


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	_dim = ColorRect.new()
	_dim.color = Color(0.05, 0.02, 0.08, 0.6)
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_dim)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 14)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BOTH
	_dim.add_child(box)
	_title = Label.new()
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", UiText.BIG)
	_title.add_theme_color_override("font_outline_color", Color(0.1, 0.05, 0.1))
	_title.add_theme_constant_override("outline_size", 6)
	box.add_child(_title)
	_sub = Label.new()
	_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub.add_theme_font_size_override("font_size", UiText.SIZE)
	_sub.add_theme_color_override("font_outline_color", Color(0.1, 0.05, 0.1))
	_sub.add_theme_constant_override("outline_size", 4)
	box.add_child(_sub)
	_button = Button.new()
	_button.custom_minimum_size = Vector2(140, 44)
	_button.add_theme_font_size_override("font_size", UiText.SIZE)
	_button.pressed.connect(func() -> void: retry_pressed.emit())
	box.add_child(_button)
	_next = Button.new()
	_next.custom_minimum_size = Vector2(140, 44)
	_next.add_theme_font_size_override("font_size", UiText.SIZE)
	_next.text = tr("NEXT_ROOM")
	_next.pressed.connect(func() -> void: next_pressed.emit())
	box.add_child(_next)
	hide_panel()


## Muerte: con un subtítulo (por ejemplo el oro perdido) y el texto del botón (Reintentar o Volver a la aldea).
func show_death(subtitle: String = "", button: String = "") -> void:
	_next.visible = false
	_show(tr("DEATH_TITLE"), button if button != "" else tr("RETRY"), Color(1.0, 0.55, 0.5))
	_sub.text = subtitle
	_sub.visible = subtitle != ""


## Con `offer_next`, además de "Jugar de nuevo" ofrece ir a la sala de pruebas.
func show_clear(offer_next: bool = false) -> void:
	_next.visible = offer_next
	_sub.visible = false
	_show(tr("ROOM_CLEAR"), tr("PLAY_AGAIN"), Color(1.0, 0.9, 0.55))


func hide_panel() -> void:
	_dim.visible = false


func subtitle() -> String:
	return _sub.text if _sub.visible else ""


func is_shown() -> bool:
	return _dim.visible


func _show(title: String, button: String, color: Color) -> void:
	_title.text = title
	_title.add_theme_color_override("font_color", color)
	_button.text = button
	_dim.visible = true
	_dim.modulate.a = 0.0
	create_tween().set_ignore_time_scale().tween_property(_dim, "modulate:a", 1.0, 0.35)
	_button.grab_focus()
