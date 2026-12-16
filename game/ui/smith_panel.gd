class_name SmithPanel
extends CanvasLayer
## La herrería de Bruno, para entenderse sin leer mucho (R3.8a):
## - arriba, la espada y la coraza que llevás, para elegir qué mejorar;
## - en el medio, cómo está y cómo queda, lado a lado, y en una línea qué cambia de verdad ("Cada tajo pega 4 más");
## - abajo, lo que cuesta en celdas alineadas y centradas: ícono, nombre y "tenés/necesitás" (en rojo solo lo que
##   falta), y el botón grande.
## La espada se afila (+1 a +5, y +6 con el fuelle): cada mejora suma daño. La coraza no tiene niveles: Bruno forja
## la del tier siguiente con el material del élite (del Jubón, directo a la Cota de Hueso; docs/diseno/progresion.md).
## Nada se cobra sin dar algo (Progress.upgrade_gain). Pausa el juego mientras está abierta.

signal upgraded(slot: String)
signal closed

const SLOTS: Array[String] = ["arma", "armadura"]
## Compatibilidad: "forja" era la tercera opción; ahora es la coraza.
const FORGE: String = "forja"
## Mínimo de cada celda de costo; cada columna crece hasta el nombre más largo, sin cortarlo.
const COST_CELL: Vector2 = Vector2(132, 36)

var _dim: ColorRect
var _slot: String = "arma"
var _slots_row: HBoxContainer
var _compare: HBoxContainer
var _change: Label
var _cost: GridContainer
var _button: Button


func _ready() -> void:
	layer = 9
	process_mode = Node.PROCESS_MODE_ALWAYS
	var parts: Array = UiKit.screen(self)
	_dim = parts[0]
	var panel: Panel = parts[1]
	var col := VBoxContainer.new()
	col.position = Vector2(14, 8)
	col.size = UiKit.SCREEN.size - Vector2(28, 16)
	col.add_theme_constant_override("separation", 6)
	panel.add_child(col)
	var head := HBoxContainer.new()
	var title := UiText.label(tr("PLACE_SMITHY"), UiText.SIZE, UiKit.GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var close_b := UiKit.button(tr("MENU_CLOSE"), Vector2(96, 32))
	close_b.name = "Close"
	close_b.pressed.connect(close)
	head.add_child(close_b)
	col.add_child(head)
	_slots_row = HBoxContainer.new()
	_slots_row.add_theme_constant_override("separation", 8)
	col.add_child(_slots_row)
	_compare = HBoxContainer.new()
	_compare.alignment = BoxContainer.ALIGNMENT_CENTER
	_compare.add_theme_constant_override("separation", 12)
	col.add_child(_compare)
	_change = UiText.label("", UiText.SIZE, UiKit.GOOD)
	_change.name = "Change"
	_change.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_change)
	var cost_row := CenterContainer.new()
	col.add_child(cost_row)
	_cost = GridContainer.new()
	_cost.name = "Cost"
	_cost.columns = 3
	_cost.add_theme_constant_override("h_separation", 8)
	_cost.add_theme_constant_override("v_separation", 4)
	cost_row.add_child(_cost)
	var button_row := CenterContainer.new()
	col.add_child(button_row)
	_button = UiKit.button(tr("SMITH_DO"), Vector2(190, 40), UiKit.GOLD)
	_button.name = "UpgradeButton"
	_button.pressed.connect(upgrade)
	button_row.add_child(_button)
	_dim.visible = false


func is_open() -> bool:
	return _dim.visible


func open() -> void:
	_dim.visible = true
	get_tree().paused = true
	select(_slot)


func close() -> void:
	if not _dim.visible:
		return
	_dim.visible = false
	get_tree().paused = false
	closed.emit()


func select(slot: String) -> void:
	_slot = "armadura" if slot == FORGE else slot
	_refresh()


func selected() -> String:
	return _slot


func can_upgrade() -> bool:
	return Progress.can_forge() if _slot == "armadura" else Progress.can_upgrade(_slot)


## Mejora lo elegido si alcanza (la espada se afila, la coraza se forja). Devuelve si se pudo.
func upgrade() -> bool:
	var ok: bool = Progress.forge() if _slot == "armadura" else Progress.upgrade(_slot)
	if not ok:
		return false
	upgraded.emit(_slot)
	_refresh()
	return true


## Lo que dice la línea de qué cambia (la usan los tests y las capturas).
func change_text() -> String:
	return _change.text


func _refresh() -> void:
	UiKit.clear(_slots_row)
	for slot: String in SLOTS:
		var it: Dictionary = Progress.equipped_item(slot)
		var b := Button.new()
		b.name = "Slot_" + slot
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(286, 44)
		for st: String in ["normal", "hover", "pressed", "focus"]:
			b.add_theme_stylebox_override(st, UiKit.card_style(slot == _slot))
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 8)
		row.position = Vector2(8, 4)
		if not it.is_empty():
			row.add_child(UiKit.icon(load(Progress.item_def(it["id"])["icono"]), 2))
			row.add_child(UiText.label(InventoryPanel.item_title(it), UiText.SIZE, UiKit.GOLD if slot == _slot else UiKit.TEXT))
		else:
			row.add_child(UiText.label(tr("SLOT_EMPTY"), UiText.SIZE, UiKit.MUTED))
		b.add_child(row)
		b.pressed.connect(select.bind(slot))
		_slots_row.add_child(b)
	UiKit.clear(_compare)
	UiKit.clear(_cost)
	var it: Dictionary = Progress.equipped_item(_slot)
	if it.is_empty():
		_button.disabled = true
		_change.text = ""
		return
	if _slot == "armadura":
		_refresh_forge(it)
	else:
		_refresh_sword(it)


