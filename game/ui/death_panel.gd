class_name DeathPanel
extends CanvasLayer
## Pantalla de muerte en la mazmorra (docs/decisiones-m4.md). Mientras corre la cámara lenta, un velo vino oscuro se
## cierra desde los bordes y deja al personaje en el centro. Después baja el título y suben dos tarjetas:
## - Revivir acá: el costo en oro (en rojo si no alcanza) y, al tocarla, una confirmación con lo que queda.
## - Volver a la aldea: lo que se pierde (lo juntado en esa bajada y una parte de su oro; R3.11b) y lo que queda a salvo.
## Todo con reloj real: funciona con el juego en pausa.

signal revive_confirmed
signal back_chosen

const RED: Color = Color(1.0, 0.55, 0.5)
const CARDS_Y: float = 150.0
const WINE: Color = Color(0.09, 0.01, 0.04)
const CARD: Vector2 = Vector2(236, 0)
## Hueco entre las dos tarjetas: el personaje caído queda a la vista en el centro.
const GAP: int = 128

var _veil: TextureRect
var _root: Control
var _title: Label
var _sub: Label
var _ornament: Control
var _cards: HBoxContainer
var _revive_b: Button
var _back_b: Button
var _confirm: PanelContainer
var _confirm_text: Label
var _confirm_left: Label
var _info: Dictionary = {}
var _open: bool = false


func _ready() -> void:
	layer = 11
	process_mode = Node.PROCESS_MODE_ALWAYS
	_veil = TextureRect.new()
	_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_veil.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_veil.stretch_mode = TextureRect.STRETCH_SCALE
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.32, 0.72, 1.0])
	g.colors = PackedColorArray([Color(WINE, 0.0), Color(WINE, 0.18), Color(WINE, 0.78), Color(WINE, 0.96)])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.45)
	tex.fill_to = Vector2(1.05, 0.45)
	tex.width = 160
	tex.height = 90
	_veil.texture = tex
	add_child(_veil)
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)
	_title = UiText.label(tr("DEATH_TITLE"), UiText.BIG, RED)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.position = Vector2(0, 24)
	_title.size = Vector2(640, 40)
	_root.add_child(_title)
	_ornament = Control.new()
	_ornament.position = Vector2(0, 0)
	_ornament.size = Vector2(640, 120)
	_ornament.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ornament.draw.connect(_draw_ornament)
	_root.add_child(_ornament)
	_sub = UiText.label(tr("DEATH_SUB"), UiText.SIZE, Color(0.92, 0.82, 0.8))
	_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub.position = Vector2(0, 66)
	_sub.size = Vector2(640, 20)
	_root.add_child(_sub)
	_cards = HBoxContainer.new()
	_cards.add_theme_constant_override("separation", GAP)
	_cards.position = Vector2((640 - CARD.x * 2 - GAP) / 2.0, CARDS_Y)
	_root.add_child(_cards)
	_build_confirm()
	_hide_all()


func is_open() -> bool:
	return _open


## Durante la cámara lenta: el velo empieza a cerrarse (antes de que aparezcan las opciones).
func prepare() -> void:
	visible = true
	_root.visible = false
	_veil.modulate.a = 0.0
	create_tween().set_ignore_time_scale().tween_property(_veil, "modulate:a", 1.0, 1.0).set_ease(Tween.EASE_OUT)


