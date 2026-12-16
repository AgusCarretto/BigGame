class_name JournalPage
extends Control
## Pestaña Diario del menú del jugador (R3.6b; R3.8a sin el plano, que ya tiene su pestaña Mapa):
## - arriba, a lo ancho, el "Ahora:" de la historia en su tarjeta dorada;
## - a la izquierda, las misiones activas (como mucho 5) con su paso;
## - a la derecha, las Notas: lo que se leyó en la mazmorra (R3.8c), ordenado por piso.

## Celda del jugador en la región (-1 si no está en ella). La usa la pestaña Mapa.
var you: Vector2i = Vector2i(-1, -1)
var _list: VBoxContainer
var _now_box: Control
var _notes: Control

const TOP: float = 50.0
const NOTES_W: float = 236.0


func _init(page_size: Vector2) -> void:
	name = "Journal"
	size = page_size
	_now_box = Control.new()
	_now_box.size = Vector2(page_size.x, 44)
	add_child(_now_box)
	var scroll := ScrollContainer.new()
	scroll.follow_focus = true
	scroll.position = Vector2(0, TOP)
	scroll.size = Vector2(page_size.x - NOTES_W - 10, page_size.y - TOP)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	MenuArt.style_scroll(scroll)
	add_child(scroll)
	_list = VBoxContainer.new()
	_list.name = "Quests"
	_list.custom_minimum_size = Vector2(scroll.size.x - 8, 0)
	_list.add_theme_constant_override("separation", 6)
	scroll.add_child(_list)
	_notes = Control.new()
	_notes.name = "Notes"
	_notes.position = Vector2(page_size.x - NOTES_W, TOP)
	_notes.size = Vector2(NOTES_W, page_size.y - TOP)
	add_child(_notes)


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
		var pend: int = Progress.pending_milestones().size()
		if pend > 0:
			_list.add_child(_wrap(tr("JOURNAL_ERRANDS") % pend, UiKit.GOLD, w + 20))
	_fill_notes()


## Las Notas (R3.8c las llena con lo leído en la mazmorra).
func _fill_notes() -> void:
	UiKit.clear(_notes)
	var head := UiText.label(tr("JOURNAL_NOTES"), UiText.SIZE, UiKit.MUTED)
	head.position = Vector2(4, 0)
	_notes.add_child(head)
	var card := Panel.new()
	card.add_theme_stylebox_override("panel", MenuArt.style("hueco"))
	card.position = Vector2(0, 20)
	card.size = Vector2(NOTES_W, _notes.size.y - 20)
	_notes.add_child(card)
	var empty := _wrap(tr("JOURNAL_NOTES_EMPTY"), UiKit.MUTED, NOTES_W - 20)
	empty.position = Vector2(10, 8)
	card.add_child(empty)


func _wrap(t: String, color: Color, w: float) -> Label:
	var l := UiText.label(t, UiText.SIZE, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(w, 0)
	return l


## Las marcas de las misiones en el plano de la región ([celda, número]); las usa la pestaña Mapa en la superficie.
static func quest_marks() -> Array:
	var marks: Array = []
	var act: Array = Quests.active()
	for i: int in act.size():
		var m: Vector2i = Quests.marker(act[i])
		if m.x >= 0:
			marks.append([m, i + 1])
	return marks
