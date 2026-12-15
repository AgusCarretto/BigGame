class_name EquipPage
extends Control
## Pestaña Equipo del menú del jugador (R3.6b).
## - Izquierda: el personaje en su pedestal con lo que lleva puesto, nombre, nivel, experiencia y atributos; abajo,
##   el botón dorado para repartir los puntos (si hay).
## - Derecha: arma, coraza y accesorio (nombre con su mejora, tier y lo que dan; tocar una lleva a la Bolsa con ese
##   objeto elegido) y las herramientas (caña, bolsa de bombas, brújula y corazones).
## - Puntos: la vista para repartirlos (Fuerza, Agilidad y Suerte; R3.7b), en lugar de la derecha. El "+" abre la vista
##   previa de ese atributo (qué cambia, de cuánto a cuánto) y el punto se pone recién con Confirmar.

signal item_tapped(index: int)
signal spend_requested(stat: String)

const LEFT_W: float = 148.0
const ROD_KEYS: Dictionary = {"bambu": "TOOL_ROD_BAMBU", "ramiro": "TOOL_ROD_RAMIRO", "isla": "TOOL_ROD_ISLA"}
const BOMB_SHEET: Texture2D = preload("res://assets/propio/bomba.png")
const SLOTS: Array = [["arma", "BAG_SLOT_WEAPON", "arma"], ["armadura", "BAG_SLOT_ARMOR", "armadura"], ["accesorio", "BAG_SLOT_ACCESSORY", "accesorio"]]

var points_view: bool = false
## R3.7b: el atributo que se está por subir (vista previa); vacío = las tarjetas.
var pending: String = ""
var _preview: CharacterVisual
var _name: Label
var _left_info: Control
var _right: Control
var _points: Control
var _caption: Label
## Hacia dónde mira el personaje del pedestal: cada prueba de espada lo gira un cuarto.
const TURNS: Array[Vector2] = [Vector2.DOWN, Vector2.LEFT, Vector2.UP, Vector2.RIGHT]
var _turn: int = 0
var _trying: bool = false


func _init(page_size: Vector2) -> void:
	size = page_size
	var stage := Panel.new()
	stage.name = "Stage"
	stage.size = Vector2(LEFT_W, 132)
	stage.add_theme_stylebox_override("panel", MenuArt.style("hueco"))
	stage.clip_contents = true
	# Tocar al personaje prueba la espada y lo gira (como en la creación).
	stage.gui_input.connect(func(e: InputEvent) -> void:
		if (e is InputEventMouseButton or e is InputEventScreenTouch) and e.is_pressed():
			try_sword())
	add_child(stage)
	var glow := Glow.new()
	glow.size = stage.size
	stage.add_child(glow)
	var ped := TextureRect.new()
	ped.texture = MenuArt.pedestal_texture()
	ped.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ped.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ped.size = Vector2(128, 40)
	ped.position = Vector2(10, 88)
	ped.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(ped)
	_preview = CharacterVisual.new()
	_preview.scale = Vector2(2, 2)
	_preview.position = Vector2(74, 106)
	stage.add_child(_preview)
	_preview.anim_finished.connect(func(_a: String) -> void:
		if not _trying:
			return
		_trying = false
		_turn = (_turn + 1) % TURNS.size()
		_preview.play("idle", TURNS[_turn]))
	_name = UiText.label("", UiText.SIZE, UiKit.GOLD)
	_name.position = Vector2(0, 133)
	_name.size = Vector2(LEFT_W, 18)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_name)
	_left_info = Control.new()
	_left_info.position = Vector2(0, 152)
	_left_info.size = Vector2(LEFT_W, page_size.y - 152)
	add_child(_left_info)
	_right = Control.new()
	_right.name = "Gear"
	_right.position = Vector2(LEFT_W + 10, 0)
	_right.size = Vector2(page_size.x - LEFT_W - 10, page_size.y)
	add_child(_right)
	_points = Control.new()
	_points.name = "Points"
	_points.position = _right.position
	_points.size = _right.size
	add_child(_points)


## Un tajo hacia donde mira; al terminar, gira un cuarto.
func try_sword() -> void:
	if _trying:
		return
	_trying = true
	_preview.play_for("slash", TURNS[_turn], 0.45)
	var audio: Node = get_node_or_null("/root/Audio")
	if audio:
		audio.call("play_sfx", "swish", 1.0)


