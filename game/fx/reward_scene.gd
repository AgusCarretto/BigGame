class_name RewardScene
extends Node
## R3.9b: el festejo de un pedazo de corazón (~2,5 s) o de un corazón nuevo (~5 s).
##
## Pausa el juego; el jugador (que alza el premio), el HUD y, con el corazón, la cámara siguen con reloj real. Agacha
## la música (Audio.duck) y suena su fanfarria. Un toque o un botón lo saltea desde `saltar_desde`. El premio ya está
## dado y guardado antes de empezar (Main.give_heart): cerrar la app a mitad no lo pierde ni lo duplica.
##
## Pedazo: lo alza sobre la cabeza con rayos suaves; aparece un corazón grande con los pedazos que tenías y el nuevo
## vuela a su lugar y encaja. Corazón: la sala se oscurece (menos alrededor del héroe), la cámara se acerca, los cuatro
## pedazos se juntan con un destello (o el corazón entero de un jefe brilla), late dos veces y vuela al HUD: aparece
## el lugar nuevo y los corazones se llenan uno a uno, con una nota cada uno.
##
## Valores en data/premios.json. "Reducir efectos" (Settings) saca los destellos blancos.

signal finished

enum Kind { PIECE, HEART }

const GOLD: Color = Color(1.0, 0.86, 0.42)
const DARK: Color = Color(0.02, 0.01, 0.05)
const RAYS: int = 10
## Dónde quedan las manos en alto (desde los pies, en el mundo): el premio va encima, en pantalla.
const HANDS: float = 50.0
## Borde claro de los pedazos (se leen como pedazo de corazón, no como una banderita).
const RIM: Color = Color(1.0, 0.93, 0.78, 0.9)
## Notas del llenado (semitonos sobre el Do de "nota"): la pentatónica del motivo, una octava.
const FILL_NOTES: Array[int] = [0, 2, 4, 7, 9, 12]

var kind: Kind = Kind.PIECE
## Corazón: true si llega con el cuarto pedazo (los cuatro se juntan); false, entero (de un jefe).
var from_pieces: bool = true
## El pedazo que llega (0..3): también cuántos había antes en el corazón que se arma.
var piece: int = 0
## Corazones que había antes (el nuevo va en ese lugar del HUD).
var hearts_before: int = 1
var reduce_flashes: bool = false
var player: Player
var hud: Hud
var camera: GameCamera
## Los botones táctiles se esconden mientras dura (está en pausa: no sirven, y brillan sobre la sala oscura).
var controls: CanvasLayer

static var _data: Dictionary = {}

var _cfg: Dictionary
var _t0: int = 0
var _length: float = 1.0
var _was_paused: bool = false
var _done: bool = false
var _skipped: bool = false
var _modes: Dictionary = {}
var _fanfare: AudioStreamPlayer
var _back: CanvasLayer
var _dark: Control
var _front: CanvasLayer
var _rays: Control
var _fg: Control
var _font: Font
var _landed: bool = false
var _filled: int = 0
var _fill_step: float = 0.1
var _fill_from: float = 0.0
var _focus: Vector2
var _sparks: Array[Dictionary] = []
var _controls_shown: bool = true


static func data() -> Dictionary:
	if _data.is_empty():
		_data = JSON.parse_string(FileAccess.get_file_as_string("res://data/premios.json"))
	return _data


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_cfg = data()["pedazo" if kind == Kind.PIECE else "corazon"]
	_font = UiText.font()
	_t0 = Time.get_ticks_msec()
	_was_paused = get_tree().paused
	get_tree().paused = true
	_keep_running(player.get_visual())
	_keep_running(hud)
	player.get_visual().play("spellcast" if player.get_visual().has_anim("spellcast") else "combat_idle", Vector2.DOWN)
	_focus = player.global_position + Vector2(0, -24)
	if is_instance_valid(controls):
		_controls_shown = controls.visible
		controls.visible = false
	if kind == Kind.HEART:
		_keep_running(camera)
		hud.hold_hearts()
		var n: int = hearts_before + 1
		_fill_step = minf(float(_cfg["llenar_cada"]), float(_cfg["llenar_max"]) / n)
		_fill_from = float(_cfg["vuelo_desde"]) + float(_cfg["vuelo"]) + float(_cfg["lugar"])
		_length = _fill_from + _fill_step * n + float(_cfg["salida"])
	else:
		_length = float(_cfg["segundos"])
	_back = CanvasLayer.new()
	_back.layer = 3
	add_child(_back)
	_dark = _canvas(_back, _draw_dark)
	_front = CanvasLayer.new()
	_front.layer = 6
	add_child(_front)
	_rays = _canvas(_front, _draw_rays)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_rays.material = add
	_fg = _canvas(_front, _draw_fg)
	var audio: Node = get_node_or_null("/root/Audio")
	if audio:
		audio.call("duck", float(_cfg["musica_db"]), 0.2)
		_fanfare = audio.call("play_sfx", str(_cfg["sonido"]))


