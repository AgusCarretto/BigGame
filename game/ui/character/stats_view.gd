class_name StatsView
extends Control
## R3.9a: la vista Atributos de la pantalla de personaje.
## - Izquierda: el personaje (más chico), el nivel en grande, la barra de experiencia y cuánto falta.
## - Derecha: los puntos para repartir (lo único destacado, en dorado) y Fuerza, Agilidad y Suerte en tres filas
##   grandes con ícono, puntos y tope, qué hacen y el "+" (HoldButton).
## - Abajo: los totales (corazones, daño, defensa, velocidad y crítico); tocar uno pide su desglose.
## Gastar: un toque en "+" muestra antes → después en su fila (las otras se achican); mantenerlo 0,5 s llena el
## anillo y lo gasta (`spend_requested`); soltar antes no gasta. La primera vez se explica en la cabecera.
## Las filas se arman una sola vez y después solo se acomodan: el "+" que se aprieta nunca se borra.

signal spend_requested(stat: String)
signal detail_requested(kind: String)

const LEFT_W: float = 170.0
const RIGHT_X: float = 184.0
const HEAD_H: float = 40.0
const ROWS_Y: float = 42.0
const ROW_FULL: float = 58.0
const ROW_GAP: float = 6.0
const LINE_H: float = 19.0
const TOTALS_Y: float = 252.0
const PLUS: Vector2 = Vector2(48, 42)
## Escala de la nota que suena al gastar: sube un grado por cada punto que tiene el atributo.
const SCALE_STEPS: Array[int] = [0, 2, 4, 5, 7, 9, 11, 12, 14, 16, 17]
## La clave de Progress.story que marca que ya se explicó cómo gastar.
const SEEN_KEY: String = "visto_mantener"
const STAT_ICONS: Dictionary = {"fuerza": "fuerza", "agilidad": "agilidad", "suerte": "suerte"}
const TOTAL_ICONS: Dictionary = {"corazones": "corazon", "dano": "fuerza", "defensa": "equipo", "velocidad": "agilidad", "suerte": "suerte"}

## El atributo que se está mirando (vista previa); vacío: ninguno.
var pending: String = ""
var stage: HeroStage
var _level: Label
var _xp_bar: Control
var _xp_text: Label
var _points_icon: TextureRect
var _points: Label
var _hint: Label
var _rows: Dictionary = {}
var _totals: HBoxContainer
var _row_tween: Tween
## Lo que se anima al gastar: el valor que cuenta (fila, efecto, desde, hasta, reloj real de salida).
var _counting: Array[Dictionary] = []
## El atributo que se está festejando (su fila queda abierta mientras los números suben).
var _party: String = ""
## Lo que la fila abierta sigue mostrando el valor final después de contar (segundos).
const PARTY_HOLD: float = 0.7


func _init(view_size: Vector2) -> void:
	name = "Stats"
	size = view_size
	stage = HeroStage.new(Vector2(LEFT_W, 132), 2)
	add_child(stage)
	_level = UiText.label("", UiText.BIG, UiKit.TEXT)
	_level.name = "Level"
	_level.position = Vector2(0, 136)
	_level.size = Vector2(LEFT_W, 36)
	_level.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_level)
	_xp_bar = XpBar.new()
	_xp_bar.name = "XpBar"
	_xp_bar.position = Vector2(8, 180)
	_xp_bar.size = Vector2(LEFT_W - 16, 8)
	add_child(_xp_bar)
	_xp_text = UiText.label("", UiText.SIZE, UiKit.MUTED)
	_xp_text.name = "XpText"
	_xp_text.position = Vector2(0, 194)
	_xp_text.size = Vector2(LEFT_W, 18)
	_xp_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_xp_text)
	# Cabecera de la derecha: la estrella y los puntos; la primera vez, debajo, cómo se gastan.
	_points_icon = UiKit.icon(MenuArt.icon_texture("estrella"), 2)
	_points_icon.name = "PointsStar"
	_points_icon.position = Vector2(RIGHT_X, 2)
	_points_icon.size = Vector2(32, 32)
	add_child(_points_icon)
	_points = UiText.label("", UiText.SIZE, UiKit.GOLD)
	_points.name = "Points"
	_points.position = Vector2(RIGHT_X + 38, 1)
	_points.size = Vector2(size.x - RIGHT_X - 38, 18)
	add_child(_points)
	_hint = UiText.label(tr("CHAR_HOLD_HINT"), UiText.SIZE, UiKit.MUTED)
	_hint.name = "HoldHint"
	_hint.position = Vector2(RIGHT_X + 38, 19)
	_hint.size = Vector2(size.x - RIGHT_X - 38, 18)
	add_child(_hint)
	for stat: String in Progress.STATS:
		_rows[stat] = _make_row(stat)
	_totals = HBoxContainer.new()
	_totals.name = "Totals"
	_totals.position = Vector2(0, TOTALS_Y)
	_totals.size = Vector2(size.x, 30)
	_totals.add_theme_constant_override("separation", 6)
	add_child(_totals)


