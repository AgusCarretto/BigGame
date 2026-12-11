class_name InventoryPanel
extends CanvasLayer
## Pantalla de personaje (botón "Bolsa" arriba a la derecha, al lado del menú). Pausa el juego mientras está abierta.
## Dos pestañas:
## - Personaje: a la izquierda el personaje grande y animado con lo que lleva puesto; al lado su nombre, nivel,
##   barra de experiencia y atributos; abajo una grilla de casillas con objetos, materiales y pociones. Tocar una
##   casilla muestra su detalle (con "Equipar" si es un objeto).
## - Puntos: los puntos para repartir en vida, fuerza y velocidad, con un botón "+" grande por atributo.

signal equipment_changed
signal points_spent
## Tocar "Usar" en el pergamino de regreso.
signal scroll_requested

const GOLD: Color = UiKit.GOLD
const MUTED: Color = UiKit.MUTED
const STAT_KEYS: Dictionary = {"vida": "STAT_VIDA", "fuerza": "STAT_FUERZA", "velocidad": "STAT_VELOCIDAD"}
const POTION: Texture2D = preload("res://assets/propio/pocion.png")
const SCROLL: Texture2D = preload("res://assets/propio/pergamino.png")
## Lo que se pierde si caés (la bolsa): borde naranja y una esquina marcada.
const RISK: Color = Color(1.0, 0.55, 0.22)
const SLOT: Vector2 = Vector2(48, 48)
const COLUMNS: int = 11

var _open_button: Button
var _dim: ColorRect
var _tabs: Dictionary = {}
var _tab: String = "personaje"
var _hero_page: Control
var _points_page: VBoxContainer
var _preview: CharacterVisual
var _name: Label
var _info: VBoxContainer
var _grid: GridContainer
var _detail: PanelContainer
var _detail_box: VBoxContainer
var _hidden_tops: Array[Control] = []
var _cells: Array = [] # lo que hay en cada casilla: {"tipo": "objeto"|"material"|"pocion", ...}


func _ready() -> void:
	layer = 8
	process_mode = Node.PROCESS_MODE_ALWAYS
	_open_button = Button.new()
	_open_button.name = "BagButton"
	_open_button.text = tr("BAG")
	_open_button.add_theme_font_size_override("font_size", UiText.SIZE)
	_open_button.anchor_left = 1.0
	_open_button.anchor_right = 1.0
	_open_button.offset_left = -136
	_open_button.offset_right = -70
	_open_button.offset_top = 8
	_open_button.offset_bottom = 34
	_open_button.pressed.connect(open)
	_open_button.add_to_group(&"top_buttons")
	add_child(_open_button)
	var parts: Array = UiKit.screen(self)
	_dim = parts[0]
	var panel: Panel = parts[1]
	var head := HBoxContainer.new()
	head.position = Vector2(14, 10)
	head.size = Vector2(UiKit.SCREEN.size.x - 28, 34)
	head.add_theme_constant_override("separation", 8)
	var group := ButtonGroup.new()
	for id: String in ["personaje", "puntos", "diario", "pesca"]:
		var t := UiKit.tab("")
		# Cuatro pestañas y Cerrar: más angostas para que entren.
		t.custom_minimum_size = Vector2(118, t.custom_minimum_size.y)
		t.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		t.button_group = group
		t.pressed.connect(show_tab.bind(id))
		head.add_child(t)
		_tabs[id] = t
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(spacer)
	var close_b := UiKit.button(tr("MENU_CLOSE"), Vector2(96, 32))
	close_b.pressed.connect(close)
	head.add_child(close_b)
	panel.add_child(head)
	_build_hero_page(panel)
	_build_points_page(panel)
	_build_fish_page(panel)
	_build_journal_page(panel)
	_build_detail(panel)
	_dim.visible = false
	update_badge()


func is_open() -> bool:
	return _dim.visible


func open() -> void:
	_dim.visible = true
	_open_button.visible = false
	# Los otros botones de arriba (Mapa, Menú) están en la misma capa: se esconden mientras está abierta.
	_hidden_tops.clear()
	for b: Control in get_tree().get_nodes_in_group(&"top_buttons"):
		if b != _open_button and b.visible:
			b.visible = false
			_hidden_tops.append(b)
	get_tree().paused = true
	_detail.visible = false
	show_tab("puntos" if _tab == "puntos" and Progress.points > 0 else "personaje")


