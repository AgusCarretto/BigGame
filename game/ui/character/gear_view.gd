class_name GearView
extends Control
## R3.9a: la vista Equipo de la pantalla de personaje. Lo destacado es el personaje, grande en su pedestal con lo que
## lleva puesto (a la izquierda, con su nombre y nivel). A la derecha: los corazones con los pedazos (n/4); arma,
## coraza y accesorio en filas grandes con un solo dato clave; y las herramientas, con "?" en las que no se
## descubrieron. Tocar cualquier cosa pide su detalle (`detail_requested`).

signal detail_requested(kind: String)

const LEFT_W: float = 196.0
const STAGE_H: float = 226.0
const RIGHT_X: float = 210.0
const ROW_H: float = 46.0
const HEARTS_H: float = 54.0
const SLOTS: Array = [["arma", "BAG_SLOT_WEAPON", "arma"], ["armadura", "BAG_SLOT_ARMOR", "armadura"], ["accesorio", "BAG_SLOT_ACCESSORY", "accesorio"]]
const ROD_KEYS: Dictionary = {"bambu": "TOOL_ROD_BAMBU", "ramiro": "TOOL_ROD_RAMIRO", "isla": "TOOL_ROD_ISLA"}
const BOMB_SHEET: Texture2D = preload("res://assets/propio/bomba.png")

var stage: HeroStage
var _name: Label
var _level: Label
var _right: Control


func _init(view_size: Vector2) -> void:
	name = "Gear"
	size = view_size
	stage = HeroStage.new(Vector2(LEFT_W, STAGE_H), 3)
	add_child(stage)
	_name = UiText.label("", UiText.SIZE, UiKit.GOLD)
	_name.name = "HeroName"
	_name.position = Vector2(0, STAGE_H + 6)
	_name.size = Vector2(LEFT_W, 18)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_name)
	_level = UiText.label("", UiText.SIZE, UiKit.MUTED)
	_level.name = "HeroLevel"
	_level.position = Vector2(0, STAGE_H + 26)
	_level.size = Vector2(LEFT_W, 18)
	_level.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_level)
	_right = Control.new()
	_right.name = "Right"
	_right.position = Vector2(RIGHT_X, 0)
	_right.size = Vector2(view_size.x - RIGHT_X, view_size.y)
	add_child(_right)


func refresh() -> void:
	stage.refresh()
	_name.text = Progress.display_name()
	_level.text = tr("BAG_LEVEL_N") % Progress.level
	UiKit.clear(_right)
	var w: float = _right.size.x
	var hearts := _card_button("Hearts", Vector2(w, HEARTS_H))
	hearts.pressed.connect(func() -> void: detail_requested.emit("corazones"))
	_right.add_child(hearts)
	var art := HeartsRow.new()
	art.name = "HeartsArt"
	art.hearts = Progress.max_hearts()
	art.position = Vector2(8, 0)
	art.size = Vector2(w - 90, HEARTS_H)
	hearts.add_child(art)
	var pc := TextureRect.new()
	pc.name = "Pieces"
	pc.texture = HeartArt.piece(Progress.pieces_toward_next())
	pc.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pc.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pc.size = Vector2(HeartArt.W, HeartArt.H) * 2
	# "Pedazos" arriba y el pedazo con la cuenta debajo (solo "0/4" no decía qué contaba).
	var pl := UiText.label(tr("CHAR_PIECES"), UiText.SIZE, UiKit.MUTED)
	pl.name = "PiecesLabel"
	pl.position = Vector2(w - 86, 5)
	hearts.add_child(pl)
	pc.position = Vector2(w - 86, 27)
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hearts.add_child(pc)
	var pn := UiText.label("%d/%d" % [Progress.pieces_toward_next(), Hearts.pieces_per_heart()], UiText.SIZE, UiKit.TEXT)
	pn.name = "PiecesCount"
	pn.position = Vector2(w - 56, 28)
	hearts.add_child(pn)
	for i: int in SLOTS.size():
		var row := _slot_row(SLOTS[i][0], SLOTS[i][1], SLOTS[i][2], w)
		row.position = Vector2(0, HEARTS_H + 8 + i * (ROW_H + 6))
		_right.add_child(row)
	var ty: float = HEARTS_H + 8 + 3 * (ROW_H + 6) + 6
	var head := UiText.label(tr("TOOLS"), UiText.SIZE, UiKit.MUTED)
	head.position = Vector2(2, ty + 13)
	_right.add_child(head)
	var tx: float = UiText.font().get_string_size(tr("TOOLS"), HORIZONTAL_ALIGNMENT_LEFT, -1, UiText.SIZE).x + 16.0
	var tools: Array = tools_list()
	for i: int in tools.size():
		var t: Dictionary = tools[i]
		var b := _tool_button(t)
		b.position = Vector2(tx + i * 52, ty)
		var id: String = t["id"]
		b.pressed.connect(func() -> void: detail_requested.emit(id))
		_right.add_child(b)