func _make_row(stat: String) -> Dictionary:
	var w: float = size.x - RIGHT_X
	var panel := Panel.new()
	panel.name = "Row_" + stat
	panel.add_theme_stylebox_override("panel", MenuArt.style("tarjeta"))
	panel.position = Vector2(RIGHT_X, ROWS_Y)
	panel.size = Vector2(w, ROW_FULL)
	panel.clip_contents = true
	add_child(panel)
	var hole := Panel.new()
	hole.add_theme_stylebox_override("panel", MenuArt.style("hueco"))
	hole.position = Vector2(6, 6)
	hole.size = Vector2(36, 36)
	hole.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(hole)
	var ic := UiKit.icon(MenuArt.icon_texture(STAT_ICONS[stat]), 2)
	ic.position = Vector2(2, 2)
	ic.size = Vector2(32, 32)
	hole.add_child(ic)
	var title := UiText.label(tr(Attributes.stat_name(stat)), UiText.SIZE, UiKit.TEXT)
	title.name = "Name"
	title.position = Vector2(50, 5)
	panel.add_child(title)
	var cap := UiText.label("", UiText.SIZE, UiKit.MUTED)
	cap.name = "Cap"
	cap.position = Vector2(w - PLUS.x - 14 - 70, 5)
	cap.size = Vector2(70, 18)
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	panel.add_child(cap)
	var desc := UiText.label("", UiText.SIZE, UiKit.MUTED)
	desc.name = "Desc_" + stat
	desc.position = Vector2(50, 26)
	desc.size = Vector2(w - PLUS.x - 64, 18)
	panel.add_child(desc)
	var fx: Array[Label] = []
	for j: int in 3:
		var l := UiText.label("", UiText.SIZE, UiKit.GOLD)
		l.name = "Effect_%d" % j
		l.position = Vector2(50, 26 + j * LINE_H)
		l.size = Vector2(w - PLUS.x - 64, 18)
		l.visible = false
		panel.add_child(l)
		fx.append(l)
	var flash := ColorRect.new()
	flash.name = "Flash"
	flash.color = Color(1.0, 0.95, 0.75, 0.0)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.add_child(flash)
	var plus := HoldButton.new()
	plus.name = "Plus_" + stat
	plus.text = "+"
	_style_plus(plus)
	plus.position = Vector2(w - PLUS.x - 6, 6)
	plus.size = PLUS
	plus.custom_minimum_size = PLUS
	plus.began.connect(func() -> void: preview(stat))
	plus.held.connect(func() -> void: spend_requested.emit(stat))
	panel.add_child(plus)
	return {"panel": panel, "cap": cap, "desc": desc, "fx": fx, "flash": flash, "plus": plus, "title": title}


## El "+" con las piezas del menú: dorado, la letra grande.
func _style_plus(b: Button) -> void:
	var gold: Button = MenuArt.button("+", PLUS, true)
	for st: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(st, gold.get_theme_stylebox(st))
	gold.free()
	b.focus_mode = Control.FOCUS_ALL
	UiText.style(b, UiText.BIG, UiKit.GOLD, 4)
	b.add_theme_color_override("font_pressed_color", UiKit.GOLD)
	b.add_theme_color_override("font_hover_color", Color(1, 0.95, 0.75))
	b.add_theme_color_override("font_focus_color", Color(1, 0.95, 0.75))
	b.add_theme_color_override("font_disabled_color", Color(0.42, 0.38, 0.44))


