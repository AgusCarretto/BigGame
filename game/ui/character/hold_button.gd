class_name HoldButton
extends Button
## R3.9a: el "+" de un atributo. Apoyar el dedo (o el clic, o A/Enter con el foco) avisa `began` (muestra la vista
## previa); mantenerlo HOLD segundos llena un anillo dorado alrededor y avisa `held` (gasta el punto); soltar antes
## avisa `let_go` y el anillo se vacía (no gasta). El anillo va adentro del botón, alrededor del "+". Todo en reloj real: anda con el juego en pausa.
## Nunca se vuelve a crear mientras se aprieta (si se borrara, no llegaría el `button_up`).

signal began
signal held
signal let_go

## Segundos que hay que mantenerlo.
const HOLD: float = 0.5
## El anillo recién se ve pasado este momento: un toque corto no lo hace titilar.
const RING_DELAY: float = 0.06
const RING_W: float = 3.0
const TRACK: Color = Color(0.1, 0.06, 0.1, 0.75)

## Cuánto se llenó el anillo (0..1).
var progress: float = 0.0
var _down_ms: int = -1
var _done: bool = false
var _last_ms: int = 0
## Solo para las capturas: deja el anillo quieto donde está.
var freeze: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	button_down.connect(_on_down)
	button_up.connect(_on_up)


func holding() -> bool:
	return _down_ms >= 0 and not _done


func _on_down() -> void:
	if disabled:
		return
	_down_ms = Time.get_ticks_msec()
	_done = false
	began.emit()


func _on_up() -> void:
	var was: bool = _down_ms >= 0
	_down_ms = -1
	if was and not _done:
		let_go.emit()
	_done = false


## Lo que queda si se suelta en otro lado: el anillo se vacía.
func cancel() -> void:
	_down_ms = -1
	_done = false


func _process(_delta: float) -> void:
	var now: int = Time.get_ticks_msec()
	var real: float = clampf(float(now - _last_ms) / 1000.0, 0.0, 0.1)
	_last_ms = now
	if freeze:
		return
	if _down_ms >= 0 and not _done:
		var t: float = float(now - _down_ms) / 1000.0
		progress = clampf((t - RING_DELAY) / (HOLD - RING_DELAY), 0.0, 1.0)
		if t >= HOLD:
			progress = 1.0
			_done = true
			held.emit()
		queue_redraw()
	elif progress > 0.0:
		progress = maxf(0.0, progress - real * (2.0 if _done else 6.0))
		queue_redraw()


func _draw() -> void:
	if progress <= 0.0:
		return
	var c: Vector2 = size / 2.0
	var r: float = minf(size.x, size.y) / 2.0 - 6.0
	draw_arc(c, r, 0.0, TAU, 40, TRACK, RING_W + 2.0, false)
	draw_arc(c, r, -PI / 2.0, -PI / 2.0 + TAU * progress, 40, UiKit.GOLD, RING_W, false)
	if progress >= 1.0:
		draw_arc(c, r + 2.0, 0.0, TAU, 40, Color(1, 1, 0.85, 0.6), 1.0, false)
