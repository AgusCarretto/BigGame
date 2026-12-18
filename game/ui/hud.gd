class_name Hud
extends CanvasLayer
## Arriba a la izquierda, un bloque chico sobre un fondo oscuro suave (se lee encima de cualquier cosa y no tapa
## la pelea). R3.9a: a la izquierda, el retrato del personaje (HudPortrait: abre la pantalla de personaje y lleva
## "+N" si hay puntos); a la derecha, los corazones al doble (R3.7a: partidos en cuartos, hasta dos filas de diez;
## destellan al perder un cuarto, saltan al curar, brillan al completarse, uno nuevo aparece con chispas y con un
## corazón o menos el último late) y, debajo y en segundo plano (colores apagados), el nivel con su barra fina, el oro
## (guardado y, en verde, el de esta bajada), las llaves y la hora. Nada más queda fijo: el nombre del personaje y el
## lugar aparecen un rato al llegar (abajo al centro) y se van. Los materiales no están en el HUD: se ven en la
## Bolsa. Todo el texto es de UiText (16 px).

signal portrait_pressed

const PAD: Vector2 = Vector2(4, 3)
const ORIGIN: Vector2 = Vector2(6, 6)
const BAR_SIZE: Vector2 = Vector2(30, 3)
const BACK: Color = Color(0.12, 0.08, 0.14, 0.9)
## R3.9a: los corazones (12×10) se dibujan al doble, con dos píxeles de aire; diez por fila.
const HEART_SCALE: int = 2
const HEART_STEP: Vector2i = Vector2i(26, 22)
const HEARTS_PER_ROW: int = 10
## Aire entre el retrato y los corazones, y entre los corazones y la fila de abajo.
const PORTRAIT_GAP: float = 6.0
const INFO_GAP: float = 3.0
## R3.9a: el nivel, el oro, las llaves y la hora van en segundo plano: colores apagados y un poco transparentes.
const INFO_ALPHA: float = 1.0
const INFO_LEVEL: Color = Color(0.62, 0.74, 0.88)
const INFO_GOLD: Color = Color(0.9, 0.79, 0.5)
## Duración (s) de cada animación de los corazones.
const LOST_TIME: float = 0.45
const GAIN_TIME: float = 0.3
const FULL_TIME: float = 0.7
const NEW_TIME: float = 1.2
## Latido con un corazón o menos: lub-dub cada BEAT s.
const BEAT: float = 0.9
const PANEL: Color = Color(0.05, 0.03, 0.07, 0.55)
const GOLD: Color = Color(1.0, 0.85, 0.35)
const RUN_GOLD: Color = Color(0.55, 1.0, 0.55)
const XP_FILL: Color = Color(0.45, 0.8, 1.0)
const COIN: Texture2D = preload("res://assets/propio/moneda.png")
## Cuánto se ve el cartel del lugar al llegar (segundos) y cuánto tarda en irse.
const PLACE_SHOW: float = 2.6
const PLACE_FADE: float = 0.6
const LINE: float = 17.0
## R3.8a: el borde del bloque y el aire entre lo último de la fila del oro y la hora.
const FRAME: Color = Color(0.95, 0.85, 0.6, 0.22)
const CLOCK_GAP: float = 12.0

