class_name BagPage
extends Control
## Pestaña Bolsa del menú del jugador (R3.6b): la grilla de objetos, materiales, pociones y pergaminos (5 columnas,
## con lugar vacío solo hasta completar la fila) y, al costado, el detalle de lo elegido con su acción (Equipar,
## Usar). Lo que se pierde si caés (la bolsa de la bajada) va con borde naranja y la esquina marcada.

signal equip_requested(index: int)
signal scroll_requested
signal potion_requested

## Por qué no se puede tomar una poción ahora ("" si se puede).
var potion_block: Callable = func() -> String: return ""

const POTION: Texture2D = preload("res://assets/propio/pocion.png")
const SCROLL: Texture2D = preload("res://assets/propio/pergamino.png")
const RISK: Color = Color(1.0, 0.55, 0.22)
const SLOT: Vector2 = Vector2(48, 48)
const COLUMNS: int = 5
const GAP: int = 4

var cells: Array = [] # lo que hay en cada casilla: {"tipo": "objeto"|"material"|"pocion"|"pergamino", ...}
var selected: int = -1
var _gold: HBoxContainer
var _grid: GridContainer
var _detail: Panel
var _detail_box: VBoxContainer
var _actions: HBoxContainer


func _init(page_size: Vector2) -> void:
	size = page_size
	_gold = HBoxContainer.new()
	_gold.position = Vector2(2, 0)
	_gold.add_theme_constant_override("separation", 6)
	add_child(_gold)
	var scroll := ScrollContainer.new()
	scroll.follow_focus = true
	scroll.position = Vector2(0, 24)
	scroll.size = Vector2(COLUMNS * (SLOT.x + GAP) + 8, page_size.y - 24)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	MenuArt.style_scroll(scroll)
	add_child(scroll)
	_grid = GridContainer.new()
	_grid.name = "BagGrid"
	_grid.columns = COLUMNS
	_grid.add_theme_constant_override("h_separation", GAP)
	_grid.add_theme_constant_override("v_separation", GAP)
	scroll.add_child(_grid)
	_detail = Panel.new()
	_detail.name = "Detail"
	_detail.add_theme_stylebox_override("panel", MenuArt.style("tarjeta"))
	var dx: float = scroll.size.x + 6
	_detail.position = Vector2(dx, 0)
	_detail.size = Vector2(page_size.x - dx, page_size.y)
	add_child(_detail)
	_detail_box = VBoxContainer.new()
	_detail_box.position = Vector2(8, 8)
	_detail_box.size = _detail.size - Vector2(16, 60)
	_detail_box.add_theme_constant_override("separation", 6)
	_detail.add_child(_detail_box)
	_actions = HBoxContainer.new()
	_actions.position = Vector2(8, _detail.size.y - 48)
	_actions.size = Vector2(_detail.size.x - 16, 40)
	_actions.alignment = BoxContainer.ALIGNMENT_CENTER
	_detail.add_child(_actions)


func refresh() -> void:
	_fill_grid()
	UiKit.clear(_gold)
	_gold.add_child(UiText.label("✓ " + tr("BAG_WORN"), UiText.SIZE, UiKit.GOOD))
	if cells.any(func(c: Dictionary) -> bool: return at_risk(c)) or Progress.run_gold > 0:
		# R3.9a: una muestra naranja en vez de la palabra (antes la leyenda se cortaba contra el detalle).
		var swatch := Control.new()
		swatch.custom_minimum_size = Vector2(14, 0)
		var sq := ColorRect.new()
		sq.color = RISK
		sq.position = Vector2(4, 5)
		sq.size = Vector2(8, 8)
		swatch.add_child(sq)
		_gold.add_child(swatch)
		_gold.add_child(UiText.label(tr("BAG_LEGEND_RISK"), UiText.SIZE, RISK))
	if selected >= cells.size():
		selected = -1
	_show_detail()


