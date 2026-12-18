class_name TitleScreen
extends CanvasLayer
## Pantalla de título: la aldea de día o de noche según la hora de la partida guardada (partida nueva: día), con un
## fundido de entrada y partículas encima (polen de día, luciérnagas de noche). Arriba, el logo (R3.11a: letras de
## piedra cálida y la fila de los diez sellos en un dintel, en el idioma del juego) sobre una sombra suave. Botones de
## cuero con ribete de oro viejo y remaches de piedra (assets/propio/titulo_botones.png): Nueva partida, Continuar (solo si hay partida)
## y Opciones. La acción principal (Continuar si hay partida; si no, Nueva partida) va con el ribete claro. Nueva
## partida con una partida guardada pide confirmación.

signal new_game
signal continue_game

## Se carga solo la que se ve, al armar el título, y se libera con él (no queda en memoria de video).
const DAY_PATH: String = "res://assets/prologo/titulo_dia.jpg"
const NIGHT_PATH: String = "res://assets/prologo/titulo_noche.jpg"
const FADE_IN: float = 1.4
## Botones del título (tools/arte/logo.js): normal, apretado y principal, de 24×24 con borde de 8.
const BUTTONS: Texture2D = preload("res://assets/propio/titulo_botones.png")
const LOGO_TOP: float = 16.0

var night: bool = false
var can_continue: bool = false
var _root: Control
var _menu: VBoxContainer
var _options: OptionsPanel
var _confirm: Control
var _buttons: Dictionary = {}
## R3.7a: había una partida de una versión anterior (se descarta): un cartel lo explica arriba de los botones.
var old_save: bool = false
var _old_note: Control
var _logo: TextureRect


## `hour`: la hora de la partida guardada (o la de una partida nueva).
func setup(hour: float, has_save: bool) -> void:
	night = Progress.is_night(hour)
	can_continue = has_save


func _ready() -> void:
	layer = 10
	# R2.6: la voz y las primeras imágenes del prólogo se cargan en segundo plano mientras se mira el título. Solo
	# si el prólogo es lo único que se puede empezar (sin partida para seguir): si no, se carga al elegir Nueva partida.
	if not can_continue:
		Prologue.prefetch()
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	var bg := TextureRect.new()
	bg.name = "Background"
	bg.texture = load(NIGHT_PATH if night else DAY_PATH)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_root.add_child(bg)
	_root.add_child(_particles())
	_root.add_child(_shade())
	_logo = GameTitle.logo_rect(LOGO_TOP)
	_root.add_child(_logo)
	_menu = VBoxContainer.new()
	_menu.name = "Menu"
	_menu.add_theme_constant_override("separation", 6)
	_menu.set_anchors_preset(Control.PRESET_CENTER)
	_menu.offset_left = -88
	_menu.offset_right = 88
	_menu.offset_top = 0
	_root.add_child(_menu)
	_add(&"continue", tr("TITLE_CONTINUE"), func() -> void: continue_game.emit(), can_continue).visible = can_continue
	_add(&"new", tr("TITLE_NEW"), _on_new, not can_continue)
	_add(&"options", tr("TITLE_OPTIONS"), _open_options)
	_options = OptionsPanel.new()
	_options.closed.connect(_on_options_closed)
	_root.add_child(_options)
	_confirm = _make_confirm()
	_root.add_child(_confirm)
	if old_save:
		_old_note = _make_old_note()
		_root.add_child(_old_note)
	# Fundido de entrada desde negro.
	var black := ColorRect.new()
	black.color = Color(0.02, 0.01, 0.03)
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(black)
	create_tween().tween_property(black, "modulate:a", 0.0, FADE_IN).set_trans(Tween.TRANS_SINE)


## El aviso de la partida vieja (null si no hay).
func old_note() -> Control:
	return _old_note


## "Partida de una versión anterior": no se puede seguir; las opciones quedan. Arriba de los botones, sin tapar el título.
func _make_old_note() -> Control:
	var box: PanelContainer = MenuArt.panel("marco", 12)
	box.name = "OldSave"
	# R3.10a: debajo de los botones (arriba está el logo). Crece hacia abajo según el texto.
	box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	box.offset_left = -240
	box.offset_right = 240
	box.offset_top = 264
	box.offset_bottom = 264
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	box.add_child(v)
	var head := UiText.label(tr("SAVE_OLD_TITLE"), UiText.SIZE, UiKit.GOLD)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(head)
	var l := UiText.label(tr("SAVE_OLD_TEXT"))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.custom_minimum_size = Vector2(460, 0)
	v.add_child(l)
	return box


func button(id: StringName) -> Button:
	return _buttons.get(id)


func is_confirming() -> bool:
	return _confirm.visible


func options() -> OptionsPanel:
	return _options


## Una sombra oscura y suave detrás del logo: se lee sobre cualquier parte de la ilustración.
func _shade() -> TextureRect:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	g.colors = PackedColorArray([Color(0.03, 0.02, 0.04, 0.62), Color(0.03, 0.02, 0.04, 0.4), Color(0.03, 0.02, 0.04, 0.0)])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 128
	tex.height = 64
	var r := TextureRect.new()
	r.name = "LogoShade"
	r.texture = tex
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.set_anchors_preset(Control.PRESET_CENTER_TOP)
	r.offset_left = -230
	r.offset_right = 230
	r.offset_top = LOGO_TOP - 34
	r.offset_bottom = LOGO_TOP + 142
	return r


