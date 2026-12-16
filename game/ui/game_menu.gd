class_name GameMenu
extends CanvasLayer
## El botón "Menú" (arriba a la derecha, con "+N" en dorado si hay puntos para repartir) y el contador de FPS. Desde
## R3.6b el menú es uno solo, el del jugador (`hub`, InventoryPanel): este botón lo abre en Equipo, Esc o Start lo
## abren y lo cierran, y "Opciones" es una de sus pestañas.
##
## El menú de desarrollo (DebugMenu) no tiene botón propio: con DevMode habilitado se abre con F10 o tocando 5 veces la
## versión, al pie de la pestaña Opciones. En el juego exportado no existe.

signal title_requested
signal dev_requested

## Toques seguidos sobre la versión para abrir el menú de desarrollo, y el tiempo máximo entre uno y otro.
const DEV_TAPS: int = 5
const DEV_TAP_GAP: float = 0.6

var fps: FpsCounter
## R3.8a: la capa del contador de FPS (debajo de todo menú o panel, que van de la 8 para arriba).
const FPS_LAYER: int = 6
## El menú del jugador (lo pone Main antes de agregarlo).
var hub: InventoryPanel
var options: OptionsPanel:
	get:
		return hub.options if hub else null
var _open_button: Button
var _taps: int = 0
var _last_tap: float = -10.0


func _ready() -> void:
	layer = 8
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group(&"menu_badge")
	_open_button = Button.new()
	_open_button.name = "MenuButton"
	_open_button.add_to_group(&"top_buttons")
	_open_button.text = tr("MENU")
	_open_button.custom_minimum_size = Vector2(56, 26)
	_open_button.focus_mode = Control.FOCUS_NONE
	MenuArt.style_top_button(_open_button)
	_open_button.anchor_left = 1.0
	_open_button.anchor_right = 1.0
	_open_button.offset_left = -64
	_open_button.offset_right = -8
	_open_button.offset_top = 8
	_open_button.offset_bottom = 34
	_open_button.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_open_button.pressed.connect(open)
	add_child(_open_button)
	if hub:
		hub.title_requested.connect(func() -> void: title_requested.emit())
		hub.version_tapped.connect(tap_version)

	# R3.8a: el contador va en su propia capa, debajo de los menús y paneles (8 y más): nunca se ve encima del menú.
	var fps_layer := CanvasLayer.new()
	fps_layer.name = "FpsLayer"
	fps_layer.layer = FPS_LAYER
	add_child(fps_layer)
	fps = FpsCounter.new()
	fps.name = "Fps"
	fps_layer.add_child(fps)
	var s: Node = OptionsPanel.settings()
	if s:
		s.connect("changed", _sync_fps)
	_sync_fps()


## "Menú +2" en dorado mientras haya puntos para repartir (lo llama el menú del jugador).
func set_badge(points: int) -> void:
	if _open_button == null:
		return
	_open_button.text = tr("MENU") + (" +%d" % points if points > 0 else "")
	_open_button.add_theme_color_override("font_color", UiKit.GOLD if points > 0 else Color.WHITE)
	# Se agranda hacia la izquierda para que entre el "+N".
	var w: float = UiText.font().get_string_size(_open_button.text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiText.SIZE).x + 16.0
	_open_button.offset_left = -8.0 - maxf(56.0, w)


## Un botón del menú por nombre ("Close", "Title", "Version", "Tab_opciones"...).
func button(id: String) -> Button:
	return hub.find_child(id, true, false) as Button if hub else null


func is_open() -> bool:
	return hub != null and hub.is_open()


func open() -> void:
	_taps = 0
	if hub:
		hub.open()


func close() -> void:
	if hub:
		hub.close()


func open_options() -> void:
	_taps = 0
	if hub:
		hub.open_tab("opciones")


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
	var jb := event as InputEventJoypadButton
	if jb and jb.pressed and jb.button_index == JOY_BUTTON_START and not is_open() and not get_tree().paused:
		open()
		get_viewport().set_input_as_handled()
		return
	var k := event as InputEventKey
	if k == null or not k.pressed or k.echo:
		return
	if k.keycode == KEY_ESCAPE:
		if is_open():
			close()
		elif not get_tree().paused:
			open()
		get_viewport().set_input_as_handled()
	elif k.keycode == KEY_F10 and DevMode.enabled():
		close()
		dev_requested.emit()
		get_viewport().set_input_as_handled()


func _sync_fps() -> void:
	var s: Node = OptionsPanel.settings()
	fps.visible = s != null and bool(s.get("show_fps"))
