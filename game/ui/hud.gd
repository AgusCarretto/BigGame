class_name Hud
extends CanvasLayer
## Arriba a la izquierda, un bloque chico sobre un fondo oscuro suave (se lee encima de cualquier cosa y no tapa
## la pelea): la vida (relleno rojo, franja clara que baja de a poco tras el daño y el número), el nivel con su
## barra fina de experiencia y el oro (guardado y, en verde, el de esta bajada). Nada más queda fijo: el nombre
## del personaje y el lugar aparecen un rato al llegar (arriba al centro) y se van. Los materiales no están en el
## HUD: se ven en la Bolsa. Todo el texto es de UiText (16 px).

const PAD: Vector2 = Vector2(6, 5)
const ORIGIN: Vector2 = Vector2(6, 6)
const BAR_SIZE: Vector2 = Vector2(96, 9)
const FILL: Color = Color(0.86, 0.22, 0.27)
const TRAIL: Color = Color(1.0, 0.85, 0.75)
const BACK: Color = Color(0.12, 0.08, 0.14, 0.9)
const FRAME: Color = Color(0.95, 0.88, 0.75)
const PANEL: Color = Color(0.05, 0.03, 0.07, 0.55)
const GOLD: Color = Color(1.0, 0.85, 0.35)
const RUN_GOLD: Color = Color(0.55, 1.0, 0.55)
const TRAIL_SPEED: float = 0.6 # fracción de la barra por segundo
const XP_FILL: Color = Color(0.45, 0.8, 1.0)
const COIN: Texture2D = preload("res://assets/propio/moneda.png")
## Cuánto se ve el cartel del lugar al llegar (segundos) y cuánto tarda en irse.
const PLACE_SHOW: float = 2.6
const PLACE_FADE: float = 0.6
const LINE: float = 17.0

var _hp: int = 1
var _clock: String = ""
var _clock_night: bool = false
var _max: int = 1
var _trail: float = 1.0
var _banked: int = 0
var _run: int = 0
var _place: String = ""
var _hero_name: String = ""
var _place_t: float = 0.0
var _gold_pop: float = 0.0
var _level: int = 1
var _xp_frac: float = 0.0
var _xp_shown: float = 0.0
var _level_pop: float = 0.0
var _draw: Control
## El cartel de llegada va en su propio lienzo: no se vuelve transparente con el HUD.
var _banner: Control
## R2.4: monedas que vuelan al contador (posición de pantalla de salida, valor y reloj real de salida). El número
## de la bajada (+N) sube recién cuando llegan, de a poco.
signal coin_landed(value: int)
const COIN_FLY: float = 0.42
var _flying: Array[Dictionary] = []
var _in_flight: int = 0
var _run_shown: float = 0.0
var _coin_at: Vector2 = Vector2(14, 50)
var _font: Font
## Llaves del piso (solo en la mazmorra): chicas (ícono y número) y la grande (si la tenés).
var _keys: int = -1
## Bendiciones del altar que tenés en esta bajada (íconos a la derecha del nivel).
var _blessings: Array = []
var _big_key: bool = false
var _big_slot: bool = false
## "Ahora: …" (Story), chico y discreto debajo del bloque, con la aguja de la Brújula de Alma si ya la tenés.
var _goal: String = ""
var _goal_pop: float = 0.0
var _compass_on: bool = false
var _compass_angle: float = 0.0
var _needle: float = 0.0
var _needle_t: float = 0.0
## R2.2: si algo importante del mundo (el jugador, un enemigo, algo que se usa, la estatua) queda debajo del HUD o
## de los botones de arriba, se vuelven casi transparentes para que se lea lo de abajo.
const SEE_THROUGH: float = 0.3
## Cartel de llegada: abajo al centro, lejos del HUD, del aviso y de los carteles del mundo de arriba.
const BANNER_BOTTOM: float = 52.0
var _see_through: float = 1.0
const GOAL_TEXT: Color = Color(0.93, 0.89, 0.8)
const COMPASS_R: float = 6.0


func _ready() -> void:
	layer = 4
	add_to_group(&"hud")
	_draw = Control.new()
	_draw.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_draw.set_anchors_preset(Control.PRESET_FULL_RECT)
	_draw.draw.connect(_on_draw)
	add_child(_draw)
	_banner = Control.new()
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.set_anchors_preset(Control.PRESET_FULL_RECT)
	_banner.draw.connect(_on_draw_banner)
	add_child(_banner)
	_font = UiText.font()


