class_name InventoryPanel
extends CanvasLayer
## Menú del jugador (R3.6b), pensado para el celular en horizontal: un marco de cuero con ribete dorado, un riel de
## seis pestañas grandes a la izquierda (ícono y nombre) y la página a la derecha. Pausa el juego mientras está
## abierto. Se abre desde el botón "Menú" (GameMenu, con "+N" si hay puntos), desde "Mapa" en la mazmorra, con Esc o
## con Start.
## - Equipo (EquipPage): el personaje, lo puesto con su tier, las herramientas y los puntos.
## - Bolsa (BagPage): la grilla y el detalle de lo elegido.
## - Diario (JournalPage): el "Ahora:", las misiones y el plano con "estás acá".
## - Mapa (MapPage): el piso de la mazmorra o, en la superficie, la región.
## - Colección (CollectionPage): peces y récords; trofeos con la Corona del Rey.
## - Opciones: las de siempre (OptionsPanel), Volver al título y la versión (5 toques: menú de desarrollo).
## Táctil, mando (LB/RB cambian de pestaña, la cruz mueve el foco, A elige, B cierra) y teclado (Q/E o RePág/AvPág,
## flechas, Enter, Esc). Abre y cierra con un desliz corto y su sonido (`data/menu.json`).
## Mantiene el nombre de la pantalla vieja (InventoryPanel, `main.inventory`): "personaje" y "puntos" llevan a Equipo
## y "pesca" a Colección.

signal equipment_changed
signal points_spent
## Tocar "Usar" en el pergamino de regreso.
signal scroll_requested
signal potion_requested
signal title_requested
signal version_tapped

const GOLD: Color = UiKit.GOLD
const MUTED: Color = UiKit.MUTED
const ALIASES: Dictionary = {"personaje": "equipo", "puntos": "equipo", "pesca": "coleccion"}
const TAB_KEYS: Dictionary = {"equipo": "MENU_TAB_GEAR", "bolsa": "MENU_TAB_BAG", "diario": "MENU_TAB_JOURNAL", "mapa": "MENU_TAB_MAP", "coleccion": "MENU_TAB_COLLECTION", "opciones": "MENU_TAB_OPTIONS"}
const FRAME_SIZE: Vector2 = Vector2(624, 348)
const RAIL_X: float = 12.0
const RAIL_W: float = 132.0
const TAB_H: float = 46.0
const TAB_GAP: float = 4.0
## La página, dentro del marco.
const PAGE: Rect2 = Rect2(154, 56, 458, 280)

var options: OptionsPanel
var equip: EquipPage
var bag: BagPage
var journal: JournalPage
var map_page: MapPage
var collection: CollectionPage
var _root: Control
var _dim: ColorRect
var _frame: Panel
var _tabs: Dictionary = {}
var _badges: Dictionary = {}
var _pages: Dictionary = {}
var _title: Label
var _title_icon: TextureRect
var _gold: Label
var _tab: String = "equipo"
var _open: bool = false
var _tween: Tween
var _page_tween: Tween
var _hidden_tops: Array[Control] = []
var _pad: bool = false
## Si el juego ya estaba en pausa al abrir (otra pantalla encima): al cerrar se deja como estaba.
var _was_paused: bool = false
## Por qué no se puede tomar una poción ahora ("" si se puede). Lo pone Main.
var potion_block: Callable = func() -> String: return ""
## Acciones del juego que se sueltan al cerrar: el botón que cerró el menú no tiene que esquivar ni atacar.
const GAME_ACTIONS: Array[StringName] = [&"attack", &"dodge", &"item", &"bomb", &"action"]


func _ready() -> void:
	layer = 8
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.name = "Root"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_dim = ColorRect.new()
	_dim.name = "Dim"
	_dim.color = Color(0.03, 0.02, 0.05, 0.66)
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(_dim)
	_frame = Panel.new()
	_frame.name = "Frame"
	_frame.size = FRAME_SIZE
	_frame.add_theme_stylebox_override("panel", MenuArt.style("marco"))
	_root.add_child(_frame)
	_build_rail()
	_build_header()
	_build_pages()
	_root.visible = false
	update_badge()