func _canvas(layer: CanvasLayer, draw_fn: Callable) -> Control:
	var c := Control.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(draw_fn)
	layer.add_child(c)
	return c


func _keep_running(n: Node) -> void:
	if n == null or not is_instance_valid(n):
		return
	_modes[n] = n.process_mode
	n.process_mode = Node.PROCESS_MODE_ALWAYS


## Segundos desde que empezó (reloj real).
func elapsed() -> float:
	return (Time.get_ticks_msec() - _t0) / 1000.0


func length() -> float:
	return _length


func is_done() -> bool:
	return _done


func was_skipped() -> bool:
	return _skipped


## Corazones que ya se llenaron en el HUD (para los tests).
func filled() -> int:
	return _filled


func _process(delta: float) -> void:
	if _done:
		return
	var t: float = elapsed()
	if kind == Kind.HEART:
		_tick_heart(t)
	elif not _landed and t >= _land_time():
		_landed = true
		_burst(_slot_center(piece), 10)
		_note(0)
	_tick_sparks(delta)
	_dark.queue_redraw()
	_rays.queue_redraw()
	_fg.queue_redraw()
	if t >= _length:
		_finish()


## Toques, clics, teclas y botones: no llegan al juego mientras dura; desde `saltar_desde`, lo saltean.
func _input(event: InputEvent) -> void:
	if _done:
		return
	var press: bool = (event is InputEventScreenTouch and event.pressed) \
		or (event is InputEventMouseButton and event.pressed) \
		or (event is InputEventKey and event.pressed and not event.echo) \
		or (event is InputEventJoypadButton and event.pressed)
	if press or event is InputEventScreenDrag or event is InputEventMouseMotion:
		get_viewport().set_input_as_handled()
	if press and elapsed() >= float(data()["saltar_desde"]):
		skip()


## Lo saltea: todo queda como al final (los corazones llenos, la cámara y la música en su lugar).
func skip() -> void:
	if _done:
		return
	_skipped = true
	if is_instance_valid(_fanfare) and _fanfare.playing:
		_fanfare.stop()
	_finish()


func _finish() -> void:
	if _done:
		return
	_done = true
	if kind == Kind.HEART:
		if is_instance_valid(camera):
			camera.set_close_up(0.0, _focus, 1.0)
		if is_instance_valid(hud) and is_instance_valid(player):
			if not _landed:
				hud.reveal_heart()
			hud.release_hearts(player.get_health().hp, player.get_health().max_hp)
	for n: Node in _modes:
		if is_instance_valid(n):
			n.process_mode = _modes[n]
	_modes.clear()
	if is_instance_valid(controls):
		controls.visible = _controls_shown
	var audio: Node = get_node_or_null("/root/Audio")
	if audio:
		audio.call("unduck", 0.8)
	if is_inside_tree():
		get_tree().paused = _was_paused
		get_tree().call_group(&"touch_controls", "release_stick")
	finished.emit()
	if is_inside_tree() and not is_queued_for_deletion():
		queue_free()


func _exit_tree() -> void:
	if not _done:
		_finish()


# --- Tiempos --------------------------------------------------------------------------------------------------------

func _land_time() -> float:
	return float(_cfg["corazon_desde"]) + 0.15 + float(_cfg["vuelo"])


