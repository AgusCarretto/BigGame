class_name ElderPanel
extends CanvasLayer
## Los encargos de Don Elías: una tarjeta por encargo con lo que pide dicho claro ("Traeme 5 huesos", "Llegá al
## piso 4"), una barra con cuánto llevás ("3/5"), la recompensa en oro y un botón para entregarlo (los de traer se
## llevan los materiales) o cobrarlo, que solo se prende cuando está cumplido. Los cumplidos van primero.
## Pausa el juego mientras está abierta.

signal claimed(id: String, gold: int)
signal closed

var _dim: ColorRect
var _list: VBoxContainer
var _ids: Array[String] = []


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
	var title := UiText.label(tr("ELDER_TITLE"), UiText.SIZE, UiKit.GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var close_b := UiKit.button(tr("MENU_CLOSE"), Vector2(96, 32))
	close_b.pressed.connect(close)
	head.add_child(close_b)
	col.add_child(head)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 6)
	scroll.add_child(_list)
	_dim.visible = false


func is_open() -> bool:
	return _dim.visible


func open() -> void:
	_dim.visible = true
	get_tree().paused = true
	_refresh()


func close() -> void:
	if not _dim.visible:
		return
	_dim.visible = false
	get_tree().paused = false
	closed.emit()


## Ids de los encargos a la vista, en orden.
func shown() -> Array[String]:
	return _ids


## Entrega o cobra un encargo cumplido. Devuelve el oro (0 si no estaba cumplido).
func claim(id: String) -> int:
	var got: int = Progress.claim_milestone(id)
	if got > 0:
		claimed.emit(id, got)
	_refresh()
	return got


func _refresh() -> void:
	UiKit.clear(_list)
	_ids.clear()
	var open_ms: Array = Progress.open_milestones()
	if open_ms.is_empty():
		_list.add_child(UiText.label(tr("ELDER_ALL_DONE"), UiText.SIZE, UiKit.MUTED))
		return
	for m: Dictionary in open_ms:
		_ids.append(m["id"])
		var done: bool = Progress.milestone_done(m)
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", UiKit.card_style(done))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		card.add_child(row)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 4)
		info.add_child(UiText.label(Progress.milestone_text(m), UiText.SIZE, UiKit.GOLD if done else UiKit.TEXT))
		var p: Vector2i = Progress.milestone_progress(m)
		var bar_row := HBoxContainer.new()
		bar_row.add_theme_constant_override("separation", 8)
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(200, 10)
		bar.max_value = maxi(1, p.y)
		bar.value = p.x
		var fill := StyleBoxFlat.new()
		fill.bg_color = UiKit.GOOD if done else Color(0.45, 0.8, 1.0)
		var back := StyleBoxFlat.new()
		back.bg_color = Color(0.08, 0.06, 0.1)
		bar.add_theme_stylebox_override("fill", fill)
		bar.add_theme_stylebox_override("background", back)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar_row.add_child(bar)
		bar_row.add_child(UiText.label("%d/%d" % [p.x, p.y], UiText.SIZE, UiKit.MUTED))
		info.add_child(bar_row)
		row.add_child(info)
		row.add_child(UiKit.price(int(m["premio"])))
		var b := UiKit.button(tr("ELDER_GIVE") if m.has("traer") else tr("ELDER_CLAIM_ONE"), Vector2(118, 36), UiKit.GOLD)
		b.disabled = not done
		var id: String = m["id"]
		b.pressed.connect(func() -> void: claim(id))
		row.add_child(b)
		_list.add_child(card)
