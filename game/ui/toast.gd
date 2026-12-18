class_name Toast
extends CanvasLayer
## Aviso pasajero arriba al centro ("Descansaste", "+40 de oro guardado", "Se abrió el camino") y fundido a negro
## breve al cambiar de lugar. Usa reloj real: funciona aunque el juego esté en pausa o en cámara lenta.

const WIDTH: float = 292.0
const TOP: float = 78.0

## Lo que no hay que tapar (por ejemplo la línea "Ahora:" del HUD): si se cruza, el aviso baja debajo.
var avoid: Callable

var _label: Label
var _fade: ColorRect
var _tween: Tween
## R3.6a: un aviso suave (el "Ahora:") no se dibuja encima de un panel abierto (con el juego en pausa).
var _soft: bool = false


func _ready() -> void:
	layer = 15
	add_to_group(&"toast")
	process_mode = Node.PROCESS_MODE_ALWAYS
	_fade = ColorRect.new()
	_fade.color = Color(0.03, 0.02, 0.05, 1)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.modulate.a = 0.0
	add_child(_fade)
	_label = Label.new()
	# Arriba al centro, entre el HUD (izquierda) y los botones Bolsa y Menú (derecha), debajo de la barra del jefe
	# y del cartel de llegada; los textos largos bajan de renglón en vez de ensancharse.
	_label.anchor_left = 0.5
	_label.anchor_right = 0.5
	_label.offset_left = -WIDTH / 2.0
	_label.offset_right = WIDTH / 2.0
	_label.offset_top = TOP
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", UiText.SIZE)
	_label.add_theme_color_override("font_outline_color", Color(0.1, 0.05, 0.1))
	_label.add_theme_constant_override("outline_size", 5)
	_label.modulate.a = 0.0
	add_child(_label)


## Lo que ocupa el aviso en pantalla con el texto actual (para que no se encime con el HUD).
func screen_rect() -> Rect2:
	return Rect2(Vector2(320 - WIDTH / 2.0, _label.offset_top), Vector2(WIDTH, _label.get_minimum_size().y))


## hold: segundos que queda entero antes de apagarse (R3.11b: el "Ahora:" es un aviso breve).
func show_text(text: String, color: Color = Color(1.0, 0.93, 0.75), soft: bool = false, hold: float = 1.6) -> void:
	_soft = soft
	_label.visible = not (soft and get_tree().paused)
	_label.text = text
	_label.offset_top = TOP
	if avoid.is_valid():
		var r: Rect2 = avoid.call()
		if r.has_area() and r.intersects(screen_rect()):
			_label.offset_top = r.end.y + 4.0
	_label.add_theme_color_override("font_color", color)
	if _tween:
		_tween.kill()
	_tween = create_tween().set_ignore_time_scale()
	_tween.tween_property(_label, "modulate:a", 1.0, 0.15)
	_tween.tween_interval(hold)
	_tween.tween_property(_label, "modulate:a", 0.0, 0.4)


func _process(_delta: float) -> void:
	if _soft:
		_label.visible = not get_tree().paused


## Lo saca ya (al abrir el mapa, para que no quede encima).
func clear() -> void:
	if _tween:
		_tween.kill()
	_label.modulate.a = 0.0


func current_text() -> String:
	return _label.text if _label.modulate.a > 0.0 else ""


## Oscurece la pantalla en `seconds` (antes de cambiar de lugar o al dormir). Se espera con await.
func darken(seconds: float) -> void:
	var t := create_tween().set_ignore_time_scale()
	t.tween_property(_fade, "modulate:a", 1.0, seconds)
	await t.finished


## Pantalla negra que se aclara (al llegar a un lugar nuevo).
func reveal() -> void:
	_fade.modulate.a = 1.0
	create_tween().set_ignore_time_scale().tween_property(_fade, "modulate:a", 0.0, 0.35).set_ease(Tween.EASE_OUT)
