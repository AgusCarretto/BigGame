class_name SpeechBubble
extends Node2D
## Globo con una frase sobre la cabeza de un NPC (en el mundo): fondo claro con borde y cola, texto oscuro de la
## letra del juego. Aparece, se queda unos segundos y se va. Se desvanece si queda debajo del HUD.

const WIDTH: float = 150.0
const PAD: Vector2 = Vector2(6, 4)

var _panel: PanelContainer
var _label: Label
var _tween: Tween


func _ready() -> void:
	add_to_group(&"speech_bubbles")
	z_index = 55
	z_as_relative = false
	_panel = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.97, 0.95, 0.9, 0.94)
	sb.border_color = Color(0.16, 0.11, 0.14)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(3)
	sb.content_margin_left = PAD.x
	sb.content_margin_right = PAD.x
	sb.content_margin_top = PAD.y
	sb.content_margin_bottom = PAD.y
	_panel.add_theme_stylebox_override("panel", sb)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel)
	_label = UiText.label("", UiText.SIZE, Color(0.16, 0.11, 0.14), 0)
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.custom_minimum_size = Vector2(0, 0)
	_panel.add_child(_label)
	modulate.a = 0.0
	visible = false


## R3.6a: se va ya (al abrir un diálogo: que no hable dos veces a la vez).
func hide_now() -> void:
	if _tween:
		_tween.kill()
	modulate.a = 0.0
	visible = false


func is_showing() -> bool:
	return visible and modulate.a > 0.0


func text() -> String:
	return _label.text


## Muestra la frase `seconds` segundos.
func say(text: String, seconds: float = 3.2) -> void:
	_label.text = text
	var w: float = minf(WIDTH, UiText.font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiText.SIZE).x + 4)
	_label.custom_minimum_size.x = w
	# Visible antes de medir: oculta, la etiqueta no recalcula sus renglones y el panel se medía con los de antes
	# (una palabra por renglón): el globo quedaba como un rectángulo claro enorme. Se vuelve a ajustar en el cuadro
	# siguiente, cuando la etiqueta ya cortó el texto a su ancho.
	visible = true
	_fit()
	_fit.call_deferred()
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 1.0, 0.15)
	_tween.tween_interval(seconds)
	_tween.tween_property(self, "modulate:a", 0.0, 0.3)
	_tween.tween_callback(func() -> void: visible = false)


## El panel justo del tamaño del texto (un contenedor no se achica solo), apoyado sobre la cabeza.
func _fit() -> void:
	_label.size = Vector2(_label.custom_minimum_size.x, 0)
	_panel.size = Vector2.ZERO
	_panel.reset_size()
	_panel.position = Vector2(-_panel.size.x / 2.0, -_panel.size.y)


func _process(delta: float) -> void:
	if visible:
		Hud.fade_under_ui(_panel, delta)
