class_name StoragePanel
extends CanvasLayer
## El cofre de guardado (docs/decisiones-m4.md): a la izquierda lo que llevás encima y a la derecha lo que hay en el
## cofre. Tocar una casilla la pasa al otro lado (los materiales, la pila entera; las pociones y los pergaminos, de a
## uno). El oro se guarda o se saca de a 50 o todo. Lo del cofre nunca se pierde. Pausa el juego.

signal changed
signal closed

const SLOT: Vector2 = Vector2(48, 48)
const COLUMNS: int = 5
const ROWS: int = 3
const POTION: Texture2D = preload("res://assets/propio/pocion.png")
const SCROLL: Texture2D = preload("res://assets/propio/pergamino.png")
const STEP: int = 50

var _dim: ColorRect
var _cols: Array[VBoxContainer] = []
var _gold_labels: Array[Label] = []
var _grids: Array[GridContainer] = []
var _cells: Array = [[], []] # [encima, cofre]: {"tipo": "objeto"|"material"|"pociones"|"pergaminos", ...}


func _ready() -> void:
	layer = 9
	process_mode = Node.PROCESS_MODE_ALWAYS
	var parts: Array = UiKit.screen(self)
	_dim = parts[0]
	var panel: Panel = parts[1]
	var head := HBoxContainer.new()
	head.position = Vector2(14, 10)
	head.size = Vector2(UiKit.SCREEN.size.x - 28, 32)
	var title := UiText.label(tr("STORAGE_TITLE"), UiText.SIZE, UiKit.GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var close_b := UiKit.button(tr("MENU_CLOSE"), Vector2(96, 32))
	close_b.pressed.connect(close)
	head.add_child(close_b)
	panel.add_child(head)
	for side: int in 2:
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", UiKit.card_style(side == 1))
		card.position = Vector2(14 + side * 296, 48)
		card.custom_minimum_size = Vector2(284, 248)
		panel.add_child(card)
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 6)
		card.add_child(col)
		var top := HBoxContainer.new()
		top.add_theme_constant_override("separation", 6)
		var name_l := UiText.label(tr("STORAGE_CARRIED") if side == 0 else tr("STORAGE_CHEST"), UiText.SIZE, UiKit.TEXT if side == 0 else UiKit.GOLD)
		name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top.add_child(name_l)
		top.add_child(UiKit.coin())
		var g := UiText.label("", UiText.SIZE, UiKit.GOLD)
		top.add_child(g)
		_gold_labels.append(g)
		col.add_child(top)
		var buttons := HBoxContainer.new()
		buttons.add_theme_constant_override("separation", 8)
		var one := UiKit.button((tr("STORAGE_PUT") if side == 0 else tr("STORAGE_TAKE")) % STEP, Vector2(128, 32), UiKit.GOLD)
		var all := UiKit.button(tr("STORAGE_PUT_ALL") if side == 0 else tr("STORAGE_TAKE_ALL"), Vector2(128, 32), UiKit.GOLD)
		one.name = "GoldStep%d" % side
		all.name = "GoldAll%d" % side
		if side == 0:
			one.pressed.connect(func() -> void: deposit_gold(STEP))
			all.pressed.connect(func() -> void: deposit_gold(Progress.banked))
		else:
			one.pressed.connect(func() -> void: withdraw_gold(STEP))
			all.pressed.connect(func() -> void: withdraw_gold(Storage.gold()))
		buttons.add_child(one)
		buttons.add_child(all)
		col.add_child(buttons)
		var grid := GridContainer.new()
		grid.columns = COLUMNS
		grid.add_theme_constant_override("h_separation", 6)
		grid.add_theme_constant_override("v_separation", 6)
		col.add_child(grid)
		_grids.append(grid)
		_cols.append(col)
	var hint := UiText.label(tr("STORAGE_HINT"), UiText.SIZE, UiKit.MUTED)
	hint.position = Vector2(14, 302)
	hint.size = Vector2(UiKit.SCREEN.size.x - 28, 20)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(hint)
	_dim.visible = false


func is_open() -> bool:
	return _dim.visible


func open() -> void:
	_dim.visible = true
	get_tree().paused = true
	refresh()


func close() -> void:
	if not _dim.visible:
		return
	_dim.visible = false
	get_tree().paused = false
	closed.emit()


func deposit_gold(n: int) -> void:
	if Storage.deposit_gold(n) > 0:
		_moved()


