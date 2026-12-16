class_name CollectionPage
extends Control
## Pestaña Colección del menú del jugador (R3.6b), con dos hojas:
## - Peces: el registro (los 12 en grilla; los que faltan, en silueta) con el récord de tamaño de cada uno y, abajo,
##   cuántos pescaste y el más grande.
## - Trofeos: la Corona del Rey en su pedestal (o su silueta), los jefes de la zona (vencidos o por vencer, de
##   `data/menu.json` → jefes) y las cifras: piso más hondo y corazones.

const FISH_SHEET: Texture2D = preload("res://assets/propio/peces.png")

var sub: String = "peces"
var _subs: Dictionary = {}
var _fish: VBoxContainer
## Línea de abajo del registro: el total o, al tocar un pez, su nombre entero y su récord.
var _fish_line: Label
## R3.8a: la línea de abajo de Trofeos (también dice "Todavía no lo descubriste" al tocar un "?").
var _trophy_line: Label
var _trophies: Control


func _init(page_size: Vector2) -> void:
	size = page_size
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	add_child(head)
	var group := ButtonGroup.new()
	for id: String in ["peces", "trofeos"]:
		var b := MenuArt.button(tr({"peces": "COLLECTION_FISH", "trofeos": "COLLECTION_TROPHIES"}[id]), Vector2(120, 30))
		b.name = "Sub_" + id
		b.toggle_mode = true
		b.button_group = group
		var on: StyleBoxTexture = MenuArt.style("pestana_sel", 6)
		b.add_theme_stylebox_override("pressed", on)
		b.add_theme_stylebox_override("hover_pressed", on)
		b.add_theme_color_override("font_pressed_color", UiKit.GOLD)
		b.add_theme_color_override("font_hover_pressed_color", UiKit.GOLD)
		b.pressed.connect(show_sub.bind(id))
		head.add_child(b)
		_subs[id] = b
	_fish = VBoxContainer.new()
	_fish.name = "FishLog"
	_fish.position = Vector2(0, 38)
	_fish.size = Vector2(page_size.x, page_size.y - 38)
	_fish.add_theme_constant_override("separation", 6)
	add_child(_fish)
	_trophies = Control.new()
	_trophies.name = "Trophies"
	_trophies.position = Vector2(0, 38)
	_trophies.size = Vector2(page_size.x, page_size.y - 38)
	add_child(_trophies)


func show_sub(id: String) -> void:
	sub = id
	refresh()


func refresh() -> void:
	for id: String in _subs:
		(_subs[id] as Button).set_pressed_no_signal(id == sub)
	_fish.visible = sub == "peces"
	_trophies.visible = sub == "trofeos"
	if sub == "peces":
		_refresh_fish()
	else:
		_refresh_trophies()