func refresh() -> void:
	stage.refresh()
	if pending != "" and not Progress.can_spend(pending):
		pending = ""
	_level.text = tr("BAG_LEVEL_N") % Progress.level
	(_xp_bar as XpBar).ratio = float(Progress.xp) / maxf(1.0, float(Progress.xp_to_next()))
	_xp_bar.queue_redraw()
	_xp_text.text = tr("CHAR_XP") % [Progress.xp, Progress.xp_to_next()]
	var p: int = Progress.points
	_points.text = (tr("CHAR_POINTS_ONE") if p == 1 else tr("CHAR_POINTS_N") % p) if p > 0 else tr("CHAR_NO_POINTS")
	_points.add_theme_color_override("font_color", UiKit.GOLD if p > 0 else UiKit.MUTED)
	_points_icon.modulate = Color.WHITE if p > 0 else Color(0.45, 0.42, 0.48)
	_hint.visible = p > 0 and not hint_seen()
	_points.position.y = 1.0 if _hint.visible else 9.0
	for stat: String in Progress.STATS:
		_fill_row(stat)
	_layout_rows(false)
	_fill_totals()


## Si ya se explicó cómo gastar un punto (se ve hasta el primero).
static func hint_seen() -> bool:
	return bool(Progress.story.get(SEEN_KEY, false))


## El texto de cada fila: puntos y tope, qué hace o, en la vista previa, cada efecto de antes → después.
func _fill_row(stat: String) -> void:
	var r: Dictionary = _rows[stat]
	var n: int = int(Progress.spent.get(stat, 0))
	(r["cap"] as Label).text = "%d/%d" % [n, Attributes.max_points()]
	var desc: Label = r["desc"]
	desc.text = tr(_desc_key(stat))
	var plus: HoldButton = r["plus"]
	plus.disabled = not Progress.can_spend(stat)
	var on: bool = pending == stat
	(r["title"] as Label).text = tr(Attributes.stat_name(stat)) + ("  %d → %d" % [n, n + 1] if on else "")
	(r["title"] as Label).add_theme_color_override("font_color", UiKit.GOLD if on else UiKit.TEXT)
	var party: bool = _party == stat
	desc.visible = not on and not party
	var lines: Array[String] = []
	if on:
		lines = preview_lines(stat)
	var fx: Array[Label] = r["fx"]
	for j: int in fx.size():
		fx[j].visible = j < lines.size()
		if j < lines.size():
			fx[j].text = lines[j]
	(r["cap"] as Label).visible = not on
	if party:
		(r["title"] as Label).text = tr(Attributes.stat_name(stat))
		for l: Label in fx:
			l.visible = false


## Qué mejora el atributo, en una línea (la Agilidad nombra el dash recién cuando se aprende).
func _desc_key(stat: String) -> String:
	var key: String = "ATTR_DESC_" + stat.to_upper()
	if stat == "agilidad" and Progress.has_skill("dash"):
		key += "_DASH"
	return key


## Los efectos de subir un punto: "Daño +9% → +12%" (con lo que ya sumen las bendiciones) o "(tope)".
static func preview_lines(stat: String, from_n: int = -1) -> Array[String]:
	var out: Array[String] = []
	var n: int = int(Progress.spent.get(stat, 0)) if from_n < 0 else from_n
	for e: Dictionary in Attributes.effects(stat):
		var key: String = str(e["clave"])
		var extra: float = Attributes.extra(key)
		var before: float = Attributes.value(key, n, extra)
		var after: float = Attributes.value(key, n + 1, extra)
		var label: String = TranslationServer.translate(str(e["texto"]))
		if is_equal_approx(before, after):
			out.append("%s  %s %s" % [label, Attributes.show(e, after), TranslationServer.translate("ATTR_AT_CAP")])
		else:
			out.append("%s  %s → %s" % [label, Attributes.show(e, before), Attributes.show(e, after)])
	return out