var _hp: int = 1
## R3.7a: corazones que tenés (vida máxima / 20) y cuartos de ahora; por corazón, sus animaciones en curso.
var _hearts: int = 0
var _q: int = 0
var _heart_fx: Array[Dictionary] = []
var _beat_t: float = 0.0
var _bound: bool = false
var _clock: String = ""
var _clock_night: bool = false
var _max: int = 1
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
var _points: int = 0
## R3.9b: puntos que todavía vienen volando al retrato (el "+N" los muestra recién al llegar).
var points_lag: int = 0
## R3.9b: durante el festejo de un corazón el HUD no sigue a la vida: la guarda y la muestra paso a paso.
var _held: bool = false
var _pending: Vector2i = Vector2i(-1, -1)
var _draw: Control
## El cartel de llegada va en su propio lienzo: no se vuelve transparente con el HUD.
var _banner: Control
## R3.9a: el retrato (botón) a la izquierda del bloque.
var portrait: HudPortrait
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
## R3.6a: 0,3 dejaba el nivel, el oro, las llaves y la hora ilegibles (ojos nuevos R3): ahora 0,6.
const SEE_THROUGH: float = 0.6
## R2.5: la vida y "Ahora:" van en su propio lienzo (_vital) y nunca bajan de esta opacidad.
const VITAL_MIN: float = 0.8
## Cartel de llegada: abajo al centro, lejos del HUD, del aviso y de los carteles del mundo de arriba.
const BANNER_BOTTOM: float = 52.0
var _see_through: float = 1.0
var _vital: Control
## R2.5: el "+N" de la bajada se explica la primera vez que aparece (Progress.seen).
var _run_hint: float = 0.0
var _run_hint_ms: int = 0
## Dónde empieza la bolsita del "+N" (para el piquito de la explicación).
var _run_tag_x: float = 0.0
const POUCH_W: float = 10.0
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
	_vital = Control.new()
	_vital.name = "Vital"
	_vital.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vital.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vital.draw.connect(_on_draw_vital)
	add_child(_vital)
	_banner = Control.new()
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.set_anchors_preset(Control.PRESET_FULL_RECT)
	_banner.draw.connect(_on_draw_banner)
	add_child(_banner)
	_font = UiText.font()
	portrait = HudPortrait.new()
	add_child(portrait)
	portrait.position = portrait_rect().position
	portrait.pressed.connect(func() -> void: portrait_pressed.emit())


func bind(player: Player) -> void:
	_held = false
	_pending = Vector2i(-1, -1)
	player.hp_changed.connect(_on_hp)
	_bound = false
	_on_hp(player.get_health().hp, player.get_health().max_hp)
	_bound = true


func shown_hp() -> int:
	return _hp


## Corazones que muestra el HUD (R3.7a).
func shown_hearts() -> int:
	return _hearts


## Cuartos llenos que muestra el HUD.
func shown_quarters() -> int:
	return _q


## Cuartos del corazón i (0..4).
func heart_quarters(i: int) -> int:
	return clampi(_q - i * Hearts.PER_HEART, 0, Hearts.PER_HEART)


## Las animaciones que tiene en curso el corazón i: "perdio", "curo", "lleno", "nuevo" (segundos que les quedan).
func heart_fx(i: int) -> Dictionary:
	return _heart_fx[i] if i >= 0 and i < _heart_fx.size() else {}


## Si late el último corazón (con un corazón o menos).
func beating() -> bool:
	return _q > 0 and _q <= Hearts.PER_HEART


## R3.9b: congela los corazones como se ven (el festejo de un corazón nuevo los cambia paso a paso).
func hold_hearts() -> void:
	_held = true


func hearts_held() -> bool:
	return _held


## El lugar del corazón nuevo aparece (vacío, con su aro).
func reveal_heart() -> void:
	while _heart_fx.size() < _hearts + 1:
		_heart_fx.append({})
	_heart_fx[_hearts]["nuevo"] = NEW_TIME
	_hearts += 1


## El corazón i se llena (con su brillo).
func fill_heart(i: int) -> void:
	if i < 0 or i >= _hearts:
		return
	var before: int = heart_quarters(i)
	_q = maxi(_q, (i + 1) * Hearts.PER_HEART)
	if before < Hearts.PER_HEART:
		_heart_fx[i]["curo"] = GAIN_TIME
	_heart_fx[i]["lleno"] = FULL_TIME


## Suelta los corazones: muestra la vida de verdad (hp y max_hp, o la que llegó mientras estaban congelados).
func release_hearts(hp: int = -1, max_hp: int = -1) -> void:
	if not _held:
		return
	_held = false
	var p: Vector2i = Vector2i(hp, max_hp) if hp >= 0 else _pending
	_pending = Vector2i(-1, -1)
	if p.x >= 0:
		_on_hp(p.x, p.y)


