class_name CharacterScreen
extends CanvasLayer
## R3.9a: la pantalla de personaje, a pantalla completa y aparte del Menú (docs/decisiones-r3.9.md). La abren el
## retrato del HUD (HudPortrait), la tecla C y el botón Select/View del mando. Dos vistas con un selector arriba:
## Equipo (GearView) y Atributos (StatsView); abre en Atributos si hay puntos y si no, en Equipo. Tocar algo abre su
## detalle (DetailCard). Pausa el juego mientras está abierta. El mismo marco de cuero y oro que el Menú.
## Mando: LB/RB cambian de vista, la cruz mueve el foco, A elige (mantener A gasta un punto), B cierra (o el detalle).
## Teclado: Q/E, flechas, Enter (mantener), Esc o C cierran.

signal points_spent(stat: String)
## "Ver en la Bolsa" en el detalle de lo puesto (-1: la Bolsa sin nada elegido).
signal bag_requested(index: int)

const FRAME_SIZE: Vector2 = Vector2(624, 348)
const VIEWS: Array[String] = ["equipo", "atributos"]
const VIEW_KEYS: Dictionary = {"equipo": "MENU_TAB_GEAR", "atributos": "CHAR_VIEW_STATS"}
const VIEW_ICONS: Dictionary = {"equipo": "equipo", "atributos": "estrella"}
const TAB: Vector2 = Vector2(150, 38)
const CONTENT: Rect2 = Rect2(14, 56, 596, 282)
## Acciones del juego que se sueltan al cerrar (el botón que cerró no tiene que atacar ni usar nada).
const GAME_ACTIONS: Array[StringName] = [&"attack", &"dodge", &"item", &"bomb", &"action"]

var gear: GearView
var stats: StatsView
var detail: DetailCard
var _root: Control
var _dim: ColorRect
var _frame: Panel
var _tabs: Dictionary = {}
var _badge: Label
var _views: Dictionary = {}
var _view: String = "equipo"
var _open: bool = false
var _was_paused: bool = false
var _pad: bool = false
var _tween: Tween
var _view_tween: Tween


func _ready() -> void:
	layer = 9
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.name = "Root"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_dim = ColorRect.new()
	_dim.name = "Dim"
	_dim.color = Color(0.03, 0.02, 0.05, 0.72)
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(_dim)
	_frame = Panel.new()
	_frame.name = "Frame"
	_frame.size = FRAME_SIZE
	_frame.add_theme_stylebox_override("panel", MenuArt.style("marco"))
	_root.add_child(_frame)
	_build_header()
	var holder := Control.new()
	holder.name = "Views"
	holder.position = CONTENT.position
	holder.size = CONTENT.size
	_frame.add_child(holder)
	gear = GearView.new(CONTENT.size)
	gear.detail_requested.connect(show_detail)
	stats = StatsView.new(CONTENT.size)
	stats.spend_requested.connect(spend)
	stats.detail_requested.connect(show_detail)
	_views = {"equipo": gear, "atributos": stats}
	for v: Control in _views.values():
		v.visible = false
		holder.add_child(v)
	detail = DetailCard.new(FRAME_SIZE)
	detail.closed.connect(func() -> void:
		if _pad:
			_focus_view())
	detail.bag_requested.connect(func(i: int) -> void:
		close()
		bag_requested.emit(i))
	_frame.add_child(detail)
	_root.visible = false


func _build_header() -> void:
	var group := ButtonGroup.new()
	for i: int in VIEWS.size():
		var id: String = VIEWS[i]
		var b := Button.new()
		b.name = "View_" + id
		b.toggle_mode = true
		b.button_group = group
		b.focus_mode = Control.FOCUS_ALL
		b.position = Vector2(14 + i * (TAB.x + 6), 10)
		b.size = TAB
		for st: String in ["normal", "hover", "disabled"]:
			b.add_theme_stylebox_override(st, MenuArt.style("pestana"))
		for st: String in ["pressed", "hover_pressed"]:
			b.add_theme_stylebox_override(st, MenuArt.style("pestana_sel"))
		b.add_theme_stylebox_override("focus", MenuArt.focus_style())
		var ic := UiKit.icon(MenuArt.icon_texture(VIEW_ICONS[id]), 2)
		ic.name = "Icon"
		ic.position = Vector2(8, 3)
		ic.size = Vector2(32, 32)
		b.add_child(ic)
		var l := UiText.label(tr(VIEW_KEYS[id]), UiText.SIZE, UiKit.TEXT)
		l.name = "Label"
		l.position = Vector2(46, 9)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(l)
		b.pressed.connect(func() -> void: show_view(id, true))
		_frame.add_child(b)
		_tabs[id] = b
	_badge = UiText.label("", UiText.SIZE, UiKit.GOLD)
	_badge.name = "Badge"
	_badge.position = Vector2(TAB.x - 40, 3)
	_badge.size = Vector2(32, 18)
	_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	(_tabs["atributos"] as Button).add_child(_badge)
	var div := MenuArt.Divider.new(FRAME_SIZE.x - 28)
	div.position = Vector2(14, 50)
	_frame.add_child(div)
	var close_b: Button = MenuArt.icon_button("cerrar", Vector2(40, 36))
	close_b.name = "Close"
	close_b.position = Vector2(FRAME_SIZE.x - 12 - 40, 10)
	close_b.pressed.connect(close)
	_frame.add_child(close_b)


