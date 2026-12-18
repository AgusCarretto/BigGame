class_name MapPage
extends Control
## Pestaña Mapa del menú del jugador (R3.6b). En la mazmorra, el mapa automático del piso (antes era MapPanel): las
## salas que ya visitaste, sus puertas cerradas con su color y los cofres abiertos; la brújula de Alma marca los cofres
## sin abrir, la llave grande y la sala del élite, también en salas que no visitaste (de esas se ve solo el contorno).
## Dónde estás late (anillo que se abre), el élite vencido queda tachado y las llaves van arriba como en el HUD.
## En la superficie, el plano de la región con "estás acá" y las misiones.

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
## Celda del jugador en la región (superficie) y las marcas de las misiones.
var region_you: Vector2i = Vector2i(-1, -1)
var area: Rect2
var _t: float = 0.0
var _title: Label
var _canvas: Control
var _keys_box: Control
var _legend: HFlowContainer
var _compass_legend: Array[Control] = []
var _region: RegionMap
var _region_legend: VBoxContainer
var _region_quests: VBoxContainer


func _init(page_size: Vector2) -> void:
	size = page_size
	area = Rect2(0, 26, page_size.x, page_size.y - 26 - 46)
	_title = UiText.label("", UiText.SIZE, UiKit.GOLD)
	_title.position = Vector2(2, 0)
	add_child(_title)
	_canvas = Control.new()
	_canvas.name = "MapCanvas"
	_canvas.size = page_size
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_on_draw)
	add_child(_canvas)
	_keys_box = Control.new()
	_keys_box.name = "MapKeys"
	_keys_box.position = Vector2(page_size.x - 96, 2)
	_keys_box.size = Vector2(96, 20)
	_keys_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_keys_box.draw.connect(_draw_keys)
	add_child(_keys_box)
	_legend = HFlowContainer.new()
	_legend.name = "MapLegend"
	_legend.position = Vector2(0, area.end.y + 4)
	_legend.size = Vector2(page_size.x, 42)
	_legend.add_theme_constant_override("h_separation", 12)
	_legend.add_theme_constant_override("v_separation", 2)
	add_child(_legend)
	_legend_item("jugador", "MAP_YOU", false)
	_legend_item("brujula", "MAP_COMPASS_SHOWS", true)
	for item: Array in [["cofre", "MAP_CHEST"], ["llave", "MAP_KEY"], ["llave_grande", "MAP_BIG_KEY"], ["elite", "MAP_ELITE"]]:
		_legend_item(item[0], item[1], true)
	for item: Array in [["puerta_cerrojo", "MAP_DOOR_LOCKED"], ["puerta_reja_puzzle", "MAP_DOOR_PUZZLE"], ["puerta_grande", "MAP_DOOR_BIG"]]:
		_legend_item(item[0], item[1], false)
	# Superficie: el plano de la región y su leyenda.
	_region = RegionMap.new(2)
	_region.name = "RegionMap"
	_region.position = Vector2(0, 26)
	add_child(_region)
	_region_legend = VBoxContainer.new()
	_region_legend.position = Vector2(_region.custom_minimum_size.x + 14, 30)
	_region_legend.add_theme_constant_override("separation", 6)
	add_child(_region_legend)
	for item: Array in [["jugador", "MAP_YOU_ARE_HERE"], ["altar", "MAP_ALTAR"], ["mision", "MAP_QUEST"]]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		var icon := Control.new()
		icon.custom_minimum_size = Vector2(16, 18)
		var kind: String = item[0]
		icon.draw.connect(func() -> void: _mark(icon, Vector2(8, 9), kind))
		row.add_child(icon)
		row.add_child(UiText.label(tr(item[1]), UiText.SIZE, UiKit.TEXT))
		_region_legend.add_child(row)
	_region_quests = VBoxContainer.new()
	_region_quests.add_theme_constant_override("separation", 2)
	_region_legend.add_child(_region_quests)


func _legend_item(kind: String, key: String, compass: bool) -> void:
	var item := HBoxContainer.new()
	item.add_theme_constant_override("separation", 3)
	var icon := Control.new()
	icon.custom_minimum_size = Vector2(14, 18)
	icon.draw.connect(func() -> void: _mark(icon, Vector2(7, 9), kind))
	item.add_child(icon)
	var l: Label = UiText.label(tr(key), UiText.SIZE, UiKit.TEXT if kind in ["jugador", "brujula"] else UiKit.MUTED)
	item.add_child(l)
	_legend.add_child(item)
	if compass:
		_compass_legend.append(item)


## Lo que dice la leyenda a la vista (para los tests).
func legend_texts() -> Array[String]:
	var out: Array[String] = []
	for c: Node in _legend.find_children("*", "Label", true, false):
		if (c as Label).is_visible_in_tree():
			out.append((c as Label).text)
	return out


