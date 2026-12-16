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


## R3.8c: las Notas. Una fila por piso con lecturas ("Piso N") y un casillero por lectura: lo leído, con su dibujo
## (placa, papel o rayado), se toca para releerlo; lo que falta, un "?".
func _fill_notes() -> void:
	UiKit.clear(_notes)
	var head := UiText.label(tr("JOURNAL_NOTES"), UiText.SIZE, UiKit.MUTED)
	head.position = Vector2(4, 0)
	_notes.add_child(head)
	var count := UiText.label(tr("JOURNAL_NOTES_COUNT") % [Lore.read_count(), Lore.all().size()], UiText.SIZE, UiKit.MUTED)
	count.name = "NotesCount"
	count.position = Vector2(NOTES_W - 80, 0)
	count.size = Vector2(76, 18)
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_notes.add_child(count)
	var card := Panel.new()
	card.add_theme_stylebox_override("panel", MenuArt.style("hueco"))
	card.position = Vector2(0, 20)
	card.size = Vector2(NOTES_W, _notes.size.y - 20)
	_notes.add_child(card)
	if Lore.read_count() == 0:
		var empty := _wrap(tr("JOURNAL_NOTES_EMPTY"), UiKit.MUTED, NOTES_W - 20)
		empty.position = Vector2(10, 8)
		card.add_child(empty)
		return
	var y: float = 8.0
	for n: int in Lore.floors():
		var label := UiText.label(tr("FLOOR_N") % n, UiText.SIZE, UiKit.TEXT)
		label.position = Vector2(10, y + 6)
		card.add_child(label)
		var x: float = 84.0
		for e: Dictionary in Lore.of_floor(n):
			var slot := Panel.new()
			slot.name = "Note_" + str(e["id"])
			slot.position = Vector2(x, y)
			slot.size = Vector2(SLOT, SLOT)
			slot.add_theme_stylebox_override("panel", MenuArt.style("tarjeta"))
			card.add_child(slot)
			if Lore.is_read(str(e["id"])):
				var ic := NoteIcon.new()
				ic.kind = str(e.get("tipo", "nota"))
				ic.size = slot.size
				ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
				slot.add_child(ic)
				var tap := Button.new()
				tap.name = "Read"
				tap.flat = true
				tap.focus_mode = Control.FOCUS_ALL
				tap.size = slot.size
				for sname: String in ["normal", "hover", "pressed", "disabled"]:
					tap.add_theme_stylebox_override(sname, StyleBoxEmpty.new())
				tap.add_theme_stylebox_override("focus", MenuArt.style("tarjeta_sel"))
				tap.pressed.connect(_show_note.bind(e))
				slot.add_child(tap)
			else:
				slot.add_child(MenuArt.unknown_mark(slot.size))
			x += SLOT + 6.0
		y += SLOT + 6.0


## Relee una nota: título, quién habla y el texto, sobre las Notas, con "Cerrar".
func _show_note(e: Dictionary) -> void:
	var old: Node = find_child("NoteView", false, false)
	if old:
		old.queue_free()
	var view := Panel.new()
	view.name = "NoteView"
	view.add_theme_stylebox_override("panel", MenuArt.style("tarjeta_sel", 8))
	view.position = Vector2(0, TOP)
	view.size = Vector2(size.x, size.y - TOP)
	add_child(view)
	var title := UiText.label(tr(str(e["titulo"])), UiText.SIZE, UiKit.GOLD)
	title.name = "Title"
	title.position = Vector2(14, 10)
	view.add_child(title)
	var kind := UiText.label(tr(Lore.kind_key(e)), UiText.SIZE, UiKit.MUTED)
	kind.position = Vector2(view.size.x - 170, 10)
	kind.size = Vector2(156, 18)
	kind.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	view.add_child(kind)
	var text := _wrap(tr(str(e["texto"])), UiKit.TEXT, view.size.x - 28)
	text.name = "Text"
	text.position = Vector2(14, 34)
	view.add_child(text)
	var close: Button = UiKit.button(tr("MENU_CLOSE"), Vector2(106, 30))
	close.name = "Close"
	close.position = Vector2(view.size.x - 120, view.size.y - 40)
	close.size = Vector2(106, 30)
	close.pressed.connect(view.queue_free)
	view.add_child(close)
	close.grab_focus.call_deferred()


const SLOT: float = 30.0


## El dibujito de una lectura leída: una placa tallada, un papel clavado o un rayado.
class NoteIcon extends Control:
	var kind: String = "nota"

	func _draw() -> void:
		var c: Vector2 = size / 2.0
		match kind:
			"inscripcion":
				var r := Rect2(c - Vector2(9, 6), Vector2(18, 12))
				draw_rect(r.grow(1), LoreSpot.OUT)
				draw_rect(r, LoreSpot.STONE)
				for row: int in 3:
					draw_rect(Rect2(r.position + Vector2(3, 3 + row * 3), Vector2(12 - row * 3, 1)), LoreSpot.CARVE)
			"rayado":
				for k: int in 3:
					draw_line(c + Vector2(-8 + k * 6, -5), c + Vector2(-8 + k * 6, 5), LoreSpot.CHALK.lightened(0.3), 1.0)
				draw_line(c + Vector2(-8, 5), c + Vector2(10, 5), LoreSpot.CHALK.lightened(0.3), 1.0)
			_:
				var r := Rect2(c - Vector2(6, 8), Vector2(12, 16))
				draw_rect(r.grow(1), LoreSpot.OUT)
				draw_rect(r, LoreSpot.PAPER)
				for row: int in 3:
					draw_rect(Rect2(r.position + Vector2(2, 5 + row * 3), Vector2(8, 1)), LoreSpot.INK)
				draw_rect(Rect2(r.position + Vector2(5, 1), Vector2(2, 2)), LoreSpot.PIN)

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