func _refresh_fish() -> void:
	UiKit.clear(_fish)
	var list: Array = Progress.fish_cfg()["peces"]
	var got: int = list.filter(func(f: Dictionary) -> bool: return Progress.fish_records.has(f["id"])).size()
	_fish.add_child(UiText.label(tr("FISH_LOG_TITLE") % [got, list.size()], UiText.SIZE, UiKit.GOLD))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 4)
	_fish.add_child(grid)
	var cw: float = floorf((size.x - 8) / 3.0)
	var biggest: String = ""
	var total: int = 0
	for i: int in list.size():
		var f: Dictionary = list[i]
		var id: String = str(f["id"])
		var known: bool = Progress.fish_records.has(id)
		total += int(Progress.fish.get(id, 0))
		if known and (biggest == "" or int(Progress.fish_records[id]) > int(Progress.fish_records[biggest])):
			biggest = id
		# El ícono es el primer hijo de la celda (los tests miran la silueta).
		# Botón: con el dedo o el mando muestra el nombre entero abajo (los largos se cortan en la celda).
		var cell := Button.new()
		cell.name = "Fish_" + id
		cell.custom_minimum_size = Vector2(cw, 40)
		cell.focus_mode = Control.FOCUS_ALL
		for st: String in ["normal", "hover", "pressed", "disabled"]:
			cell.add_theme_stylebox_override(st, MenuArt.style("tarjeta", 3))
		cell.add_theme_stylebox_override("focus", MenuArt.focus_style())
		cell.pressed.connect(show_fish.bind(id))
		cell.focus_entered.connect(show_fish.bind(id))
		cell.self_modulate = Color.WHITE if known else Color(0.8, 0.76, 0.8)
		# R3.8a: el que no pescaste es un "?" (sin silueta ni nombre).
		if not known:
			var mark: Label = MenuArt.unknown_mark(Vector2(cw, 40))
			cell.add_child(mark)
			grid.add_child(cell)
			continue
		var icon := TextureRect.new()
		var at := AtlasTexture.new()
		at.atlas = FISH_SHEET
		at.region = Rect2(i * 32, 0, 32, 16)
		icon.texture = at
		icon.custom_minimum_size = Vector2(64, 32)
		icon.stretch_mode = TextureRect.STRETCH_SCALE
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.position = Vector2(4, 4)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.size = icon.custom_minimum_size
		cell.add_child(icon)
		var info := VBoxContainer.new()
		info.position = Vector2(72, 2)
		info.mouse_filter = Control.MOUSE_FILTER_IGNORE
		info.add_theme_constant_override("separation", -2)
		var nm := UiText.label(Progress.fish_name(id), UiText.SIZE, UiKit.TEXT)
		nm.clip_text = true
		nm.custom_minimum_size = Vector2(cw - 76, 0)
		info.add_child(nm)
		info.add_child(UiText.label(tr("FISH_CM") % int(Progress.fish_records[id]), UiText.SIZE, UiKit.GOLD))
		cell.add_child(info)
		grid.add_child(cell)
	_fish_line = UiText.label(tr("FISH_RECORD_LINE") % [total, Progress.fish_name(biggest), int(Progress.fish_records[biggest])] if biggest != "" else "", UiText.SIZE, UiKit.MUTED)
	_fish_line.name = "FishLine"
	_fish.add_child(_fish_line)


## El pez tocado: nombre entero, récord y cuántos se pescaron (o "???" si todavía no salió).
func show_fish(id: String) -> void:
	if not is_instance_valid(_fish_line):
		return
	if Progress.fish_records.has(id):
		_fish_line.text = tr("FISH_DETAIL") % [Progress.fish_name(id), int(Progress.fish_records[id]), int(Progress.fish.get(id, 0))]
		_fish_line.add_theme_color_override("font_color", UiKit.TEXT)
	else:
		_fish_line.text = tr("NOT_DISCOVERED")
		_fish_line.add_theme_color_override("font_color", UiKit.MUTED)


