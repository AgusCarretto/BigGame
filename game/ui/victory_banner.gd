class_name VictoryBanner
extends Control
## R2.4: cartel grande al vencer a un jefe ("¡Capitán Esqueleto derrotado!"). Entra creciendo, queda un rato y se
## desvanece. Va con reloj real, así la cámara lenta del remate no lo frena. Letra grande (UiText.BIG), dorada, con
## una franja oscura detrás para leerse sobre cualquier sala.

const GOLD: Color = Color(1.0, 0.86, 0.42)
const BAND: Color = Color(0.08, 0.05, 0.06, 0.7)
const IN: float = 0.25
const HOLD: float = 2.2
const OUT: float = 0.6
## R3.6a: arriba del centro (abajo tapaba la acción y los botones táctiles), debajo del HUD y de la barra del jefe;
## los avisos (subir de nivel, sala limpia) esperan a que termine (`Main._hold_messages`). Un texto que no entra en
## MAX_W va en dos renglones.
const Y: float = 132.0
const MAX_W: float = 500.0
const LINE: float = 36.0

var text: String = ""
var _t0: int = 0
var _font: Font


static func show_on(layer: Node, message: String) -> VictoryBanner:
	var b := VictoryBanner.new()
	b.text = message
	layer.add_child(b)
	return b


func _ready() -> void:
	name = "VictoryBanner"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = UiText.font()
	_t0 = Time.get_ticks_msec()


func elapsed() -> float:
	return float(Time.get_ticks_msec() - _t0) / 1000.0


func _process(_delta: float) -> void:
	if elapsed() > IN + HOLD + OUT:
		queue_free()
		return
	queue_redraw()


## Los renglones del cartel: uno, o dos cortados en el espacio más cerca del medio si no entra en MAX_W.
func lines() -> PackedStringArray:
	if _width(text) <= MAX_W or not text.contains(" "):
		return PackedStringArray([text])
	var best: int = -1
	for i: int in text.length():
		if text[i] == " " and (best < 0 or absi(i - text.length() / 2) < absi(best - text.length() / 2)):
			best = i
	return PackedStringArray([text.substr(0, best), text.substr(best + 1)])


func _width(s: String) -> float:
	return _font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, UiText.BIG).x


func _draw() -> void:
	var t: float = elapsed()
	var a: float = clampf(t / IN, 0.0, 1.0) if t < IN + HOLD else clampf(1.0 - (t - IN - HOLD) / OUT, 0.0, 1.0)
	var rows: PackedStringArray = lines()
	var w: float = 0.0
	for r: String in rows:
		w = maxf(w, _width(r))
	var vw: float = get_viewport_rect().size.x
	# La franja se abre del centro hacia los costados.
	var open: float = clampf(t / IN, 0.0, 1.0)
	var band_w: float = (w + 48.0) * open
	var h: float = 40.0 + LINE * (rows.size() - 1)
	draw_rect(Rect2(Vector2((vw - band_w) / 2.0, Y - 30.0).round(), Vector2(band_w, h).round()), Color(BAND, BAND.a * a))
	draw_rect(Rect2(Vector2((vw - band_w) / 2.0, Y - 31.0).round(), Vector2(band_w, 1.0).round()), Color(GOLD, 0.6 * a))
	draw_rect(Rect2(Vector2((vw - band_w) / 2.0, Y - 30.0 + h).round(), Vector2(band_w, 1.0).round()), Color(GOLD, 0.6 * a))
	for i: int in rows.size():
		var pos := Vector2(roundf((vw - _width(rows[i])) / 2.0), Y + LINE * i)
		draw_string_outline(_font, pos, rows[i], HORIZONTAL_ALIGNMENT_LEFT, -1, UiText.BIG, 6, Color(UiText.OUTLINE, a))
		draw_string(_font, pos, rows[i], HORIZONTAL_ALIGNMENT_LEFT, -1, UiText.BIG, Color(GOLD, a))