## Muestra antes → después en la fila de ese atributo (las otras se achican).
func preview(stat: String) -> void:
	if not Progress.can_spend(stat):
		return
	# Tocar otro "+" corta el festejo que quedaba (los números ya están en su valor).
	if _party != "":
		_counting.clear()
		_party = ""
	if pending != stat:
		pending = stat
		_sfx("menu_tab", 1.1)
	for s: String in Progress.STATS:
		_fill_row(s)
	_layout_rows(true)


func preview_text(stat: String) -> String:
	var out: PackedStringArray = []
	for l: Label in (_rows[stat]["fx"] as Array):
		if l.visible:
			out.append(l.text)
	return " | ".join(out)


func plus_button(stat: String) -> HoldButton:
	return _rows[stat]["plus"]


func row_panel(stat: String) -> Panel:
	return _rows[stat]["panel"]


## Alto de cada fila: llena (nombre y qué hace) o abierta (vista previa o festejo: un renglón por efecto). Las
## otras no se achican: con dos efectos todo entra igual sobre los totales.
func _row_height(stat: String) -> float:
	if pending != stat and _party != stat:
		return ROW_FULL
	return maxf(ROW_FULL, 28.0 + LINE_H * maxi(1, Attributes.effects(stat).size()) + 6.0)


func _layout_rows(animate: bool) -> void:
	if _row_tween:
		_row_tween.kill()
	if animate:
		_row_tween = create_tween().set_parallel().set_ignore_time_scale()
	var y: float = ROWS_Y
	for stat: String in Progress.STATS:
		var panel: Panel = _rows[stat]["panel"]
		var h: float = _row_height(stat)
		if animate:
			_row_tween.tween_property(panel, "position:y", y, 0.12).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			_row_tween.tween_property(panel, "size:y", h, 0.12).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		else:
			panel.position.y = y
			panel.size.y = h
		y += h + ROW_GAP


## Lo que ocupan las filas (para el test de que nada se encime).
func rows_bottom() -> float:
	var y: float = ROWS_Y
	for stat: String in Progress.STATS:
		y += _row_height(stat) + ROW_GAP
	return y - ROW_GAP


# --- Totales ---

func _fill_totals() -> void:
	UiKit.clear(_totals)
	var rows: Array[Dictionary] = totals(Progress.player_stats())
	var w: float = floorf((size.x - 6.0 * (rows.size() - 1)) / rows.size())
	for row: Dictionary in rows:
		var b := Button.new()
		b.name = "Total_" + str(row["id"])
		b.focus_mode = Control.FOCUS_ALL
		b.custom_minimum_size = Vector2(w, 30)
		var hole: StyleBoxTexture = MenuArt.style("hueco", 4)
		for st: String in ["normal", "hover", "disabled"]:
			b.add_theme_stylebox_override(st, hole)
		b.add_theme_stylebox_override("pressed", MenuArt.style("hueco_sel", 4))
		b.add_theme_stylebox_override("hover_pressed", MenuArt.style("hueco_sel", 4))
		b.add_theme_stylebox_override("focus", MenuArt.focus_style())
		var ic := UiKit.icon(MenuArt.icon_texture(TOTAL_ICONS[row["id"]]), 1)
		ic.position = Vector2(8, 7)
		ic.size = Vector2(16, 16)
		b.add_child(ic)
		var v := UiText.label(str(row["value"]), UiText.SIZE, UiKit.TEXT)
		v.name = "Value"
		v.position = Vector2(28, 6)
		v.size = Vector2(w - 34, 18)
		b.add_child(v)
		var id: String = row["id"]
		b.pressed.connect(func() -> void: detail_requested.emit("total:" + id))
		_totals.add_child(b)