func close() -> void:
	if not _dim.visible:
		return
	_dim.visible = false
	_open_button.visible = true
	for b: Control in _hidden_tops:
		if is_instance_valid(b):
			b.visible = true
	_hidden_tops.clear()
	get_tree().paused = false


func show_tab(tab: String) -> void:
	_tab = tab
	for id: String in _tabs:
		(_tabs[id] as Button).set_pressed_no_signal(id == tab)
	_hero_page.visible = tab == "personaje"
	_points_page.visible = tab == "puntos"
	_fish_page.visible = tab == "pesca"
	_journal_page.visible = tab == "diario"
	_detail.visible = false
	refresh()


func current_tab() -> String:
	return _tab


## Equipa el objeto `index` de la bolsa (lo mismo que tocarlo y apretar "Equipar").
func pick(index: int) -> void:
	if index < 0 or index >= Progress.items.size() or Progress.is_equipped(index):
		return
	Progress.equip(index)
	equipment_changed.emit()
	refresh()


func spend(stat: String) -> void:
	if Progress.spend(stat):
		points_spent.emit()
		refresh()


func update_badge() -> void:
	_open_button.text = tr("BAG") + (" +%d" % Progress.points if Progress.points > 0 else "")
	_open_button.add_theme_color_override("font_color", GOLD if Progress.points > 0 else Color.WHITE)


## Lo que hay en cada casilla de la grilla, en orden (para los tests).
func cells() -> Array:
	return _cells


## Toca la casilla i: muestra su detalle.
func tap(i: int) -> void:
	if i < 0 or i >= _cells.size():
		return
	_show_detail(_cells[i])


func detail_visible() -> bool:
	return _detail.visible


func refresh() -> void:
	(_tabs["personaje"] as Button).text = tr("BAG_TAB_HERO")
	(_tabs["puntos"] as Button).text = tr("BAG_TAB_POINTS") + (" +%d" % Progress.points if Progress.points > 0 else "")
	(_tabs["pesca"] as Button).text = tr("BAG_TAB_FISH")
	(_tabs["diario"] as Button).text = tr("BAG_TAB_JOURNAL")
	if _journal_page.visible:
		_refresh_journal()
	if _fish_page.visible:
		_refresh_fish()
	update_badge()
	if _tab == "personaje":
		_refresh_hero()
	else:
		_refresh_points()


# --- Pestaña personaje ---

func _build_hero_page(panel: Panel) -> void:
	_hero_page = Control.new()
	_hero_page.position = Vector2(14, 52)
	_hero_page.size = Vector2(UiKit.SCREEN.size.x - 28, UiKit.SCREEN.size.y - 62)
	panel.add_child(_hero_page)
	# Izquierda: el personaje en un pedestal.
	var stage := Panel.new()
	stage.position = Vector2(0, 0)
	stage.size = Vector2(150, 156)
	stage.add_theme_stylebox_override("panel", UiKit.card_style())
	stage.clip_contents = true
	_hero_page.add_child(stage)
	_preview = CharacterVisual.new()
	_preview.scale = Vector2(2, 2)
	_preview.position = Vector2(75, 132)
	stage.add_child(_preview)
	_name = UiText.label("", UiText.SIZE, GOLD)
	_name.position = Vector2(0, 134)
	_name.size = Vector2(150, 18)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stage.add_child(_name)
	# Derecha: nivel, experiencia y atributos.
	_info = VBoxContainer.new()
	_info.position = Vector2(166, 0)
	_info.size = Vector2(_hero_page.size.x - 166, 156)
	_info.add_theme_constant_override("separation", 8)
	_hero_page.add_child(_info)
	# Abajo: la grilla de casillas.
	_grid = GridContainer.new()
	_grid.columns = COLUMNS
	_grid.position = Vector2(0, 166)
	_grid.add_theme_constant_override("h_separation", 4)
	_grid.add_theme_constant_override("v_separation", 4)
	_hero_page.add_child(_grid)


