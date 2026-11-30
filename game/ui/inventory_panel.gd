class_name InventoryPanel
extends CanvasLayer
## Inventario (botón "Bolsa" arriba a la derecha, al lado del menú). Pausa el juego mientras está abierto.
## Izquierda: lo que tenés puesto (arma y armadura) con sus números, y el nivel de cuenta con sus puntos.
## Derecha: la bolsa; tocar un objeto lo equipa. Abajo: materiales, pociones y oro.
## Todo grande y con íconos al doble, pensado para leerse en el celular.

signal equipment_changed
signal points_spent

const GOLD: Color = Color(1.0, 0.85, 0.35)
const MUTED: Color = Color(0.75, 0.72, 0.8)
const STAT_KEYS: Dictionary = {"vida": "STAT_VIDA", "fuerza": "STAT_FUERZA", "velocidad": "STAT_VELOCIDAD"}

var _open_button: Button
var _dim: ColorRect
var _equipped_box: VBoxContainer
var _bag: GridContainer
var _footer: HBoxContainer
var _level_box: VBoxContainer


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
	_dim = ColorRect.new()
	_dim.color = Color(0.05, 0.02, 0.08, 0.6)
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_dim)
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.offset_left = 24
	panel.offset_right = -24
	panel.offset_top = 14
	panel.offset_bottom = -14
	panel.add_theme_stylebox_override("panel", ShopPanel.panel_style())
	_dim.add_child(panel)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 6)
	panel.add_child(root)
	var top := HBoxContainer.new()
	root.add_child(top)
	var title := _label(tr("BAG_TITLE"), UiText.SIZE, GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	var close_b := Button.new()
	close_b.text = tr("MENU_CLOSE")
	close_b.custom_minimum_size = Vector2(80, 28)
	close_b.pressed.connect(close)
	top.add_child(close_b)
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 12)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(cols)
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(200, 0)
	left.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	left.add_theme_constant_override("separation", 4)
	cols.add_child(left)
	left.add_child(_label(tr("BAG_EQUIPPED"), UiText.SIZE, MUTED))
	_equipped_box = VBoxContainer.new()
	_equipped_box.add_theme_constant_override("separation", 4)
	left.add_child(_equipped_box)
	_level_box = VBoxContainer.new()
	_level_box.add_theme_constant_override("separation", 3)
	left.add_child(_level_box)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 4)
	cols.add_child(right)
	right.add_child(_label(tr("BAG_ITEMS"), UiText.SIZE, MUTED))
	var hint := _label(tr("BAG_HINT"), UiText.SIZE, MUTED)
	right.add_child(hint)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(scroll)
	_bag = GridContainer.new()
	_bag.columns = 2
	_bag.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bag.add_theme_constant_override("h_separation", 4)
	_bag.add_theme_constant_override("v_separation", 4)
	scroll.add_child(_bag)
	_footer = HBoxContainer.new()
	_footer.add_theme_constant_override("separation", 10)
	root.add_child(_footer)
	_dim.visible = false


func is_open() -> bool:
	return _dim.visible


func open() -> void:
	_dim.visible = true
	_open_button.visible = false
	get_tree().paused = true
	refresh()


func close() -> void:
	if not _dim.visible:
		return
	_dim.visible = false
	_open_button.visible = true
	get_tree().paused = false


## Toca el objeto `index` de la bolsa (lo equipa).
func pick(index: int) -> void:
	if Progress.is_equipped(index):
		return
	Progress.equip(index)
	equipment_changed.emit()
	refresh()


func refresh() -> void:
	for box: Node in [_equipped_box, _bag, _footer, _level_box]:
		for c: Node in box.get_children():
			box.remove_child(c)
			c.queue_free()
	for slot: String in ["arma", "armadura"]:
		var it: Dictionary = Progress.equipped_item(slot)
		_equipped_box.add_child(_item_card(it, tr("SLOT_WEAPON") if slot == "arma" else tr("SLOT_ARMOR")))
	_build_level()
	for i: int in Progress.items.size():
		var it: Dictionary = Progress.items[i]
		var b := Button.new()
		b.name = "Item%d" % i
		b.icon = load(Progress.item_def(it["id"])["icono"])
		b.expand_icon = true
		b.add_theme_constant_override("icon_max_width", 32)
		b.text = item_title(it) + (" " + tr("BAG_ON") if Progress.is_equipped(i) else "")
		b.tooltip_text = item_stats_text(it)
		b.custom_minimum_size = Vector2(0, 40)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", UiText.SIZE)
		b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if Progress.is_equipped(i):
			b.add_theme_color_override("font_color", GOLD)
			b.add_theme_color_override("font_hover_color", GOLD)
		b.pressed.connect(pick.bind(i))
		_bag.add_child(b)
	for id: String in Progress.prog()["materiales"]:
		_footer.add_child(_icon_count(load(Progress.prog()["materiales"][id]["icono"]), Progress.mat_count(id)))
	_footer.add_child(_icon_count(preload("res://assets/propio/pocion.png"), Progress.potions))
	var gold := _icon_count(preload("res://assets/propio/moneda.png"), Progress.banked, 4)
	_footer.add_child(gold)