# --- Armado ---

func _build_rail() -> void:
	var group := ButtonGroup.new()
	var ids: Array = MenuArt.data()["pestanas"]
	for i: int in ids.size():
		var id: String = ids[i]
		var b := Button.new()
		b.name = "Tab_" + id
		b.toggle_mode = true
		b.button_group = group
		b.focus_mode = Control.FOCUS_ALL
		b.position = Vector2(RAIL_X, 12 + i * (TAB_H + TAB_GAP))
		b.size = Vector2(RAIL_W, TAB_H)
		var up: StyleBoxTexture = MenuArt.style("pestana")
		var on: StyleBoxTexture = MenuArt.style("pestana_sel")
		for st: String in ["normal", "hover", "disabled"]:
			b.add_theme_stylebox_override(st, up)
		for st: String in ["pressed", "hover_pressed"]:
			b.add_theme_stylebox_override(st, on)
		b.add_theme_stylebox_override("focus", MenuArt.focus_style())
		var ic := UiKit.icon(MenuArt.icon_texture(id), 2)
		ic.name = "Icon"
		ic.position = Vector2(8, 7)
		ic.size = Vector2(32, 32)
		b.add_child(ic)
		var l := UiText.label(tr(TAB_KEYS[id]), UiText.SIZE, UiKit.TEXT)
		l.name = "Label"
		l.position = Vector2(46, 13)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(l)
		var badge := UiText.label("", UiText.SIZE, GOLD)
		badge.name = "Badge"
		badge.position = Vector2(RAIL_W - 34, 2)
		badge.size = Vector2(30, 18)
		badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(badge)
		_badges[id] = badge
		b.pressed.connect(func() -> void: show_tab(id, true))
		_frame.add_child(b)
		_tabs[id] = b
	# Abajo del riel, el oro guardado.
	var gold_row := HBoxContainer.new()
	gold_row.position = Vector2(RAIL_X + 6, FRAME_SIZE.y - 34)
	gold_row.add_theme_constant_override("separation", 6)
	gold_row.add_child(UiKit.coin(2))
	_gold = UiText.label("", UiText.SIZE, GOLD)
	gold_row.add_child(_gold)
	_frame.add_child(gold_row)


func _build_header() -> void:
	_title_icon = UiKit.icon(MenuArt.icon_texture("equipo"), 2)
	_title_icon.position = Vector2(PAGE.position.x, 12)
	_title_icon.size = Vector2(32, 32)
	_frame.add_child(_title_icon)
	_title = UiText.label("", UiText.SIZE, GOLD)
	_title.position = Vector2(PAGE.position.x + 40, 19)
	_frame.add_child(_title)
	var div := MenuArt.Divider.new(PAGE.size.x - 50)
	div.position = Vector2(PAGE.position.x, 46)
	_frame.add_child(div)
	var close_b: Button = MenuArt.icon_button("cerrar", Vector2(40, 36))
	close_b.name = "Close"
	close_b.position = Vector2(FRAME_SIZE.x - 12 - 40, 10)
	close_b.pressed.connect(close)
	_frame.add_child(close_b)


