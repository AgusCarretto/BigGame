class_name JournalPage
extends Control
## Pestaña Diario del menú del jugador (R3.6b): arriba, a lo ancho, el "Ahora:" de la historia en su tarjeta dorada;
## debajo, las misiones activas (como mucho 5) con su paso y, a la derecha, el plano de la región con "estás acá" y
## la marca numerada de cada misión.

## Celda del jugador en la región (-1 si no está en ella).
var you: Vector2i = Vector2i(-1, -1)
var _list: VBoxContainer
var _now_box: Control
var _map: RegionMap


func _init(page_size: Vector2) -> void:
	name = "Journal"
	size = page_size
	_now_box = Control.new()
	_now_box.size = Vector2(page_size.x, 44)
	add_child(_now_box)
	var top: float = 50.0
	var scroll := ScrollContainer.new()
	scroll.follow_focus = true
	scroll.position = Vector2(0, top)
	scroll.size = Vector2(page_size.x - 268, page_size.y - top)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	MenuArt.style_scroll(scroll)
	add_child(scroll)
	_list = VBoxContainer.new()
	_list.custom_minimum_size = Vector2(scroll.size.x - 8, 0)
	_list.add_theme_constant_override("separation", 6)
	scroll.add_child(_list)
	_map = RegionMap.new(2)
	_map.name = "JournalMap"
	_map.position = Vector2(page_size.x - _map.custom_minimum_size.x, top)
	add_child(_map)
	var legend := HBoxContainer.new()
	legend.position = Vector2(_map.position.x, top + _map.custom_minimum_size.y + 4)
	legend.add_theme_constant_override("separation", 6)
	add_child(legend)
	var you_icon := Control.new()
	you_icon.custom_minimum_size = Vector2(10, 18)
	you_icon.draw.connect(func() -> void:
		you_icon.draw_rect(Rect2(1, 5, 8, 8), Door.OUT)
		you_icon.draw_rect(Rect2(2, 6, 6, 6), Color(0.55, 1.0, 0.55)))
	legend.add_child(you_icon)
	legend.add_child(UiText.label(tr("MAP_YOU_ARE_HERE"), UiText.SIZE, UiKit.TEXT))


func refresh() -> void:
	UiKit.clear(_list)
	UiKit.clear(_now_box)
	var w: float = _list.custom_minimum_size.x - 26
	# Arriba de todo, el objetivo de la historia (Story): siempre hay un "Ahora:".
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", MenuArt.style("tarjeta_sel", 6))
	card.custom_minimum_size = Vector2(size.x, 44)
	var now := UiText.label(tr("NOW_LABEL") % Story.now_text(), UiText.SIZE, UiKit.GOLD)
	now.name = "Now"
	now.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	now.custom_minimum_size = Vector2(size.x - 40, 0)
	card.add_child(QuestIcon.row(now, true))
	_now_box.add_child(card)
	var act: Array = Quests.active()
	var marks: Array = []
	# Las misiones secundarias aparecen con el juego abierto (presentación gradual).
	if Story.side_open() or not act.is_empty():
		_list.add_child(UiText.label(tr("JOURNAL_TITLE") % [act.size(), int(Quests.data()["max_activas"])], UiText.SIZE, UiKit.MUTED))
		if act.is_empty():
			_list.add_child(_wrap(tr("JOURNAL_EMPTY"), UiKit.MUTED, w + 30))
		for i: int in act.size():
			var id: String = act[i]
			var row := VBoxContainer.new()
			row.add_theme_constant_override("separation", 0)
			row.add_child(_wrap("%d. %s" % [i + 1, tr(Quests.def(id)["titulo"])], UiKit.TEXT, w))
			row.add_child(_wrap(Quests.step_text(id), UiKit.MUTED, w))
			# R2.5: el "!" celeste de lo secundario, el mismo que llevan los vecinos.
			var line: HBoxContainer = QuestIcon.row(row, false)
			line.name = "Quest_" + id
			_list.add_child(line)
			var m: Vector2i = Quests.marker(id)
			if m.x >= 0:
				marks.append([m, i + 1])
		var pend: int = Progress.pending_milestones().size()
		if pend > 0:
			_list.add_child(_wrap(tr("JOURNAL_ERRANDS") % pend, UiKit.GOLD, w + 20))
	_map.marks = marks
	_map.you = you
	_map.queue_redraw()


func _wrap(t: String, color: Color, w: float) -> Label:
	var l := UiText.label(t, UiText.SIZE, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(w, 0)
	return l


## Las marcas del mapa (para la pestaña Mapa en la superficie).
func marks() -> Array:
	return _map.marks