## Nivel de cuenta: nivel y experiencia, puntos para repartir y un botón "+" por atributo.
func _build_level() -> void:
	var sep := HSeparator.new()
	_level_box.add_child(sep)
	_level_box.add_child(_label(tr("BAG_LEVEL") % [Progress.level, Progress.xp, Progress.xp_to_next()], UiText.SIZE, Color(0.45, 0.8, 1.0)))
	_level_box.add_child(_label(tr("BAG_POINTS") % Progress.points, UiText.SIZE, GOLD if Progress.points > 0 else MUTED))
	var x: Dictionary = Progress.prog()["experiencia"]
	for stat: String in ["vida", "fuerza", "velocidad"]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		var n: int = int(Progress.spent[stat])
		var bonus: String
		match stat:
			"vida": bonus = "+%d" % (n * int(x["vida_por_punto"]))
			"fuerza": bonus = "+%d%%" % roundi(n * float(x["fuerza_por_punto"]) * 100.0)
			_: bonus = "+%d%%" % roundi(n * float(x["velocidad_por_punto"]) * 100.0)
		var l := _label(tr(STAT_KEYS[stat]) % [n, bonus], UiText.SIZE)
		l.custom_minimum_size = Vector2(150, 0)
		row.add_child(l)
		var b := Button.new()
		b.name = "Add_" + stat
		b.text = "+"
		b.custom_minimum_size = Vector2(34, 26)
		b.disabled = not Progress.can_spend(stat)
		b.pressed.connect(spend.bind(stat))
		row.add_child(b)
		_level_box.add_child(row)


## Pone un punto en ese atributo.
func spend(stat: String) -> void:
	if Progress.spend(stat):
		points_spent.emit()
		refresh()


## El botón "Bolsa" avisa cuando hay puntos para repartir.
func update_badge() -> void:
	_open_button.text = tr("BAG") + (" +%d" % Progress.points if Progress.points > 0 else "")
	_open_button.add_theme_color_override("font_color", GOLD if Progress.points > 0 else Color.WHITE)

func _item_card(it: Dictionary, slot_name: String) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(32, 32)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	row.add_child(icon)
	var text := VBoxContainer.new()
	text.add_theme_constant_override("separation", 0)
	row.add_child(text)
	text.add_child(_label(slot_name, UiText.SIZE, MUTED))
	if it.is_empty():
		text.add_child(_label(tr("SLOT_EMPTY"), UiText.SIZE))
		return row
	icon.texture = load(Progress.item_def(it["id"])["icono"])
	text.add_child(_label(item_title(it), UiText.SIZE, GOLD if int(it["nivel"]) > 0 else Color.WHITE))
	text.add_child(_label(item_stats_text(it), UiText.SIZE))
	return row


func _icon_count(tex: Texture2D, n: int, hframes: int = 1) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	var icon := TextureRect.new()
	if hframes > 1:
		var a := AtlasTexture.new()
		a.atlas = tex
		a.region = Rect2(0, 0, tex.get_width() / hframes, tex.get_height())
		tex = a
	icon.texture = tex
	icon.custom_minimum_size = Vector2(16, 16)
	icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	row.add_child(icon)
	row.add_child(_label(str(n), UiText.SIZE))
	return row


func _label(text: String, size: int, color: Color = Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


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
	return fmt("STAT_DEFENSE", int(s["defensa"]))


## Traduce y pone el número (si falta la traducción, igual se lee).
static func fmt(key: String, n: int) -> String:
	var s: String = TranslationServer.translate(key)
	return s % n if s.contains("%d") else "%s %d" % [s, n]