func bind(player: Player) -> void:
	player.hp_changed.connect(_on_hp)
	_on_hp(player.get_health().hp, player.get_health().max_hp)
	_trail = float(_hp) / _max


func shown_hp() -> int:
	return _hp


func set_gold(banked: int, run: int) -> void:
	if banked + run > _banked + _run and _in_flight == 0:
		_gold_pop = 1.0
	_banked = banked
	_run = run


## Las llaves del piso actual al lado del oro; keys < 0 las esconde (fuera de la mazmorra).
func set_blessings(ids: Array) -> void:
	_blessings = ids.duplicate()


func shown_blessings() -> Array:
	return _blessings


func _blessings_width() -> float:
	return 0.0 if _blessings.is_empty() else 6.0 + _blessings.size() * 11.0


## R2.2: las chicas con su número y, aparte, el lugar de la llave grande (apagado hasta tenerla) si el piso tiene una.
func set_keys(keys: int, big: bool, big_slot: bool = false) -> void:
	_keys = keys
	_big_key = big
	_big_slot = big_slot or big


func shown_keys() -> int:
	return _keys


func _keys_width() -> float:
	if _keys < 0:
		return 0.0
	return 12 + 9 + _w("×%d" % _keys) + (18.0 if _big_slot else 0.0)


func shown_gold() -> int:
	return _banked + _run


## R2.4: una moneda levantada en `from` (pantalla) vuela hasta el contador. El oro ya se sumó en Progress: lo que
## espera es el número del HUD.
func fly_coin(from: Vector2, value: int) -> void:
	_in_flight += value
	_flying.append({"from": from, "value": value, "t0": Time.get_ticks_msec(), "side": randf_range(-1.0, 1.0)})


## Monedas en el aire (para los tests).
func coins_flying() -> int:
	return _flying.size()


## El número de la bajada como se ve ahora (sube de a poco).
func run_gold_shown() -> int:
	return roundi(_run_shown)


func _tick_coins(delta: float) -> void:
	var now: int = Time.get_ticks_msec()
	for c: Dictionary in _flying.duplicate():
		if float(now - int(c["t0"])) / 1000.0 >= COIN_FLY:
			_flying.erase(c)
			_in_flight = maxi(0, _in_flight - int(c["value"]))
			_gold_pop = 1.0
			coin_landed.emit(int(c["value"]))
	var target: float = float(maxi(0, _run - _in_flight))
	if target < _run_shown:
		_run_shown = target
	else:
		_run_shown = move_toward(_run_shown, target, maxf(25.0, (target - _run_shown) * 8.0) * delta)


func _draw_coins() -> void:
	var now: int = Time.get_ticks_msec()
	for c: Dictionary in _flying:
		var k: float = clampf(float(now - int(c["t0"])) / 1000.0 / COIN_FLY, 0.0, 1.0)
		var e: float = k * k
		# Sale hacia arriba y a un costado y cae en curva sobre la moneda del contador.
		var from: Vector2 = c["from"]
		var mid: Vector2 = from.lerp(_coin_at, 0.35) + Vector2(float(c["side"]) * 30.0, -40.0)
		var at: Vector2 = from.lerp(mid, e).lerp(mid.lerp(_coin_at, e), e)
		var size: float = lerpf(10.0, 8.0, e)
		_banner.draw_texture_rect_region(COIN, Rect2((at - Vector2(size, size) / 2.0).round(), Vector2(size, size)), Rect2(0, 0, 10, 10))


## La hora de la región ("08:00"); vacía en interiores y en la mazmorra. De noche, en azul.
func set_clock(text: String, is_night: bool) -> void:
	_clock = text
	_clock_night = is_night


func clock_text() -> String:
	return _clock


func set_hero_name(text: String) -> void:
	_hero_name = text


## El lugar actual; si cambió, aparece el cartel de llegada.
func set_place(text: String) -> void:
	if text != _place:
		_place_t = PLACE_SHOW + PLACE_FADE
	_place = text


func set_xp(level: int, frac: float) -> void:
	if level > _level:
		_level_pop = 1.0
		_xp_shown = 0.0
	_level = level
	_xp_frac = clampf(frac, 0.0, 1.0)


func shown_level() -> int:
	return _level


func shown_hero_name() -> String:
	return _hero_name


func shown_place() -> String:
	return _place


## La línea "Ahora:" del HUD (el texto corto del objetivo; "" la esconde).
func set_goal(text: String) -> void:
	_goal = text


func shown_goal() -> String:
	return _goal