## Los totales de verdad (lo que pasa en la pelea) y de dónde sale cada uno: id, label (clave), value y detail.
static func totals(st: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var tr_: Callable = func(k: String) -> String: return TranslationServer.translate(k)
	var per: int = Hearts.pieces_per_heart()
	var n: int = Progress.pieces_toward_next()
	out.append({"id": "corazones", "label": "BAG_STAT_HP", "value": str(int(st["corazones"])), "detail": tr_.call("TOOL_PIECES_LINE") % [n, per]})
	# Daño: el primer tajo del combo, con la espada y la Fuerza (y lo que sumen las bendiciones).
	var weapon: Dictionary = Progress.equipped_item("arma")
	var base: int = Progress.weapon_hit(weapon) if not weapon.is_empty() else int(CombatData.player()["attack"]["steps"][0]["damage"])
	var mult: float = float(st["fuerza"])
	var total: float = base * mult
	var wname: String = InventoryPanel.item_title(weapon) if not weapon.is_empty() else tr_.call("STAT_BARE_HANDS")
	out.append({"id": "dano", "label": "BAG_STAT_DMG", "value": Attributes.num(total), "detail": tr_.call("STAT_DMG_DETAIL") % [wname, base, Attributes.num(total - base), Attributes.percent(mult - 1.0)]})
	# Defensa: cuartos de corazón que resta cada golpe (la coraza más las bendiciones).
	var armor: Dictionary = Progress.equipped_item("armadura")
	var from_armor: int = int(Progress.item_stats(armor)["defensa"]) if not armor.is_empty() else 0
	var def_q: int = int(st["defensa"])
	var q_text: Callable = func(q: int) -> String: return Hearts.text(q * Hearts.QUARTER)
	out.append({"id": "defensa", "label": "BAG_STAT_DEF", "value": ("-" + q_text.call(def_q)) if def_q > 0 else "0", "detail": tr_.call("STAT_DEF_DETAIL") % [InventoryPanel.item_title(armor) if not armor.is_empty() else "-", q_text.call(from_armor), q_text.call(def_q - from_armor)]})
	# Velocidad: al caminar (y la de ataque, en el detalle).
	var walk: float = float(st["velocidad"])
	out.append({"id": "velocidad", "label": "BAG_STAT_SPEED", "value": Attributes.percent(walk, false), "detail": tr_.call("STAT_SPEED_DETAIL") % [Attributes.percent(walk - 1.0), Attributes.percent(float(st["ataque"]) - 1.0)]})
	# Suerte: la chance de crítico (y el botín, en el detalle).
	var crit: float = float(st["critico"])
	var crit_base: float = float(Attributes.effect("critico").get("base", 0.0))
	out.append({"id": "suerte", "label": "STAT_LUCK", "value": Attributes.percent(crit, false), "detail": tr_.call("STAT_LUCK_DETAIL") % [Attributes.percent(crit, false), Attributes.percent(crit_base, false), Attributes.percent(crit - crit_base), Attributes.percent(float(st["botin"]))]})
	return out


# --- El festejo de un punto ---

## Después de gastar: el punto (la estrella) salta de la cabecera al ícono del atributo; al llegar, la fila destella,
## los números suben contando, el personaje levanta los brazos y suena una nota que sube con cada punto. Mientras
## vuela, la fila ya muestra el valor de antes (no queda un renglón vacío).
func celebrate(stat: String, before_n: int) -> void:
	var r: Dictionary = _rows[stat]
	var panel: Panel = r["panel"]
	pending = ""
	_party = stat
	for s: String in Progress.STATS:
		_fill_row(s)
	_layout_rows(true)
	var star := UiKit.icon(MenuArt.icon_texture("estrella"), 2)
	star.name = "FlyingPoint"
	star.size = Vector2(32, 32)
	star.position = _points_icon.position
	star.z_index = 5
	add_child(star)
	# Al ícono de la fila (el hueco de 36 en 6, 6), con un saltito hacia la izquierda: no cruza ningún texto.
	var to: Vector2 = panel.position + Vector2(8, 8)
	var from: Vector2 = _points_icon.position
	var mid: Vector2 = from.lerp(to, 0.5) + Vector2(-22, -4)
	# Los valores suben contando (de lo que era a lo que es) desde que llega la estrella; hasta entonces, el de antes.
	_counting.clear()
	var effects: Array = Attributes.effects(stat)
	var t0: int = Time.get_ticks_msec() + roundi(FLIGHT * 1000.0)
	for j: int in effects.size():
		var e: Dictionary = effects[j]
		var key: String = str(e["clave"])
		var extra: float = Attributes.extra(key)
		_counting.append({"stat": stat, "j": j, "e": e, "from": Attributes.value(key, before_n, extra), "to": Attributes.value(key, before_n + 1, extra), "t0": t0, "label": TranslationServer.translate(str(e["texto"]))})
	var tw := create_tween().set_ignore_time_scale()
	tw.tween_method(func(k: float) -> void: star.position = _bezier(from, mid, to, k), 0.0, 1.0, FLIGHT).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		star.queue_free()
		_land(stat, before_n))