func refresh() -> void:
	_preview.build(Progress.hero_body())
	_preview.apply_look(Progress.hero_look())
	_turn = 0
	_trying = false
	_preview.play("idle", Vector2.DOWN)
	var st: Dictionary = Progress.player_stats()
	var lv: int = int(st.get("nivel_arma", 0))
	var tint: String = str(st.get("tinte_arma", ""))
	_preview.set_glow("weapon", 0.0 if lv == 0 and tint == "" else clampf(0.25 + 0.15 * lv, 0.0, 1.0), Color(tint) if tint != "" else Color(1.0, 0.85, 0.5))
	_name.text = Progress.display_name()
	_fill_left(st)
	if points_view and Progress.points <= 0 and _all_maxed():
		points_view = false
	if not points_view or (pending != "" and not Progress.can_spend(pending)):
		pending = ""
	_right.visible = not points_view
	_points.visible = points_view
	if points_view:
		_fill_points()
	else:
		_fill_gear()


func _all_maxed() -> bool:
	for s: String in Progress.STATS:
		if Progress.can_spend(s):
			return false
	return true


# --- Izquierda: nivel, experiencia y atributos ---

func _fill_left(st: Dictionary) -> void:
	UiKit.clear(_left_info)
	var lvl := UiText.label(tr("BAG_LEVEL_N") % Progress.level, UiText.SIZE, UiKit.TEXT)
	lvl.position = Vector2(2, 0)
	_left_info.add_child(lvl)
	var xp := UiText.label("%d/%d" % [Progress.xp, Progress.xp_to_next()], UiText.SIZE, UiKit.MUTED)
	xp.size = Vector2(LEFT_W - 2, 18)
	xp.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_left_info.add_child(xp)
	var bar := XpBar.new()
	bar.position = Vector2(0, 19)
	bar.size = Vector2(LEFT_W, 6)
	bar.ratio = float(Progress.xp) / maxf(1.0, float(Progress.xp_to_next()))
	_left_info.add_child(bar)
	# R3.7a: los corazones que tenés y la defensa en cuartos de corazón (lo que resta a cada golpe).
	var def_q: int = int(st["defensa"])
	var rows: Array = [["BAG_STAT_HP", str(int(st["corazones"]))], ["BAG_STAT_DMG", "+%d" % int(st["dano"])], ["BAG_STAT_DEF", ("-" + Hearts.text(def_q * Hearts.QUARTER)) if def_q > 0 else "0"], ["BAG_STAT_SPEED", "%d%%" % roundi(float(st["velocidad"]) * 100.0)]]
	for i: int in rows.size():
		var k := UiText.label(tr(rows[i][0]), UiText.SIZE, UiKit.MUTED)
		k.position = Vector2(2, 28 + i * 16)
		_left_info.add_child(k)
		var v := UiText.label(rows[i][1], UiText.SIZE, UiKit.TEXT)
		v.position = Vector2(0, 28 + i * 16)
		v.size = Vector2(LEFT_W - 2, 18)
		v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_left_info.add_child(v)
	if Progress.points > 0 and not points_view:
		var go := MenuArt.button(tr("EQUIP_SPEND") % Progress.points, Vector2(LEFT_W, 30), true)
		go.name = "SpendPoints"
		go.position = Vector2(0, _left_info.size.y - 30)
		go.icon = MenuArt.icon_texture("estrella")
		go.pressed.connect(func() -> void:
			points_view = true
			refresh())
		_left_info.add_child(go)


# --- Derecha: lo puesto y las herramientas ---

func _fill_gear() -> void:
	UiKit.clear(_right)
	var w: float = _right.size.x
	for i: int in SLOTS.size():
		var slot: String = SLOTS[i][0]
		var card := _gear_card(slot, SLOTS[i][1], SLOTS[i][2], w)
		card.position = Vector2(0, i * 60)
		_right.add_child(card)
	var head := UiText.label(tr("TOOLS"), UiText.SIZE, UiKit.MUTED)
	head.position = Vector2(2, 182)
	_right.add_child(head)
	var tools: Array = _tools()
	for i: int in tools.size():
		var t: Dictionary = tools[i]
		var b := _slot_button(t["icono"], t["tiene"], t.get("cuenta", ""))
		b.name = "Tool_" + str(t["id"])
		b.position = Vector2(i * 56, 202)
		var text: String = t["texto"]
		b.pressed.connect(func() -> void:
			_caption.text = text
			_caption.add_theme_color_override("font_color", UiKit.TEXT))
		_right.add_child(b)
	_caption = UiText.label(tr("TOOLS_HINT"), UiText.SIZE, UiKit.MUTED)
	_caption.position = Vector2(2, 256)
	_caption.size = Vector2(w - 2, 18)
	_caption.clip_text = true
	_right.add_child(_caption)


