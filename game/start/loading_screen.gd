class_name LoadingScreen
extends CanvasLayer
## Pantalla de carga: la ilustración de carga (provisoria), el nombre provisorio del juego, una barra de progreso y el
## porcentaje. La ilustración se carga al armarla y se libera con la pantalla (no queda en memoria de video).

const BG_PATH: String = "res://assets/prologo/carga.jpg"
const GOLD: Color = Color(1.0, 0.86, 0.45)
const BAR: Vector2 = Vector2(240, 8)

var progress: float = 0.0
var _root: Control
var _shown: float = 0.0
var _text: Label
## La barra va en su propio nodo, arriba de la ilustración (dibujada en _root quedaba tapada por ella).
var _bar: Control


func _ready() -> void:
	layer = 20
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	var bg := TextureRect.new()
	bg.name = "Background"
	bg.texture = load(BG_PATH)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_root.add_child(bg)
	var title := UiText.label("BigGame", UiText.BIG, GOLD, 6)
	title.name = "Logo"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.set_anchors_preset(Control.PRESET_CENTER_TOP)
	title.offset_left = -160
	title.offset_right = 160
	title.offset_top = 96
	_root.add_child(title)
	_text = UiText.label(percent_text(0.0))
	_text.name = "Percent"
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_text.offset_left = -160
	_text.offset_right = 160
	_text.offset_top = -66
	_root.add_child(_text)
	_bar = Control.new()
	_bar.name = "Bar"
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bar.draw.connect(_draw_bar)
	_root.add_child(_bar)


## "Cargando… 42 %" (lo que se ve de la barra, no lo que ya cargó: así el número y la barra van juntos).
static func percent_text(value: float) -> String:
	return TranslationServer.translate("LOADING_PERCENT") % int(floor(clampf(value, 0.0, 1.0) * 100.0))


## Cuánto se ve lleno (sigue a `progress` suave, para que no salte).
func shown() -> float:
	return _shown


func _process(delta: float) -> void:
	_shown = move_toward(_shown, clampf(progress, 0.0, 1.0), delta * 2.5)
	_text.text = percent_text(_shown)
	_bar.queue_redraw()


func _draw_bar() -> void:
	var size: Vector2 = _bar.size
	var r := Rect2(Vector2(round((size.x - BAR.x) / 2.0), size.y - 40), BAR)
	_bar.draw_rect(r.grow(2), Color(0.05, 0.03, 0.07, 0.85))
	_bar.draw_rect(Rect2(r.position, Vector2(round(r.size.x * _shown), r.size.y)), GOLD)
