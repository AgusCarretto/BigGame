class_name MapPanel
extends CanvasLayer
## El mapa de la mazmorra (botón "Mapa" arriba, al lado de Bolsa; solo en la mazmorra). Mapa automático: las salas que
## ya visitaste, sus puertas (cerradas, con su color) y los cofres abiertos. La brújula de Alma marca los cofres sin
## abrir, la llave grande y la sala del élite, también en salas que no visitaste. Pausa el juego mientras está abierto.

const AREA: Rect2 = Rect2(14, 46, 580, 236)
const ROOM_FILL: Color = Color(0.5, 0.4, 0.3)
const ROOM_NOW: Color = Color(0.78, 0.62, 0.4)
const ROOM_EDGE: Color = Color(0.95, 0.86, 0.68)
const BACK: Color = Color(0.09, 0.06, 0.05, 0.6)
const DOOR_COLORS: Dictionary = {
	"reja_combate": Color(0.62, 0.6, 0.6), "reja_puzzle": Color(0.35, 0.65, 1.0), "cerrojo": Color(0.8, 0.8, 0.85),
	"grande": Color(0.98, 0.78, 0.32), "un_lado": Color(0.62, 0.6, 0.6), "agrietada": Color(0.7, 0.6, 0.5),
	"muro_falso": Color(0.7, 0.6, 0.5), "bloqueada": Color(0.15, 0.15, 0.2),
}

var dungeon: DungeonFloor
var _open_button: Button
var _dim: ColorRect
var _title: Label
var _canvas: Control
var _t: float = 0.0


func _ready() -> void:
	layer = 8
	process_mode = Node.PROCESS_MODE_ALWAYS
	_open_button = Button.new()
	_open_button.name = "MapButton"
	_open_button.text = tr("MAP")
	_open_button.add_theme_font_size_override("font_size", UiText.SIZE)
	_open_button.anchor_left = 1.0
	_open_button.anchor_right = 1.0
	_open_button.offset_left = -192
	_open_button.offset_right = -142
	_open_button.offset_top = 8
	_open_button.offset_bottom = 34
	_open_button.pressed.connect(open)
	_open_button.add_to_group(&"top_buttons")
	_open_button.visible = false
	add_child(_open_button)
	var parts: Array = UiKit.screen(self)
	_dim = parts[0]
	var panel: Panel = parts[1]
	_title = UiText.label(tr("MAP"), UiText.SIZE, UiKit.GOLD)
	_title.position = Vector2(16, 12)
	panel.add_child(_title)
	var close_b: Button = UiKit.button(tr("MENU_CLOSE"), Vector2(96, 30))
	close_b.position = Vector2(UiKit.SCREEN.size.x - 110, 8)
	close_b.pressed.connect(close)
	panel.add_child(close_b)
	_canvas = Control.new()
	_canvas.name = "MapCanvas"
	_canvas.position = Vector2.ZERO
	_canvas.size = UiKit.SCREEN.size
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_on_draw)
	panel.add_child(_canvas)
	var legend := HBoxContainer.new()
	legend.position = Vector2(16, AREA.end.y + 8)
	legend.add_theme_constant_override("separation", 14)
	panel.add_child(legend)
	for item: Array in [["cofre", "MAP_CHEST"], ["llave_grande", "MAP_BIG_KEY"], ["elite", "MAP_ELITE"]]:
		var icon := Control.new()
		icon.custom_minimum_size = Vector2(14, 18)
		icon.draw.connect(func() -> void: _mark(icon, Vector2(7, 9), item[0]))
		legend.add_child(icon)
		legend.add_child(UiText.label(tr(item[1]), UiText.SIZE, UiKit.MUTED))
	legend.add_child(UiText.label("· " + tr("MAP_COMPASS"), UiText.SIZE, UiKit.MUTED))
	_dim.visible = false


## Prende el botón en la mazmorra (o lo apaga con null).
func bind(floor_node: DungeonFloor) -> void:
	dungeon = floor_node
	_open_button.visible = dungeon != null
	if dungeon == null:
		close()


func button() -> Button:
	return _open_button


func is_open() -> bool:
	return _dim.visible


func open() -> void:
	if dungeon == null:
		return
	_title.text = tr(str(dungeon.plan.data.get("nombre", "MAP")))
	_dim.visible = true
	get_tree().paused = true
	_canvas.queue_redraw()


func close() -> void:
	if not _dim.visible:
		return
	_dim.visible = false
	get_tree().paused = false


func _process(delta: float) -> void:
	if _dim.visible:
		_t += delta
		_canvas.queue_redraw()