## Al volver de Opciones: el idioma puede haber cambiado (el logo, los botones y el título de la ventana).
func _on_options_closed() -> void:
	_menu.visible = true
	_logo.texture = GameTitle.logo()
	GameTitle.apply_window_title()
	for id: StringName in _buttons:
		_buttons[id].text = tr({&"new": "TITLE_NEW", &"continue": "TITLE_CONTINUE", &"options": "TITLE_OPTIONS"}[id])


## La pieza de un botón del título como StyleBox (9 cortes, el centro de cuero se repite).
static func button_style(kind: int) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = BUTTONS
	sb.region_rect = Rect2(kind * 24, 0, 24, 24)
	for side: int in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]:
		sb.set_texture_margin(side, 8)
	sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	sb.set_content_margin_all(6)
	return sb


## Botón del título: cuero con ribete de oro viejo; el principal, con el ribete claro y la letra dorada.
static func title_button(text: String, main: bool = false, min_size: Vector2 = Vector2(176, 36)) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.focus_mode = Control.FOCUS_ALL
	var ink: Color = UiKit.GOLD if main else UiKit.TEXT
	UiText.style(b, UiText.SIZE, ink, 4)
	b.add_theme_color_override("font_pressed_color", ink)
	b.add_theme_color_override("font_hover_color", Color(1, 0.95, 0.75) if main else Color.WHITE)
	b.add_theme_color_override("font_focus_color", Color(1, 0.95, 0.75) if main else Color.WHITE)
	var up: StyleBoxTexture = button_style(2 if main else 0)
	b.add_theme_stylebox_override("normal", up)
	b.add_theme_stylebox_override("hover", up)
	b.add_theme_stylebox_override("focus", MenuArt.focus_style())
	var down: StyleBoxTexture = button_style(1)
	down.content_margin_top = 8
	down.content_margin_bottom = 4
	b.add_theme_stylebox_override("pressed", down)
	b.add_theme_stylebox_override("hover_pressed", down)
	return b


func _add(id: StringName, text: String, action: Callable, main: bool = false) -> Button:
	var b := title_button(text, main)
	b.name = String(id)
	b.pressed.connect(action)
	_menu.add_child(b)
	_buttons[id] = b
	return b


func _on_new() -> void:
	if can_continue:
		_menu.visible = false
		_confirm.visible = true
	else:
		new_game.emit()


## Con partida guardada: "¿Empezar de nuevo? Se borra la partida guardada." Empezar de nuevo / Cancelar.
func _make_confirm() -> Control:
	var box: PanelContainer = MenuArt.panel("marco", 12)
	box.name = "Confirm"
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.offset_left = -150
	box.offset_right = 150
	box.offset_top = -10
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	box.add_child(v)
	var l := UiText.label(tr("TITLE_NEW_CONFIRM"))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.custom_minimum_size = Vector2(270, 0)
	v.add_child(l)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	v.add_child(row)
	var yes := title_button(tr("TITLE_YES_NEW"), true, Vector2(130, 34))
	yes.name = "Yes"
	yes.pressed.connect(func() -> void: new_game.emit())
	row.add_child(yes)
	var no := title_button(tr("CANCEL"), false, Vector2(110, 34))
	no.name = "No"
	no.pressed.connect(func() -> void:
		box.visible = false
		_menu.visible = true)
	row.add_child(no)
	box.visible = false
	return box


func _open_options() -> void:
	_menu.visible = false
	_options.open()


## Polen que flota de día; luciérnagas que titilan de noche. Cubren toda la pantalla.
func _particles() -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.name = "Fireflies" if night else "Pollen"
	var view: Vector2 = get_viewport().get_visible_rect().size
	p.position = view / 2.0
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = view / 2.0 + Vector2(80, 20)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	p.material = add
	var ramp := Gradient.new()
	if night:
		p.amount = 40
		p.lifetime = 6.0
		p.gravity = Vector2.ZERO
		p.direction = Vector2(0, -1)
		p.spread = 180.0
		p.initial_velocity_min = 2.0
		p.initial_velocity_max = 8.0
		p.scale_amount_min = 1.5
		p.scale_amount_max = 2.5
		var c := Color(1.0, 0.92, 0.45)
		ramp.offsets = PackedFloat32Array([0.0, 0.15, 0.3, 0.45, 0.6, 0.8, 1.0])
		ramp.colors = PackedColorArray([Color(c, 0), Color(c, 0.9), Color(c, 0.25), Color(c, 1.0), Color(c, 0.3), Color(c, 0.8), Color(c, 0)])
	else:
		p.amount = 50
		p.lifetime = 9.0
		p.gravity = Vector2(0, 1.0)
		p.direction = Vector2(1, -0.2)
		p.spread = 50.0
		p.initial_velocity_min = 5.0
		p.initial_velocity_max = 12.0
		p.scale_amount_min = 1.0
		p.scale_amount_max = 1.6
		var c := Color(1.0, 0.95, 0.75)
		ramp.offsets = PackedFloat32Array([0.0, 0.25, 0.75, 1.0])
		ramp.colors = PackedColorArray([Color(c, 0), Color(c, 0.55), Color(c, 0.55), Color(c, 0)])
	p.color_ramp = ramp
	p.preprocess = p.lifetime
	return p