func _refresh_hero() -> void:
	_preview.build(Progress.hero_body())
	_preview.apply_look(Progress.hero_look())
	_preview.play("idle", Vector2.DOWN)
	var st: Dictionary = Progress.player_stats()
	var lv: int = int(st.get("nivel_arma", 0))
	var tint: String = str(st.get("tinte_arma", ""))
	_preview.set_glow("weapon", 0.0 if lv == 0 and tint == "" else clampf(0.25 + 0.15 * lv, 0.0, 1.0), Color(tint) if tint != "" else Color(1.0, 0.85, 0.5))
	_name.text = Progress.display_name()
	UiKit.clear(_info)
	_info.add_child(UiText.label(tr("BAG_LEVEL_N") % Progress.level, UiText.SIZE, GOLD))
	var xp_row := HBoxContainer.new()
	xp_row.add_theme_constant_override("separation", 8)
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(220, 10)
	bar.max_value = Progress.xp_to_next()
	bar.value = Progress.xp
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.45, 0.8, 1.0)
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.08, 0.06, 0.1)
	bar.add_theme_stylebox_override("fill", fill)
	bar.add_theme_stylebox_override("background", back)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	xp_row.add_child(bar)
	xp_row.add_child(UiText.label("%d/%d XP" % [Progress.xp, Progress.xp_to_next()], UiText.SIZE, MUTED))
	_info.add_child(xp_row)
	var stats := GridContainer.new()
	stats.columns = 2
	stats.add_theme_constant_override("h_separation", 28)
	stats.add_theme_constant_override("v_separation", 6)
	var max_hp: int = int(CombatData.player()["player"]["max_hp"]) + int(st["vida"])
	for pair: Array in [["BAG_STAT_HP", str(max_hp)], ["BAG_STAT_DMG", "+%d" % int(st["dano"])], ["BAG_STAT_DEF", "+%d" % int(st["defensa"])], ["BAG_STAT_SPEED", "%d%%" % roundi(float(st["velocidad"]) * 100.0)]]:
		var row := HBoxContainer.new()
		row.custom_minimum_size = Vector2(170, 0)
		var k := UiText.label(tr(pair[0]), UiText.SIZE, MUTED)
		k.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(k)
		row.add_child(UiText.label(pair[1], UiText.SIZE, UiKit.TEXT))
		stats.add_child(row)
	_info.add_child(stats)
	if Progress.points > 0:
		var go := UiKit.button(tr("BAG_POINTS") % Progress.points, Vector2(0, 32), GOLD)
		go.pressed.connect(show_tab.bind("puntos"))
		_info.add_child(go)
	_fill_grid()


func _fill_grid() -> void:
	UiKit.clear(_grid)
	_cells.clear()
	for i: int in Progress.items.size():
		_cells.append({"tipo": "objeto", "indice": i})
	for id: String in Progress.prog()["materiales"]:
		if Progress.mat_count(id) > 0:
			_cells.append({"tipo": "material", "id": id})
	# Los materiales juntados en esta bajada van aparte: son de la bolsa.
	for id: String in Progress.prog()["materiales"]:
		if int(Progress.run_mats.get(id, 0)) > 0:
			_cells.append({"tipo": "material", "id": id, "bolsa": true})
	if Progress.potions > 0:
		_cells.append({"tipo": "pocion"})
	if Progress.scrolls > 0:
		_cells.append({"tipo": "pergamino"})
	var total: int = maxi(_cells.size(), COLUMNS * 2)
	for i: int in total:
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = SLOT
		var cell: Dictionary = _cells[i] if i < _cells.size() else {}
		var worn: bool = cell.get("tipo", "") == "objeto" and Progress.is_equipped(int(cell["indice"]))
		var risk: bool = not cell.is_empty() and at_risk(cell)
		for st: String in ["normal", "hover", "pressed", "focus", "disabled"]:
			var sb: StyleBoxFlat = UiKit.card_style(worn)
			if risk:
				sb.border_color = RISK
				sb.set_border_width_all(2)
			b.add_theme_stylebox_override(st, sb)
		if risk:
			b.add_child(_risk_corner())
		if not cell.is_empty():
			var tex: Texture2D = _cell_icon(cell)
			var ic := UiKit.icon(tex, 2)
			ic.position = (SLOT - ic.custom_minimum_size) / 2.0
			ic.size = ic.custom_minimum_size
			b.add_child(ic)
			var n: String = _cell_count(cell)
			if n != "":
				var l := UiText.label(n, UiText.SIZE, Color.WHITE)
				l.position = Vector2(SLOT.x - 4 - UiText.font().get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, UiText.SIZE).x - 2, SLOT.y - 20)
				b.add_child(l)
			b.pressed.connect(tap.bind(i))
		else:
			b.disabled = true
		_grid.add_child(b)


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