## R3.9a: dónde va el retrato (pantalla), sin el área de toque de más.
func portrait_rect() -> Rect2:
	return Rect2(ORIGIN + PAD, Vector2(HudPortrait.SIZE, HudPortrait.SIZE))


## Dónde empiezan los corazones (a la derecha del retrato).
func _hearts_origin() -> Vector2:
	var pr: Rect2 = portrait_rect()
	return Vector2(pr.end.x + PORTRAIT_GAP, pr.position.y + 1)


## Dónde se dibuja el corazón i (pantalla), ya al doble.
func heart_rect(i: int) -> Rect2:
	var p: Vector2 = _hearts_origin()
	return Rect2(p + Vector2((i % HEARTS_PER_ROW) * HEART_STEP.x, (i / HEARTS_PER_ROW) * HEART_STEP.y), Vector2(HeartArt.W, HeartArt.H) * HEART_SCALE)


## Filas de corazones (1 o 2).
func _heart_rows() -> int:
	return maxi(1, ceili(float(_hearts) / HEARTS_PER_ROW))


## La línea de base del texto de la fila de abajo (nivel, oro y hora).
func _info_y() -> float:
	return _hearts_origin().y + _heart_rows() * HEART_STEP.y - (HEART_STEP.y - HeartArt.H * HEART_SCALE) + INFO_GAP + 12.0


func _hearts_width() -> float:
	return mini(maxi(_hearts, 1), HEARTS_PER_ROW) * HEART_STEP.x - (HEART_STEP.x - HeartArt.W * HEART_SCALE)


func set_gold(banked: int, run: int) -> void:
	if banked + run > _banked + _run and _in_flight == 0:
		_gold_pop = 1.0
	_banked = banked
	_run = run


## R2.5: la primera vez que se ve el "+N" (cuando llega la moneda), una línea corta debajo lo explica. Una vez por
## partida (Progress.story["visto_oro_bajada"]).
const RUN_HINT_TIME: float = 6.0
const RUN_HINT_KEY: String = "visto_oro_bajada"


func run_hint_visible() -> bool:
	return _run_hint > 0.0


## En reloj real: la cámara lenta o la pausa del golpe no la estiran.
func _tick_run_hint() -> void:
	var now: int = Time.get_ticks_msec()
	var real: float = clampf(float(now - _run_hint_ms) / 1000.0, 0.0, 0.25)
	_run_hint_ms = now
	_run_hint = maxf(0.0, _run_hint - real)
	# R3.6a: sin oro de bajada (ya se guardó al salir) la explicación no corresponde.
	if _run <= 0:
		_run_hint = 0.0
	if _run > 0 and roundi(_run_shown) > 0 and not bool(Progress.story.get(RUN_HINT_KEY, false)):
		Progress.story[RUN_HINT_KEY] = true
		_run_hint = RUN_HINT_TIME


## Lo que el aviso de arriba (Toast) tiene que esquivar: "Ahora:" y, mientras se ve, la línea del "+N".
func avoid_rect() -> Rect2:
	var r: Rect2 = goal_rect()
	if run_hint_visible():
		r = r.merge(run_hint_rect()) if r.has_area() else run_hint_rect()
	return r


## Dónde está la línea que explica el "+N" (debajo de "Ahora:" o del bloque).
func run_hint_rect() -> Rect2:
	var below: Rect2 = goal_rect() if _goal != "" else screen_rect()
	return Rect2(Vector2(ORIGIN.x, below.end.y + 6), Vector2(_w(tr("RUN_GOLD_HINT")) + PAD.x * 2, LINE + 4))