## info: {"costo", "puede", "encima", "perdida", "bolsa"}.
func open(info: Dictionary) -> void:
	_info = info
	_open = true
	visible = true
	_veil.modulate.a = maxf(_veil.modulate.a, 0.6)
	create_tween().set_ignore_time_scale().tween_property(_veil, "modulate:a", 1.0, 0.3)
	_root.visible = true
	_confirm.visible = false
	# En el idioma de ahora (se pudo cambiar en Opciones después de armar el panel).
	_title.text = tr("DEATH_TITLE")
	_sub.text = tr("DEATH_SUB")
	_fill_cards()
	_cards.visible = true
	# El título baja y aparece; el subtítulo y las tarjetas suben de a una.
	var t := create_tween().set_ignore_time_scale().set_parallel(true)
	_title.modulate.a = 0.0
	_title.position.y = 14
	t.tween_property(_title, "modulate:a", 1.0, 0.5)
	t.tween_property(_title, "position:y", 24.0, 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_ornament.modulate.a = 0.0
	t.tween_property(_ornament, "modulate:a", 1.0, 0.6).set_delay(0.2)
	_sub.modulate.a = 0.0
	t.tween_property(_sub, "modulate:a", 1.0, 0.5).set_delay(0.35)
	var i: int = 0
	for c: Control in _cards.get_children():
		c.modulate.a = 0.0
		t.tween_property(c, "modulate:a", 1.0, 0.4).set_delay(0.55 + 0.15 * i)
		i += 1
	_cards.position.y = CARDS_Y + 14
	t.tween_property(_cards, "position:y", CARDS_Y, 0.5).set_delay(0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func close() -> void:
	_open = false
	_hide_all()


func revive_enabled() -> bool:
	return _revive_b != null and not _revive_b.disabled


## Para los tests y el teclado: lo mismo que tocar cada botón.
func press_revive() -> void:
	if revive_enabled():
		_cards.visible = false
		_confirm.visible = true
		_confirm.modulate.a = 0.0
		create_tween().set_ignore_time_scale().tween_property(_confirm, "modulate:a", 1.0, 0.2)


func press_back() -> void:
	if _open:
		back_chosen.emit()


func confirm_visible() -> bool:
	return _confirm.visible


func confirm_text() -> String:
	return _confirm_text.text


func answer(yes: bool) -> void:
	if not _confirm.visible:
		return
	_confirm.visible = false
	if yes:
		revive_confirmed.emit()
	else:
		_cards.visible = true


func _hide_all() -> void:
	visible = false
	if _root:
		_root.visible = false


func _fill_cards() -> void:
	UiKit.clear(_cards)
	var cost: int = int(_info.get("costo", 0))
	var can: bool = bool(_info.get("puede", false))
	# Revivir
	var a := _card(tr("DEATH_REVIVE_TITLE"), UiKit.GOLD)
	var abox: VBoxContainer = a.get_child(0)
	abox.add_child(_wrap(tr("DEATH_REVIVE_TEXT") % int(_info.get("corazones", 3)), UiKit.TEXT))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.add_child(UiKit.price(cost, can))
	row.add_child(UiText.label(tr("DEATH_YOU_HAVE") % int(_info.get("encima", 0)), UiText.SIZE, UiKit.MUTED))
	abox.add_child(row)
	_revive_b = UiKit.button(tr("DEATH_REVIVE") if can else tr("DEATH_MISSING") % (cost - int(_info.get("encima", 0))), Vector2(0, 34), UiKit.GOLD)
	_revive_b.name = "ReviveButton"
	_revive_b.disabled = not can
	_revive_b.pressed.connect(press_revive)
	abox.add_child(_revive_b)
	_cards.add_child(a)
	# Volver
	var b := _card(tr("DEATH_BACK_TITLE"), Color(0.78, 0.86, 1.0))
	var bbox: VBoxContainer = b.get_child(0)
	bbox.add_child(_wrap(tr("DEATH_BACK_LOSE") % [int(_info.get("bolsa", 0)), int(_info.get("perdida", 0))], UiKit.BAD))
	bbox.add_child(_wrap(tr("DEATH_BACK_SAFE"), UiKit.GOOD))
	_back_b = UiKit.button(tr("BACK_TO_VILLAGE"), Vector2(0, 34))
	_back_b.name = "BackButton"
	_back_b.pressed.connect(press_back)
	bbox.add_child(_back_b)
	_cards.add_child(b)


func _card(title: String, color: Color) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := UiKit.panel_style()
	sb.bg_color = Color(0.1, 0.05, 0.08, 0.94)
	sb.border_color = Color(color, 0.8)
	sb.set_content_margin_all(10)
	p.add_theme_stylebox_override("panel", sb)
	p.custom_minimum_size = CARD
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	p.add_child(box)
	box.add_child(UiText.label(title, UiText.SIZE, color))
	return p


func _wrap(text: String, color: Color) -> Label:
	var l := UiText.label(text, UiText.SIZE, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(CARD.x - 20, 0)
	return l


func _build_confirm() -> void:
	_confirm = PanelContainer.new()
	var sb := UiKit.panel_style()
	sb.bg_color = Color(0.1, 0.05, 0.08, 0.96)
	_confirm.add_theme_stylebox_override("panel", sb)
	_confirm.custom_minimum_size = Vector2(340, 0)
	_confirm.position = Vector2(150, 160)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	_confirm.add_child(box)
	_confirm_text = UiText.label("", UiText.SIZE, UiKit.GOLD)
	_confirm_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_confirm_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_confirm_text)
	_confirm_left = UiText.label("", UiText.SIZE, UiKit.MUTED)
	_confirm_left.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_confirm_left)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	var yes := UiKit.button(tr("DEATH_REVIVE"), Vector2(130, 36), UiKit.GOLD)
	yes.name = "ConfirmRevive"
	yes.pressed.connect(answer.bind(true))
	row.add_child(yes)
	var no := UiKit.button(tr("NO"), Vector2(110, 36))
	no.pressed.connect(answer.bind(false))
	row.add_child(no)
	box.add_child(row)
	_root.add_child(_confirm)
	_confirm.visibility_changed.connect(func() -> void:
		if _confirm.visible:
			var cost: int = int(_info.get("costo", 0))
			_confirm_text.text = tr("DEATH_CONFIRM") % cost
			_confirm_left.text = tr("DEATH_LEFT") % (int(_info.get("encima", 0)) - cost))


## Dos líneas finas con un rombo a cada lado del título.
func _draw_ornament() -> void:
	var y: float = _title.position.y + 20.0
	var w: float = UiText.font().get_string_size(_title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiText.BIG).x
	var cx: float = 320.0
	var c := Color(RED, 0.75)
	for s: float in [-1.0, 1.0]:
		var a: float = cx + s * (w / 2.0 + 14.0)
		var b: float = cx + s * (w / 2.0 + 110.0)
		_ornament.draw_line(Vector2(a, y), Vector2(b, y), c, 1.0)
		_ornament.draw_line(Vector2(a, y + 2), Vector2(b - s * 30.0, y + 2), Color(c, 0.35), 1.0)
		var d: float = b + s * 5.0
		_ornament.draw_colored_polygon(PackedVector2Array([Vector2(d, y - 3), Vector2(d + 3, y), Vector2(d, y + 3), Vector2(d - 3, y)]), c)