## Tamaño de una celda en el mapa (respeta la proporción 20 × 12 de la celda) y dónde empieza la grilla.
func _layout(info: Dictionary) -> Array:
	var tam: Vector2i = info["tam"]
	var cw: float = floorf(minf(AREA.size.x / maxi(1, tam.x), AREA.size.y / maxi(1, tam.y) * 5.0 / 3.0))
	var cell := Vector2(cw, floorf(cw * 3.0 / 5.0))
	var origin: Vector2 = (AREA.position + (AREA.size - cell * Vector2(tam)) / 2.0).floor()
	return [cell, origin]


func _on_draw() -> void:
	if dungeon == null:
		return
	var info: Dictionary = dungeon.map_info()
	var lay: Array = _layout(info)
	var cell: Vector2 = lay[0]
	var o: Vector2 = lay[1]
	_canvas.draw_rect(AREA, BACK)
	for r: Dictionary in info["salas"]:
		if not r["visitada"]:
			continue
		var rect := Rect2(o + Vector2(r["celda"]) * cell, Vector2(r["tam"]) * cell).grow(-4)
		_canvas.draw_rect(rect.grow(1), Door.OUT)
		_canvas.draw_rect(rect, ROOM_NOW if r["actual"] else ROOM_FILL)
		_canvas.draw_rect(Rect2(rect.position, Vector2(rect.size.x, 2)), ROOM_EDGE)
	for d: Dictionary in info["puertas"]:
		if not d["vista"]:
			continue
		var c: Vector2i = d["celda"]
		var mid: Vector2 = o + (Vector2(c) + (Vector2(0.5, 0) if d["eje"] == "N" else Vector2(0, 0.5))) * cell
		var r := Rect2(mid - Vector2(7, 5), Vector2(14, 10)) if d["eje"] == "N" else Rect2(mid - Vector2(5, 7), Vector2(10, 14))
		_canvas.draw_rect(r, ROOM_FILL if d["abierta"] else Door.OUT)
		if not d["abierta"]:
			_canvas.draw_rect(r.grow(-2), DOOR_COLORS.get(d["tipo"], ROOM_EDGE))
	for ch: Dictionary in info["cofres"]:
		var p: Vector2 = (o + (ch["celda"] as Vector2) * cell).floor()
		_canvas.draw_rect(Rect2(p - Vector2(4, 3), Vector2(8, 6)), Door.OUT)
		_canvas.draw_rect(Rect2(p - Vector2(3, 2), Vector2(6, 4)), Color(0.42, 0.28, 0.16))
	for m: Dictionary in info["brujula"]:
		_mark(_canvas, (o + (m["celda"] as Vector2) * cell).floor(), m["tipo"])
	var pl: Vector2 = info["jugador"]
	if pl.x >= 0.0 and fmod(_t, 0.8) < 0.55:
		var p: Vector2 = (o + pl * cell).floor()
		_canvas.draw_rect(Rect2(p - Vector2(3, 3), Vector2(6, 6)), Door.OUT)
		_canvas.draw_rect(Rect2(p - Vector2(2, 2), Vector2(4, 4)), Color(0.55, 1.0, 0.55))


## Marca de la brújula: cofre (rombo dorado), llave grande (la llave) o élite (calavera roja).
func _mark(on: CanvasItem, p: Vector2, kind: String) -> void:
	match kind:
		"llave_grande":
			var tex: Texture2D = DungeonBits.key_texture(true)
			on.draw_texture(tex, (p - tex.get_size() / 2.0).floor())
		"elite":
			on.draw_rect(Rect2(p - Vector2(5, 5), Vector2(10, 9)), Door.OUT)
			on.draw_rect(Rect2(p - Vector2(4, 4), Vector2(8, 5)), Color(1.0, 0.45, 0.4))
			on.draw_rect(Rect2(p - Vector2(3, -1), Vector2(6, 3)), Color(1.0, 0.45, 0.4))
			on.draw_rect(Rect2(p - Vector2(3, 2), Vector2(2, 2)), Door.OUT)
			on.draw_rect(Rect2(p + Vector2(1, -2), Vector2(2, 2)), Door.OUT)
		_:
			for i: int in 4:
				on.draw_rect(Rect2(p + Vector2(-i, -4 + i), Vector2(i * 2 + 1, 1)), Door.GOLD)
				on.draw_rect(Rect2(p + Vector2(-i, 4 - i), Vector2(i * 2 + 1, 1)), Door.GOLD)
			on.draw_rect(Rect2(p - Vector2(1, 1), Vector2(1, 1)), Color(1, 1, 0.85))