func _gear_card(slot: String, key: String, empty_icon: String, w: float) -> Button:
	var it: Dictionary = Progress.equipped_item(slot)
	var b := Button.new()
	b.name = "Slot_" + slot
	b.focus_mode = Control.FOCUS_ALL
	b.size = Vector2(w, 56)
	b.custom_minimum_size = b.size
	var card: StyleBoxTexture = MenuArt.style("tarjeta")
	for st: String in ["normal", "hover", "disabled"]:
		b.add_theme_stylebox_override(st, card)
	b.add_theme_stylebox_override("pressed", MenuArt.style("tarjeta_sel"))
	b.add_theme_stylebox_override("focus", MenuArt.focus_style())
	var hole := Panel.new()
	hole.add_theme_stylebox_override("panel", MenuArt.style("hueco"))
	hole.position = Vector2(4, 4)
	hole.size = Vector2(48, 48)
	hole.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(hole)
	var tex: Texture2D = load(Progress.item_def(it["id"])["icono"]) if not it.is_empty() else MenuArt.icon_texture(empty_icon)
	var ic := UiKit.icon(tex, 2)
	ic.position = Vector2(8, 8)
	ic.size = Vector2(32, 32)
	hole.add_child(ic)
	var slot_l := UiText.label(tr(key), UiText.SIZE, UiKit.MUTED)
	slot_l.position = Vector2(60, 2)
	b.add_child(slot_l)
	if it.is_empty():
		var none := UiText.label(tr("EQUIP_EMPTY"), UiText.SIZE, Color(0.55, 0.5, 0.56))
		none.position = Vector2(60, 20)
		b.add_child(none)
		b.disabled = true
		return b
	var name_l := UiText.label(InventoryPanel.item_title(it), UiText.SIZE, UiKit.GOLD)
	name_l.position = Vector2(60, 19)
	name_l.size = Vector2(w - 64, 18)
	name_l.clip_text = true
	b.add_child(name_l)
	var d: Dictionary = Progress.item_def(it["id"])
	var line: String = InventoryPanel.item_stats_text(it)
	if d.has("tier"):
		line = (tr("EQUIP_TIER") % (int(d["tier"]) + 1)) + "  ·  " + line
	var stat_l := UiText.label(line, UiText.SIZE, UiKit.TEXT)
	stat_l.position = Vector2(60, 36)
	stat_l.size = Vector2(w - 64, 18)
	stat_l.clip_text = true
	b.add_child(stat_l)
	var index: int = int(Progress.equipped.get(slot, -1))
	b.pressed.connect(func() -> void: item_tapped.emit(index))
	return b


## Las herramientas: solo lo que se consigue una vez y queda (caña, bolsa de bombas, brújula). Lo que se gasta
## (pociones, pergaminos) va en la Bolsa y los corazones, en Trofeos.
func _tools() -> Array:
	var out: Array = []
	var rod: String = ""
	var best: float = -1.0
	var canas: Dictionary = Progress.fish_cfg().get("canas", {})
	for r: String in Progress.rods:
		var a: float = float((canas.get(r, {}) as Dictionary).get("aguante", 0.0))
		if a > best:
			best = a
			rod = r
	out.append({"id": "cana", "icono": MenuArt.icon_texture("cana"), "tiene": rod != "", "texto": tr("TOOL_ROD_LINE") % tr(ROD_KEYS.get(rod, "TOOL_UNKNOWN")) if rod != "" else tr("TOOL_UNKNOWN")})
	var bombs: bool = Progress.has_bombs()
	var bomb := AtlasTexture.new()
	bomb.atlas = BOMB_SHEET
	bomb.region = Rect2(0, 0, 16, 16)
	out.append({"id": "bombas", "icono": bomb, "tiene": bombs, "cuenta": "%d" % Progress.bombs if bombs else "", "texto": tr("TOOL_BOMBS_LINE") % [Progress.bombs, Progress.bomb_bag] if bombs else tr("TOOL_UNKNOWN")})
	var compass: bool = DungeonState.has_compass()
	out.append({"id": "brujula", "icono": MenuArt.icon_texture("brujula"), "tiene": compass, "texto": tr("TOOL_COMPASS_LINE") if compass else tr("TOOL_UNKNOWN")})
	# R3.7a: los pedazos de corazón hacia el próximo (2/4); con cuatro, un corazón nuevo.
	var per: int = Hearts.pieces_per_heart()
	var n: int = Progress.pieces_toward_next()
	out.append({"id": "pedazos", "icono": HeartArt.piece(n), "tiene": true, "cuenta": "%d/%d" % [n, per], "texto": tr("TOOL_PIECES_LINE") % [n, per]})
	return out