func refresh(marks: Array) -> void:
	var in_dungeon: bool = dungeon != null and is_instance_valid(dungeon)
	_canvas.visible = in_dungeon
	_keys_box.visible = in_dungeon
	_legend.visible = in_dungeon
	_region.visible = not in_dungeon
	_region_legend.visible = not in_dungeon
	if in_dungeon:
		_title.text = tr(str(dungeon.plan.data.get("nombre", "MAP")))
		for c: Control in _compass_legend:
			c.visible = DungeonState.has_compass()
		_keys_box.queue_redraw()
		_canvas.queue_redraw()
	else:
		_title.text = tr("MAP_REGION")
		_region.marks = marks
		_region.you = region_you
		_region.queue_redraw()
		UiKit.clear(_region_quests)
		var act: Array = Quests.active()
		var w: float = size.x - _region_legend.position.x
		for i: int in act.size():
			var l := UiText.label("%d. %s" % [i + 1, tr(Quests.def(act[i])["titulo"])], UiText.SIZE, UiKit.MUTED)
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.custom_minimum_size = Vector2(w, 0)
			_region_quests.add_child(l)


func _process(delta: float) -> void:
	if is_visible_in_tree() and _canvas.visible:
		_t += delta
		_canvas.queue_redraw()


func _draw_keys() -> void:
	if dungeon == null or not is_instance_valid(dungeon):
		return
	var info: Dictionary = dungeon.map_info()
	var f: Font = UiText.font()
	var n: String = "× %d" % int(info["llaves"])
	var w: float = f.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, UiText.SIZE).x
	var x: float = _keys_box.size.x - w - 10.0 - (18.0 if info["llave_grande"] else 0.0)
	_keys_box.draw_texture(DungeonBits.key_texture(false), Vector2(x, 2))
	x += 10.0
	_keys_box.draw_string_outline(f, Vector2(x, 15), n, HORIZONTAL_ALIGNMENT_LEFT, -1, UiText.SIZE, 4, UiText.OUTLINE)
	_keys_box.draw_string(f, Vector2(x, 15), n, HORIZONTAL_ALIGNMENT_LEFT, -1, UiText.SIZE, UiKit.TEXT)
	x += w + 6.0
	if info["llave_grande"]:
		_keys_box.draw_texture(DungeonBits.key_texture(true), Vector2(x, 0))


## Tamaño de una celda en el mapa (respeta la proporción 20 × 12 de la celda) y dónde empieza la grilla.
func _layout(info: Dictionary) -> Array:
	var tam: Vector2i = info["tam"]
	var cw: float = floorf(minf(area.size.x / maxi(1, tam.x), area.size.y / maxi(1, tam.y) * 5.0 / 3.0))
	var cell := Vector2(cw, floorf(cw * 3.0 / 5.0))
	var origin: Vector2 = (area.position + (area.size - cell * Vector2(tam)) / 2.0).floor()
	return [cell, origin]


func _on_draw() -> void:
	if dungeon == null or not is_instance_valid(dungeon):
		return
	var info: Dictionary = dungeon.map_info()
	var lay: Array = _layout(info)
	var cell: Vector2 = lay[0]
	var o: Vector2 = lay[1]
	_canvas.draw_rect(area, BACK)
	var marked: Dictionary = {}
	for m: Dictionary in info["brujula"]:
		marked[str(m.get("sala", ""))] = true
	for r: Dictionary in info["salas"]:
		var rect := Rect2(o + Vector2(r["celda"]) * cell, Vector2(r["tam"]) * cell).grow(-4)
		if not r["visitada"]:
			if marked.has(str(r["id"])):
				_dotted(rect, Color(ROOM_EDGE, 0.45))
			continue
		_canvas.draw_rect(rect.grow(1), Door.OUT)
		_canvas.draw_rect(rect, ROOM_NOW if r["actual"] else ROOM_FILL)
		_canvas.draw_rect(Rect2(rect.position, Vector2(rect.size.x, 2)), ROOM_EDGE)
		if r["actual"]:
			_canvas.draw_rect(rect.grow(1), Color(1.0, 0.95, 0.7, 0.5 + 0.3 * sin(_t * 4.0)), false, 1.0)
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
	if pl.x >= 0.0:
		var p: Vector2 = (o + pl * cell).floor()
		var k: float = fmod(_t, 1.1) / 1.1
		_canvas.draw_arc(p, 4.0 + k * 12.0, 0.0, TAU, 24, Color(0.55, 1.0, 0.55, 1.0 - k), 1.5)
		_mark(_canvas, p, "jugador")