## Esquina naranja con un "!" (lo que está en riesgo).
func _risk_corner() -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.size = SLOT
	c.draw.connect(func() -> void:
		c.draw_colored_polygon(PackedVector2Array([Vector2(2, 2), Vector2(15, 2), Vector2(2, 15)]), RISK)
		c.draw_rect(Rect2(5, 3, 2, 5), Color(0.12, 0.06, 0.02))
		c.draw_rect(Rect2(5, 9, 2, 2), Color(0.12, 0.06, 0.02)))
	return c


func _cell_icon(cell: Dictionary) -> Texture2D:
	match cell["tipo"]:
		"pergamino":
			return SCROLL
		"objeto":
			return load(Progress.item_def(Progress.items[int(cell["indice"])]["id"])["icono"])
		"material":
			return load(Progress.prog()["materiales"][cell["id"]]["icono"])
	return POTION


func _cell_count(cell: Dictionary) -> String:
	match cell["tipo"]:
		"objeto":
			var lv: int = int(Progress.items[int(cell["indice"])]["nivel"])
			return "+%d" % lv if lv > 0 else ""
		"material":
			return str(int(Progress.run_mats.get(cell["id"], 0)) if bool(cell.get("bolsa", false)) else Progress.mat_count(cell["id"]))
		"pergamino":
			return str(Progress.scrolls)
	return str(Progress.potions)


# --- Detalle de una casilla ---

func _build_detail(panel: Panel) -> void:
	_detail = PanelContainer.new()
	_detail.add_theme_stylebox_override("panel", UiKit.panel_style())
	_detail.position = Vector2(UiKit.SCREEN.size.x / 2.0 - 170, 54)
	_detail.custom_minimum_size = Vector2(340, 0)
	panel.add_child(_detail)
	_detail_box = VBoxContainer.new()
	_detail_box.add_theme_constant_override("separation", 10)
	_detail.add_child(_detail_box)
	_detail.visible = false


func _show_detail(cell: Dictionary) -> void:
	UiKit.clear(_detail_box)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	top.add_child(UiKit.icon(_cell_icon(cell), 3))
	var text := VBoxContainer.new()
	text.add_theme_constant_override("separation", 4)
	top.add_child(text)
	_detail_box.add_child(top)
	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_END
	actions.add_theme_constant_override("separation", 8)
	match cell["tipo"]:
		"objeto":
			var i: int = int(cell["indice"])
			var it: Dictionary = Progress.items[i]
			text.add_child(UiText.label(item_title(it), UiText.SIZE, GOLD))
			text.add_child(UiText.label(item_stats_text(it), UiText.SIZE, UiKit.TEXT))
			var slot_key: String = {"arma": "BAG_SLOT_WEAPON", "armadura": "BAG_SLOT_ARMOR"}.get(str(Progress.item_def(it["id"])["ranura"]), "BAG_SLOT_ACCESSORY")
			text.add_child(UiText.label(tr(slot_key), UiText.SIZE, MUTED))
			if Progress.is_equipped(i):
				actions.add_child(UiText.label(tr("BAG_WORN"), UiText.SIZE, UiKit.GOOD))
			else:
				var eq := UiKit.button(tr("BAG_EQUIP"), Vector2(120, 36), GOLD)
				eq.name = "EquipButton"
				eq.pressed.connect(func() -> void:
					pick(i)
					_detail.visible = false)
				actions.add_child(eq)
		"material":
			var def: Dictionary = Progress.prog()["materiales"][cell["id"]]
			text.add_child(UiText.label("%s × %s" % [tr(def["nombre"]).capitalize(), _cell_count(cell)], UiText.SIZE, GOLD))
			var d := UiText.label(tr("BAG_MAT_DESC"), UiText.SIZE, UiKit.TEXT)
			d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			d.custom_minimum_size = Vector2(230, 0)
			text.add_child(d)
		"pocion":
			text.add_child(UiText.label("%s × %d" % [tr("ITEM_POTION"), Progress.potions], UiText.SIZE, GOLD))
			text.add_child(UiText.label(tr("POTION_HEALS") % int(CombatData.player()["potion"]["heal"]), UiText.SIZE, UiKit.TEXT))
		"pergamino":
			text.add_child(UiText.label("%s × %d" % [tr("ITEM_SCROLL"), Progress.scrolls], UiText.SIZE, GOLD))
			var d := UiText.label(tr("SCROLL_DESC"), UiText.SIZE, UiKit.TEXT)
			d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			d.custom_minimum_size = Vector2(230, 0)
			text.add_child(d)
			var use := UiKit.button(tr("SCROLL_USE"), Vector2(120, 36), GOLD)
			use.name = "UseScroll"
			use.disabled = Progress.floor_number <= 0
			use.pressed.connect(func() -> void:
				_detail.visible = false
				scroll_requested.emit())
			actions.add_child(use)
	if at_risk(cell):
		var r := UiText.label(tr("BAG_AT_RISK"), UiText.SIZE, RISK)
		r.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		r.custom_minimum_size = Vector2(230, 0)
		text.add_child(r)
	var close_b := UiKit.button(tr("MENU_CLOSE"), Vector2(96, 36))
	close_b.pressed.connect(func() -> void: _detail.visible = false)
	actions.add_child(close_b)
	_detail_box.add_child(actions)
	_detail.reset_size()
	_detail.visible = true


