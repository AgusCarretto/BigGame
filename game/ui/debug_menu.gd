class_name DebugMenu
extends CanvasLayer
## Menú de pruebas (botón arriba a la derecha): ir a la sala de combate o a la de pruebas, prender o apagar las
## áreas de golpe (apagadas por defecto) y reiniciar el contador del muñeco. Pausa el juego mientras está abierto.

signal room_requested(id: String)
signal reset_dummy_requested

var _open_button: Button
var _panel: PanelContainer
var _hitbox_button: Button


func _ready() -> void:
	layer = 8
	process_mode = Node.PROCESS_MODE_ALWAYS
	_open_button = Button.new()
	_open_button.text = tr("MENU")
	_open_button.custom_minimum_size = Vector2(56, 26)
	_open_button.add_theme_font_size_override("font_size", 12)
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
	add_child(_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	_panel.add_child(box)
	_add(box, tr("MENU_COMBAT_ROOM"), func() -> void: _go("combate"))
	_add(box, tr("MENU_TRAINING_ROOM"), func() -> void: _go("pruebas"))
	_hitbox_button = _add(box, "", toggle_hitboxes)
	_add(box, tr("MENU_RESET_DUMMY"), func() -> void: reset_dummy_requested.emit())
	_add(box, tr("MENU_CLOSE"), close)
	_refresh()
	_panel.visible = false


func _add(box: VBoxContainer, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(180, 34)
	b.add_theme_font_size_override("font_size", 14)
	b.pressed.connect(action)
	box.add_child(b)
	return b


func is_open() -> bool:
	return _panel.visible


func open() -> void:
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


func _refresh() -> void:
	_hitbox_button.text = tr("MENU_HITBOXES_ON") if HitboxDebug.enabled else tr("MENU_HITBOXES_OFF")