## Hueco de 48 con un ícono al doble; lo que falta, en silueta.
func _slot_button(tex: Texture2D, have: bool, count: String) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_ALL
	b.custom_minimum_size = Vector2(48, 48)
	b.size = b.custom_minimum_size
	for st: String in ["normal", "hover", "disabled"]:
		b.add_theme_stylebox_override(st, MenuArt.style("hueco"))
	b.add_theme_stylebox_override("pressed", MenuArt.style("hueco_sel"))
	b.add_theme_stylebox_override("focus", MenuArt.focus_style())
	var ic := UiKit.icon(tex, 2)
	ic.position = (b.size - ic.custom_minimum_size) / 2.0
	ic.size = ic.custom_minimum_size
	ic.modulate = Color.WHITE if have else MenuArt.MISSING
	b.add_child(ic)
	if count != "":
		var l := UiText.label(count, UiText.SIZE, Color.WHITE)
		l.position = Vector2(b.size.x - 4 - UiText.font().get_string_size(count, HORIZONTAL_ALIGNMENT_LEFT, -1, UiText.SIZE).x - 2, b.size.y - 20)
		b.add_child(l)
	return b


# --- Puntos ---

## R3.7b: tres tarjetas (Fuerza, Agilidad y Suerte) con qué mejoran y cuántos puntos tienen. El "+" no gasta: abre
## la vista previa de ese atributo (cada efecto, de cuánto a cuánto) y el punto se pone recién con Confirmar.
func _fill_points() -> void:
	UiKit.clear(_points)
	if pending != "":
		_fill_preview(pending)
		return
	var w: float = _points.size.x
	var head := UiText.label(tr("BAG_POINTS") % Progress.points, UiText.SIZE, UiKit.GOLD if Progress.points > 0 else UiKit.MUTED)
	head.position = Vector2(2, 0)
	_points.add_child(head)
	var stats: Array = Progress.STATS
	for i: int in stats.size():
		var stat: String = stats[i]
		var n: int = int(Progress.spent[stat])
		var card := Panel.new()
		card.add_theme_stylebox_override("panel", MenuArt.style("tarjeta"))
		card.position = Vector2(0, 24 + i * 66)
		card.size = Vector2(w, 60)
		_points.add_child(card)
		var t1 := UiText.label(tr(Attributes.stat_name(stat)), UiText.SIZE, UiKit.TEXT)
		t1.position = Vector2(10, 8)
		card.add_child(t1)
		var t2 := UiText.label(tr(_desc_key(stat)), UiText.SIZE, UiKit.MUTED)
		t2.name = "Desc_" + stat
		t2.position = Vector2(10, 30)
		card.add_child(t2)
		var cap := UiText.label("%d/%d" % [n, Attributes.max_points()], UiText.SIZE, UiKit.MUTED)
		cap.position = Vector2(w - 116, 8)
		cap.size = Vector2(56, 18)
		cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		card.add_child(cap)
		var plus := MenuArt.button("+", Vector2(48, 44), true)
		plus.name = "Plus_" + stat
		# El "+" en el tamaño grande de la letra: en 16 px quedaba un puntito.
		UiText.style(plus, UiText.BIG, UiKit.GOLD, 4)
		plus.add_theme_color_override("font_disabled_color", Color(0.5, 0.46, 0.5))
		plus.position = Vector2(w - 56, 8)
		plus.disabled = not Progress.can_spend(stat)
		plus.pressed.connect(func() -> void:
			pending = stat
			refresh())
		card.add_child(plus)
	var done := MenuArt.button(tr("EQUIP_POINTS_DONE"), Vector2(140, 34))
	done.name = "PointsDone"
	done.position = Vector2(w - 140, 24 + 3 * 66 + 4)
	done.pressed.connect(func() -> void:
		points_view = false
		refresh())
	_points.add_child(done)