## El objetivo cambió: la línea destella un momento.
func flash_goal() -> void:
	_goal_pop = 1.0


## La aguja de la brújula: apunta en angle (radianes, como Vector2.angle()) hacia el objetivo de la superficie.
func set_compass(on: bool, angle: float) -> void:
	if on and not _compass_on:
		_needle = angle
	_compass_on = on
	_compass_angle = angle


func compass_visible() -> bool:
	return _compass_on and _goal != ""


## Lo que ocupa la línea "Ahora:" (vacío si no hay).
func goal_rect() -> Rect2:
	if _goal == "":
		return Rect2()
	var top: Rect2 = screen_rect()
	var x0: float = (COMPASS_R * 2.0 + 6.0) if _compass_on else 0.0
	return Rect2(Vector2(ORIGIN.x, top.end.y + 2), Vector2(PAD.x * 2 + x0 + _w(_goal), LINE + 4))


## Si el cartel de llegada ("Agus · Piso 3") se está viendo.
func place_banner_visible() -> bool:
	return _place_t > 0.0


## Lo que ocupa el bloque fijo en pantalla (para que nada se le encime).
func screen_rect() -> Rect2:
	var w: float = BAR_SIZE.x + 8 + _w("%d/%d" % [_max, _max])
	w = maxf(w, BAR_SIZE.x + 8 + _w(tr("LEVEL_SHORT") % _level) + _blessings_width())
	w = maxf(w, 14 + _w(str(_banked)) + (6 + _w("+%d" % _run) if _run > 0 else 0.0) + (12 + _w(_clock) if _clock != "" else 0.0) + _keys_width())
	return Rect2(ORIGIN, Vector2(w + PAD.x * 2, LINE * 3 + PAD.y * 2 - 2))


## Si un rectángulo de pantalla queda debajo de la interfaz fija (el bloque del HUD, el cartel de llegada mientras
## se ve, los botones de arriba). Los textos del mundo (carteles, frases) se desvanecen ahí para no encimarse.
func covers(r: Rect2) -> bool:
	if r.intersects(screen_rect()) or (_goal != "" and r.intersects(goal_rect())) or (place_banner_visible() and r.intersects(banner_rect())):
		return true
	for b: Control in get_tree().get_nodes_in_group(&"top_buttons"):
		if b.is_visible_in_tree() and r.intersects(b.get_global_rect()):
			return true
	for tc: Node in get_tree().get_nodes_in_group(&"touch_controls"):
		if (tc as CanvasLayer).visible:
			for br: Rect2 in (tc as TouchControls).button_rects().values():
				if r.intersects(br):
					return true
	return false


## Para textos del mundo: la opacidad que les toca este cuadro (desaparecen del todo debajo de la interfaz fija:
## el HUD, el cartel de llegada, Bolsa, Menú y los botones táctiles).
static func fade_under_ui(item: Control, delta: float) -> void:
	var hud: Node = item.get_tree().get_first_node_in_group(&"hud")
	if hud == null:
		return
	var xf: Transform2D = item.get_global_transform_with_canvas()
	var r := Rect2(xf * Vector2.ZERO, item.size * xf.get_scale())
	var target: float = 0.0 if hud.covers(r) else 1.0
	item.modulate.a = move_toward(item.modulate.a, target, delta * 6.0)


## Lo que ocupa el cartel de llegada mientras se ve.
func banner_rect() -> Rect2:
	var t: String = _banner_text()
	var w: float = _w(t)
	return Rect2(Vector2(320 - w / 2.0 - 8, 360 - BANNER_BOTTOM), Vector2(w + 16, LINE + 8))


func _on_hp(hp: int, max_hp: int) -> void:
	_hp = hp
	_max = maxi(1, max_hp)


func _process(delta: float) -> void:
	var target: float = float(_hp) / _max
	_trail = target if _trail < target else move_toward(_trail, target, TRAIL_SPEED * delta)
	_gold_pop = move_toward(_gold_pop, 0.0, delta * 4.0)
	_tick_coins(delta)
	_level_pop = move_toward(_level_pop, 0.0, delta * 1.5)
	_xp_shown = move_toward(_xp_shown, _xp_frac, delta * 1.5)
	_place_t = maxf(0.0, _place_t - delta)
	_goal_pop = move_toward(_goal_pop, 0.0, delta * 0.8)
	# La aguja gira con un poco de inercia y tiembla apenas, como una brújula de verdad.
	_needle_t += delta
	_needle = lerp_angle(_needle, _compass_angle + sin(_needle_t * 2.3) * 0.05, minf(1.0, delta * 6.0))
	_fade_over_world(delta)
	_draw.queue_redraw()
	_banner.queue_redraw()