func _draw_run_hint() -> void:
	if _run_hint <= 0.0:
		return
	var a: float = clampf(_run_hint / 0.5, 0.0, 1.0) * clampf((RUN_HINT_TIME - _run_hint) / 0.25, 0.0, 1.0)
	var r: Rect2 = run_hint_rect()
	var c: Control = _banner
	c.draw_rect(r, Color(PANEL, 0.85 * a))
	# Piquito hacia el "+N".
	var tx: float = roundf(_run_tag_x + (POUCH_W + _w("+%d" % _run)) / 2.0)
	c.draw_colored_polygon(PackedVector2Array([Vector2(tx - 4, r.position.y), Vector2(tx + 4, r.position.y), Vector2(tx, r.position.y - 5)]), Color(PANEL, 0.85 * a))
	_text_a(r.position + Vector2(PAD.x, 15), tr("RUN_GOLD_HINT"), RUN_GOLD, a, c)


## Bolsita verde al lado del "+N": el oro que llevás encima en esta bajada.
func _draw_pouch_on(c: Control, at: Vector2) -> void:
	var o := Color(0.08, 0.12, 0.06)
	var g := RUN_GOLD.darkened(0.25)
	c.draw_rect(Rect2(at + Vector2(1, 2), Vector2(6, 6)), o)
	c.draw_rect(Rect2(at + Vector2(0, 4), Vector2(8, 4)), o)
	c.draw_rect(Rect2(at + Vector2(2, 0), Vector2(4, 3)), o)
	c.draw_rect(Rect2(at + Vector2(1, 4), Vector2(6, 3)), g)
	c.draw_rect(Rect2(at + Vector2(2, 3), Vector2(4, 1)), g)
	c.draw_rect(Rect2(at + Vector2(3, 1), Vector2(2, 1)), RUN_GOLD)
	c.draw_rect(Rect2(at + Vector2(2, 4), Vector2(1, 1)), RUN_GOLD)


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


## R3.9a: los puntos para repartir ("+N" en el retrato).
func set_points(points: int) -> void:
	_points = points


func shown_points() -> int:
	return _points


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
	var x0: float = COMPASS_R * 2.0 + 6.0
	return Rect2(Vector2(ORIGIN.x, top.end.y + 2), Vector2(PAD.x * 2 + x0 + _w(_goal), LINE + 4))


## Si el cartel de llegada ("Agus · Piso 3") se está viendo.
func place_banner_visible() -> bool:
	return _place_t > 0.0


## Lo que ocupa cada fila del bloque desde el borde de adentro del marco (con el retrato y su aire): los corazones;
## abajo, en una sola fila, el nivel (con su barra y las bendiciones), el oro (guardado, el de la bajada y las llaves)
## y la hora a la derecha. El marco abarca la más ancha.
func row_widths() -> Dictionary:
	var left: float = _hearts_origin().x - ORIGIN.x - PAD.x
	return {
		"corazones": left + _hearts_width(),
		"abajo": left + _info_width(),
	}


## La fila de abajo: "Nv 6", la barra, las bendiciones, la moneda con el oro, el "+N", las llaves y la hora.
func _info_width() -> float:
	var w: float = _w(tr("LEVEL_SHORT") % _level) + 4 + BAR_SIZE.x + _blessings_width()
	w += 10 + 14 + _w(str(_banked)) + (POUCH_W + 6 + _w("+%d" % _run) if _run > 0 else 0.0) + _keys_width()
	return w + (CLOCK_GAP + _w(_clock) if _clock != "" else 0.0)


## Lo que ocupa el bloque fijo en pantalla (para que nada se le encime). Todo lo de adentro entra en el marco.
func screen_rect() -> Rect2:
	var w: float = 0.0
	for v: float in row_widths().values():
		w = maxf(w, v)
	var bottom: float = maxf(portrait_rect().end.y, _info_y() + 3.0) + PAD.y
	return Rect2(ORIGIN, Vector2(w + PAD.x * 2, bottom - ORIGIN.y))


## R3.8a: dónde va la hora (pantalla): en la fila de abajo, contra el borde derecho del marco. Vacío sin hora.
func clock_rect() -> Rect2:
	if _clock == "":
		return Rect2()
	var r: Rect2 = screen_rect()
	var gy: float = _info_y()
	return Rect2(Vector2(r.end.x - PAD.x - _w(_clock), gy - 12), Vector2(_w(_clock), 14))