func _join_time() -> float:
	return float(_cfg["juntar_desde"]) + float(_cfg["juntar"])


func _tick_heart(t: float) -> void:
	# La cámara se acerca y, cuando el corazón vuela al HUD, vuelve.
	var zin: float = _smooth(t / float(_cfg["zoom_segundos"]))
	var zout: float = _smooth((t - float(_cfg["vuelo_desde"])) / float(_cfg["vuelo"]))
	camera.set_close_up(zin * (1.0 - zout), _focus, float(_cfg["zoom"]))
	if not _landed and t >= _join_time() and not has_meta("joined"):
		set_meta("joined", true)
		_burst(_overhead(), 16)
	if not _landed and t >= float(_cfg["vuelo_desde"]) + float(_cfg["vuelo"]):
		_landed = true
		hud.reveal_heart()
		_burst(hud.heart_rect(hearts_before).get_center(), 8)
	var n: int = hearts_before + 1
	while _landed and _filled < n and t >= _fill_from + _fill_step * _filled:
		hud.fill_heart(_filled)
		_note(_filled * (FILL_NOTES.size() - 1) / maxi(1, n - 1))
		_filled += 1


func _note(step: int) -> void:
	var audio: Node = get_node_or_null("/root/Audio")
	if audio:
		audio.call("play_sfx", "nota", pow(2.0, FILL_NOTES[clampi(step, 0, FILL_NOTES.size() - 1)] / 12.0))


static func _smooth(k: float) -> float:
	k = clampf(k, 0.0, 1.0)
	return k * k * (3.0 - 2.0 * k)


## Lo que queda de todo al salir (1 → 0 en `salida`).
func _out() -> float:
	return clampf((_length - elapsed()) / float(_cfg["salida"]), 0.0, 1.0)


# --- Posiciones (pantalla) ------------------------------------------------------------------------------------------

func _to_screen(world: Vector2) -> Vector2:
	return player.get_viewport().get_canvas_transform() * world


## Sobre las manos en alto, en pantalla (sube en `alzar`): el dibujo, a escala s, queda entero encima de la cabeza
## también con la cámara cerca.
func _overhead(s: float = 3.0) -> Vector2:
	var k: float = _smooth(elapsed() / float(_cfg["alzar"]))
	var hands: Vector2 = _to_screen(player.global_position + Vector2(0, -HANDS))
	return (hands - Vector2(0, lerpf(-8.0, HeartArt.H * s / 2.0 + 2.0, k))).round()


## Pedazo: el corazón grande, arriba al centro.
func _big_center() -> Vector2:
	return Vector2(320, float(_cfg.get("corazon_y", 92)))


## Centro del cuarto k en el corazón (en sus píxeles de 12×10).
static func _quarter_center(k: int) -> Vector2:
	var q: Vector2i = HeartArt.ORDER[clampi(k, 0, 3)]
	return Vector2(q.x * 6 + 3, 2 if q.y == 0 else 6)


func _slot_center(k: int) -> Vector2:
	return _big_center() + (_quarter_center(k) - Vector2(HeartArt.W, HeartArt.H) / 2.0) * 4.0


# --- Dibujo ---------------------------------------------------------------------------------------------------------

## El cuarto k con un borde claro de un píxel (a escala) alrededor: su silueta blanca corrida dos píxeles a cada lado.
func _quarter_rimmed(k: int, c: Vector2, s: float, a: float) -> void:
	_quarter_rim(k, c, s, a)
	_quarter_tex(k, c, s, Color(1, 1, 1, a))