# --- Abrir, cerrar y vistas ---

func is_open() -> bool:
	return _open


## Abre en `view` ("equipo" o "atributos"); sin vista, en Atributos si hay puntos y si no, en Equipo.
func open(view: String = "") -> void:
	if view == "":
		view = "atributos" if Progress.points > 0 else "equipo"
	if not _open:
		if _dialog_open():
			return
		_open = true
		_root.visible = true
		_root.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_INHERITED
		get_tree().call_group(&"toast", "clear")
		_was_paused = get_tree().paused
		get_tree().paused = true
		_frame.position = ((_root.size - FRAME_SIZE) / 2.0).floor()
		_animate_open()
		_sfx("menu_open")
	stats.pending = ""
	detail.close()
	show_view(view, false)
	if _pad:
		_focus_view()


func close() -> void:
	if not _open:
		return
	_open = false
	detail.close()
	stats.pending = ""
	# Mientras se va (el desliz de salida), ya no ataja toques: tocar Menú enseguida tiene que andar.
	_root.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	get_tree().paused = _was_paused
	get_viewport().gui_release_focus()
	for a: StringName in GAME_ACTIONS:
		if InputMap.has_action(a):
			Input.action_release(a)
	get_tree().call_group(&"touch_controls", "release_stick")
	_animate_close()
	_sfx("menu_close")


func current_view() -> String:
	return _view


func show_view(id: String, animate: bool = false) -> void:
	if not _views.has(id):
		return
	var before: String = _view
	_view = id
	detail.close()
	for t: String in _tabs:
		var b: Button = _tabs[t]
		b.set_pressed_no_signal(t == id)
		(b.get_node("Label") as Label).add_theme_color_override("font_color", UiKit.GOLD if t == id else UiKit.TEXT)
	for t: String in _views:
		(_views[t] as Control).visible = t == id
	if id != "atributos":
		stats.pending = ""
	refresh()
	if animate and before != id:
		_animate_view(1 if VIEWS.find(id) > VIEWS.find(before) else -1)
		_sfx("menu_tab")


func refresh() -> void:
	_badge.text = "+%d" % Progress.points if Progress.points > 0 else ""
	if _view == "equipo":
		gear.refresh()
	else:
		stats.refresh()


## Pone un punto en `stat` (lo pide el "+" mantenido) y lo festeja.
func spend(stat: String) -> void:
	var before: int = int(Progress.spent.get(stat, 0))
	if not Progress.spend(stat):
		return
	Progress.story[StatsView.SEEN_KEY] = true
	points_spent.emit(stat)
	refresh()
	stats.celebrate(stat, before)
	# Con el mando, sin más puntos el foco no queda en un "+" apagado: vuelve a la pestaña.
	if _pad and Progress.points <= 0:
		(_tabs[_view] as Button).grab_focus()


## El detalle de algo: "arma", "armadura", "accesorio", "corazones", una herramienta ("cana", "bombas", "brujula") o
## un total ("total:dano"...).
func show_detail(kind: String) -> void:
	var tr_: Callable = func(k: String) -> String: return tr(k)
	if kind.begins_with("total:"):
		var id: String = kind.substr(6)
		for row: Dictionary in StatsView.totals(Progress.player_stats()):
			if row["id"] == id:
				detail.open("%s: %s" % [tr(str(row["label"])), row["value"]], str(row["detail"]), MenuArt.icon_texture(StatsView.TOTAL_ICONS[id]))
		_sfx("click")
		return
	match kind:
		"corazones":
			detail.open(tr("CHAR_HEARTS_TITLE") % Progress.max_hearts(), tr("TOOL_PIECES_LINE") % [Progress.pieces_toward_next(), Hearts.pieces_per_heart()], HeartArt.piece(Progress.pieces_toward_next()))
		"arma", "armadura", "accesorio":
			var it: Dictionary = Progress.equipped_item(kind)
			if it.is_empty():
				var owned: bool = Progress.items.any(func(x: Dictionary) -> bool: return str(Progress.item_def(x["id"]).get("ranura", "")) == kind)
				if owned:
					detail.open(tr("EQUIP_NONE_ON"), tr("EQUIP_NONE_ON_HINT"), MenuArt.icon_texture(kind), -1)
				else:
					detail.open("?", tr("NOT_DISCOVERED"), null, -2, true)
			else:
				var d: Dictionary = Progress.item_def(it["id"])
				var lines: PackedStringArray = []
				# El arma y la coraza: el rango y, abajo, de dónde sale el total (el dato no se repite). El accesorio,
				# lo que da.
				var explained: bool = kind == "arma" or kind == "armadura"
				if d.has("tier"):
					lines.append(tr("EQUIP_TIER") % (int(d["tier"]) + 1) + ("" if explained else "  ·  " + InventoryPanel.item_stats_text(it)))
				elif not explained:
					lines.append(InventoryPanel.item_stats_text(it))
				if explained:
					for row: Dictionary in StatsView.totals(Progress.player_stats()):
						if row["id"] == ("dano" if kind == "arma" else "defensa"):
							lines.append(str(row["detail"]))
				detail.open(InventoryPanel.item_title(it), "\n".join(lines), load(str(d["icono"])), int(Progress.equipped.get(kind, -1)))
		_:
			for t: Dictionary in GearView.tools_list():
				if t["id"] == kind:
					if bool(t["tiene"]):
						detail.open(str(t["titulo"]), str(t["texto"]), t["icono"])
					else:
						detail.open("?", tr_.call("NOT_DISCOVERED"), null, -2, true)
	_sfx("click")
	if _pad:
		detail.focus_ok()


