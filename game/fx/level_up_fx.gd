class_name LevelUpFx
extends Node2D
## Festejo de subir de nivel, pegado al jugador: una columna de luz dorada que sube y se apaga, dos anillos que se
## abren en el piso, chispas que suben y una luz que ilumina alrededor.
## R3.9b: además "¡Nivel N!" con las letras que caen una a una (arriba, fuera del medio de la pelea) y el punto que
## vuela del héroe al retrato del HUD (recién ahí aparece el "+N": Hud.points_lag). No pausa ni quita el control.
## Varios niveles juntos (o seguidos mientras dura) son un solo festejo: `bump` cambia el número y manda otro punto.
## Reloj real; valores en data/premios.json → nivel. Se borra solo.

const GOLD: Color = Color(1.0, 0.85, 0.35)
## Lo del mundo (columna, anillos, luz).
const DURATION: float = 1.1

var level: int = 1
var hud: Hud
var reduce_flashes: bool = false

var _cfg: Dictionary
var _t0: int = 0
var _end: float = 1.4
var _light: PointLight2D
var _ui: CanvasLayer
var _text: Control
var _star_from: float = 0.7
var _star_done: bool = false
var _bump_t: float = -1.0
var _font: Font
var _star_tex: Texture2D


func _ready() -> void:
	z_index = 5
	_cfg = RewardScene.data()["nivel"]
	_t0 = Time.get_ticks_msec()
	_end = float(_cfg["segundos"])
	_star_from = float(_cfg["punto_desde"])
	_font = UiText.font()
	_star_tex = MenuArt.icon_texture("estrella")
	var p := CPUParticles2D.new()
	p.amount = 28
	p.lifetime = 0.9
	p.one_shot = true
	p.explosiveness = 0.75
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(12, 4)
	p.direction = Vector2.UP
	p.spread = 18.0
	p.gravity = Vector2(0, 30)
	p.initial_velocity_min = 50.0
	p.initial_velocity_max = 110.0
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.0
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Color(1, 1, 0.85, 1), Color(GOLD, 0.9), Color(GOLD, 0.0)])
	ramp.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
	p.color_ramp = ramp
	p.emitting = true
	add_child(p)
	_light = PointLight2D.new()
	var grad := Gradient.new()
	grad.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 128
	tex.height = 128
	_light.texture = tex
	_light.color = GOLD
	_light.energy = 0.0
	_light.texture_scale = 1.6
	_light.position = Vector2(0, -20)
	add_child(_light)
	_ui = CanvasLayer.new()
	_ui.layer = 6
	add_child(_ui)
	_text = Control.new()
	_text.set_anchors_preset(Control.PRESET_FULL_RECT)
	_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_text.draw.connect(_draw_ui)
	_ui.add_child(_text)


## Segundos desde que empezó (reloj real).
func elapsed() -> float:
	return (Time.get_ticks_msec() - _t0) / 1000.0


## Otro nivel mientras dura: cambia el número (con un saltito) y vuela otro punto.
func bump(new_level: int) -> void:
	level = new_level
	var t: float = elapsed()
	_bump_t = t
	if _star_done or t > _star_from:
		_star_from = maxf(t, float(_cfg["punto_desde"]))
		_star_done = false
	_end = maxf(_end, _star_from + float(_cfg["punto_vuelo"]) + 0.25)


## Si el punto ya llegó al retrato.
func star_landed() -> bool:
	return _star_done


func _process(_delta: float) -> void:
	var t: float = elapsed()
	# Sube en 0,08 s y se apaga: el arranque no quema al héroe.
	_light.energy = (0.6 if reduce_flashes else 1.0) * minf(1.0, t / 0.08) * maxf(0.0, 1.0 - t / DURATION)
	queue_redraw()
	_text.queue_redraw()
	if not _star_done and t >= _star_from + float(_cfg["punto_vuelo"]):
		_land_star()
	if t >= _end:
		queue_free()


func _land_star() -> void:
	_star_done = true
	if is_instance_valid(hud):
		hud.points_lag = 0
		hud.portrait.pop()
	var audio: Node = get_node_or_null("/root/Audio")
	if audio:
		audio.call("play_sfx", "nota", 1.5)


func _exit_tree() -> void:
	# Si se corta antes (cambio de lugar), el "+N" igual aparece.
	if is_instance_valid(hud):
		hud.points_lag = 0