func _fill_grid() -> void:
	UiKit.clear(_grid)
	cells.clear()
	for i: int in Progress.items.size():
		cells.append({"tipo": "objeto", "indice": i})
	for id: String in Progress.prog()["materiales"]:
		if Progress.mat_count(id) > 0:
			cells.append({"tipo": "material", "id": id})
	# Los materiales juntados en esta bajada van aparte: son de la bolsa.
	for id: String in Progress.prog()["materiales"]:
		if int(Progress.run_mats.get(id, 0)) > 0:
			cells.append({"tipo": "material", "id": id, "bolsa": true})
	if Progress.potions > 0:
		cells.append({"tipo": "pocion"})
	if Progress.scrolls > 0:
		cells.append({"tipo": "pergamino"})
	var total: int = maxi(COLUMNS * 2, ceili(cells.size() / float(COLUMNS)) * COLUMNS)
	for i: int in total:
		var b := Button.new()
		b.name = "Cell_%d" % i
		b.custom_minimum_size = SLOT
		var cell: Dictionary = cells[i] if i < cells.size() else {}
		var worn: bool = cell.get("tipo", "") == "objeto" and Progress.is_equipped(int(cell["indice"]))
		var risk: bool = not cell.is_empty() and at_risk(cell)
		var normal: StyleBoxTexture = MenuArt.style("hueco_sel" if worn or i == selected else "hueco")
		for st: String in ["normal", "hover", "pressed", "disabled"]:
			b.add_theme_stylebox_override(st, normal)
		b.add_theme_stylebox_override("focus", MenuArt.focus_style())
		if risk:
			b.add_child(_risk_corner())
		if i == selected:
			b.add_child(_select_mark())
		if not cell.is_empty():
			b.focus_mode = Control.FOCUS_ALL
			var ic := UiKit.icon(cell_icon(cell), 2)
			ic.position = (SLOT - ic.custom_minimum_size) / 2.0
			ic.size = ic.custom_minimum_size
			b.add_child(ic)
			var n: String = cell_count(cell)
			if n != "":
				var l := UiText.label(n, UiText.SIZE, Color.WHITE)
				l.position = Vector2(SLOT.x - 4 - UiText.font().get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, UiText.SIZE).x - 2, SLOT.y - 20)
				b.add_child(l)
			if worn:
				var tick := UiText.label("✓", UiText.SIZE, UiKit.GOOD)
				tick.position = Vector2(4, 0)
				b.add_child(tick)
			b.pressed.connect(tap.bind(i))
		else:
			b.focus_mode = Control.FOCUS_NONE
			b.disabled = true
			b.modulate = Color(1, 1, 1, 0.6)
		_grid.add_child(b)


## Toca la casilla i: la elige y muestra su detalle.
func tap(i: int) -> void:
	if i < 0 or i >= cells.size():
		return
	selected = i
	_fill_grid()
	_show_detail()
	var b: Control = _grid.get_child(i) as Control
	# Con el mando, el foco sigue a la casilla; el que deja un toque está escondido y no se muestra.
	var f: Control = get_viewport().gui_get_focus_owner()
	if b and not b.has_focus() and f != null and f.has_focus(true):
		b.grab_focus()


func detail_visible() -> bool:
	return selected >= 0


## Si lo de esa casilla se pierde al caer (es de la bolsa y no está puesto).
func at_risk(cell: Dictionary) -> bool:
	match str(cell.get("tipo", "")):
		"objeto":
			var i: int = int(cell["indice"])
			return Progress.is_bag_item(i) and not Progress.is_equipped(i)
		"material":
			return bool(cell.get("bolsa", false))
		"pocion":
			return Incursion.bag_count("pocion") > 0
		"pergamino":
			return Incursion.bag_count("pergamino") > 0
	return false


## La casilla elegida: esquinas claras por fuera del hueco.
func _select_mark() -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.size = SLOT
	c.draw.connect(func() -> void:
		var col := Color(1.0, 0.95, 0.7)
		var w: float = SLOT.x
		var h: float = SLOT.y
		var l: float = 8.0
		for r: Rect2 in [Rect2(0, 0, l, 2), Rect2(0, 0, 2, l), Rect2(w - l, 0, l, 2), Rect2(w - 2, 0, 2, l), Rect2(0, h - 2, l, 2), Rect2(0, h - l, 2, l), Rect2(w - l, h - 2, l, 2), Rect2(w - 2, h - l, 2, l)]:
			c.draw_rect(r, col))
	return c


func _risk_corner() -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.size = SLOT
	c.draw.connect(func() -> void:
		c.draw_rect(Rect2(1, 1, 46, 46), RISK, false, 2.0)
		c.draw_colored_polygon(PackedVector2Array([Vector2(2, 2), Vector2(15, 2), Vector2(2, 15)]), RISK)
		c.draw_rect(Rect2(5, 3, 2, 5), Color(0.12, 0.06, 0.02))
		c.draw_rect(Rect2(5, 9, 2, 2), Color(0.12, 0.06, 0.02)))
	return c


