class_name MapPanel
extends CanvasLayer
## El botón "Mapa" de la mazmorra (arriba, al lado de Menú). Desde R3.6b el mapa es la pestaña Mapa del menú del
## jugador (`hub`, InventoryPanel; el dibujo está en MapPage): este botón la abre directo, y `open`, `close` e
## `is_open` siguen sirviendo para lo que ya lo usaba.

var dungeon: DungeonFloor
## El menú del jugador (lo pone Main antes de agregarlo).
var hub: InventoryPanel
var _open_button: Button


func _ready() -> void:
	layer = 8
	process_mode = Node.PROCESS_MODE_ALWAYS
	_open_button = Button.new()
	_open_button.name = "MapButton"
	_open_button.text = tr("MAP")
	_open_button.focus_mode = Control.FOCUS_NONE
	_open_button.add_theme_font_size_override("font_size", UiText.SIZE)
	_open_button.anchor_left = 1.0
	_open_button.anchor_right = 1.0
	_open_button.offset_left = -164
	_open_button.offset_right = -108
	_open_button.offset_top = 8
	_open_button.offset_bottom = 34
	_open_button.pressed.connect(open)
	_open_button.add_to_group(&"top_buttons")
	_open_button.visible = false
	add_child(_open_button)


## Prende el botón en la mazmorra (o lo apaga con null) y le pasa el piso a la pestaña Mapa.
func bind(floor_node: DungeonFloor) -> void:
	dungeon = floor_node
	_open_button.visible = dungeon != null
	if hub:
		hub.set_dungeon(dungeon)
	if dungeon == null:
		close()


func button() -> Button:
	return _open_button


func is_open() -> bool:
	return hub != null and hub.is_open() and hub.current_tab() == "mapa"


func open() -> void:
	if dungeon == null or hub == null:
		return
	hub.open_tab("mapa")


func close() -> void:
	if is_open():
		hub.close()


## Lo que dice la leyenda (para los tests).
func legend_texts() -> Array[String]:
	return hub.legend_texts() if hub else [] as Array[String]