## Qué mejora el atributo, en una línea (la Agilidad nombra el dash recién cuando se aprende).
func _desc_key(stat: String) -> String:
	var key: String = "ATTR_DESC_" + stat.to_upper()
	if stat == "agilidad" and Progress.has_skill("dash"):
		key += "_DASH"
	return key


## La vista previa de un punto: cada efecto de antes y de después (con lo que ya sumen las bendiciones) y "(tope)"
## si ya no sube. Cancelar vuelve a las tarjetas sin gastar.
func _fill_preview(stat: String) -> void:
	var w: float = _points.size.x
	var n: int = int(Progress.spent[stat])
	var head := UiText.label(tr("ATTR_PREVIEW_TITLE") % [tr(Attributes.stat_name(stat)), n, n + 1], UiText.SIZE, UiKit.GOLD)
	head.name = "PreviewTitle"
	head.position = Vector2(2, 0)
	_points.add_child(head)
	var fx: Array = Attributes.effects(stat)
	var card := Panel.new()
	card.add_theme_stylebox_override("panel", MenuArt.style("tarjeta"))
	card.position = Vector2(0, 24)
	card.size = Vector2(w, 20 + fx.size() * 40)
	_points.add_child(card)
	for j: int in fx.size():
		var e: Dictionary = fx[j]
		var key: String = str(e["clave"])
		var extra: float = Attributes.extra(key)
		var before: float = Attributes.value(key, n, extra)
		var after: float = Attributes.value(key, n + 1, extra)
		var k := UiText.label(tr(str(e["texto"])), UiText.SIZE, UiKit.MUTED)
		k.position = Vector2(10, 8 + j * 40)
		card.add_child(k)
		var text: String = Attributes.show(e, before) + " → " + Attributes.show(e, after)
		if is_equal_approx(before, after):
			text = Attributes.show(e, after) + " " + tr("ATTR_AT_CAP")
		var v := UiText.label(text, UiText.SIZE, UiKit.GOLD if after > before else UiKit.TEXT)
		v.name = "Preview_" + key
		v.position = Vector2(10, 26 + j * 40)
		v.size = Vector2(w - 20, 18)
		v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		card.add_child(v)
	var y: float = 24 + 3 * 66 + 4
	var cancel := MenuArt.button(tr("ATTR_CANCEL"), Vector2(110, 34))
	cancel.name = "PointsCancel"
	cancel.position = Vector2(w - 140 - 8 - 110, y)
	cancel.pressed.connect(func() -> void:
		pending = ""
		refresh())
	_points.add_child(cancel)
	var ok := MenuArt.button(tr("ATTR_CONFIRM"), Vector2(140, 34), true)
	ok.name = "PointsConfirm"
	ok.position = Vector2(w - 140, y)
	ok.disabled = not Progress.can_spend(stat)
	ok.pressed.connect(func() -> void:
		pending = ""
		spend_requested.emit(stat)
		refresh())
	_points.add_child(ok)


## Barra de experiencia: hueco oscuro, relleno celeste (el mismo del HUD) con brillo arriba.
class XpBar extends Control:
	var ratio: float = 0.0

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.08, 0.04, 0.07))
		draw_rect(Rect2(Vector2(1, 1), size - Vector2(2, 2)), Color(0.13, 0.09, 0.15))
		var w: float = floorf((size.x - 2.0) * clampf(ratio, 0.0, 1.0))
		if w > 0.0:
			draw_rect(Rect2(1, 1, w, size.y - 2), Color(0.32, 0.62, 0.88))
			draw_rect(Rect2(1, 1, w, 1), Color(0.62, 0.86, 1.0))


## Luz cálida detrás del personaje: un óvalo que se aclara hacia el medio (en bandas, sin suavizado).
class Glow extends Control:
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c: Vector2 = Vector2(size.x / 2.0, size.y * 0.55)
		for i: int in 4:
			var rx: float = 64.0 - i * 13.0
			var ry: float = 52.0 - i * 11.0
			var pts := PackedVector2Array()
			for k: int in 24:
				var a: float = TAU * k / 24.0
				pts.append((c + Vector2(cos(a) * rx, sin(a) * ry)).floor())
			draw_colored_polygon(pts, Color(0.95, 0.7, 0.4, 0.035))