func _quarter_rim(k: int, c: Vector2, s: float, a: float) -> void:
	var origin: Vector2 = (c - _quarter_center(k) * s).round()
	for d: Vector2 in [Vector2(-2, 0), Vector2(2, 0), Vector2(0, -2), Vector2(0, 2), Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		_fg.draw_set_transform(origin + d * s, 0.0, Vector2(s, s))
		_fg.draw_texture(HeartArt.flash(k), Vector2.ZERO, Color(RIM, RIM.a * a))
	_fg.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Un dibujo del corazón (12×10) centrado en c, a escala s.
func _heart_tex(tex: Texture2D, c: Vector2, s: float, col: Color = Color.WHITE) -> void:
	var origin: Vector2 = (c - Vector2(HeartArt.W, HeartArt.H) * s / 2.0).round()
	_fg.draw_set_transform(origin, 0.0, Vector2(s, s))
	_fg.draw_texture(tex, Vector2.ZERO, col)
	_fg.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## El cuarto k (su textura es el corazón entero con solo ese cuarto) con su centro en c.
func _quarter_tex(k: int, c: Vector2, s: float, col: Color = Color.WHITE) -> void:
	var origin: Vector2 = (c - _quarter_center(k) * s).round()
	_fg.draw_set_transform(origin, 0.0, Vector2(s, s))
	_fg.draw_texture(HeartArt.quarter(k), Vector2.ZERO, col)
	_fg.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## La sala se oscurece menos alrededor del héroe (un círculo de píxeles con un borde a media luz).
func _draw_dark() -> void:
	if kind != Kind.HEART:
		return
	var t: float = elapsed()
	var a: float = float(_cfg["oscuro"]) * _smooth(t / float(_cfg["oscuro_entra"])) * _out()
	if a <= 0.01:
		return
	var size: Vector2 = _dark.size
	var c: Vector2 = _to_screen(player.global_position + Vector2(0, -18)).round()
	var r1: float = float(_cfg["oscuro_radio"]) * camera.zoom.x
	var r2: float = r1 + 8.0 * camera.zoom.x
	var full := Color(DARK, a)
	var half := Color(DARK, a * 0.55)
	var top: float = maxf(0.0, c.y - r2)
	var bottom: float = minf(size.y, c.y + r2)
	_dark.draw_rect(Rect2(0, 0, size.x, top), full)
	_dark.draw_rect(Rect2(0, bottom, size.x, size.y - bottom), full)
	for y: int in range(int(top), int(bottom)):
		var dy: float = y + 0.5 - c.y
		var w2: float = roundf(sqrt(maxf(0.0, r2 * r2 - dy * dy)))
		var w1: float = roundf(sqrt(maxf(0.0, r1 * r1 - dy * dy)))
		_dark.draw_rect(Rect2(0, y, c.x - w2, 1), full)
		_dark.draw_rect(Rect2(c.x + w2, y, size.x - c.x - w2, 1), full)
		_dark.draw_rect(Rect2(c.x - w2, y, w2 - w1, 1), half)
		_dark.draw_rect(Rect2(c.x + w1, y, w2 - w1, 1), half)


## Rayos suaves detrás del premio mientras está en alto (se suman a la luz: no tapan).
func _draw_rays() -> void:
	var t: float = elapsed()
	var a: float = _smooth(t / float(_cfg["alzar"]))
	var c: Vector2
	var r: float = 38.0
	if kind == Kind.PIECE:
		var fly: float = float(_cfg["corazon_desde"]) + 0.15
		a *= 1.0 - _smooth((t - fly) / 0.3)
		c = _overhead()
	else:
		a *= 1.0 - _smooth((t - float(_cfg["vuelo_desde"])) / 0.25)
		var grown: float = _smooth((t - _join_time()) / 0.3)
		c = _overhead(lerpf(3.0, 4.0, grown))
		r = 38.0 + 14.0 * grown
	if a <= 0.01:
		return
	# Resplandor redondo detrás, y los rayos que giran despacio.
	for i: int in 3:
		_rays.draw_circle(c, 7.0 + i * 6.0, Color(GOLD, 0.16 * a))
	var turn: float = t * 0.6
	for i: int in RAYS:
		var ang: float = turn + TAU * i / RAYS
		var w: float = 0.11
		var pts := PackedVector2Array([c, c + Vector2.from_angle(ang - w) * r, c + Vector2.from_angle(ang + w) * r])
		var cols := PackedColorArray([Color(GOLD, 0.75 * a), Color(GOLD, 0.0), Color(GOLD, 0.0)])
		_rays.draw_polygon(pts, cols)


func _draw_fg() -> void:
	if kind == Kind.PIECE:
		_draw_piece()
	else:
		_draw_heart()
	for s: Dictionary in _sparks:
		var k: float = float(s["t"]) / float(s["life"])
		_fg.draw_rect(Rect2((s["p"] as Vector2).floor(), Vector2.ONE * (2.0 if k < 0.4 else 1.0)), Color(1.0, 0.95, 0.75, 1.0 - k))


func _draw_piece() -> void:
	var t: float = elapsed()
	var out: float = _out()
	var appear: float = float(_cfg["corazon_desde"])
	var fly_from: float = appear + 0.15
	var land: float = _land_time()
	# El corazón grande con los pedazos que tenías.
	if t >= appear:
		var k: float = _smooth((t - appear) / 0.2)
		var big: Vector2 = _big_center()
		var col := Color(1, 1, 1, k * out)
		# Un disco oscuro suave detrás: se lee sobre cualquier piso.
		_fg.draw_circle(big, 36.0, Color(0.05, 0.03, 0.07, 0.3 * k * out))
		_fg.draw_circle(big, 30.0, Color(0.05, 0.03, 0.07, 0.3 * k * out))
		_heart_glow(big, 4.0, 0.35 * k * out)
		_heart_tex(HeartArt.heart(piece + 1 if t >= land else piece), big, 4.0, col)
		if t >= land:
			var f: float = 1.0 - clampf((t - land) / float(_cfg["encaje_destello"]), 0.0, 1.0)
			var fa: float = f * (0.35 if reduce_flashes else 0.95) * out
			if fa > 0.0:
				_heart_tex(HeartArt.flash(piece), big, 4.0, Color(1, 1, 1, fa))
			_label(tr("GOT_HEART_PIECE") % [piece + 1, Hearts.pieces_per_heart()], big + Vector2(0, 36), clampf((t - land) / 0.2, 0.0, 1.0) * out)
	# El pedazo: en alto, y después vuela a su lugar.
	if t < land:
		var p: Vector2 = _overhead()
		var s: float = 3.0
		if t >= fly_from:
			var k: float = _smooth((t - fly_from) / (land - fly_from))
			var mid: Vector2 = p.lerp(_slot_center(piece), 0.5) + Vector2(0, -18)
			p = p.lerp(mid, k).lerp(mid.lerp(_slot_center(piece), k), k)
			s = lerpf(3.0, 4.0, k)
		var bob: float = roundf(sin(t * 5.0)) if t < fly_from else 0.0
		_quarter_rimmed(piece, p + Vector2(0, bob), s, 1.0)


func _draw_heart() -> void:
	var t: float = elapsed()
	var out: float = _out()
	var join_from: float = float(_cfg["juntar_desde"])
	var join: float = _join_time()
	var fly_from: float = float(_cfg["vuelo_desde"])
	var fly: float = float(_cfg["vuelo"])
	_label(tr("GOT_HEART") % (hearts_before + 1), Vector2(320, 334), clampf((t - join) / 0.25, 0.0, 1.0) * out)
	if _landed:
		return
	var c: Vector2 = _overhead(3.0)
	var bob: float = roundf(sin(t * 5.0)) if t < join else 0.0
	if t < join:
		if from_pieces:
			# Los cuatro pedazos: el nuevo en alto desde el principio, los otros tres llegan abiertos y se juntan.
			var k: float = _smooth((t - join_from) / (join - join_from))
			k = k * k
			# Primero todos los bordes y después los pedazos: el borde de uno nunca pisa al de al lado.
			for pass_: int in 2:
				for q: int in 4:
					var a: float = 1.0 if q == piece else clampf((t - join_from) / 0.15, 0.0, 1.0)
					if a <= 0.0:
						continue
					var dir: Vector2 = (_quarter_center(q) - Vector2(HeartArt.W, HeartArt.H) / 2.0).normalized()
					var spread: float = (16.0 if q != piece else 0.0) * (1.0 - k)
					var at: Vector2 = c + (_quarter_center(q) - Vector2(HeartArt.W, HeartArt.H) / 2.0) * 3.0 + dir * spread + Vector2(0, bob)
					if pass_ == 0:
						_quarter_rim(q, at, 3.0, a)
					else:
						_quarter_tex(q, at, 3.0, Color(1, 1, 1, a))
		else:
			# El corazón entero de un jefe: brilla cada vez más hasta el destello.
			var k: float = clampf((t - join_from) / (join - join_from), 0.0, 1.0)
			_heart_glow(c + Vector2(0, bob), 3.0, 0.8 * k)
			_heart_tex(HeartArt.heart(4), c + Vector2(0, bob), 3.0)
		return
	# Juntos: crece, late y vuela al lugar nuevo del HUD.
	var s: float = lerpf(3.0, 4.0, _smooth((t - join) / 0.15))
	for beat: float in _cfg["latidos"]:
		var b: float = (t - float(beat)) / 0.2
		if b >= 0.0 and b < 1.0:
			s += sin(b * PI) * 0.8
	var p: Vector2 = _overhead(s)
	if t >= fly_from:
		var k: float = _smooth((t - fly_from) / fly)
		var to: Vector2 = hud.heart_rect(hearts_before).get_center()
		var mid: Vector2 = c.lerp(to, 0.5) + Vector2(0, -30)
		p = c.lerp(mid, k).lerp(mid.lerp(to, k), k)
		s = lerpf(s, float(Hud.HEART_SCALE), k)
		if randf() < 0.6:
			_sparks.append({"p": p + Vector2(randf_range(-4, 4), randf_range(-4, 4)), "v": Vector2.ZERO, "t": 0.0, "life": 0.35})
	_heart_glow(p, s, 0.6)
	_heart_tex(HeartArt.heart(4), p, s)
	var f: float = 1.0 - clampf((t - join) / float(_cfg["destello"]), 0.0, 1.0)
	if f > 0.0:
		var fa: float = f * (0.3 if reduce_flashes else 1.0)
		for q: int in 4:
			_heart_tex(HeartArt.flash(q), p, s, Color(1, 1, 1, fa))
		if not reduce_flashes:
			_fg.draw_rect(Rect2(Vector2.ZERO, _fg.size), Color(1, 1, 1, 0.35 * f * f))


## Aro de luz alrededor del corazón (el de HeartArt, a la misma escala).
func _heart_glow(c: Vector2, s: float, a: float) -> void:
	if a <= 0.0:
		return
	var origin: Vector2 = (c - Vector2(HeartArt.W + 2, HeartArt.H + 2) * s / 2.0).round()
	_fg.draw_set_transform(origin, 0.0, Vector2(s, s))
	_fg.draw_texture(HeartArt.glow(), Vector2.ZERO, Color(1, 1, 1, a))
	_fg.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Un renglón centrado en c (línea de base), con contorno.
func _label(text: String, c: Vector2, a: float) -> void:
	if a <= 0.0:
		return
	var w: float = _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiText.SIZE).x
	var pos := Vector2(roundf(c.x - w / 2.0), roundf(c.y))
	_fg.draw_rect(Rect2(pos + Vector2(-6, -13), Vector2(w + 12, 18)), Color(0.05, 0.03, 0.07, 0.75 * a))
	_fg.draw_string_outline(_font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiText.SIZE, 4, Color(UiText.OUTLINE, a))
	_fg.draw_string(_font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiText.SIZE, Color(GOLD, a))


func _burst(at: Vector2, n: int) -> void:
	for i: int in n:
		var ang: float = TAU * i / n + randf_range(-0.2, 0.2)
		_sparks.append({"p": at, "v": Vector2.from_angle(ang) * randf_range(40.0, 80.0), "t": 0.0, "life": randf_range(0.35, 0.6)})


func _tick_sparks(delta: float) -> void:
	var dt: float = minf(delta, 0.05)
	for s: Dictionary in _sparks.duplicate():
		s["t"] = float(s["t"]) + dt
		s["p"] = (s["p"] as Vector2) + (s["v"] as Vector2) * dt
		s["v"] = (s["v"] as Vector2) * 0.9
		if float(s["t"]) >= float(s["life"]):
			_sparks.erase(s)