## Botón con la tarjeta del menú (relieve; hundida al apretar).
func _card_button(id: String, sz: Vector2) -> Button:
	var b := Button.new()
	b.name = id
	b.focus_mode = Control.FOCUS_ALL
	b.size = sz
	b.custom_minimum_size = sz
	var card: StyleBoxTexture = MenuArt.style("tarjeta")
	for st: String in ["normal", "hover", "disabled"]:
		b.add_theme_stylebox_override(st, card)
	b.add_theme_stylebox_override("pressed", MenuArt.style("tarjeta_sel"))
	b.add_theme_stylebox_override("hover_pressed", MenuArt.style("tarjeta_sel"))
	b.add_theme_stylebox_override("focus", MenuArt.focus_style())
	return b


## Una fila de lo puesto: el ícono en su hueco, el nombre, la ranura y un solo dato (a la derecha).
func _slot_row(slot: String, key: String, empty_icon: String, w: float) -> Button:
	var it: Dictionary = Progress.equipped_item(slot)
	var b := _card_button("Slot_" + slot, Vector2(w, ROW_H))
	b.pressed.connect(func() -> void: detail_requested.emit(slot))
	var hole := Panel.new()
	hole.add_theme_stylebox_override("panel", MenuArt.style("hueco"))
	hole.position = Vector2(3, 3)
	hole.size = Vector2(40, 40)
	hole.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(hole)
	var slot_l := UiText.label(tr(key), UiText.SIZE, UiKit.MUTED)
	slot_l.name = "SlotName"
	slot_l.position = Vector2(52, 23)
	b.add_child(slot_l)
	if it.is_empty():
		var owned: bool = Progress.items.any(func(x: Dictionary) -> bool: return str(Progress.item_def(x["id"]).get("ranura", "")) == slot)
		if owned:
			var ic0 := UiKit.icon(MenuArt.icon_texture(empty_icon), 2)
			ic0.position = Vector2(4, 4)
			ic0.size = Vector2(32, 32)
			hole.add_child(ic0)
			var none := UiText.label(tr("EQUIP_NONE_ON"), UiText.SIZE, Color(0.55, 0.5, 0.56))
			none.position = Vector2(52, 4)
			b.add_child(none)
		else:
			hole.add_child(MenuArt.unknown_mark(hole.size))
			var q := UiText.label("?", UiText.SIZE, Color(0.55, 0.5, 0.56))
			q.position = Vector2(52, 4)
			b.add_child(q)
		return b
	var ic := UiKit.icon(load(Progress.item_def(it["id"])["icono"]), 2)
	ic.position = Vector2(4, 4)
	ic.size = Vector2(32, 32)
	hole.add_child(ic)
	var name_l := UiText.label(InventoryPanel.item_title(it), UiText.SIZE, UiKit.TEXT)
	name_l.name = "ItemName"
	name_l.position = Vector2(52, 4)
	name_l.size = Vector2(w - 60, 18)
	b.add_child(name_l)
	var datum := UiText.label(key_datum(it), UiText.SIZE, UiKit.TEXT)
	datum.name = "Datum"
	datum.position = Vector2(52, 23)
	datum.size = Vector2(w - 62, 18)
	datum.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	b.add_child(datum)
	return b


## El dato clave de lo puesto: el daño de un tajo, lo que resta la coraza o lo que hace el accesorio.
static func key_datum(it: Dictionary) -> String:
	return InventoryPanel.item_stats_text(it)


