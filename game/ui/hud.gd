class_name Hud
extends CanvasLayer
## Arriba a la izquierda: barra de vida (relleno rojo, franja clara que baja de a poco tras el daño y el número),
## debajo una barra fina de experiencia con el nivel, el oro (guardado y, en verde, el de esta bajada) y el lugar.

const BAR_POS: Vector2 = Vector2(12, 10)
const BAR_SIZE: Vector2 = Vector2(120, 10)
const FILL: Color = Color(0.86, 0.22, 0.27)
const TRAIL: Color = Color(1.0, 0.85, 0.75)
const BACK: Color = Color(0.12, 0.08, 0.14, 0.85)
const FRAME: Color = Color(0.95, 0.88, 0.75)
const GOLD: Color = Color(1.0, 0.85, 0.35)
const RUN_GOLD: Color = Color(0.55, 1.0, 0.55)
const TRAIL_SPEED: float = 0.6 # fracción de la barra por segundo
const XP_FILL: Color = Color(0.45, 0.8, 1.0)
const COIN: Texture2D = preload("res://assets/propio/moneda.png")

var _hp: int = 1
var _max: int = 1
var _trail: float = 1.0
var _banked: int = 0
var _run: int = 0
var _place: String = ""
var _hero_name: String = ""
var _gold_pop: float = 0.0
var _level: int = 1
var _xp_frac: float = 0.0
var _xp_shown: float = 0.0
var _level_pop: float = 0.0
var _draw: Control
var _font: Font


func _ready() -> void:
	layer = 4
	_draw = Control.new()
	_draw.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_draw.set_anchors_preset(Control.PRESET_FULL_RECT)
	_draw.draw.connect(_on_draw)
	add_child(_draw)
	var digits: FontFile = (load("res://assets/fonts/VT323Digits.ttf") as FontFile).duplicate()
	digits.fallbacks = [load("res://assets/fonts/PixelifySans.ttf")]
	_font = digits


func bind(player: Player) -> void:
	player.hp_changed.connect(_on_hp)
	_on_hp(player.get_health().hp, player.get_health().max_hp)
	_trail = float(_hp) / _max


func shown_hp() -> int:
	return _hp


func set_gold(banked: int, run: int) -> void:
	if banked + run > _banked + _run:
		_gold_pop = 1.0
	_banked = banked
	_run = run


func shown_gold() -> int:
	return _banked + _run


func set_hero_name(text: String) -> void:
	_hero_name = text
	_draw.queue_redraw()


func set_place(text: String) -> void:
	_place = text


func set_xp(level: int, frac: float) -> void:
	if level > _level:
		_level_pop = 1.0
		_xp_shown = 0.0
	_level = level
	_xp_frac = clampf(frac, 0.0, 1.0)


func shown_level() -> int:
	return _level


func shown_hero_name() -> String:
	return _hero_name


func shown_place() -> String:
	return _place


func _on_hp(hp: int, max_hp: int) -> void:
	_hp = hp
	_max = maxi(1, max_hp)


func _process(delta: float) -> void:
	var target: float = float(_hp) / _max
	_trail = target if _trail < target else move_toward(_trail, target, TRAIL_SPEED * delta)
	_gold_pop = move_toward(_gold_pop, 0.0, delta * 4.0)
	_level_pop = move_toward(_level_pop, 0.0, delta * 1.5)
	_xp_shown = move_toward(_xp_shown, _xp_frac, delta * 1.5)
	_draw.queue_redraw()


func _text(pos: Vector2, s: String, size: int, color: Color) -> void:
	_draw.draw_string_outline(_font, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 3, Color(0.1, 0.05, 0.1))
	_draw.draw_string(_font, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


func _on_draw() -> void:
	var r := Rect2(BAR_POS, BAR_SIZE)
	_draw.draw_rect(r.grow(2), FRAME)
	_draw.draw_rect(r.grow(1), BACK)
	_draw.draw_rect(Rect2(r.position, Vector2(r.size.x * _trail, r.size.y)), TRAIL)
	_draw.draw_rect(Rect2(r.position, Vector2(r.size.x * float(_hp) / _max, r.size.y)), FILL)
	_draw.draw_rect(Rect2(r.position, Vector2(r.size.x * float(_hp) / _max, 2)), Color(1, 1, 1, 0.25))
	_text(BAR_POS + Vector2(BAR_SIZE.x + 8, 10), "%d/%d" % [_hp, _max], 16, Color.WHITE)
	# Experiencia: barra fina debajo de la vida; el nivel al lado (destella al subir).
	var xr := Rect2(BAR_POS + Vector2(0, BAR_SIZE.y + 4), Vector2(BAR_SIZE.x, 3))
	_draw.draw_rect(xr.grow(1), BACK)
	_draw.draw_rect(Rect2(xr.position, Vector2(xr.size.x * _xp_shown, xr.size.y)), XP_FILL.lerp(Color.WHITE, _level_pop))
	_text(BAR_POS + Vector2(BAR_SIZE.x + 8, 24), tr("LEVEL_SHORT") % _level, 12, XP_FILL.lerp(GOLD, _level_pop))
	# Oro: moneda, guardado y (si hay) lo de esta bajada en verde. Salta un poco al sumar.
	var gy: float = BAR_POS.y + 34.0 - _gold_pop * 2.0
	_draw.draw_texture_rect_region(COIN, Rect2(Vector2(BAR_POS.x, gy - 9), Vector2(10, 10)), Rect2(0, 0, 10, 10))
	var gold_text := str(_banked)
	_text(Vector2(BAR_POS.x + 15, gy), gold_text, 16, GOLD)
	if _run > 0:
		_text(Vector2(BAR_POS.x + 20 + _font.get_string_size(gold_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x, gy), "+%d" % _run, 16, RUN_GOLD)
	# Nombre del personaje y lugar: "Agus · Piso 3".
	var px: float = BAR_POS.x
	if _hero_name != "":
		for part: Array in [[_hero_name, GOLD], [" · ", Color(0.7, 0.66, 0.6)]]:
			_text(Vector2(px, BAR_POS.y + 52.0), part[0], 14, part[1])
			px += _font.get_string_size(part[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	if _place != "":
		_text(Vector2(px, BAR_POS.y + 52.0), _place, 14, Color(0.95, 0.92, 0.85))