func _draw() -> void:
	var k: float = clampf(elapsed() / DURATION, 0.0, 1.0)
	if k >= 1.0:
		return
	# Columna de luz: sube rápido y se angosta mientras se apaga.
	var h: float = 70.0 * minf(1.0, k * 4.0)
	var w: float = 14.0 * (1.0 - k)
	for i in 6:
		var a: float = (1.0 - k) * 0.12 * (6 - i)
		draw_rect(Rect2(-w / 2.0 - i, -h, w + i * 2, h), Color(GOLD, a * 0.5))
	draw_rect(Rect2(-w / 4.0, -h, w / 2.0, h), Color(1, 1, 0.9, (1.0 - k) * (0.5 if reduce_flashes else 0.8)))
	# Dos anillos en el piso (elipses), uno detrás del otro.
	for j in 2:
		var kk: float = clampf(k * 1.4 - j * 0.25, 0.0, 1.0)
		if kk <= 0.0 or kk >= 1.0:
			continue
		var r: float = 6.0 + 38.0 * (1.0 - pow(1.0 - kk, 2.0))
		var pts := PackedVector2Array()
		for s in 33:
			var ang: float = TAU * s / 32.0
			pts.append(Vector2(cos(ang) * r, sin(ang) * r * 0.4).round())
		draw_polyline(pts, Color(GOLD, 1.0 - kk), 2.0)


## "¡Nivel N!" (cada letra cae desde arriba y se asienta) y el punto que vuela al retrato.
func _draw_ui() -> void:
	var t: float = elapsed()
	var text: String = tr("LEVEL_N") % level
	var until: float = maxf(float(_cfg["texto_hasta"]), _end - 0.25)
	var a: float = clampf((_end - t) / maxf(0.05, _end - until), 0.0, 1.0)
	if a > 0.0:
		var size: int = UiText.BIG
		var w: float = _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		var x: float = roundf(320.0 - w / 2.0)
		var y: float = float(_cfg["texto_y"])
		var pop: float = 0.0
		if _bump_t >= 0.0 and t - _bump_t < 0.2:
			pop = sin((t - _bump_t) / 0.2 * PI) * 3.0
		var each: float = float(_cfg["letra_cada"])
		var fall: float = float(_cfg["letra_cae"])
		for i: int in text.length():
			var ch: String = text[i]
			var cw: float = _font.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
			var lt: float = (t - i * each) / fall
			if lt > 0.0:
				var k: float = clampf(lt, 0.0, 1.0)
				# Cae 12 px, pasa un poquito y se asienta.
				var dy: float = -12.0 * (1.0 - k) * (1.0 - k) + sin(k * PI) * 2.0 - pop
				var la: float = clampf(lt * 2.0, 0.0, 1.0) * a
				var pos := Vector2(x, roundf(y + dy))
				_text.draw_string_outline(_font, pos, ch, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 6, Color(UiText.OUTLINE, la))
				_text.draw_string(_font, pos, ch, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(GOLD, la))
			x += cw
	# El punto: sale de la cabeza del héroe y vuela en arco al retrato.
	if not _star_done and t >= _star_from and is_instance_valid(hud) and _star_tex:
		var k: float = clampf((t - _star_from) / float(_cfg["punto_vuelo"]), 0.0, 1.0)
		k = k * k * (3.0 - 2.0 * k)
		var from: Vector2 = get_viewport().get_canvas_transform() * (global_position + Vector2(0, -48))
		var to: Vector2 = hud.portrait_rect().get_center()
		var mid: Vector2 = from.lerp(to, 0.5) + Vector2(30, -10)
		var p: Vector2 = from.lerp(mid, k).lerp(mid.lerp(to, k), k)
		var s: Vector2 = _star_tex.get_size() * 2.0
		_text.draw_texture_rect(_star_tex, Rect2((p - s / 2.0).round(), s), false)
		for j: int in 3:
			var q: Vector2 = from.lerp(mid, maxf(0.0, k - 0.06 * (j + 1))).lerp(mid.lerp(to, maxf(0.0, k - 0.06 * (j + 1))), maxf(0.0, k - 0.06 * (j + 1)))
			_text.draw_rect(Rect2(q.floor(), Vector2.ONE * 2.0), Color(GOLD, 0.6 - j * 0.18))