## Hueco de 44 con un ícono al doble; lo que falta, un "?".
func _tool_button(t: Dictionary) -> Button:
	var b := Button.new()
	b.name = "Tool_" + str(t["id"])
	b.focus_mode = Control.FOCUS_ALL
	b.custom_minimum_size = Vector2(44, 44)
	b.size = b.custom_minimum_size
	for st: String in ["normal", "hover", "disabled"]:
		b.add_theme_stylebox_override(st, MenuArt.style("hueco"))
	b.add_theme_stylebox_override("pressed", MenuArt.style("hueco_sel"))
	b.add_theme_stylebox_override("hover_pressed", MenuArt.style("hueco_sel"))
	b.add_theme_stylebox_override("focus", MenuArt.focus_style())
	if not bool(t["tiene"]):
		b.add_child(MenuArt.unknown_mark(b.size))
		return b
	var ic := UiKit.icon(t["icono"], 2)
	ic.position = ((b.size - ic.custom_minimum_size) / 2.0).floor()
	ic.size = ic.custom_minimum_size
	b.add_child(ic)
	var count: String = str(t.get("cuenta", ""))
	if count != "":
		var l := UiText.label(count, UiText.SIZE, Color.WHITE)
		l.position = Vector2(b.size.x - 6 - UiText.font().get_string_size(count, HORIZONTAL_ALIGNMENT_LEFT, -1, UiText.SIZE).x, b.size.y - 20)
		b.add_child(l)
	return b


## Las herramientas: solo lo que se consigue una vez y queda (caña, bolsa de bombas, brújula). Cada una: id, icono,
## tiene, cuenta (opcional), titulo y texto (para el detalle).
static func tools_list() -> Array:
	var out: Array = []
	var rod: String = ""
	var best: float = -1.0
	var canas: Dictionary = Progress.fish_cfg().get("canas", {})
	for r: String in Progress.rods:
		var a: float = float((canas.get(r, {}) as Dictionary).get("aguante", 0.0))
		if a > best:
			best = a
			rod = r
	var tr_: Callable = func(k: String) -> String: return TranslationServer.translate(k)
	out.append({"id": "cana", "icono": MenuArt.icon_texture("cana"), "tiene": rod != "", "titulo": tr_.call(ROD_KEYS.get(rod, "TOOL_UNKNOWN")) if rod != "" else "?", "texto": tr_.call("TOOL_ROD_LINE") % tr_.call(ROD_KEYS.get(rod, "TOOL_UNKNOWN")) if rod != "" else tr_.call("NOT_DISCOVERED")})
	var bombs: bool = Progress.has_bombs()
	var bomb := AtlasTexture.new()
	bomb.atlas = BOMB_SHEET
	bomb.region = Rect2(0, 0, 16, 16)
	out.append({"id": "bombas", "icono": bomb, "tiene": bombs, "cuenta": "%d" % Progress.bombs if bombs else "", "titulo": tr_.call("CHAR_TOOL_BOMBS") if bombs else "?", "texto": tr_.call("TOOL_BOMBS_LINE") % [Progress.bombs, Progress.bomb_bag] if bombs else tr_.call("NOT_DISCOVERED")})
	var compass: bool = DungeonState.has_compass()
	out.append({"id": "brujula", "icono": MenuArt.icon_texture("brujula"), "tiene": compass, "titulo": tr_.call("CHAR_TOOL_COMPASS") if compass else "?", "texto": tr_.call("TOOL_COMPASS_LINE") if compass else tr_.call("NOT_DISCOVERED")})
	return out


## Los corazones al doble (todos llenos: lo que tenés), hasta diez por fila, centrados en alto.
class HeartsRow extends Control:
	var hearts: int = 5

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var rows: int = maxi(1, ceili(float(hearts) / 10.0))
		var h: float = rows * 22.0 - 2.0
		var y0: float = floorf((size.y - h) / 2.0)
		for i: int in hearts:
			draw_set_transform(Vector2((i % 10) * 26, y0 + (i / 10) * 22), 0.0, Vector2(2, 2))
			draw_texture(HeartArt.heart(Hearts.PER_HEART), Vector2.ZERO)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