# --- Pestaña puntos ---

## Diario: las misiones activas (como mucho 5), el próximo paso de cada una y su marca en el mapa de la región.
var _journal_page: HBoxContainer
var _journal_list: VBoxContainer
var _journal_map: JournalMap


func _build_journal_page(panel: Panel) -> void:
	_journal_page = HBoxContainer.new()
	_journal_page.name = "Journal"
	_journal_page.position = Vector2(14, 56)
	_journal_page.size = Vector2(UiKit.SCREEN.size.x - 28, UiKit.SCREEN.size.y - 66)
	_journal_page.add_theme_constant_override("separation", 12)
	_journal_page.visible = false
	panel.add_child(_journal_page)
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_journal_page.add_child(scroll)
	_journal_list = VBoxContainer.new()
	_journal_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_journal_list.add_theme_constant_override("separation", 4)
	scroll.add_child(_journal_list)
	_journal_map = JournalMap.new()
	_journal_map.name = "JournalMap"
	_journal_map.custom_minimum_size = Vector2(256, 192)
	_journal_page.add_child(_journal_map)


func _refresh_journal() -> void:
	UiKit.clear(_journal_list)
	# Arriba de todo, el objetivo de la historia (Story): siempre hay un "Ahora:".
	var now := UiText.label(tr("NOW_LABEL") % Story.now_text(), UiText.SIZE, GOLD)
	now.name = "Now"
	now.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	now.custom_minimum_size = Vector2(282, 0)
	_journal_list.add_child(QuestIcon.row(now, true))
	var act: Array = Quests.active()
	# Las misiones secundarias aparecen con el juego abierto (presentación gradual).
	if not Story.side_open() and act.is_empty():
		_journal_map.marks = []
		_journal_map.queue_redraw()
		return
	_journal_list.add_child(UiText.label(tr("JOURNAL_TITLE") % [act.size(), int(Quests.data()["max_activas"])], UiText.SIZE, UiKit.TEXT))
	if act.is_empty():
		_journal_list.add_child(UiText.label(tr("JOURNAL_EMPTY"), UiText.SIZE, MUTED))
	var marks: Array = []
	for i: int in act.size():
		var id: String = act[i]
		var row := VBoxContainer.new()
		row.add_theme_constant_override("separation", 0)
		row.add_child(UiText.label("%d. %s" % [i + 1, tr(Quests.def(id)["titulo"])], UiText.SIZE, UiKit.TEXT))
		var step := UiText.label(Quests.step_text(id), UiText.SIZE, MUTED)
		step.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		step.custom_minimum_size = Vector2(282, 0)
		row.add_child(step)
		# R2.5: el "!" celeste de lo secundario, el mismo que llevan los vecinos.
		var line: HBoxContainer = QuestIcon.row(row, false)
		line.name = "Quest_" + id
		_journal_list.add_child(line)
		var m: Vector2i = Quests.marker(id)
		if m.x >= 0:
			marks.append([m, i + 1])
	var pend: int = Progress.pending_milestones().size()
	if pend > 0:
		_journal_list.add_child(UiText.label(tr("JOURNAL_ERRANDS") % pend, UiText.SIZE, GOLD))
	_journal_map.marks = marks
	_journal_map.queue_redraw()


