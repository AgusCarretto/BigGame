class_name BossBar
extends CanvasLayer
## Barra de vida del jefe: nombre, relleno rojo con franja clara que baja de a poco y marco dorado. Aparece con un
## fundido al empezar la pelea y se va al vencerlo. Desde R3.9a va arriba a la derecha, debajo de Menú y Mapa: los
## corazones al doble ocupan la mitad izquierda (lo tuyo a la izquierda, lo del jefe a la derecha).

const SIZE: Vector2 = Vector2(232, 8)
## Margen al borde derecho (el mismo de los botones de arriba).
const RIGHT: float = 8.0
## Dónde empieza el nombre (debajo de los botones de arriba) y dónde la barra.
const TOP: float = 38.0
const BAR_Y: float = TOP + 20.0
const FILL: Color = Color(0.78, 0.16, 0.22)
const RAGE: Color = Color(1.0, 0.35, 0.15)
const TRAIL: Color = Color(1.0, 0.85, 0.75)
const BACK: Color = Color(0.12, 0.08, 0.14, 0.9)
const FRAME: Color = Color(0.79, 0.66, 0.42)

var boss: Enemy
## M5.3: los Capitanes gemelos comparten una barra (la vida de los dos sumada).
var group: Array[Enemy] = []
var _group_max: int = 0
var _shown: float = 1.0
var _trail: float = 1.0
var _alpha: float = 0.0
var _gone: bool = false
var _draw: Control
var _name: Label


func _ready() -> void:
	layer = 5
	_draw = Control.new()
	_draw.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_draw.set_anchors_preset(Control.PRESET_FULL_RECT)
	_draw.draw.connect(_on_draw)
	add_child(_draw)
	_name = Label.new()
	_name.text = tr("BOSS_NAME")
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_name.add_theme_font_size_override("font_size", UiText.SIZE)
	_name.add_theme_color_override("font_color", Color(1.0, 0.9, 0.8))
	_name.add_theme_color_override("font_outline_color", Color(0.1, 0.05, 0.1))
	_name.add_theme_constant_override("outline_size", 4)
	_name.anchor_left = 1.0
	_name.anchor_right = 1.0
	_name.offset_left = -RIGHT - SIZE.x
	_name.offset_right = -RIGHT
	_name.offset_top = TOP
	add_child(_name)


func bind(b: Enemy) -> void:
	boss = b
	if b is CaptainSkeleton and _name:
		_name.text = tr("KING_NAME") if b is SkeletonKing else (tr("KNIGHT_NAME") if b is OathKnight else tr("CAPTAIN_NAME"))
	if b is QueenSlime and _name:
		_name.text = tr("QUEEN_NAME")
	if b is BigWorm and _name:
		_name.text = tr("WORM_NAME")
	boss.defeated.connect(func() -> void: _gone = group.all(func(e: Variant) -> bool: return not is_instance_valid(e) or (e as Enemy).is_dead()))


## Una barra para varios (los gemelos): se va cuando caen todos.
func bind_group(list: Array) -> void:
	for e: Variant in list:
		group.append(e)
	boss = group[0]
	if _name:
		_name.text = tr("TWINS_NAME")
	for e: Enemy in group:
		_group_max += e.get_health().max_hp
		e.defeated.connect(func() -> void: _gone = group.all(func(x: Variant) -> bool: return not is_instance_valid(x) or (x as Enemy).is_dead()))


func fraction() -> float:
	return _shown


func _process(delta: float) -> void:
	if not group.is_empty():
		var hp: int = 0
		for e: Variant in group:
			if is_instance_valid(e):
				hp += maxi(0, (e as Enemy).get_health().hp)
		# El total es el de cuando aparecieron: si uno ya no está, cuenta como cero (la barra no salta).
		_shown = float(hp) / maxi(1, _group_max)
	elif boss and is_instance_valid(boss):
		_shown = float(boss.get_health().hp) / maxi(1, boss.get_health().max_hp)
	elif not _gone:
		_gone = true
	_trail = _shown if _trail < _shown else move_toward(_trail, _shown, 0.5 * delta)
	_alpha = move_toward(_alpha, 0.0 if _gone else 1.0, delta * (1.5 if _gone else 3.0))
	_name.modulate.a = _alpha
	_draw.queue_redraw()
	if _gone and _alpha <= 0.0:
		queue_free()


func _raging() -> bool:
	var list: Array = group.duplicate() if not group.is_empty() else [boss]
	for e: Variant in list:
		if e != null and is_instance_valid(e) and not (e as Enemy).is_dead() and (e as Enemy).has_method("raging") and bool((e as Enemy).call("raging")):
			return true
	return false


## Lo que ocupa (nombre arriba y barra debajo), arriba a la derecha.
func screen_rect() -> Rect2:
	var w: float = _draw.size.x if _draw and _draw.size.x > 0.0 else 640.0
	return Rect2(Vector2(w - RIGHT - SIZE.x - 2, TOP), Vector2(SIZE.x + 4, BAR_Y - TOP + SIZE.y + 2))


func _on_draw() -> void:
	var w: float = _draw.size.x
	var r := Rect2(Vector2(w - RIGHT - SIZE.x, BAR_Y), SIZE)
	var a: float = _alpha
	_draw.draw_rect(r.grow(2), Color(FRAME, a))
	_draw.draw_rect(r.grow(1), Color(BACK, a * BACK.a))
	_draw.draw_rect(Rect2(r.position, Vector2(r.size.x * _trail, r.size.y)), Color(TRAIL, a))
	var fill: Color = RAGE if _raging() else FILL
	_draw.draw_rect(Rect2(r.position, Vector2(r.size.x * _shown, r.size.y)), Color(fill, a))
	_draw.draw_rect(Rect2(r.position, Vector2(r.size.x * _shown, 2)), Color(1, 1, 1, 0.25 * a))
