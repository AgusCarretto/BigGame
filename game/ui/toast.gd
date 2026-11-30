class_name Toast
extends CanvasLayer
## Aviso pasajero arriba al centro ("Descansaste", "+40 de oro guardado", "Se abrió el camino") y fundido a negro
## breve al cambiar de lugar. Usa reloj real: funciona aunque el juego esté en pausa o en cámara lenta.

var _label: Label
var _fade: ColorRect
var _tween: Tween


func _ready() -> void:
	layer = 15
	process_mode = Node.PROCESS_MODE_ALWAYS
	_fade = ColorRect.new()
	_fade.color = Color(0.03, 0.02, 0.05, 1)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.modulate.a = 0.0
	add_child(_fade)
	_label = Label.new()
	_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_label.offset_top = 44
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", 16)
	_label.add_theme_color_override("font_outline_color", Color(0.1, 0.05, 0.1))
	_label.add_theme_constant_override("outline_size", 5)
	_label.modulate.a = 0.0
	add_child(_label)


func show_text(text: String, color: Color = Color(1.0, 0.93, 0.75)) -> void:
	_label.text = text
	_label.add_theme_color_override("font_color", color)
	if _tween:
		_tween.kill()
	_tween = create_tween().set_ignore_time_scale()
	_tween.tween_property(_label, "modulate:a", 1.0, 0.15)
	_tween.tween_interval(1.6)
	_tween.tween_property(_label, "modulate:a", 0.0, 0.4)


func current_text() -> String:
	return _label.text if _label.modulate.a > 0.0 else ""


## Pantalla negra que se aclara (al llegar a un lugar nuevo).
func reveal() -> void:
	_fade.modulate.a = 1.0
	create_tween().set_ignore_time_scale().tween_property(_fade, "modulate:a", 0.0, 0.35).set_ease(Tween.EASE_OUT)