## Si un rectángulo de pantalla queda debajo de la interfaz fija (el bloque del HUD, el cartel de llegada mientras
## se ve, los botones de arriba). Los textos del mundo (carteles, frases) se desvanecen ahí para no encimarse.
func covers(r: Rect2) -> bool:
	if r.intersects(screen_rect()) or (_goal != "" and r.intersects(goal_rect())) or (place_banner_visible() and r.intersects(banner_rect())) or (run_hint_visible() and r.intersects(run_hint_rect())):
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
	if _held:
		_pending = Vector2i(hp, max_hp)
		return
	_hp = hp
	_max = maxi(1, max_hp)
	var hearts: int = maxi(1, _max / Hearts.HEART)
	var q: int = clampi(hp / Hearts.QUARTER, 0, hearts * Hearts.PER_HEART)
	while _heart_fx.size() < hearts:
		_heart_fx.append({})
	if _bound:
		for i: int in range(_hearts, hearts):
			_heart_fx[i]["nuevo"] = NEW_TIME
		for i: int in hearts:
			var before: int = clampi(_q - i * Hearts.PER_HEART, 0, Hearts.PER_HEART) if i < _hearts else 0
			var now: int = clampi(q - i * Hearts.PER_HEART, 0, Hearts.PER_HEART)
			if now < before:
				var mask: int = 0
				for k: int in range(now, before):
					mask |= 1 << k
				_heart_fx[i]["perdio"] = LOST_TIME
				_heart_fx[i]["cuartos"] = mask
			elif now > before and i < _hearts:
				_heart_fx[i]["curo"] = GAIN_TIME
				if now == Hearts.PER_HEART:
					_heart_fx[i]["lleno"] = FULL_TIME
	_hearts = hearts
	_q = q


func _process(delta: float) -> void:
	for fx: Dictionary in _heart_fx:
		for k: String in ["perdio", "curo", "lleno", "nuevo"]:
			if fx.has(k):
				fx[k] = float(fx[k]) - delta
				if float(fx[k]) <= 0.0:
					fx.erase(k)
	_beat_t = fmod(_beat_t + delta, BEAT) if beating() else 0.0
	_gold_pop = move_toward(_gold_pop, 0.0, delta * 4.0)
	_tick_coins(delta)
	_tick_run_hint()
	_level_pop = move_toward(_level_pop, 0.0, delta * 1.5)
	_xp_shown = move_toward(_xp_shown, _xp_frac, delta * 1.5)
	_place_t = maxf(0.0, _place_t - delta)
	_goal_pop = move_toward(_goal_pop, 0.0, delta * 0.8)
	# La aguja gira con un poco de inercia y tiembla apenas, como una brújula de verdad.
	_needle_t += delta
	_needle = lerp_angle(_needle, _compass_angle + sin(_needle_t * 2.3) * 0.05, minf(1.0, delta * 6.0))
	_fade_over_world(delta)
	_draw.queue_redraw()
	_vital.queue_redraw()
	_banner.queue_redraw()


## Lo importante del mundo, en rectángulos de pantalla: el jugador, los enemigos y lo que se usa (con su altura,
## hasta el globito: la estatua entera, un NPC con la cabeza).
func important_rects() -> Array[Rect2]:
	return world_rects(get_tree())


## Lo que ocupan en pantalla el jugador, los enemigos y lo que se puede usar; con hittables, también lo que se golpea
## (barriles, vasijas, rocas, cristales: grupo golpeables). R3.11b: lo usan también los botones táctiles.
static func world_rects(tree: SceneTree, hittables: bool = false) -> Array[Rect2]:
	var out: Array[Rect2] = []
	if hittables:
		for n: Node in tree.get_nodes_in_group(&"golpeables"):
			if n is Node2D and (n as Node2D).is_visible_in_tree():
				var o: Vector2 = (n as Node2D).get_global_transform_with_canvas().origin
				out.append(Rect2(o + Vector2(-16, -24), Vector2(32, 32)))
	for n: Node in tree.get_nodes_in_group(&"player") + tree.get_nodes_in_group(&"enemies"):
		if n is Node2D and (n as Node2D).is_visible_in_tree():
			var o: Vector2 = (n as Node2D).get_global_transform_with_canvas().origin
			out.append(Rect2(o + Vector2(-14, -44), Vector2(28, 48)))
	for n: Node in tree.get_nodes_in_group(&"interactables"):
		var it := n as Interactable
		if it and it.enabled and it.is_visible_in_tree():
			var o: Vector2 = it.get_global_transform_with_canvas().origin
			var h: float = maxf(24.0, -it.bubble_offset.y)
			out.append(Rect2(o + Vector2(-16, -h), Vector2(32, h + 4)))
	return out