## Lo importante del mundo, en rectángulos de pantalla: el jugador, los enemigos y lo que se usa (con su altura,
## hasta el globito: la estatua entera, un NPC con la cabeza).
func important_rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for n: Node in get_tree().get_nodes_in_group(&"player") + get_tree().get_nodes_in_group(&"enemies"):
		if n is Node2D and (n as Node2D).is_visible_in_tree():
			var o: Vector2 = (n as Node2D).get_global_transform_with_canvas().origin
			out.append(Rect2(o + Vector2(-14, -44), Vector2(28, 48)))
	for n: Node in get_tree().get_nodes_in_group(&"interactables"):
		var it := n as Interactable
		if it and it.enabled and it.is_visible_in_tree():
			var o: Vector2 = it.get_global_transform_with_canvas().origin
			var h: float = maxf(24.0, -it.bubble_offset.y)
			out.append(Rect2(o + Vector2(-16, -h), Vector2(32, h + 4)))
	return out


func see_through() -> float:
	return _see_through


func _fade_over_world(delta: float) -> void:
	var block: Rect2 = screen_rect()
	if _goal != "":
		block = block.merge(goal_rect())
	var rects: Array[Rect2] = important_rects()
	var under: bool = rects.any(func(r: Rect2) -> bool: return r.intersects(block))
	_see_through = move_toward(_see_through, SEE_THROUGH if under else 1.0, delta * 5.0)
	_draw.modulate.a = _see_through
	for b: Control in get_tree().get_nodes_in_group(&"top_buttons"):
		if not b.is_visible_in_tree():
			continue
		var br: Rect2 = b.get_global_rect()
		var hit: bool = rects.any(func(r: Rect2) -> bool: return r.intersects(br))
		var a: float = move_toward(b.modulate.a, SEE_THROUGH if hit else 1.0, delta * 5.0)
		b.modulate.a = a


func _w(s: String) -> float:
	return _font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, UiText.SIZE).x


func _text(pos: Vector2, s: String, color: Color) -> void:
	_draw.draw_string_outline(_font, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, UiText.SIZE, 4, UiText.OUTLINE)
	_draw.draw_string(_font, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, UiText.SIZE, color)


func _banner_text() -> String:
	return _place if _hero_name == "" else "%s · %s" % [_hero_name, _place]


func _on_draw() -> void:
	_draw.draw_rect(screen_rect(), PANEL)
	var p: Vector2 = ORIGIN + PAD
	# Vida: barra y número a la derecha.
	var r := Rect2(p + Vector2(0, 3), BAR_SIZE)
	_draw.draw_rect(r.grow(1), FRAME)
	_draw.draw_rect(r, BACK)
	_draw.draw_rect(Rect2(r.position, Vector2(r.size.x * _trail, r.size.y)), TRAIL)
	_draw.draw_rect(Rect2(r.position, Vector2(r.size.x * float(_hp) / _max, r.size.y)), FILL)
	_draw.draw_rect(Rect2(r.position, Vector2(r.size.x * float(_hp) / _max, 2)), Color(1, 1, 1, 0.25))
	_text(p + Vector2(BAR_SIZE.x + 8, 12), "%d/%d" % [_hp, _max], Color.WHITE)
	# Nivel: barra fina de experiencia y "Nv 4" (destella al subir).
	var y2: float = p.y + LINE
	var xr := Rect2(Vector2(p.x, y2 + 6), Vector2(BAR_SIZE.x, 3))
	_draw.draw_rect(xr.grow(1), BACK)
	_draw.draw_rect(Rect2(xr.position, Vector2(xr.size.x * _xp_shown, xr.size.y)), XP_FILL.lerp(Color.WHITE, _level_pop))
	_text(Vector2(p.x + BAR_SIZE.x + 8, y2 + 12), tr("LEVEL_SHORT") % _level, XP_FILL.lerp(GOLD, _level_pop))
	var bx: float = p.x + BAR_SIZE.x + 8 + _w(tr("LEVEL_SHORT") % _level) + 6.0 + 5.0
	for id: String in _blessings:
		Blessings.draw_icon(_draw, Vector2(bx, y2 + 7), id, 9.0)
		bx += 11.0
	# Oro: moneda, guardado y (si hay) lo de esta bajada en verde. Salta un poco al sumar.
	var gy: float = p.y + LINE * 2 + 12 - _gold_pop * 2.0
	_draw.draw_texture_rect_region(COIN, Rect2(Vector2(p.x, gy - 10), Vector2(10, 10)), Rect2(0, 0, 10, 10))
	_coin_at = Vector2(p.x + 5, gy - 5)
	var gold_text := str(_banked)
	_text(Vector2(p.x + 14, gy), gold_text, GOLD)
	var gx: float = p.x + 14 + _w(gold_text)
	if _run > 0:
		_text(Vector2(p.x + 20 + _w(gold_text), gy), "+%d" % roundi(_run_shown), RUN_GOLD)
		gx = p.x + 20 + _w(gold_text) + _w("+%d" % _run)
	if _keys >= 0:
		gx += 12
		_draw.draw_texture(DungeonBits.key_texture(false), Vector2(gx, gy - 11 + _gold_pop * 2.0))
		_text(Vector2(gx + 9, gy + _gold_pop * 2.0), "×%d" % _keys, Color(0.92, 0.92, 0.95))
		gx += 9 + _w("×%d" % _keys)
		if _big_slot:
			# La grande va aparte, con un separador; sin tenerla, la silueta apagada.
			_draw.draw_rect(Rect2(gx + 4, gy - 11, 1, 11), Color(1, 1, 1, 0.25))
			_draw.draw_texture(DungeonBits.key_texture(true), Vector2(gx + 8, gy - 13 + _gold_pop * 2.0), Color.WHITE if _big_key else Color(0.3, 0.3, 0.35, 0.6))
			gx += 18
	if _clock != "":
		_text(Vector2(maxf(gx + 12, p.x + BAR_SIZE.x + 8), gy + _gold_pop * 2.0), _clock, Color(0.7, 0.78, 1.0) if _clock_night else Color(1.0, 0.93, 0.75))
	_draw_goal()