func _refresh_trophies() -> void:
	UiKit.clear(_trophies)
	# La vitrina: la Corona del Rey (el trofeo de la zona 1) en su pedestal.
	var mats: Dictionary = Progress.prog()["materiales"]
	var showcase := Panel.new()
	showcase.name = "Showcase"
	showcase.add_theme_stylebox_override("panel", MenuArt.style("hueco"))
	showcase.size = Vector2(148, _trophies.size.y)
	_trophies.add_child(showcase)
	var trophy_ids: Array = []
	for id: String in mats:
		if bool(mats[id].get("trofeo", false)):
			trophy_ids.append(id)
	var y: float = 6.0
	for id: String in trophy_ids:
		var have: bool = Progress.trophies.has(id)
		var ped := TextureRect.new()
		ped.texture = MenuArt.pedestal_texture()
		ped.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		ped.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ped.size = Vector2(128, 40)
		ped.position = Vector2(10, y + 56)
		showcase.add_child(ped)
		# R3.8a: el trofeo que no tenés es un "?" sobre el pedestal, sin silueta ni nombre; tocarlo lo dice.
		var ic: Control
		if have:
			ic = UiKit.icon(load(mats[id]["icono"]), 3)
			ic.position = Vector2(50, y + 32)
			ic.size = ic.custom_minimum_size
		else:
			ic = Button.new()
			ic.flat = true
			ic.focus_mode = Control.FOCUS_ALL
			for sname: String in ["normal", "hover", "pressed", "disabled"]:
				ic.add_theme_stylebox_override(sname, StyleBoxEmpty.new())
			ic.add_theme_stylebox_override("focus", MenuArt.focus_style())
			ic.position = Vector2(42, y + 24)
			ic.size = Vector2(64, 64)
			ic.add_child(MenuArt.unknown_mark(ic.size))
		ic.name = "Trophy_" + id
		showcase.add_child(ic)
		var nm := UiText.label(tr(mats[id]["nombre"]) if have else "", UiText.SIZE, UiKit.GOLD)
		nm.position = Vector2(0, y + 100)
		nm.size = Vector2(148, 18)
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		showcase.add_child(nm)
		var sub_l := UiText.label(tr("TROPHY_STAYS") if have else "", UiText.SIZE, UiKit.MUTED)
		sub_l.name = "TrophySub_" + id
		if not have:
			(ic as Button).pressed.connect(func() -> void: sub_l.text = tr("NOT_DISCOVERED"))
		sub_l.position = Vector2(8, y + 122)
		sub_l.custom_minimum_size = Vector2(132, 0)
		sub_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sub_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		showcase.add_child(sub_l)
		y += 170.0
	# Los jefes de la zona.
	var list := VBoxContainer.new()
	list.name = "Bosses"
	list.position = Vector2(158, 0)
	list.add_theme_constant_override("separation", 3)
	_trophies.add_child(list)
	var w: float = _trophies.size.x - 158
	var beaten: int = 0
	for j: Dictionary in MenuArt.data()["jefes"]:
		var done: bool = DungeonState.is_cleared(str(j["piso"]), str(j["sala"]))
		if str(j["nombre"]) == "KING_NAME":
			done = done or int(Progress.story.get("rey", 0)) > 0
		beaten += 1 if done else 0
		var row := Control.new()
		row.custom_minimum_size = Vector2(w, 30)
		var hole := Panel.new()
		hole.add_theme_stylebox_override("panel", MenuArt.style("hueco_sel" if done else "hueco"))
		hole.size = Vector2(30, 30)
		row.add_child(hole)
		# R3.8a: el jefe que no venciste: "?" sin silueta ni nombre (queda el piso, que es dónde está).
		if done:
			var ic := UiKit.icon(load(j["icono"]), 1)
			ic.position = Vector2(7, 7)
			ic.size = Vector2(16, 16)
			row.add_child(ic)
		else:
			hole.add_child(MenuArt.unknown_mark(hole.size))
			var tap := Button.new()
			tap.name = "Boss_" + str(j["sala"])
			tap.flat = true
			tap.focus_mode = Control.FOCUS_ALL
			for sname: String in ["normal", "hover", "pressed", "disabled"]:
				tap.add_theme_stylebox_override(sname, StyleBoxEmpty.new())
			tap.add_theme_stylebox_override("focus", MenuArt.focus_style())
			tap.size = Vector2(w, 30)
			tap.pressed.connect(func() -> void:
				if is_instance_valid(_trophy_line):
					_trophy_line.text = tr("NOT_DISCOVERED"))
			row.add_child(tap)
		var nm := UiText.label(tr(j["nombre"]) if done else "", UiText.SIZE, UiKit.TEXT)
		nm.position = Vector2(38, 6)
		nm.size = Vector2(w - 110, 18)
		nm.clip_text = true
		row.add_child(nm)
		var floor_l := UiText.label(tr("FLOOR_N") % int(str(j["piso"]).right(1)), UiText.SIZE, UiKit.GOOD if done else UiKit.MUTED)
		floor_l.position = Vector2(w - 72, 6)
		floor_l.size = Vector2(70, 18)
		floor_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(floor_l)
		list.add_child(row)
	var stats := UiText.label(tr("TROPHY_STATS") % [beaten, (MenuArt.data()["jefes"] as Array).size(), Progress.deepest, Progress.max_hearts()], UiText.SIZE, UiKit.MUTED)
	stats.name = "TrophyLine"
	_trophy_line = stats
	stats.position = Vector2(158, _trophies.size.y - 40)
	stats.custom_minimum_size = Vector2(w, 0)
	stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_trophies.add_child(stats)