func _dotted(r: Rect2, c: Color) -> void:
	var x: float = r.position.x
	while x < r.end.x:
		_canvas.draw_rect(Rect2(x, r.position.y, 3, 1), c)
		_canvas.draw_rect(Rect2(x, r.end.y - 1, 3, 1), c)
		x += 6.0
	var y: float = r.position.y
	while y < r.end.y:
		_canvas.draw_rect(Rect2(r.position.x, y, 1, 3), c)
		_canvas.draw_rect(Rect2(r.end.x - 1, y, 1, 3), c)
		y += 6.0


## Marcas: vos, la brújula, el cofre (un cofrecito con tapa dorada), las llaves, el élite (calavera roja; tachado si
## ya cayó), las puertas cerradas con su color y la misión (el "!" celeste).
func _mark(on: CanvasItem, p: Vector2, kind: String) -> void:
	match kind:
		"jugador":
			on.draw_rect(Rect2(p - Vector2(4, 4), Vector2(8, 8)), Door.OUT)
			on.draw_rect(Rect2(p - Vector2(3, 3), Vector2(6, 6)), Color(0.55, 1.0, 0.55))
			on.draw_rect(Rect2(p - Vector2(3, 3), Vector2(6, 2)), Color(0.85, 1.0, 0.85))
		"brujula":
			on.draw_circle(p, 7.0, Color(0.16, 0.1, 0.06))
			on.draw_circle(p, 6.0, Color(0.72, 0.55, 0.3))
			on.draw_circle(p, 4.5, Color(0.95, 0.9, 0.78))
			on.draw_colored_polygon(PackedVector2Array([p + Vector2(3, -3), p + Vector2(-1, -1), p + Vector2(1, 1)]), Color(0.85, 0.2, 0.18))
			on.draw_colored_polygon(PackedVector2Array([p + Vector2(-3, 3), p + Vector2(-1, -1), p + Vector2(1, 1)]), Color(0.3, 0.32, 0.4))
		"elite_vencido":
			on.draw_rect(Rect2(p - Vector2(4, 4), Vector2(8, 5)), Color(0.45, 0.42, 0.45))
			on.draw_rect(Rect2(p - Vector2(3, -1), Vector2(6, 3)), Color(0.45, 0.42, 0.45))
			for i: int in 9:
				on.draw_rect(Rect2(p + Vector2(-5 + i, -5 + i), Vector2(2, 1)), Color(0.15, 0.1, 0.1))
				on.draw_rect(Rect2(p + Vector2(4 - i, -5 + i), Vector2(2, 1)), Color(0.15, 0.1, 0.1))
		"llave", "llave_grande":
			var tex: Texture2D = DungeonBits.key_texture(kind == "llave_grande")
			on.draw_texture(tex, (p - tex.get_size() / 2.0).floor())
		"elite":
			on.draw_rect(Rect2(p - Vector2(5, 5), Vector2(10, 9)), Door.OUT)
			on.draw_rect(Rect2(p - Vector2(4, 4), Vector2(8, 5)), Color(1.0, 0.45, 0.4))
			on.draw_rect(Rect2(p - Vector2(3, -1), Vector2(6, 3)), Color(1.0, 0.45, 0.4))
			on.draw_rect(Rect2(p - Vector2(3, 2), Vector2(2, 2)), Door.OUT)
			on.draw_rect(Rect2(p + Vector2(1, -2), Vector2(2, 2)), Door.OUT)
		"puerta_cerrojo", "puerta_reja_puzzle", "puerta_grande":
			var r := Rect2(p - Vector2(7, 5), Vector2(14, 10))
			on.draw_rect(r, Door.OUT)
			on.draw_rect(r.grow(-2), DOOR_COLORS[kind.trim_prefix("puerta_")])
		"altar":
			RegionMap.draw_altar(on, p)
		"mision":
			on.draw_rect(Rect2(p - Vector2(6, 8), Vector2(12, 16)), Color(0.13, 0.09, 0.08))
			on.draw_rect(Rect2(p - Vector2(5, 7), Vector2(10, 14)), QuestIcon.SIDE)
			on.draw_rect(Rect2(p - Vector2(1, 5), Vector2(2, 6)), Color(0.13, 0.09, 0.08))
			on.draw_rect(Rect2(p + Vector2(-1, 3), Vector2(2, 2)), Color(0.13, 0.09, 0.08))
		_:
			# El cofre sin abrir que marca la brújula: un cofrecito de madera con la tapa dorada.
			on.draw_rect(Rect2(p - Vector2(6, 5), Vector2(12, 10)), Door.OUT)
			on.draw_rect(Rect2(p - Vector2(5, 4), Vector2(10, 8)), Color(0.55, 0.34, 0.18))
			on.draw_rect(Rect2(p - Vector2(5, 4), Vector2(10, 3)), Door.GOLD)
			on.draw_rect(Rect2(p - Vector2(5, 4), Vector2(10, 1)), Color(1, 0.95, 0.7))
			on.draw_rect(Rect2(p + Vector2(-1, -1), Vector2(2, 3)), Door.OUT)