## Registro de pesca: los 12 peces en grilla; los que faltan, en silueta; con el récord de tamaño de cada uno.
var _fish_page: VBoxContainer
const FISH_SHEET: Texture2D = preload("res://assets/propio/peces.png")


func _build_fish_page(panel: Panel) -> void:
	_fish_page = VBoxContainer.new()
	_fish_page.name = "FishLog"
	_fish_page.position = Vector2(14, 56)
	_fish_page.size = Vector2(UiKit.SCREEN.size.x - 28, UiKit.SCREEN.size.y - 66)
	_fish_page.add_theme_constant_override("separation", 6)
	_fish_page.visible = false
	panel.add_child(_fish_page)


func _refresh_fish() -> void:
	UiKit.clear(_fish_page)
	var list: Array = Progress.fish_cfg()["peces"]
	var got: int = list.filter(func(f: Dictionary) -> bool: return Progress.fish_records.has(f["id"])).size()
	_fish_page.add_child(UiText.label(tr("FISH_LOG_TITLE") % [got, list.size()], UiText.SIZE, GOLD))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 4)
	_fish_page.add_child(grid)
	for i: int in list.size():
		var f: Dictionary = list[i]
		var known: bool = Progress.fish_records.has(f["id"])
		var cell := HBoxContainer.new()
		cell.name = "Fish_" + str(f["id"])
		cell.custom_minimum_size = Vector2(196, 34)
		var icon := TextureRect.new()
		var at := AtlasTexture.new()
		at.atlas = FISH_SHEET
		at.region = Rect2(i * 32, 0, 32, 16)
		icon.texture = at
		icon.custom_minimum_size = Vector2(64, 32)
		icon.stretch_mode = TextureRect.STRETCH_SCALE
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.modulate = Color.WHITE if known else Color(0, 0, 0, 0.8)
		cell.add_child(icon)
		var info := VBoxContainer.new()
		info.add_theme_constant_override("separation", 0)
		info.add_child(UiText.label(Progress.fish_name(str(f["id"])) if known else tr("FISH_UNKNOWN"), UiText.SIZE, UiKit.TEXT if known else MUTED))
		if known:
			info.add_child(UiText.label(tr("FISH_CM") % int(Progress.fish_records[f["id"]]), UiText.SIZE, MUTED))
		cell.add_child(info)
		grid.add_child(cell)


func _build_points_page(panel: Panel) -> void:
	_points_page = VBoxContainer.new()
	_points_page.position = Vector2(14, 56)
	_points_page.size = Vector2(UiKit.SCREEN.size.x - 28, UiKit.SCREEN.size.y - 66)
	_points_page.add_theme_constant_override("separation", 12)
	panel.add_child(_points_page)


func _refresh_points() -> void:
	UiKit.clear(_points_page)
	_points_page.add_child(UiText.label(tr("BAG_POINTS") % Progress.points, UiText.SIZE, GOLD if Progress.points > 0 else MUTED))
	var x: Dictionary = Progress.prog()["experiencia"]
	for stat: String in ["vida", "fuerza", "velocidad"]:
		var n: int = int(Progress.spent[stat])
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", UiKit.card_style())
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		card.add_child(row)
		var text := VBoxContainer.new()
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var bonus: String
		var per: String = {"vida": "%d" % int(x["vida_por_punto"]), "fuerza": "%d%%" % roundi(float(x["fuerza_por_punto"]) * 100.0), "velocidad": ("%.1f%%" % (float(x["velocidad_por_punto"]) * 100.0)).replace(".0%", "%")}[stat]
		if TranslationServer.get_locale().begins_with("es"):
			per = per.replace(".", ",")
		match stat:
			"vida":
				bonus = "+%d" % (n * int(x["vida_por_punto"]))
			"fuerza":
				bonus = "+%d%%" % roundi(n * float(x["fuerza_por_punto"]) * 100.0)
			_:
				bonus = "+%d%%" % roundi(n * float(x["velocidad_por_punto"]) * 100.0)
		text.add_child(UiText.label(tr(STAT_KEYS[stat]) % [n, bonus], UiText.SIZE, UiKit.TEXT))
		text.add_child(UiText.label(tr({"vida": "BAG_PER_POINT_VIDA", "fuerza": "BAG_PER_POINT_FUERZA", "velocidad": "BAG_PER_POINT_VELOCIDAD"}[stat]) % per, UiText.SIZE, MUTED))
		row.add_child(text)
		row.add_child(UiText.label("%d/%d" % [n, int(x["maximo_por_atributo"])], UiText.SIZE, MUTED))
		var plus := UiKit.button("+", Vector2(52, 40), GOLD)
		plus.name = "Plus_" + stat
		plus.disabled = not Progress.can_spend(stat)
		plus.pressed.connect(spend.bind(stat))
		row.add_child(plus)
		_points_page.add_child(card)