static func cell_icon(cell: Dictionary) -> Texture2D:
	match cell["tipo"]:
		"pergamino":
			return SCROLL
		"objeto":
			return load(Progress.item_def(Progress.items[int(cell["indice"])]["id"])["icono"])
		"material":
			return load(Progress.prog()["materiales"][cell["id"]]["icono"])
	return POTION


static func cell_count(cell: Dictionary) -> String:
	match cell["tipo"]:
		"objeto":
			var lv: int = int(Progress.items[int(cell["indice"])]["nivel"])
			return "+%d" % lv if lv > 0 else ""
		"material":
			return str(int(Progress.run_mats.get(cell["id"], 0)) if bool(cell.get("bolsa", false)) else Progress.mat_count(cell["id"]))
		"pergamino":
			return str(Progress.scrolls)
	return str(Progress.potions)


func _text(t: String, color: Color = UiKit.TEXT) -> Label:
	var l := UiText.label(t, UiText.SIZE, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(_detail_box.size.x, 0)
	return l


func _show_detail() -> void:
	UiKit.clear(_detail_box)
	UiKit.clear(_actions)
	if selected < 0:
		var icon := UiKit.icon(MenuArt.icon_texture("bolsa"), 3)
		icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		icon.modulate = Color(1, 1, 1, 0.5)
		_detail_box.add_child(icon)
		var hint := _text(tr("BAG_PICK_HINT"), UiKit.MUTED)
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_detail_box.add_child(hint)
		return
	var cell: Dictionary = cells[selected]
	var big := UiKit.icon(cell_icon(cell), 3)
	big.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_detail_box.add_child(big)
	match cell["tipo"]:
		"objeto":
			var i: int = int(cell["indice"])
			var it: Dictionary = Progress.items[i]
			var d: Dictionary = Progress.item_def(it["id"])
			_detail_box.add_child(_text(InventoryPanel.item_title(it), UiKit.GOLD))
			var slot_key: String = {"arma": "BAG_SLOT_WEAPON", "armadura": "BAG_SLOT_ARMOR"}.get(str(d["ranura"]), "BAG_SLOT_ACCESSORY")
			var tier: String = ("  ·  " + tr("EQUIP_TIER") % (int(d["tier"]) + 1)) if d.has("tier") else ""
			_detail_box.add_child(_text(tr(slot_key) + tier, UiKit.MUTED))
			_detail_box.add_child(_text(InventoryPanel.item_stats_text(it)))
			if Progress.is_equipped(i):
				_actions.add_child(UiText.label("✓ " + tr("BAG_WORN"), UiText.SIZE, UiKit.GOOD))
			else:
				var eq := MenuArt.button(tr("BAG_EQUIP"), Vector2(_actions.size.x, 36), true)
				eq.name = "EquipButton"
				eq.pressed.connect(func() -> void: equip_requested.emit(i))
				_actions.add_child(eq)
		"material":
			var def: Dictionary = Progress.prog()["materiales"][cell["id"]]
			_detail_box.add_child(_text("%s × %s" % [tr(def["nombre"]).capitalize(), cell_count(cell)], UiKit.GOLD))
			_detail_box.add_child(_text(tr("BAG_MAT_DESC")))
		"pocion":
			_detail_box.add_child(_text("%s × %d" % [tr("ITEM_POTION"), Progress.potions], UiKit.GOLD))
			_detail_box.add_child(_text(tr("POTION_HEALS") % (int(CombatData.player()["potion"]["corazones"]) + int(Progress.player_stats()["pocion_corazones"]))))
			var why: String = potion_block.call()
			var drink := MenuArt.button(tr("POTION_DRINK"), Vector2(_actions.size.x, 36), true)
			drink.name = "DrinkPotion"
			drink.disabled = why != ""
			drink.pressed.connect(func() -> void: potion_requested.emit())
			_actions.add_child(drink)
			if why != "":
				_detail_box.add_child(_text(why, UiKit.MUTED))
		"pergamino":
			_detail_box.add_child(_text("%s × %d" % [tr("ITEM_SCROLL"), Progress.scrolls], UiKit.GOLD))
			_detail_box.add_child(_text(tr("SCROLL_DESC_SHORT")))
			var use := MenuArt.button(tr("SCROLL_USE"), Vector2(_actions.size.x, 36), true)
			use.name = "UseScroll"
			use.disabled = Progress.floor_number <= 0
			use.pressed.connect(func() -> void: scroll_requested.emit())
			_actions.add_child(use)
	if at_risk(cell):
		_detail_box.add_child(_text(tr("BAG_AT_RISK"), RISK))