func see_through() -> float:
	return _see_through


## Opacidad de la vida y de "Ahora:" (nunca menos de VITAL_MIN).
func vital_alpha() -> float:
	return _vital.modulate.a


func _fade_over_world(delta: float) -> void:
	var block: Rect2 = screen_rect()
	if _goal != "":
		block = block.merge(goal_rect())
	var rects: Array[Rect2] = important_rects()
	var under: bool = rects.any(func(r: Rect2) -> bool: return r.intersects(block))
	_see_through = move_toward(_see_through, SEE_THROUGH if under else 1.0, delta * 5.0)
	_draw.modulate.a = _see_through
	_vital.modulate.a = maxf(VITAL_MIN, _see_through)
	# R3.9a: el retrato es un botón: como la vida, nunca baja de VITAL_MIN.
	portrait.modulate.a = _vital.modulate.a
	portrait.set_state(maxi(0, _points - points_lag))
	for b: Control in get_tree().get_nodes_in_group(&"top_buttons"):
		if not b.is_visible_in_tree():
			continue
		var br: Rect2 = b.get_global_rect()
		var hit: bool = rects.any(func(r: Rect2) -> bool: return r.intersects(br))
		var a: float = move_toward(b.modulate.a, SEE_THROUGH if hit else 1.0, delta * 5.0)
		b.modulate.a = a


func _w(s: String) -> float:
	return _font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, UiText.SIZE).x


func _text(pos: Vector2, s: String, color: Color, on: Control = null) -> void:
	var c: Control = on if on else _draw
	c.draw_string_outline(_font, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, UiText.SIZE, 4, UiText.OUTLINE)
	c.draw_string(_font, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, UiText.SIZE, color)


func _banner_text() -> String:
	return _place if _hero_name == "" else "%s · %s" % [_hero_name, _place]


func _on_draw() -> void:
	var frame: Rect2 = screen_rect()
	_draw.draw_rect(frame, PANEL)
	# R3.8a: un marco fino: retrato, corazones, nivel, oro y hora van todos adentro de la misma caja.
	_draw.draw_rect(frame.grow(-0.5), FRAME, false, 1.0)


