class_name SmithPanel
extends CanvasLayer
## La herrería de Bruno, para entenderse sin leer mucho:
## - arriba, lo que llevás puesto (arma y armadura) para elegir qué mejorar;
## - en el medio, cómo está y cómo queda lado a lado: el ícono en grande, "+2" → "+3" y "Daño +8" → "Daño +12";
## - abajo, lo que cuesta: el oro y cada material con ✓ en verde si te alcanza o ✗ en rojo si no;
## - y un botón grande "Mejorar" (apagado si falta algo, y "Al máximo" si ya no se puede).
## R3.1: con el material de élite del próximo tier, aparece una tercera opción, "Forjar": la coraza pasa al tier nuevo
## (docs/diseno/progresion.md) y conserva sus mejoras.
## Pausa el juego mientras está abierta.

signal upgraded(slot: String)
signal closed

const SLOTS: Array[String] = ["arma", "armadura"]

var _dim: ColorRect
var _slot: String = "arma"
var _slots_row: HBoxContainer
var _compare: HBoxContainer
var _cost: HBoxContainer
var _button: Button
var _note: Label


func _ready() -> void:
	layer = 9
	process_mode = Node.PROCESS_MODE_ALWAYS
	var parts: Array = UiKit.screen(self)
	_dim = parts[0]
	var panel: Panel = parts[1]
	var col := VBoxContainer.new()
	col.position = Vector2(14, 10)
	col.size = UiKit.SCREEN.size - Vector2(28, 20)
	col.add_theme_constant_override("separation", 8)
	panel.add_child(col)
	var head := HBoxContainer.new()
	var title := UiText.label(tr("PLACE_SMITHY"), UiText.SIZE, UiKit.GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var close_b := UiKit.button(tr("MENU_CLOSE"), Vector2(96, 32))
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
	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 16)
	_cost = HBoxContainer.new()
	_cost.add_theme_constant_override("separation", 14)
	_cost.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cost.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom.add_child(_cost)
	_button = UiKit.button(tr("SMITH_DO"), Vector2(170, 46), UiKit.GOLD)
	_button.name = "UpgradeButton"
	_button.pressed.connect(upgrade)
	bottom.add_child(_button)
	col.add_child(bottom)
	_note = UiText.label("", UiText.SIZE, UiKit.MUTED)
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_note)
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
	_slot = slot
	_refresh()


func selected() -> String:
	return _slot


func can_upgrade() -> bool:
	return Progress.can_forge() if _slot == FORGE else Progress.can_upgrade(_slot)


const FORGE: String = "forja"


## Mejora lo elegido si alcanza. Devuelve si se pudo.
func upgrade() -> bool:
	var ok: bool = Progress.forge() if _slot == FORGE else Progress.upgrade(_slot)
	if not ok:
		return false
	if _slot == FORGE:
		upgraded.emit("armadura")
		_slot = "armadura"
		_refresh()
		return true
	upgraded.emit(_slot)
	_refresh()
	return true


