class_name GameMenu
extends CanvasLayer
## Menú del jugador (botón arriba a la derecha): Continuar, Opciones y Volver al título (guarda antes). Pausa el
## juego mientras está abierto. También tiene el contador de FPS, que se prende desde Opciones.
##
## El menú de desarrollo (DebugMenu) ya no tiene botón propio: con DevMode habilitado se abre con F10 o tocando
## 5 veces la versión, al pie de este menú. En el juego exportado no existe.

signal title_requested
signal dev_requested

## Toques seguidos sobre la versión para abrir el menú de desarrollo, y el tiempo máximo entre uno y otro.
const DEV_TAPS: int = 5
const DEV_TAP_GAP: float = 0.6

var fps: FpsCounter
var options: OptionsPanel
var _open_button: Button
var _panel: PanelContainer
var _version: Button
var _taps: int = 0
var _last_tap: float = -10.0


func _ready() -> void:
	layer = 8
	process_mode = Node.PROCESS_MODE_ALWAYS
	_open_button = Button.new()
	_open_button.name = "MenuButton"
	_open_button.add_to_group(&"top_buttons")
	_open_button.text = tr("MENU")
	_open_button.custom_minimum_size = Vector2(56, 26)
	_open_button.add_theme_font_size_override("font_size", UiText.SIZE)
	_open_button.anchor_left = 1.0
	_open_button.anchor_right = 1.0
	_open_button.offset_left = -64
	_open_button.offset_right = -8
	_open_button.offset_top = 8
	_open_button.offset_bottom = 34
	_open_button.pressed.connect(open)
	add_child(_open_button)

	_panel = PanelContainer.new()
	_panel.name = "Panel"
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	_panel.add_theme_stylebox_override("panel", UiKit.panel_style())
	add_child(_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	_panel.add_child(box)
	_add(box, "Continue", tr("GAME_MENU_CONTINUE"), close, UiKit.GOLD)
	_add(box, "Options", tr("GAME_MENU_OPTIONS"), open_options)
	_add(box, "Title", tr("GAME_MENU_TITLE"), func() -> void:
		close()
		title_requested.emit())
	_version = Button.new()
	_version.name = "Version"
	_version.flat = true
	_version.focus_mode = Control.FOCUS_NONE
	_version.text = tr("GAME_MENU_VERSION") % str(ProjectSettings.get_setting("application/config/version", ""))
	_version.add_theme_font_size_override("font_size", UiText.SIZE)
	_version.add_theme_color_override("font_color", Color(0.62, 0.58, 0.52))
	_version.pressed.connect(tap_version)
	box.add_child(_version)
	_panel.visible = false

	options = OptionsPanel.new()
	add_child(options)
	options.closed.connect(func() -> void: _panel.visible = true)

	fps = FpsCounter.new()
	fps.name = "Fps"
	add_child(fps)
	var s: Node = OptionsPanel.settings()
	if s:
		s.connect("changed", _sync_fps)
	_sync_fps()


func _add(box: VBoxContainer, id: String, text: String, action: Callable, color: Color = UiKit.TEXT) -> Button:
	var b: Button = UiKit.button(text, Vector2(200, 34), color)
	b.name = id
	b.pressed.connect(action)
	box.add_child(b)
	return b


func button(id: String) -> Button:
	return _panel.find_child(id, true, false) as Button


func is_open() -> bool:
	return _panel.visible or options.visible


func open() -> void:
	_taps = 0
	_panel.visible = true
	options.visible = false
	get_tree().paused = true


func close() -> void:
	_panel.visible = false
	options.visible = false
	get_tree().paused = false


func open_options() -> void:
	_panel.visible = false
	options.open()


## El gesto oculto: 5 toques seguidos sobre la versión abren el menú de desarrollo (solo con DevMode).
func tap_version() -> void:
	var now: float = Time.get_ticks_msec() / 1000.0
	_taps = _taps + 1 if now - _last_tap <= DEV_TAP_GAP else 1
	_last_tap = now
	if _taps >= DEV_TAPS:
		_taps = 0
		if DevMode.enabled():
			close()
			dev_requested.emit()


func _unhandled_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k == null or not k.pressed or k.echo:
		return
	if k.keycode == KEY_ESCAPE:
		if is_open():
			close()
		else:
			open()
		get_viewport().set_input_as_handled()
	elif k.keycode == KEY_F10 and DevMode.enabled():
		close()
		dev_requested.emit()
		get_viewport().set_input_as_handled()


func _sync_fps() -> void:
	var s: Node = OptionsPanel.settings()
	fps.visible = s != null and bool(s.get("show_fps"))