## Cartel de llegada: nombre y lugar, abajo al centro, y se va solo.
func _on_draw_banner() -> void:
	_draw_coins()
	if _place_t > 0.0 and _place != "":
		var a: float = clampf(_place_t / PLACE_FADE, 0.0, 1.0)
		var br: Rect2 = banner_rect()
		_banner.draw_rect(br, Color(PANEL, PANEL.a * a))
		var x: float = br.position.x + 8
		var by: float = br.position.y + 16
		if _hero_name != "":
			for part: Array in [[_hero_name, GOLD], [" · ", Color(0.7, 0.66, 0.6)]]:
				_text_a(Vector2(x, by), part[0], part[1], a, _banner)
				x += _w(part[0])
		_text_a(Vector2(x, by), _place, Color(0.95, 0.92, 0.85), a, _banner)


func _draw_goal() -> void:
	if _goal == "":
		return
	var gr: Rect2 = goal_rect()
	_draw.draw_rect(gr, Color(PANEL, PANEL.a * 0.8))
	var x: float = gr.position.x + PAD.x
	if _compass_on:
		var c := Vector2(x + COMPASS_R, gr.position.y + gr.size.y / 2.0)
		_draw.draw_circle(c, COMPASS_R + 1.0, Color(0.16, 0.1, 0.06))
		_draw.draw_circle(c, COMPASS_R, Color(0.72, 0.55, 0.3))
		_draw.draw_circle(c, COMPASS_R - 1.5, Color(0.95, 0.9, 0.78))
		var tip: Vector2 = Vector2.from_angle(_needle) * (COMPASS_R - 1.5)
		var side: Vector2 = tip.orthogonal().normalized() * 1.6
		_draw.draw_colored_polygon(PackedVector2Array([c + tip, c + side, c - side]), Color(0.85, 0.2, 0.18))
		_draw.draw_colored_polygon(PackedVector2Array([c - tip * 0.7, c + side, c - side]), Color(0.3, 0.32, 0.4))
		_draw.draw_circle(c, 1.0, Color(0.2, 0.14, 0.08))
		x += COMPASS_R * 2.0 + 6.0
	_text(Vector2(x, gr.position.y + 15), _goal, GOAL_TEXT.lerp(GOLD, _goal_pop))


func _text_a(pos: Vector2, s: String, color: Color, a: float, on: Control = null) -> void:
	var c: Control = on if on else _draw
	c.draw_string_outline(_font, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, UiText.SIZE, 4, Color(UiText.OUTLINE, a))
	c.draw_string(_font, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, UiText.SIZE, Color(color, a))
