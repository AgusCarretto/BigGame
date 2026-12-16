class_name TitleScreen
extends CanvasLayer
## Pantalla de título: la aldea de día o de noche según la hora de la partida guardada (partida nueva: día), con un
## fundido de entrada y partículas encima (polen de día, luciérnagas de noche). Botones: Nueva partida, Continuar
## (solo si hay partida) y Opciones. Nueva partida con una partida guardada pide confirmación.

signal new_game
signal continue_game

## Se carga solo la que se ve, al armar el título, y se libera con él (no queda en memoria de video).
const DAY_PATH: String = "res://assets/prologo/titulo_dia.jpg"
const NIGHT_PATH: String = "res://assets/prologo/titulo_noche.jpg"
const FADE_IN: float = 1.4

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
	var title := UiText.label("BigGame", UiText.BIG, UiKit.GOLD, 6)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.set_anchors_preset(Control.PRESET_CENTER_TOP)
	title.offset_left = -200
	title.offset_right = 200
	title.offset_top = 40
	_root.add_child(title)
	_menu = VBoxContainer.new()
	_menu.name = "Menu"
	_menu.add_theme_constant_override("separation", 8)
	_menu.set_anchors_preset(Control.PRESET_CENTER)
	_menu.offset_left = -80
	_menu.offset_right = 80
	_menu.offset_top = 10
	_root.add_child(_menu)
	_add(&"new", tr("TITLE_NEW"), _on_new)
	_add(&"continue", tr("TITLE_CONTINUE"), func() -> void: continue_game.emit()).visible = can_continue
	_add(&"options", tr("TITLE_OPTIONS"), _open_options)
	_options = OptionsPanel.new()
	_options.closed.connect(func() -> void: _menu.visible = true)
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
	var box := PanelContainer.new()
	box.name = "OldSave"
	box.add_theme_stylebox_override("panel", UiKit.panel_style())
	# Debajo del título: abajo chocaba con los botones. Crece hacia abajo según el texto.
	box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	box.offset_left = -240
	box.offset_right = 240
	box.offset_top = 76
	box.offset_bottom = 76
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


func _add(id: StringName, text: String, action: Callable) -> Button:
	var b := UiKit.button(text, Vector2(160, 36))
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
	var box := PanelContainer.new()
	box.name = "Confirm"
	box.add_theme_stylebox_override("panel", UiKit.panel_style())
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
	var yes := UiKit.button(tr("TITLE_YES_NEW"), Vector2(120, 34), UiKit.GOLD)
	yes.name = "Yes"
	yes.pressed.connect(func() -> void: new_game.emit())
	row.add_child(yes)
	var no := UiKit.button(tr("CANCEL"), Vector2(100, 34))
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