## R3.9a: la fila de abajo (nivel, oro, llaves y hora), en segundo plano: apagada, pero en el lienzo de la vida
## (nunca baja de VITAL_MIN), así se lee también sobre pisos claros.
func _draw_info(c: Control) -> void:
	# Nivel: "Nv 4" y la barra fina (destellan al subir).
	var x: float = _hearts_origin().x
	var gy: float = _info_y()
	var lv_text: String = tr("LEVEL_SHORT") % _level
	_info_text(Vector2(x, gy), lv_text, INFO_LEVEL.lerp(GOLD, _level_pop), c)
	x += _w(lv_text) + 4
	var xr := Rect2(Vector2(x, gy - 7), BAR_SIZE)
	c.draw_rect(xr.grow(1), Color(BACK, BACK.a * INFO_ALPHA))
	c.draw_rect(Rect2(xr.position, Vector2(floorf(xr.size.x * _xp_shown), xr.size.y)), Color(XP_FILL.lerp(Color.WHITE, _level_pop), INFO_ALPHA))
	x += BAR_SIZE.x
	if not _blessings.is_empty():
		var bx: float = x + 6.0 + 5.0
		for id: String in _blessings:
			Blessings.draw_icon(c, Vector2(bx, gy - 5), id, 9.0)
			bx += 11.0
		x += _blessings_width()
	# Oro: moneda, guardado y (si hay) lo de esta bajada en verde. Salta un poco al sumar.
	x += 10
	var jump: float = _gold_pop * 2.0
	c.draw_texture_rect_region(COIN, Rect2(Vector2(x, gy - 10 - jump), Vector2(10, 10)), Rect2(0, 0, 10, 10), Color(1, 1, 1, INFO_ALPHA))
	_coin_at = Vector2(x + 5, gy - 5)
	var gold_text := str(_banked)
	_info_text(Vector2(x + 14, gy - jump), gold_text, INFO_GOLD.lerp(GOLD, _gold_pop), c)
	var gx: float = x + 14 + _w(gold_text)
	if _run > 0 and roundi(_run_shown) > 0:
		# R2.5: bolsita verde + "+N" (lo que llevás encima en esta bajada). Va brillante: es lo que se arriesga.
		_run_tag_x = gx + 6
		_draw_pouch_on(c, Vector2(_run_tag_x, gy - 9 - jump))
		_text(Vector2(_run_tag_x + POUCH_W, gy - jump), "+%d" % roundi(_run_shown), RUN_GOLD, c)
		gx = _run_tag_x + POUCH_W + _w("+%d" % _run)
	if _keys >= 0:
		gx += 12
		c.draw_texture(DungeonBits.key_texture(false), Vector2(gx, gy - 11))
		_text(Vector2(gx + 9, gy), "×%d" % _keys, Color(0.92, 0.92, 0.95), c)
		gx += 9 + _w("×%d" % _keys)
		if _big_slot:
			# La grande va aparte, con un separador; sin tenerla, la silueta apagada.
			c.draw_rect(Rect2(gx + 4, gy - 11, 1, 11), Color(1, 1, 1, 0.25))
			c.draw_texture(DungeonBits.key_texture(true), Vector2(gx + 8, gy - 13), Color.WHITE if _big_key else Color(0.3, 0.3, 0.35, 0.6))
			gx += 18
	if _clock != "":
		# R3.8a: la hora a la derecha del marco (antes podía salirse del panel).
		_info_text(Vector2(clock_rect().position.x, gy), _clock, Color(0.66, 0.72, 0.92) if _clock_night else Color(0.88, 0.83, 0.7), c)


## Texto de la fila de abajo: apagado y un poco transparente (segundo plano).
func _info_text(pos: Vector2, s: String, color: Color, c: Control = null) -> void:
	_text_a(pos, s, color, INFO_ALPHA, c)


## Los corazones y "Ahora:", en su lienzo: nunca bajan de VITAL_MIN (R2.5).
func _on_draw_vital() -> void:
	_draw_info(_vital)
	for i: int in _hearts:
		_draw_heart(i)
	_draw_goal()