func _build_pages() -> void:
	var holder := Control.new()
	holder.name = "Pages"
	holder.position = PAGE.position
	holder.size = PAGE.size
	_frame.add_child(holder)
	equip = EquipPage.new(PAGE.size)
	equip.name = "Equip"
	equip.item_tapped.connect(func(index: int) -> void:
		show_tab("bolsa", true)
		var at: int = bag.cells.find({"tipo": "objeto", "indice": index})
		bag.tap(at))
	equip.spend_requested.connect(spend)
	bag = BagPage.new(PAGE.size)
	bag.name = "Bag"
	bag.equip_requested.connect(pick)
	bag.scroll_requested.connect(func() -> void: scroll_requested.emit())
	bag.potion_requested.connect(func() -> void: potion_requested.emit())
	bag.potion_block = func() -> String: return potion_block.call()
	journal = JournalPage.new(PAGE.size)
	map_page = MapPage.new(PAGE.size)
	map_page.name = "Map"
	collection = CollectionPage.new(PAGE.size)
	collection.name = "Collection"
	var opts := _build_options_page()
	_pages = {"equipo": equip, "bolsa": bag, "diario": journal, "mapa": map_page, "coleccion": collection, "opciones": opts}
	for id: String in _pages:
		var p: Control = _pages[id]
		p.visible = false
		holder.add_child(p)


func _build_options_page() -> Control:
	var page := Control.new()
	page.name = "OptionsPage"
	page.size = PAGE.size
	options = OptionsPanel.new()
	options.embedded = true
	page.add_child(options)
	var right := VBoxContainer.new()
	right.position = Vector2(PAGE.size.x - 150, 0)
	right.size = Vector2(150, PAGE.size.y)
	right.add_theme_constant_override("separation", 6)
	page.add_child(right)
	var title := MenuArt.button(tr("GAME_MENU_TITLE"), Vector2(150, 36))
	title.name = "Title"
	title.pressed.connect(func() -> void:
		close()
		title_requested.emit())
	right.add_child(title)
	var note := UiText.label(tr("MENU_TITLE_SAVES"), UiText.SIZE, MUTED)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size = Vector2(150, 0)
	right.add_child(note)
	var version := Button.new()
	version.name = "Version"
	version.flat = true
	version.focus_mode = Control.FOCUS_NONE
	version.text = tr("GAME_MENU_VERSION") % str(ProjectSettings.get_setting("application/config/version", ""))
	UiText.style(version, UiText.SIZE, Color(0.62, 0.58, 0.52), 0)
	version.position = Vector2(PAGE.size.x - 150, PAGE.size.y - 26)
	version.size = Vector2(150, 24)
	version.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	version.pressed.connect(func() -> void: version_tapped.emit())
	page.add_child(version)
	return page


# --- Abrir, cerrar y pestañas ---

func is_open() -> bool:
	return _open


func open() -> void:
	open_tab("equipo")


## Abre el menú en una pestaña (si ya estaba abierto, solo cambia de pestaña).
func open_tab(tab: String) -> void:
	if not _open and _dialog_open():
		# El cartel abierto va encima y manda. Si el aviso de puntos salía justo mientras el dedo estaba en Menú, el menú
		# quedaba abierto debajo del cartel, y al cerrarlo el cartel despausaba el juego con el menú abierto.
		return
	if not _open:
		_open = true
		_root.visible = true
		_hidden_tops.clear()
		for b: Control in get_tree().get_nodes_in_group(&"top_buttons"):
			if b.visible:
				b.visible = false
				_hidden_tops.append(b)
		get_tree().call_group(&"toast", "clear")
		_was_paused = get_tree().paused
		get_tree().paused = true
		_layout()
		_animate_open()
		_sfx("menu_open")
	show_tab(tab, false)
	if _pad:
		_focus_tab()


## Hay un cuadro de diálogo abierto (DialogBox, capa 12).
func _dialog_open() -> bool:
	for d: Node in get_tree().get_nodes_in_group(&"dialog_box"):
		if bool(d.call("is_open")):
			return true
	return false


func close() -> void:
	if not _open:
		return
	_open = false
	equip.points_view = false
	equip.pending = ""
	for b: Control in _hidden_tops:
		if is_instance_valid(b):
			b.visible = true
	_hidden_tops.clear()
	get_tree().paused = _was_paused
	get_viewport().gui_release_focus()
	for a: StringName in GAME_ACTIONS:
		if InputMap.has_action(a):
			Input.action_release(a)
	get_tree().call_group(&"touch_controls", "release_stick")
	_animate_close()
	_sfx("menu_close")


