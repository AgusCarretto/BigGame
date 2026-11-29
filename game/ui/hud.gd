class_name Hud
extends CanvasLayer
## Barra de vida arriba a la izquierda: relleno rojo, una franja clara que baja de a poco tras el daño y el número.

const BAR_POS: Vector2 = Vector2(12, 10)
const BAR_SIZE: Vector2 = Vector2(120, 10)
const FILL: Color = Color(0.86, 0.22, 0.27)
const TRAIL: Color = Color(1.0, 0.85, 0.75)
const BACK: Color = Color(0.12, 0.08, 0.14, 0.85)
const FRAME: Color = Color(0.95, 0.88, 0.75)
const TRAIL_SPEED: float = 0.6 # fracción de la barra por segundo

var _hp: int = 1
var _max: int = 1
var _trail: float = 1.0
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


func _on_hp(hp: int, max_hp: int) -> void:
	_hp = hp
	_max = maxi(1, max_hp)


func _process(delta: float) -> void:
	var target: float = float(_hp) / _max
	_trail = target if _trail < target else move_toward(_trail, target, TRAIL_SPEED * delta)
	_draw.queue_redraw()


func _on_draw() -> void:
	var r := Rect2(BAR_POS, BAR_SIZE)
	_draw.draw_rect(r.grow(2), FRAME)
	_draw.draw_rect(r.grow(1), BACK)
	_draw.draw_rect(Rect2(r.position, Vector2(r.size.x * _trail, r.size.y)), TRAIL)
	_draw.draw_rect(Rect2(r.position, Vector2(r.size.x * float(_hp) / _max, r.size.y)), FILL)
	_draw.draw_rect(Rect2(r.position, Vector2(r.size.x * float(_hp) / _max, 2)), Color(1, 1, 1, 0.25))
	_draw.draw_string_outline(_font, BAR_POS + Vector2(BAR_SIZE.x + 8, 10), "%d/%d" % [_hp, _max], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 3, Color(0.1, 0.05, 0.1))
	_draw.draw_string(_font, BAR_POS + Vector2(BAR_SIZE.x + 8, 10), "%d/%d" % [_hp, _max], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)