## La espada: +N → +N+1, con el daño de un tajo antes y después.
func _refresh_sword(it: Dictionary) -> void:
	var cost: Dictionary = Progress.upgrade_cost("arma")
	_compare.add_child(_card(it, false))
	if cost.is_empty():
		_maxed(it)
		return
	var next: Dictionary = it.duplicate()
	next["nivel"] = int(it["nivel"]) + 1
	_compare.add_child(_arrow())
	_compare.add_child(_card(next, true))
	var a: int = Progress.weapon_hit(it)
	var b: int = Progress.weapon_hit(next)
	_change.text = tr("SMITH_GAIN_SWORD") % [b - a, a, b]
	_change.add_theme_color_override("font_color", UiKit.GOOD)
	_fill_cost(int(cost["oro"]), cost.get("materiales", {}))
	_button.text = tr("SMITH_DO")
	_button.disabled = not Progress.can_upgrade("arma")


## La coraza: la de ahora → la del tier siguiente, con los cuartos de corazón que resta cada una.
func _refresh_forge(it: Dictionary) -> void:
	var nx: Dictionary = Progress.forge_next()
	_compare.add_child(_card(it, false))
	if nx.is_empty():
		_maxed(it)
		return
	_compare.add_child(_arrow())
	_compare.add_child(_card({"id": str(nx["objeto"]), "nivel": 0}, true))
	var q: int = int(Progress.item_def(str(nx["objeto"])).get("defensa", 0))
	var now_q: int = int(Progress.item_stats(it)["defensa"])
	_change.text = tr("SMITH_GAIN_ARMOR") % [Hearts.text(q * Hearts.QUARTER), Hearts.text(now_q * Hearts.QUARTER)]
	_change.add_theme_color_override("font_color", UiKit.GOOD)
	_fill_cost(int(nx["oro"]), nx["materiales"])
	_button.text = tr("SMITH_FORGE_DO")
	_button.disabled = not Progress.can_forge()


func _maxed(it: Dictionary) -> void:
	_button.text = tr("SMITH_MAXED")
	_button.disabled = true
	_change.text = tr("SMITH_MAX") % InventoryPanel.item_title(it)
	_change.add_theme_color_override("font_color", UiKit.MUTED)


func _arrow() -> Label:
	var arrow := UiText.label("→", UiText.BIG, UiKit.GOLD)
	arrow.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return arrow


## R3.8a: el oro y cada material en su celda: ícono, nombre y "tenés/necesitás"; en rojo solo lo que falta.
func _fill_cost(gold: int, mats: Dictionary) -> void:
	_cost.add_child(_cost_cell("Cost_oro", UiKit.coin(2), tr("GOLD_NAME"), Progress.banked, gold))
	for id: String in mats:
		var def: Dictionary = Progress.prog()["materiales"][id]
		var tex: Texture2D = load(def["icono"])
		_cost.add_child(_cost_cell("Cost_" + id, UiKit.icon(tex, 2 if tex.get_width() <= 16 else 1), tr(def["nombre"]), Progress.mat_count(id), int(mats[id])))
	_cost.columns = clampi(_cost.get_child_count(), 1, 3)


func _cost_cell(cell_name: String, ic: Control, label: String, have: int, want: int) -> Control:
	var ok: bool = have >= want
	var cell := PanelContainer.new()
	cell.name = cell_name
	cell.add_theme_stylebox_override("panel", UiKit.card_style(false))
	cell.custom_minimum_size = COST_CELL
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	cell.add_child(row)
	var hole := CenterContainer.new()
	hole.custom_minimum_size = Vector2(32, 28)
	hole.add_child(ic)
	row.add_child(hole)
	var txt := VBoxContainer.new()
	txt.add_theme_constant_override("separation", -4)
	var name_l := UiText.label(label.left(1).to_upper() + label.substr(1), UiText.SIZE, UiKit.TEXT)
	txt.add_child(name_l)
	var n := UiText.label("%d/%d" % [have, want], UiText.SIZE, UiKit.TEXT if ok else UiKit.BAD)
	n.name = "Count"
	txt.add_child(n)
	row.add_child(txt)
	return cell


## Tarjeta de un objeto: ícono, nombre con nivel y su número (en verde la que queda mejorada).
func _card(it: Dictionary, better: bool) -> PanelContainer:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiKit.card_style(better))
	card.custom_minimum_size = Vector2(236, 0)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	card.add_child(row)
	row.add_child(UiKit.icon(load(Progress.item_def(it["id"])["icono"]), 2))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", -2)
	row.add_child(col)
	col.add_child(UiText.label(InventoryPanel.item_title(it), UiText.SIZE, UiKit.GOLD if better else UiKit.TEXT))
	col.add_child(UiText.label(InventoryPanel.item_stats_text(it), UiText.SIZE, UiKit.GOOD if better else UiKit.MUTED))
	return card