static func _bezier(a: Vector2, b: Vector2, c: Vector2, k: float) -> Vector2:
	return a.lerp(b, k).lerp(b.lerp(c, k), k).round()


func _land(stat: String, before_n: int) -> void:
	var r: Dictionary = _rows[stat]
	var flash: ColorRect = r["flash"]
	flash.color.a = 0.55
	var tw := create_tween().set_ignore_time_scale()
	tw.tween_property(flash, "color:a", 0.0, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	# El número de puntos salta y se pone dorado un momento.
	var cap: Label = r["cap"]
	cap.visible = true
	cap.text = "%d/%d" % [before_n + 1, Attributes.max_points()]
	cap.add_theme_color_override("font_color", UiKit.GOLD)
	var y0: float = cap.position.y
	var jump := create_tween().set_ignore_time_scale()
	jump.tween_property(cap, "position:y", y0 - 3.0, 0.06)
	jump.tween_property(cap, "position:y", y0, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	jump.tween_interval(0.5)
	jump.tween_callback(func() -> void:
		if is_instance_valid(cap):
			cap.add_theme_color_override("font_color", UiKit.MUTED)
			_fill_row(stat))
	stage.gesture()
	var step: int = SCALE_STEPS[clampi(before_n + 1, 0, SCALE_STEPS.size() - 1)]
	_sfx("nota", pow(2.0, step / 12.0))


## Lo que dura la cuenta de los valores y el vuelo de la estrella (segundos).
const COUNT_TIME: float = 0.45
const FLIGHT: float = 0.3


func _process(_delta: float) -> void:
	if _counting.is_empty():
		return
	var now: int = Time.get_ticks_msec()
	var done: bool = true
	for c: Dictionary in _counting:
		var t: float = float(now - int(c["t0"])) / 1000.0
		var k: float = clampf(t / COUNT_TIME, 0.0, 1.0)
		if t < COUNT_TIME + PARTY_HOLD:
			done = false
		var r: Dictionary = _rows[c["stat"]]
		var fx: Array[Label] = r["fx"]
		var j: int = int(c["j"])
		if j >= fx.size():
			continue
		var v: float = lerpf(float(c["from"]), float(c["to"]), k)
		# Si lo de antes y lo de después son enteros (en %), la cuenta también: sin "+11,1 %" de paso.
		var a: float = float(c["from"]) * 100.0
		var b: float = float(c["to"]) * 100.0
		if is_equal_approx(a, roundf(a)) and is_equal_approx(b, roundf(b)):
			v = roundf(v * 100.0) / 100.0
		fx[j].visible = true
		fx[j].text = "%s  %s" % [c["label"], Attributes.show(c["e"], v)]
		(r["desc"] as Label).visible = false
	if done:
		var stat: String = str(_counting[0]["stat"])
		_counting.clear()
		_party = ""
		_fill_row(stat)
		_layout_rows(true)


func counting() -> bool:
	return not _counting.is_empty()


func _sfx(id: String, pitch: float = 1.0) -> void:
	var audio: Node = get_node_or_null("/root/Audio")
	if audio:
		audio.call("play_sfx", id, pitch)


## Barra de experiencia: hueco oscuro, relleno celeste (el mismo del HUD) con brillo arriba.
class XpBar extends Control:
	var ratio: float = 0.0

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.08, 0.04, 0.07))
		draw_rect(Rect2(Vector2(1, 1), size - Vector2(2, 2)), Color(0.13, 0.09, 0.15))
		var w: float = floorf((size.x - 2.0) * clampf(ratio, 0.0, 1.0))
		if w > 0.0:
			draw_rect(Rect2(1, 1, w, size.y - 2), Color(0.32, 0.62, 0.88))
			draw_rect(Rect2(1, 1, w, 2), Color(0.62, 0.86, 1.0))