## Muestra una pestaña ("personaje" y "puntos" van a Equipo; "pesca" a Colección).
func show_tab(tab: String, animate: bool = false) -> void:
	var id: String = ALIASES.get(tab, tab)
	if not _pages.has(id):
		return
	match tab:
		"puntos":
			equip.points_view = true
			equip.pending = ""
		"personaje", "equipo":
			equip.points_view = false
		"pesca":
			collection.sub = "peces"
	var before: String = _tab
	_tab = id
	for t: String in _tabs:
		var b: Button = _tabs[t]
		b.set_pressed_no_signal(t == id)
		(b.get_node("Label") as Label).add_theme_color_override("font_color", GOLD if t == id else UiKit.TEXT)
	for t: String in _pages:
		(_pages[t] as Control).visible = t == id
	_title.text = tr(TAB_KEYS[id])
	_title_icon.texture = MenuArt.icon_texture(id)
	refresh()
	if animate and before != id:
		var ids: Array = MenuArt.data()["pestanas"]
		_animate_page(1 if ids.find(id) > ids.find(before) else -1)
		_bump_tab(id)
		_sfx("menu_tab")


func current_tab() -> String:
	return _tab


## La hoja de la Colección: "peces" o "trofeos".
func show_sub(id: String) -> void:
	collection.show_sub(id)


func refresh() -> void:
	update_badge()
	_gold.text = str(Progress.banked)
	var you: Vector2i = _region_cell()
	match _tab:
		"equipo":
			equip.refresh()
		"bolsa":
			bag.refresh()
		"diario":
			journal.you = you
			journal.refresh()
		"mapa":
			journal.you = you
			map_page.region_you = you
			map_page.refresh(JournalPage.quest_marks())
		"coleccion":
			collection.refresh()
		"opciones":
			options.open()


## La celda de la región donde está el jugador (-1 si no está en la región).
func _region_cell() -> Vector2i:
	var main: Node = get_parent()
	var room: Variant = main.get("room") if main else null
	var pl: Variant = main.get("player") if main else null
	if room is Village and pl is Node2D and is_instance_valid(pl):
		return (room as Village).cell_of((pl as Node2D).global_position)
	return Vector2i(-1, -1)


# --- Lo que se hace desde las páginas ---

## Equipa el objeto `index` de la bolsa (lo mismo que tocarlo y apretar "Equipar").
func pick(index: int) -> void:
	if index < 0 or index >= Progress.items.size() or Progress.is_equipped(index):
		return
	Progress.equip(index)
	equipment_changed.emit()
	_sfx("click")
	refresh()


func spend(stat: String) -> void:
	if Progress.spend(stat):
		points_spent.emit()
		refresh()


## Avisa en el riel (Equipo) y en el botón del menú que hay puntos para repartir.
func update_badge() -> void:
	if _badges.has("equipo"):
		(_badges["equipo"] as Label).text = "+%d" % Progress.points if Progress.points > 0 else ""
	get_tree().call_group(&"menu_badge", &"set_badge", Progress.points)


## Lo que hay en cada casilla de la Bolsa, en orden (para los tests).
func cells() -> Array:
	if bag.cells.is_empty():
		bag.refresh()
	return bag.cells


## Toca la casilla i de la Bolsa (si hace falta, pasa a esa pestaña).
func tap(i: int) -> void:
	if _tab != "bolsa":
		show_tab("bolsa")
	bag.tap(i)


func detail_visible() -> bool:
	return _tab == "bolsa" and bag.detail_visible()


func at_risk(cell: Dictionary) -> bool:
	return bag.at_risk(cell)


## El piso de la mazmorra para la pestaña Mapa (null en la superficie).
func set_dungeon(floor_node: DungeonFloor) -> void:
	map_page.dungeon = floor_node
	if _open and _tab == "mapa":
		refresh()