func withdraw_gold(n: int) -> void:
	if Storage.withdraw_gold(n) > 0:
		_moved()


## Lo que hay en cada casilla: lado 0 = encima, 1 = cofre (para los tests).
func cells(side: int) -> Array:
	return _cells[side]


## Toca la casilla i de un lado: la pasa al otro.
func tap(side: int, i: int) -> void:
	if i < 0 or i >= (_cells[side] as Array).size():
		return
	var c: Dictionary = _cells[side][i]
	var moved: bool = false
	match str(c["tipo"]):
		"objeto":
			moved = Storage.deposit_item(int(c["indice"])) if side == 0 else Storage.withdraw_item(int(c["indice"]))
		"material":
			var id: String = c["id"]
			moved = (Storage.deposit_mat(id, Progress.mat_count(id)) if side == 0 else Storage.withdraw_mat(id, Storage.mat(id))) > 0
		_:
			var kind: String = c["tipo"]
			moved = (Storage.deposit(kind, 1) if side == 0 else Storage.withdraw(kind, 1)) > 0
	if moved:
		_moved()


func _moved() -> void:
	changed.emit()
	refresh()


func refresh() -> void:
	_gold_labels[0].text = str(Progress.banked)
	_gold_labels[1].text = str(Storage.gold())
	_cells = [_carried_cells(), _stored_cells()]
	for side: int in 2:
		var grid: GridContainer = _grids[side]
		UiKit.clear(grid)
		var list: Array = _cells[side]
		for i: int in maxi(list.size(), COLUMNS * ROWS):
			var b := Button.new()
			b.focus_mode = Control.FOCUS_NONE
			b.custom_minimum_size = SLOT
			for st: String in ["normal", "hover", "pressed", "focus", "disabled"]:
				b.add_theme_stylebox_override(st, UiKit.card_style())
			if i < list.size():
				var c: Dictionary = list[i]
				var ic := UiKit.icon(_icon(c, side), 2)
				ic.position = (SLOT - ic.custom_minimum_size) / 2.0
				ic.size = ic.custom_minimum_size
				b.add_child(ic)
				var n: String = _count(c, side)
				if n != "":
					var l := UiText.label(n, UiText.SIZE, Color.WHITE)
					l.position = Vector2(SLOT.x - 6 - UiText.font().get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, UiText.SIZE).x, SLOT.y - 20)
					b.add_child(l)
				b.pressed.connect(tap.bind(side, i))
			else:
				b.disabled = true
			grid.add_child(b)


func _carried_cells() -> Array:
	var out: Array = []
	for i: int in Progress.items.size():
		if not Progress.is_equipped(i):
			out.append({"tipo": "objeto", "indice": i})
	for id: String in Progress.prog()["materiales"]:
		if Progress.mat_count(id) > 0:
			out.append({"tipo": "material", "id": id})
	if Progress.potions > 0:
		out.append({"tipo": "pociones"})
	if Progress.scrolls > 0:
		out.append({"tipo": "pergaminos"})
	return out


func _stored_cells() -> Array:
	var out: Array = []
	for i: int in Storage.items().size():
		out.append({"tipo": "objeto", "indice": i})
	for id: String in Progress.prog()["materiales"]:
		if Storage.mat(id) > 0:
			out.append({"tipo": "material", "id": id})
	if Storage.count("pociones") > 0:
		out.append({"tipo": "pociones"})
	if Storage.count("pergaminos") > 0:
		out.append({"tipo": "pergaminos"})
	return out


func _icon(c: Dictionary, side: int) -> Texture2D:
	match str(c["tipo"]):
		"objeto":
			var it: Dictionary = Progress.items[int(c["indice"])] if side == 0 else Storage.items()[int(c["indice"])]
			return load(Progress.item_def(it["id"])["icono"])
		"material":
			return load(Progress.prog()["materiales"][c["id"]]["icono"])
		"pergaminos":
			return SCROLL
	return POTION


func _count(c: Dictionary, side: int) -> String:
	match str(c["tipo"]):
		"objeto":
			var it: Dictionary = Progress.items[int(c["indice"])] if side == 0 else Storage.items()[int(c["indice"])]
			return "+%d" % int(it["nivel"]) if int(it["nivel"]) > 0 else ""
		"material":
			return str(Progress.mat_count(c["id"]) if side == 0 else Storage.mat(c["id"]))
	return str(Storage.carried(c["tipo"]) if side == 0 else Storage.count(c["tipo"]))