## "Espada corta +2"
static func item_title(it: Dictionary) -> String:
	var name: String = TranslationServer.translate(Progress.item_def(it["id"])["nombre"])
	return name + (" +%d" % int(it["nivel"]) if int(it["nivel"]) > 0 else "")


## "Daño +8" / "Defensa +4"
static func item_stats_text(it: Dictionary) -> String:
	var s: Dictionary = Progress.item_stats(it)
	var slot: String = Progress.item_def(it["id"])["ranura"]
	if slot == "arma":
		return fmt("STAT_DAMAGE", int(s["dano"]))
	if slot == "accesorio":
		return TranslationServer.translate(str(Progress.item_def(it["id"]).get("texto", "")))
	return fmt("STAT_DEFENSE", int(s["defensa"]))


## Traduce y pone el número (si falta la traducción, igual se lee).
static func fmt(key: String, n: int) -> String:
	var s: String = TranslationServer.translate(key)
	return s % n if s.contains("%d") else "%s %d" % [s, n]


## El mapa chico de la región para el diario: el plano (agua, bosque, caminos, casas, plaza) a 2 píxeles por celda y
## una marca numerada por misión.
class JournalMap extends Control:
	var marks: Array = []
	static var _tex: ImageTexture

	static func texture() -> ImageTexture:
		if _tex == null:
			var rows: PackedStringArray = FileAccess.get_file_as_string("res://data/rooms/region.txt").strip_edges().split("\n")
			var img := Image.create(rows[0].length(), rows.size(), false, Image.FORMAT_RGBA8)
			for y: int in rows.size():
				for x: int in rows[y].length():
					var ch: String = rows[y][x]
					var c := Color(0.36, 0.56, 0.3)
					if "~nbQm".contains(ch):
						c = Color(0.24, 0.45, 0.6)
					elif ch == "A" or ch == "a":
						c = Color(0.2, 0.38, 0.2)
					elif "-gc".contains(ch):
						c = Color(0.62, 0.5, 0.33)
					elif ch == "=":
						c = Color(0.65, 0.63, 0.58)
					elif "#MW".contains(ch):
						c = Color(0.4, 0.28, 0.2)
					elif "HTRCEGPUZO1234567890IJ".contains(ch):
						c = Color(0.72, 0.32, 0.25)
					img.set_pixel(x, y, c)
			_tex = ImageTexture.create_from_image(img)
		return _tex

	func _draw() -> void:
		var t: ImageTexture = texture()
		var r := Rect2(Vector2.ZERO, Vector2(t.get_size()) * 2.0)
		draw_rect(r.grow(2), Color(0.13, 0.09, 0.08))
		draw_texture_rect(t, r, false)
		for m: Array in marks:
			var p: Vector2 = Vector2(m[0]) * 2.0 + Vector2(1, 1)
			draw_rect(Rect2(p - Vector2(7, 9), Vector2(14, 18)), Color(0.13, 0.09, 0.08))
			draw_rect(Rect2(p - Vector2(6, 8), Vector2(12, 16)), QuestIcon.SIDE)
			draw_string(UiText.font(), p + Vector2(-4, 5), str(m[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, UiText.SIZE, Color(0.13, 0.09, 0.08))