func legend_texts() -> Array[String]:
	return map_page.legend_texts()


# --- Sensación: abrir, cerrar y cambiar de pestaña ---

func _layout() -> void:
	_frame.position = ((_root.size - FRAME_SIZE) / 2.0).floor()


func _animate_open() -> void:
	var cfg: Dictionary = MenuArt.data()["abrir"]
	var t: float = float(cfg["segundos"])
	var y: float = _frame.position.y
	if _tween:
		_tween.kill()
	_dim.modulate.a = 0.0
	_frame.modulate.a = 0.0
	_frame.position.y = y + float(cfg["desde_y"])
	_tween = create_tween().set_parallel().set_ignore_time_scale()
	_tween.tween_property(_dim, "modulate:a", 1.0, t)
	_tween.tween_property(_frame, "modulate:a", 1.0, t * 0.7)
	_tween.tween_property(_frame, "position:y", y, t).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# Las pestañas entran de a una, un poco después del marco.
	var ids: Array = MenuArt.data()["pestanas"]
	for i: int in ids.size():
		var b: Button = _tabs[ids[i]]
		b.position.x = RAIL_X - 10.0
		b.modulate.a = 0.0
		_tween.tween_property(b, "position:x", RAIL_X, t).set_delay(0.03 + i * 0.02).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_tween.tween_property(b, "modulate:a", 1.0, t * 0.8).set_delay(0.03 + i * 0.02)


func _animate_close() -> void:
	var cfg: Dictionary = MenuArt.data()["cerrar"]
	var t: float = float(cfg["segundos"])
	if _tween:
		_tween.kill()
	_tween = create_tween().set_parallel().set_ignore_time_scale()
	_tween.tween_property(_dim, "modulate:a", 0.0, t)
	_tween.tween_property(_frame, "modulate:a", 0.0, t)
	_tween.tween_property(_frame, "position:y", _frame.position.y + 6.0, t).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_tween.chain().tween_callback(func() -> void:
		if not _open:
			_root.visible = false)


func _animate_page(dir: int) -> void:
	var cfg: Dictionary = MenuArt.data()["cambiar"]
	var p: Control = _pages[_tab]
	if _page_tween:
		_page_tween.kill()
	for t: String in _pages:
		(_pages[t] as Control).position = Vector2.ZERO
		(_pages[t] as Control).modulate.a = 1.0
	p.position.x = float(cfg["desliz"]) * dir
	p.modulate.a = 0.0
	_page_tween = create_tween().set_parallel().set_ignore_time_scale()
	_page_tween.tween_property(p, "position:x", 0.0, float(cfg["segundos"])).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_page_tween.tween_property(p, "modulate:a", 1.0, float(cfg["segundos"]) * 0.8)


## El ícono de la pestaña elegida salta un poco.
func _bump_tab(id: String) -> void:
	var ic: Control = (_tabs[id] as Button).get_node("Icon")
	var tw := create_tween().set_ignore_time_scale()
	ic.position.y = 7
	tw.tween_property(ic, "position:y", 4.0, 0.05).set_ease(Tween.EASE_OUT)
	tw.tween_property(ic, "position:y", 7.0, 0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _sfx(id: String) -> void:
	var audio: Node = get_node_or_null("/root/Audio")
	if audio:
		audio.call("play_sfx", id, 1.0)


# --- Mando y teclado ---

## Palanca derecha: desplaza la lista de la pestaña (Bolsa, Diario).
func _process(delta: float) -> void:
	if not _open or not _pages.has(_tab):
		return
	var v: float = Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y)
	if absf(v) < 0.25:
		return
	var sc: ScrollContainer = _scroll_of(_pages[_tab])
	if sc:
		sc.scroll_vertical += roundi(v * 360.0 * delta)


func _scroll_of(n: Node) -> ScrollContainer:
	for c: Node in n.get_children():
		if c is ScrollContainer and (c as ScrollContainer).visible:
			return c
		var deeper: ScrollContainer = _scroll_of(c)
		if deeper:
			return deeper
	return null


