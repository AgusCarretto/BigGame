class_name FpsCounter
extends Label
## Contador de FPS (se prende desde el Menú): cuadros por segundo, milisegundos por cuadro (promedio) y el peor
## momento de los últimos 3 segundos. Se actualiza dos veces por segundo; anda con el juego en pausa.

const EVERY: float = 0.5
const WINDOW: float = 3.0

var _t: float = 0.0
var _frames: int = 0
var _samples: Array = [] # [tiempo, fps] de los últimos WINDOW segundos
var _clock: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	UiText.style(self, UiText.SIZE, Color(0.7, 1.0, 0.7))
	set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	offset_left = 8
	offset_top = -86
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func _process(delta: float) -> void:
	_clock += delta
	_t += delta
	_frames += 1
	if _t < EVERY:
		return
	var now: float = _frames / _t
	_samples.append([_clock, now])
	while not _samples.is_empty() and float(_samples[0][0]) < _clock - WINDOW:
		_samples.pop_front()
	var worst: float = now
	for s: Array in _samples:
		worst = minf(worst, float(s[1]))
	text = tr("FPS_TEXT") % [roundi(now), 1000.0 * _t / _frames, roundi(worst)]
	_t = 0.0
	_frames = 0