## Un corazón con sus animaciones. R3.9a: al doble, en escala entera (los píxeles quedan parejos): se dibuja en el
## espacio del corazón (12×10) con una transformación ×2.
func _draw_heart(i: int) -> void:
	var v: Control = _vital
	var origin: Vector2 = heart_rect(i).position
	v.draw_set_transform(origin, 0.0, Vector2(HEART_SCALE, HEART_SCALE))
	_draw_heart_local(i)
	v.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_heart_local(i: int) -> void:
	var v: Control = _vital
	var fx: Dictionary = _heart_fx[i]
	var at: Vector2 = Vector2.ZERO
	var q: int = heart_quarters(i)
	# Perder: tiembla un píxel de lado a lado. Curar: salta un píxel.
	if fx.has("perdio") and float(fx["perdio"]) > LOST_TIME * 0.5:
		at.x += 1.0 if int(float(fx["perdio"]) * 40.0) % 2 == 0 else -1.0
	if fx.has("curo") and float(fx["curo"]) > GAIN_TIME * 0.4:
		at.y -= 1.0
	# Corazón nuevo: primero solo el aro, titilando; después aparece.
	if fx.has("nuevo"):
		var k: float = 1.0 - float(fx["nuevo"]) / NEW_TIME
		v.draw_texture(HeartArt.glow(), at - Vector2.ONE, Color(1, 1, 1, 0.5 + 0.5 * sin(k * 30.0)))
		if k < 0.35:
			return
		_sparkles(at, (k - 0.35) / 0.65)
	var glow: float = 0.0
	if fx.has("lleno"):
		glow = float(fx["lleno"]) / FULL_TIME
		_sparkles(at, 1.0 - glow)
	if beating() and i == (_q - 1) / Hearts.PER_HEART:
		if _beat_t < 0.1 or (_beat_t > 0.18 and _beat_t < 0.28):
			glow = maxf(glow, 0.9)
			at.y -= 1.0
	if glow > 0.0:
		v.draw_texture(HeartArt.glow(), at - Vector2.ONE, Color(1, 1, 1, glow))
	v.draw_texture(HeartArt.heart(q), at)
	if fx.has("perdio"):
		var a: float = clampf(float(fx["perdio"]) / LOST_TIME, 0.0, 1.0)
		for k: int in Hearts.PER_HEART:
			if int(fx.get("cuartos", 0)) & (1 << k):
				v.draw_texture(HeartArt.flash(k), at, Color(1, 1, 1, a))


## Cuatro chispitas que salen en diagonal del corazón (k: 0 al salir, 1 al apagarse).
func _sparkles(at: Vector2, k: float) -> void:
	var c: Vector2 = at + Vector2(HeartArt.W / 2.0, HeartArt.H / 2.0 - 1.0)
	var d: float = 5.0 + roundf(k * 5.0)
	var col := Color(1.0, 0.95, 0.75, clampf(1.0 - k, 0.0, 1.0))
	for dir: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		_vital.draw_rect(Rect2((c + dir * d).floor(), Vector2.ONE), col)


## Cartel de llegada: nombre y lugar, abajo al centro, y se va solo.
func _on_draw_banner() -> void:
	_draw_coins()
	_draw_run_hint()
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
	var v: Control = _vital
	v.draw_rect(gr, Color(PANEL, PANEL.a * 0.8))
	var x: float = gr.position.x + PAD.x
	var cy: float = gr.position.y + gr.size.y / 2.0
	if _compass_on:
		# La brújula con el aro dorado de la historia (QuestIcon): señala lo mismo que el "!" dorado.
		var c := Vector2(x + COMPASS_R, cy)
		v.draw_circle(c, COMPASS_R + 1.0, Color(0.16, 0.1, 0.06))
		v.draw_circle(c, COMPASS_R, QuestIcon.STORY)
		v.draw_circle(c, COMPASS_R - 1.5, Color(0.95, 0.9, 0.78))
		var tip: Vector2 = Vector2.from_angle(_needle) * (COMPASS_R - 1.5)
		var side: Vector2 = tip.orthogonal().normalized() * 1.6
		v.draw_colored_polygon(PackedVector2Array([c + tip, c + side, c - side]), Color(0.85, 0.2, 0.18))
		v.draw_colored_polygon(PackedVector2Array([c - tip * 0.7, c + side, c - side]), Color(0.3, 0.32, 0.4))
		v.draw_circle(c, 1.0, Color(0.2, 0.14, 0.08))
	else:
		# Sin brújula, el "!" dorado de la historia (el mismo que lleva quien te espera).
		QuestIcon.paint(v, Vector2(x + COMPASS_R, roundf(cy)), true)
	x += COMPASS_R * 2.0 + 6.0
	_text(Vector2(x, gr.position.y + 15), _goal, GOAL_TEXT.lerp(GOLD, _goal_pop), v)


func _text_a(pos: Vector2, s: String, color: Color, a: float, on: Control = null) -> void:
	var c: Control = on if on else _draw
	c.draw_string_outline(_font, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, UiText.SIZE, 4, Color(UiText.OUTLINE, a))
	c.draw_string(_font, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, UiText.SIZE, Color(color, a))