func close_detail() -> void:
	detail.close()


## Para las capturas: el anillo de un "+" a medio llenar (k < 1) o lleno (gasta el punto).
func hold_progress_for_shot(stat: String, k: float) -> void:
	var plus: HoldButton = stats.plus_button(stat)
	stats.preview(stat)
	if k >= 1.0:
		plus.freeze = false
		plus.progress = 1.0
		spend(stat)
	else:
		plus.freeze = true
		plus.progress = k
		plus.queue_redraw()


func _dialog_open() -> bool:
	for d: Node in get_tree().get_nodes_in_group(&"dialog_box"):
		if bool(d.call("is_open")):
			return true
	return false


# --- Sensación ---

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


func _animate_close() -> void:
	var t: float = float(MenuArt.data()["cerrar"]["segundos"])
	if _tween:
		_tween.kill()
	_tween = create_tween().set_parallel().set_ignore_time_scale()
	_tween.tween_property(_dim, "modulate:a", 0.0, t)
	_tween.tween_property(_frame, "modulate:a", 0.0, t)
	_tween.tween_property(_frame, "position:y", _frame.position.y + 6.0, t).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_tween.chain().tween_callback(func() -> void:
		if not _open:
			_root.visible = false)


func _animate_view(dir: int) -> void:
	var cfg: Dictionary = MenuArt.data()["cambiar"]
	var v: Control = _views[_view]
	if _view_tween:
		_view_tween.kill()
	for t: String in _views:
		(_views[t] as Control).position = Vector2.ZERO
		(_views[t] as Control).modulate.a = 1.0
	v.position.x = float(cfg["desliz"]) * dir
	v.modulate.a = 0.0
	_view_tween = create_tween().set_parallel().set_ignore_time_scale()
	_view_tween.tween_property(v, "position:x", 0.0, float(cfg["segundos"])).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_view_tween.tween_property(v, "modulate:a", 1.0, float(cfg["segundos"]) * 0.8)


func _sfx(id: String, pitch: float = 1.0) -> void:
	var audio: Node = get_node_or_null("/root/Audio")
	if audio:
		audio.call("play_sfx", id, pitch)


# --- Mando y teclado ---

func cycle(dir: int) -> void:
	show_view(VIEWS[(VIEWS.find(_view) + dir + VIEWS.size()) % VIEWS.size()], true)
	if _pad:
		_focus_view()


func _focus_view() -> void:
	if _view == "atributos":
		for s: String in Progress.STATS:
			if Progress.can_spend(s):
				stats.plus_button(s).grab_focus()
				return
	(_tabs[_view] as Button).grab_focus()


func _focus_shown() -> bool:
	var f: Control = get_viewport().gui_get_focus_owner()
	return f != null and f.has_focus(true)


## Cerrado: C o Select/View la abren (si el juego no está en pausa ni hay un cartel).
func _unhandled_input(event: InputEvent) -> void:
	if _open or get_tree().paused:
		return
	var k := event as InputEventKey
	var jb := event as InputEventJoypadButton
	if (k and k.pressed and not k.echo and (k.keycode == KEY_C or k.physical_keycode == KEY_C)) or (jb and jb.pressed and jb.button_index == JOY_BUTTON_BACK):
		_pad = jb != null or k != null
		open()
		get_viewport().set_input_as_handled()


func _input(event: InputEvent) -> void:
	if not _open:
		return
	if (event is InputEventMouseButton or event is InputEventScreenTouch) and event.is_pressed():
		# Con el dedo no queda el contorno del foco (ver InventoryPanel: soltar el foco acá trababa los botones).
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
			JOY_BUTTON_B, JOY_BUTTON_BACK, JOY_BUTTON_START:
				if detail.is_open():
					detail.close()
				else:
					close()
			_:
				if not _focus_shown():
					_focus_view()
				return
		get_viewport().set_input_as_handled()
		return
	if event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > 0.5:
		_pad = true
		if not _focus_shown():
			_focus_view()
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
			KEY_ESCAPE, KEY_C:
				if detail.is_open():
					detail.close()
				else:
					close()
				get_viewport().set_input_as_handled()
			KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_W, KEY_A, KEY_S, KEY_D:
				_pad = true
				if not _focus_shown():
					_focus_view()
					get_viewport().set_input_as_handled()