func cycle(dir: int) -> void:
	var ids: Array = MenuArt.data()["pestanas"]
	show_tab(ids[(ids.find(_tab) + dir + ids.size()) % ids.size()], true)
	if _pad:
		_focus_tab()


func _focus_tab() -> void:
	(_tabs[_tab] as Button).grab_focus()


## Hay un foco a la vista: el del mando o el teclado. El que deja un toque o un clic, Godot lo esconde solo.
func _focus_shown() -> bool:
	var f: Control = get_viewport().gui_get_focus_owner()
	return f != null and f.has_focus(true)


func _input(event: InputEvent) -> void:
	if not _open:
		return
	if (event is InputEventMouseButton or event is InputEventScreenTouch) and event.is_pressed():
		# Con el dedo no queda el contorno del foco: Godot lo esconde solo cuando el foco llega por un toque o un clic.
		# Soltarlo acá trababa el menú en el celular: el botón toma el foco al apretar y, si lo pierde antes de que se
		# levante el dedo, no se aprieta (solo andaba lo que actúa al apretar, como el personaje de Equipo).
		_pad = false
		return
	var jb := event as InputEventJoypadButton
	if jb and jb.pressed:
		_pad = true
		match jb.button_index:
			JOY_BUTTON_LEFT_SHOULDER:
				cycle(-1)
			JOY_BUTTON_RIGHT_SHOULDER:
				cycle(1)
			JOY_BUTTON_B, JOY_BUTTON_START:
				close()
			_:
				if not _focus_shown():
					_focus_tab()
				return
		get_viewport().set_input_as_handled()
		return
	if event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > 0.5:
		_pad = true
		if not _focus_shown():
			_focus_tab()
			get_viewport().set_input_as_handled()
		return
	var k := event as InputEventKey
	if k and k.pressed and not k.echo:
		match k.keycode:
			KEY_Q, KEY_PAGEUP:
				_pad = true
				cycle(-1)
				get_viewport().set_input_as_handled()
			KEY_E, KEY_PAGEDOWN:
				_pad = true
				cycle(1)
				get_viewport().set_input_as_handled()
			KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_W, KEY_A, KEY_S, KEY_D:
				_pad = true
				if not _focus_shown():
					_focus_tab()
					get_viewport().set_input_as_handled()


## "Espada corta +2"
static func item_title(it: Dictionary) -> String:
	var name: String = TranslationServer.translate(Progress.item_def(it["id"])["nombre"])
	# R3.8a: solo lo que se afila lleva "+N" (la coraza de una partida vieja con nivel ya no lo muestra).
	return name + (" +%d" % int(it["nivel"]) if int(it["nivel"]) > 0 and Progress.has_levels(it) else "")


## "Daño +8" / "Defensa +4"
static func item_stats_text(it: Dictionary) -> String:
	var s: Dictionary = Progress.item_stats(it)
	var slot: String = Progress.item_def(it["id"])["ranura"]
	if slot == "arma":
		# R3.8a: el daño de verdad de un tajo con esa espada (antes "Daño +0": solo lo que sumaba la mejora).
		return fmt("STAT_DAMAGE_HIT", Progress.weapon_hit(it))
	if slot == "accesorio":
		return TranslationServer.translate(str(Progress.item_def(it["id"]).get("texto", "")))
	# R3.7a: la coraza resta cuartos de corazón.
	return TranslationServer.translate("STAT_DEFENSE_Q") % Hearts.text(int(s["defensa"]) * Hearts.QUARTER) if int(s["defensa"]) > 0 else TranslationServer.translate("STAT_DEFENSE_NONE")


## Traduce y pone el número (si falta la traducción, igual se lee).
static func fmt(key: String, n: int) -> String:
	var s: String = TranslationServer.translate(key)
	return s % n if s.contains("%d") else "%s %d" % [s, n]