func _refresh() -> void:
	UiKit.clear(_slots_row)
	var slots: Array[String] = SLOTS.duplicate()
	if Progress.forge_shown():
		slots.append(FORGE)
	elif _slot == FORGE:
		_slot = "armadura"
	for slot: String in slots:
		var it: Dictionary = Progress.equipped_item(slot)
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(286 if slots.size() == 2 else 186, 44)
		for st: String in ["normal", "hover", "pressed", "focus"]:
			b.add_theme_stylebox_override(st, UiKit.card_style(slot == _slot))
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 8)
		row.position = Vector2(8, 4)
		if slot == FORGE:
			var nx: Dictionary = Progress.forge_next()
			row.add_child(UiKit.icon(load(Progress.item_def(str(nx["objeto"]))["icono"]), 2))
			row.add_child(UiText.label(tr("SMITH_FORGE"), UiText.SIZE, UiKit.GOLD if slot == _slot else UiKit.TEXT))
		elif not it.is_empty():
			row.add_child(UiKit.icon(load(Progress.item_def(it["id"])["icono"]), 2))
			row.add_child(UiText.label(InventoryPanel.item_title(it), UiText.SIZE, UiKit.GOLD if slot == _slot else UiKit.TEXT))
		else:
			row.add_child(UiText.label(tr("SLOT_EMPTY"), UiText.SIZE, UiKit.MUTED))
		b.add_child(row)
		b.pressed.connect(select.bind(slot))
		_slots_row.add_child(b)
	UiKit.clear(_compare)
	UiKit.clear(_cost)
	if _slot == FORGE:
		_refresh_forge()
		return
	var it: Dictionary = Progress.equipped_item(_slot)
	var cost: Dictionary = Progress.upgrade_cost(_slot)
	if it.is_empty():
		_button.disabled = true
		_note.text = ""
		return
	_compare.add_child(_card(it, false))
	if cost.is_empty():
		_button.text = tr("SMITH_MAXED")
		_button.disabled = true
		_note.text = tr("SMITH_MAX") % InventoryPanel.item_title(it)
		return
	var arrow := UiText.label("→", UiText.BIG, UiKit.GOLD)
	arrow.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_compare.add_child(arrow)
	var next: Dictionary = it.duplicate()
	next["nivel"] = int(it["nivel"]) + 1
	_compare.add_child(_card(next, true))
	_cost.add_child(UiKit.price(int(cost["oro"]), Progress.banked >= int(cost["oro"])))
	for id: String in cost.get("materiales", {}):
		var def: Dictionary = Progress.prog()["materiales"][id]
		_cost.add_child(UiKit.need(load(def["icono"]), Progress.mat_count(id), int(cost["materiales"][id])))
	_button.text = tr("SMITH_DO")
	_button.disabled = not Progress.can_upgrade(_slot)
	_note.text = "" if Progress.can_upgrade(_slot) else tr("SMITH_NEED_MORE")


## R3.1: la forja del próximo tier de la coraza: la de ahora → la nueva (con las mismas mejoras) y lo que pide.
func _refresh_forge() -> void:
	var it: Dictionary = Progress.equipped_item("armadura")
	var nx: Dictionary = Progress.forge_next()
	_compare.add_child(_card(it, false))
	var arrow := UiText.label("→", UiText.BIG, UiKit.GOLD)
	arrow.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_compare.add_child(arrow)
	_compare.add_child(_card({"id": str(nx["objeto"]), "nivel": int(it.get("nivel", 0))}, true))
	_cost.add_child(UiKit.price(int(nx["oro"]), Progress.banked >= int(nx["oro"])))
	for id: String in nx["materiales"]:
		var def: Dictionary = Progress.prog()["materiales"][id]
		_cost.add_child(UiKit.need(load(def["icono"]), Progress.mat_count(id), int(nx["materiales"][id])))
	_button.text = tr("SMITH_FORGE_DO")
	_button.disabled = not Progress.can_forge()
	_note.text = tr("SMITH_FORGE_NOTE") if Progress.can_forge() else tr("SMITH_NEED_MORE")


## Tarjeta de un objeto: ícono grande, nombre con nivel y su número (en verde la que queda mejorada).
func _card(it: Dictionary, better: bool) -> PanelContainer:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiKit.card_style(better))
	card.custom_minimum_size = Vector2(230, 0)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 4)
	card.add_child(col)
	var ic := UiKit.icon(load(Progress.item_def(it["id"])["icono"]), 3)
	col.add_child(ic)
	var name_l := UiText.label(InventoryPanel.item_title(it), UiText.SIZE, UiKit.GOLD if better else UiKit.TEXT)
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(name_l)
	var stat := UiText.label(InventoryPanel.item_stats_text(it), UiText.SIZE, UiKit.GOOD if better else UiKit.MUTED)
	stat.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(stat)
	return card
