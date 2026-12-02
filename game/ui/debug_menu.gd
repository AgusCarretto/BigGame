class_name DebugMenu
extends CanvasLayer
## Menú de pruebas (botón arriba a la derecha): ir a la sala de combate o a la de pruebas, prender o apagar las
## áreas de golpe (apagadas por defecto) y reiniciar el contador del muñeco. Pausa el juego mientras está abierto.

signal room_requested(id: String)
signal reset_dummy_requested
## Disparador de prueba de la mazmorra: abre todas las puertas de la sala actual.
signal open_doors_requested

var _open_button: Button
var _panel: PanelContainer
var _hitbox_button: Button
var _screen_info: Label
var _fps_button: Button
## Contador de FPS en pantalla (abajo a la izquierda): para medir el rendimiento en el celu.
var fps: FpsCounter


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
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	_panel.add_theme_stylebox_override("panel", ShopPanel.panel_style())
	add_child(_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	_panel.add_child(box)
	_add(box, tr("MENU_VILLAGE"), func() -> void: _go("aldea"))
	var floors_row := HBoxContainer.new()
	floors_row.add_theme_constant_override("separation", 4)
	box.add_child(floors_row)
	for n in int(Progress.econ()["pisos"]):
		var b := Button.new()
		b.text = str(n + 1)
		b.tooltip_text = tr("MENU_FLOOR_N") % (n + 1)
		b.custom_minimum_size = Vector2(42, 34)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(_go.bind("piso%d" % (n + 1)))
		floors_row.add_child(b)
	# De a dos por fila, para que entre en la pantalla.
	var rooms_row: HBoxContainer = _row(box)
	_add(rooms_row, tr("MENU_TRAINING_ROOM"), func() -> void: _go("pruebas"))
	_add(rooms_row, tr("MENU_DUNGEON_TEST"), func() -> void: _go("mazmorra_prueba"))
	var tools_row: HBoxContainer = _row(box)
	_add(tools_row, tr("MENU_OPEN_DOORS"), func() -> void:
		close()
		open_doors_requested.emit())
	_add(tools_row, tr("MENU_RESET_DUMMY"), func() -> void: reset_dummy_requested.emit())
	var view_row: HBoxContainer = _row(box)
	_hitbox_button = _add(view_row, "", toggle_hitboxes)
	_fps_button = _add(view_row, "", toggle_fps)
	fps = FpsCounter.new()
	fps.name = "Fps"
	add_child(fps)
	_add(box, tr("MENU_CLOSE"), close)
	# Datos de la pantalla, para ver en el celular si el navegador escala el juego por un factor que no es entero
	# (eso deforma la letra: "Maznorra").
	_screen_info = UiText.label("", UiText.SIZE, Color(0.8, 0.76, 0.7))
	box.add_child(_screen_info)
	_refresh()
	_panel.visible = false


func _row(box: VBoxContainer) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	box.add_child(row)
	return row


func _add(box: BoxContainer, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(180, 34)
	b.add_theme_font_size_override("font_size", UiText.SIZE)
	b.pressed.connect(action)
	box.add_child(b)
	return b


func is_open() -> bool:
	return _panel.visible


func open() -> void:
	_screen_info.text = screen_text()
	_panel.visible = true
	get_tree().paused = true


func close() -> void:
	_panel.visible = false
	get_tree().paused = false


func toggle_hitboxes() -> void:
	HitboxDebug.enabled = not HitboxDebug.enabled
	_refresh()


func _go(id: String) -> void:
	close()
	room_requested.emit(id)


## "Pantalla 2340x1080 · escala 3 · 1:1 sí": tamaño real de la ventana, escala entera del juego y si el navegador
## muestra el lienzo píxel por píxel (en la web: ancho del lienzo = ancho en pantalla × devicePixelRatio).
func screen_text() -> String:
	var win: Vector2i = get_window().size
	var view: Vector2 = get_viewport().get_visible_rect().size
	var k: float = float(win.y) / maxf(1.0, view.y)
	var one_to_one: bool = true
	if OS.has_feature("web"):
		var r: Variant = JavaScriptBridge.eval("(function(){var c=document.querySelector('canvas');return c.width/(c.getBoundingClientRect().width*window.devicePixelRatio);})()")
		one_to_one = r != null and absf(float(r) - 1.0) < 0.01
	return tr("MENU_SCREEN") % [win.x, win.y, snappedf(k, 0.01), tr("YES") if one_to_one else tr("NO")]


func toggle_fps() -> void:
	fps.visible = not fps.visible
	_refresh()


func _refresh() -> void:
	_fps_button.text = tr("MENU_FPS_ON") if fps.visible else tr("MENU_FPS_OFF")
	_hitbox_button.text = tr("MENU_HITBOXES_ON") if HitboxDebug.enabled else tr("MENU_HITBOXES_OFF")
