class_name Prologue
extends CanvasLayer
## Prólogo (R3.10b; historia.md §11.1). Cinco planos de 7 a 8,5 s (40 s como máximo con el logo del final), una
## narración por idioma (provisoria, Piper) y subtítulos siempre:
## - data/prologo.json: los planos, cada uno con sus capas (de atrás hacia adelante, con su profundidad para el
##   parallax), su movimiento (zoom y paneo, de punta a punta del plano, sin parar) y sus partículas (niebla, brasas,
##   polvo, luz); los fundidos y cuánto se ve el logo al final;
## - data/prologo_tiempos.json (tools/voz/generar.js): por idioma, el audio, cuándo empieza y termina cada plano y
##   cuándo se dice cada frase del guion (claves PROLOGUE_<plano>_<frase> de i18n/textos.csv, que son los subtítulos).
## El reloj es el tiempo real: la voz lo sigue (si se atrasa o arranca tarde, se la corre al reloj), así el prólogo
## avanza igual sin sonido o si el navegador no deja sonar el audio (iOS).
## Un toque pasa al plano siguiente (y la voz salta con él); "Saltar" está a la vista desde el principio y lleva al
## logo; los puntitos de arriba dicen en qué plano vas. La primera vez, "Tocá para seguir" (hasta el primer toque;
## queda guardado en las opciones: `Settings.has_seen`). Al final, el logo un instante y `finished`.
## La voz y las imágenes de los primeros planos se piden en segundo plano desde el título (`prefetch`); las de cada
## plano siguiente, cuando se arma el anterior, y se liberan cuando el plano termina (hito iPhone).
## Nada pesado en el primer cuadro: el negro, "Saltar", los puntitos y un indicador de carga se ven enseguida, y la
## voz y la primera imagen se toman en cuadros separados (en la web todo corre en un solo hilo: cada carga traba el
## cuadro en que ocurre). Al final, el logo se queda con "Cargando…" debajo mientras se arma la casa.

signal finished

const DATA_PATH: String = "res://data/prologo.json"
const TIMES_PATH: String = "res://data/prologo_tiempos.json"
## Cuántos planos pide el título por adelantado; los demás, de a uno, dos planos antes.
const AHEAD: int = 2
## Clave de `Settings.mark_seen` del aviso "Tocá para seguir".
const TIP_ID: String = "prologo_tocar"
## Si la voz se separa del reloj más que esto, se la corre (arrancó tarde, se trabó o se la saltó).
const VOICE_DRIFT: float = 0.3
const INK: Color = Color(0.02, 0.01, 0.03)

## Lo pedido en segundo plano y todavía no usado.
static var _requested: Array[String] = []
## La voz de cada idioma, una vez cargada. En la web el navegador guarda cada sonido que sonó (modo sample) y Godot
## 4.7 no lo suelta: si se volviera a cargar, sería otra copia. Así, ver el prólogo dos veces no la duplica.
static var _voices: Dictionary = {}
## Tests: hace como si el navegador no dejara sonar el audio (iOS antes del primer toque).
static var audio_blocked: bool = false
static var _soft: GradientTexture2D

var data: Dictionary
## Lo del idioma que suena: {"audio", "duracion", "planos", "frases"}.
var times: Dictionary
var lang: String = "es"
## El plano que se está viendo (el último que empezó a entrar); -1 antes del primero.
var index: int = -1
var _root: Control
var _planes: Dictionary = {} # índice -> Control con sus capas y partículas
var _black: ColorRect
var _voice: AudioStreamPlayer
var _skip: Button
var _strip: PanelContainer
var _subtitle: Label
var _cue: String = ""
var _dots: Control
var _tip: Label
var _logo_layer: Control
var _done: bool = false
var _t: float = 0.0
var _started: bool = false
## Cuándo termina el logo (se acorta si se saltó).
var _end: float = 0.0
var _resync_cooldown: float = 0.0
## Paso de la preparación (un recurso pesado por cuadro) hasta que arranca el reloj.
var _prep: int = 0
var _spinner: Control
var _loading: Label
## Cuadros que faltan para avisar `finished` (así "Cargando…" llega a dibujarse antes de armar la casa).
var _closing: int = 0
## El último plano avisado a la página (WebShell.step "prologo:N"; las mediciones del build web lo usan).
var _told: int = -1
## Cómo estaba el ajuste del juego de pegar las posiciones al píxel (se devuelve al salir).
var _snap_before: bool = true


## El idioma de la voz y los subtítulos: el de Opciones; si no se eligió, el del sistema. Español salvo inglés.
static func voice_language() -> String:
	var chosen: String = ""
	var settings: Node = (Engine.get_main_loop() as SceneTree).root.get_node_or_null("Settings")
	if settings:
		chosen = str(settings.get("language"))
	if chosen == "":
		chosen = TranslationServer.get_locale()
	return "en" if chosen.begins_with("en") else "es"


static func load_json(p: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(p))


## Lo de un idioma en la tabla de tiempos (en español si no está).
static func times_for(language: String) -> Dictionary:
	var all: Dictionary = load_json(TIMES_PATH)["idiomas"]
	return all.get(language, all["es"])


## Pide en segundo plano la voz y las imágenes del idioma actual (lo llama el título, mientras se lo mira).
static func prefetch() -> void:
	var t: Dictionary = times_for(voice_language())
	if not _voices.has(str(t["audio"])):
		_request(str(t["audio"]))
	var planes: Array = load_json(DATA_PATH)["planos"]
	for i: int in mini(AHEAD, planes.size()):
		_request_plane(planes[i])


## Suelta lo pedido por adelantado que no se usó (por ejemplo, se eligió Continuar).
static func drop_prefetch() -> void:
	for p: String in _requested.duplicate():
		_fetch(p)
	_requested.clear()


## Si la voz de este audio ya está cargada (de un prólogo anterior en esta sesión).
static func has_voice(p: String) -> bool:
	return _voices.has(p)


## Lo pedido y todavía no usado (tests).
static func requested() -> Array[String]:
	return _requested.duplicate()


static func _request_plane(plane: Dictionary) -> void:
	for layer: Dictionary in plane["capas"]:
		_request(str(layer["imagen"]))


static func _request(p: String) -> void:
	if _requested.has(p):
		return
	if ResourceLoader.load_threaded_get_status(p) == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		ResourceLoader.load_threaded_request(p)
		_requested.append(p)


## Lo pedido con `prefetch` (espera si todavía no está), o se carga ahora.
static func _fetch(p: String) -> Resource:
	if _requested.has(p):
		_requested.erase(p)
		if ResourceLoader.load_threaded_get_status(p) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			return ResourceLoader.load_threaded_get(p)
	return load(p)


## La voz de este idioma (una sola vez por sesión; ver `_voices`).
static func _voice_stream(p: String) -> AudioStream:
	if not _voices.has(p):
		_voices[p] = _fetch(p)
	return _voices[p]


func _ready() -> void:
	# El juego pega cada dibujo al píxel (nítido para el pixel art). Con la ilustración que se acerca y se desplaza de a
	# fracciones de píxel, eso la hace temblar: mientras dura el prólogo, se mueve suave (se devuelve en _exit_tree).
	_snap_before = get_viewport().snap_2d_transforms_to_pixel
	get_viewport().snap_2d_transforms_to_pixel = false
	layer = 12
	data = load_json(DATA_PATH)
	lang = voice_language()
	times = times_for(lang)
	_end = length() + float(data["logo"])
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.gui_input.connect(_on_input)
	add_child(_root)
	var back := ColorRect.new()
	back.color = INK
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(back)
	_black = ColorRect.new()
	_black.color = INK
	_black.set_anchors_preset(Control.PRESET_FULL_RECT)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_black.modulate.a = 0.0
	_root.add_child(_black)
	_build_logo()
	_build_subtitles()
	_build_dots()
	_build_tip()
	_skip = TitleScreen.title_button(tr("SKIP"), false, Vector2(84, 30))
	_skip.name = "Skip"
	_skip.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_skip.offset_left = -96
	_skip.offset_right = -12
	_skip.offset_top = 10
	_skip.offset_bottom = 40
	_skip.pressed.connect(skip)
	_root.add_child(_skip)
	_build_spinner()
	_voice = AudioStreamPlayer.new()
	_voice.name = "Voice"
	_voice.bus = &"SFX"
	add_child(_voice)


## Un paso de la preparación por cuadro: 1, nada (se dibuja la pantalla); 2, la voz; 3, la primera imagen; 4, arranca.
func _prepare_step() -> void:
	_prep += 1
	match _prep:
		1:
			pass
		2:
			_voice.stream = _voice_stream(audio_path())
			WebShell.step("prologo:voz")
		3:
			_planes[0] = _build(0)
			(_planes[0] as Control).visible = false
		_:
			_start()


## Lo que falte de la preparación, ya (un toque, "Saltar" o `seek` antes de que termine).
func _ensure_started() -> void:
	if _started:
		return
	if _voice.stream == null:
		_voice.stream = _voice_stream(audio_path())
	_start()


func _start() -> void:
	_started = true
	_spinner.visible = false
	var audio: Node = get_node_or_null("/root/Audio")
	if audio:
		audio.call("play_music", "prologo", 1.0, true)
	_update()
	_play_voice(_t)


func frame_count() -> int:
	return (data["planos"] as Array).size()


## Cuánto duran los planos (la voz entera), sin el logo del final.
func length() -> float:
	return float(times["duracion"])


## Todo el prólogo, con el logo.
func total_length() -> float:
	return length() + float(data["logo"])


func audio_path() -> String:
	return str(times["audio"])


## Cuándo empieza y termina el plano `i`.
func frame_start(i: int) -> float:
	return float(times["planos"][i]["desde"])


func frame_end(i: int) -> float:
	return float(times["planos"][i]["hasta"])


func frame_length(i: int) -> float:
	return frame_end(i) - frame_start(i)


## Las frases del guion: [{"clave", "plano", "desde", "hasta"}].
func cues() -> Array:
	return times["frases"]


## El reloj del prólogo (s desde el principio).
func time() -> float:
	return _t


func skip_visible() -> bool:
	return _skip.is_visible_in_tree()


## El subtítulo que se ve ("" si ninguno).
func subtitle() -> String:
	return _subtitle.text if _strip.visible and _strip.modulate.a > 0.0 else ""


func subtitle_box() -> Control:
	return _strip


func tip_visible() -> bool:
	return _tip.visible and _tip.modulate.a > 0.05


func logo_visible() -> bool:
	return _logo_layer.visible and _logo_layer.modulate.a > 0.5


## R3.11b: el logo ya terminó de aparecer y está quieto (ahí un cuadro largo no se nota).
func logo_still() -> bool:
	return _logo_layer.visible and _logo_layer.modulate.a >= 0.99


func voice() -> AudioStreamPlayer:
	return _voice


## Salta a `seconds` (herramientas de captura y tests).
func seek(seconds: float) -> void:
	_ensure_started()
	_t = clampf(seconds, 0.0, total_length())
	_play_voice(_t)
	_update()


## Pasa al plano siguiente (un toque). En el último, al logo; en el logo, termina.
func next() -> void:
	if _done:
		return
	_ensure_started()
	_remember_tip()
	if _t >= length():
		_finish()
		return
	var i: int = maxi(index, 0)
	var leaving: Control = _planes.get(i)
	if i + 1 >= frame_count():
		_t = length()
		_voice.stop()
	else:
		# Entra entero (pasada la mitad del fundido), y la voz salta con él.
		_t = frame_start(i + 1) + float(data["fundido"]) / 2.0
		_play_voice(_t)
	if leaving:
		# El que se va funde arriba del que entra.
		_planes.erase(i)
		_root.move_child(leaving, _root.get_child_count() - 1)
		_raise_overlays()
		var tw := create_tween()
		tw.tween_property(leaving, "modulate:a", 0.0, float(data["salto"]))
		tw.tween_callback(leaving.queue_free)
	_update()


## "Saltar": la voz se apaga y se pasa al logo, que dura menos.
func skip() -> void:
	if _done:
		return
	_ensure_started()
	_remember_tip()
	if _t < length():
		_t = length()
		_end = length() + float(data["logo_saltado"])
		create_tween().tween_property(_voice, "volume_db", -40.0, 0.3)
	_update()


## Termina: el logo queda con "Cargando…" (armar la casa traba unos instantes) y `finished` sale dos cuadros después.
func _finish() -> void:
	if _done:
		return
	_done = true
	_voice.stop()
	_t = maxf(_t, length())
	_update()
	_logo_layer.modulate.a = 1.0
	_loading.visible = true
	_closing = 2
	WebShell.step("prologo:fin")


## Al irse (terminó o se saltó), lo pedido para planos que ya no se van a ver no queda en memoria.
func _exit_tree() -> void:
	drop_prefetch()
	get_viewport().snap_2d_transforms_to_pixel = _snap_before


## Un toque (o un clic) en cualquier lado que no sea "Saltar". El toque llega como clic emulado (Godot lo genera
## desde el toque, y el clic de la PC también genera el toque): se escucha solo el clic, para no contar dos veces.
func _on_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb and not mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		_root.accept_event()
		next()


func _unhandled_input(event: InputEvent) -> void:
	if _done:
		return
	if event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		next()
	elif event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		skip()


func _remember_tip() -> void:
	var s: Node = get_node_or_null("/root/Settings")
	if s and s.has_method("mark_seen"):
		s.call("mark_seen", TIP_ID)


func _tip_seen() -> bool:
	var s: Node = get_node_or_null("/root/Settings")
	return s != null and s.has_method("has_seen") and bool(s.call("has_seen", TIP_ID))


func _play_voice(at: float) -> void:
	_resync_cooldown = 1.0
	if audio_blocked or at >= length():
		return
	_voice.play(at)


func _process(delta: float) -> void:
	if _done:
		_closing -= 1
		if _closing == 0:
			finished.emit()
		return
	if not _started:
		_prepare_step()
		_spinner.queue_redraw()
		return
	_t += delta
	_resync_cooldown -= delta
	# La voz sigue al reloj: si no estaba sonando (el navegador no la dejaba) o se separó (se trabó), se la corre adonde
	# va. Si el motor no informa la posición (0), se la deja: en la web, con el audio en modo sample, puede pasar.
	if _t < length() - 0.5 and not audio_blocked and _resync_cooldown <= 0.0:
		if not _voice.playing:
			_play_voice(_t)
		else:
			var pos: float = _voice.get_playback_position()
			if pos > 0.0 and absf(pos - _t) > VOICE_DRIFT:
				_play_voice(_t)
	_update()
	if _t >= _end:
		_finish()


## Arma, mueve y desvanece los planos según el reloj; subtítulo, puntitos, aviso y logo.
func _update() -> void:
	var fade: float = float(data["fundido"])
	index = -1
	for i: int in frame_count():
		var a0: float = frame_start(i) - fade / 2.0
		var a1: float = frame_end(i) + fade / 2.0
		if i == 0:
			a0 = 0.0
		if _t < a0 - 1.0 or _t > a1:
			# Fuera de su tramo: no ocupa memoria de video.
			if _planes.has(i):
				(_planes[i] as Node).queue_free()
				_planes.erase(i)
			continue
		var node: Control = _planes.get(i)
		if node == null:
			node = _build(i)
			_planes[i] = node
		# El primero entra desde negro, rápido; los demás, con fundido cruzado.
		node.modulate.a = clampf(_t / 0.4, 0.0, 1.0) if i == 0 else clampf((_t - a0) / fade, 0.0, 1.0)
		node.visible = _t >= a0
		if _t >= a0:
			index = i
		_move(i, node, clampf((_t - a0) / (a1 - a0), 0.0, 1.0))
	if index > _told:
		_told = index
		WebShell.step("prologo:%d" % (index + 1))
	if _t >= length() and _told < frame_count():
		_told = frame_count()
		WebShell.step("prologo:logo")
	# Al final de los planos, a negro; después, el logo.
	var end_fade: float = float(data["fundido_final"])
	_black.modulate.a = clampf((_t - (length() - end_fade)) / end_fade, 0.0, 1.0)
	_logo_layer.visible = _t >= length()
	_logo_layer.modulate.a = clampf((_t - length()) / 0.4, 0.0, 1.0)
	_update_subtitle()
	_dots.queue_redraw()
	_dots.visible = _t < length()
	_skip.visible = _t < length()
	var tip_on: bool = not _tip_seen() and _t > 1.2 and index == 0
	_tip.visible = tip_on
	if tip_on:
		_tip.modulate.a = 0.55 + 0.45 * sin(_t * 4.0)


## El subtítulo: la última frase que empezó en este plano (se queda hasta que cambia el plano).
func _update_subtitle() -> void:
	var key: String = ""
	if _t < length():
		for c: Dictionary in cues():
			if int(c["plano"]) == index and _t >= float(c["desde"]) - 0.1:
				key = str(c["clave"])
	if key != _cue:
		_cue = key
		if key != "":
			_subtitle.text = tr(key)
	var target: float = 1.0 if key != "" else 0.0
	_strip.modulate.a = move_toward(_strip.modulate.a, target, get_process_delta_time() * 6.0)
	_strip.visible = _strip.modulate.a > 0.0


func _build(i: int) -> Control:
	var plane: Dictionary = data["planos"][i]
	var node := Control.new()
	node.name = "Plane%d" % (i + 1)
	node.set_anchors_preset(Control.PRESET_FULL_RECT)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for layer: Dictionary in plane["capas"]:
		var img := TextureRect.new()
		img.set_anchors_preset(Control.PRESET_FULL_RECT)
		img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		img.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		img.mouse_filter = Control.MOUSE_FILTER_IGNORE
		img.texture = _fetch(str(layer["imagen"]))
		img.set_meta(&"depth", float(layer.get("profundidad", 1.0)))
		node.add_child(img)
	for kind: String in plane.get("particulas", []):
		node.add_child(_particles(kind))
	# El plano que viene después del siguiente se pide ahora: cuando haga falta, ya está.
	var planes: Array = data["planos"]
	for j: int in range(i + 1, mini(i + AHEAD + 1, planes.size())):
		_request_plane(planes[j])
	_root.add_child(node)
	# Los planos que entran van arriba de los que salen; el negro, el logo y los controles, arriba de todo.
	_root.move_child(node, 1 + _planes.size())
	_raise_overlays()
	return node


func _raise_overlays() -> void:
	for n: Control in [_black, _logo_layer, _strip, _dots, _tip, _spinner, _skip]:
		if n:
			_root.move_child(n, -1)


## Movimiento continuo de punta a punta del plano: zoom y paneo, cada capa según su profundidad.
func _move(i: int, node: Control, u: float) -> void:
	var plane: Dictionary = data["planos"][i]
	var z: Array = plane.get("zoom", [1.0, 1.0])
	var p: Array = plane.get("paneo", [[0, 0], [0, 0]])
	var s: float = lerpf(float(z[0]), float(z[1]), u)
	var pan := Vector2(lerpf(float(p[0][0]), float(p[1][0]), u), lerpf(float(p[0][1]), float(p[1][1]), u))
	for c: Node in node.get_children():
		var img := c as TextureRect
		if img == null:
			continue
		img.pivot_offset = _root.size / 2.0
		img.scale = Vector2.ONE * s
		img.position = pan * float(img.get_meta(&"depth", 1.0))


## Franja oscura abajo con el subtítulo grande, centrado, en uno o dos renglones.
func _build_subtitles() -> void:
	_strip = PanelContainer.new()
	_strip.name = "Subtitles"
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.02, 0.01, 0.03, 0.72)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 4
	sb.content_margin_bottom = 6
	_strip.add_theme_stylebox_override("panel", sb)
	_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_strip.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_strip.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_strip.offset_top = 0
	_strip.offset_bottom = 0
	_subtitle = UiText.label("", UiText.BIG, Color(0.98, 0.95, 0.88), 6)
	_subtitle.name = "Text"
	_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_strip.add_child(_subtitle)
	_strip.modulate.a = 0.0
	_strip.visible = false
	_root.add_child(_strip)


## Los puntitos de arriba: uno por plano; el actual, dorado y más grande; los vistos, dorado apagado.
func _build_dots() -> void:
	_dots = Control.new()
	_dots.name = "Dots"
	_dots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dots.set_anchors_preset(Control.PRESET_CENTER_TOP)
	var w: float = frame_count() * 14.0
	_dots.offset_left = -w / 2.0
	_dots.offset_right = w / 2.0
	_dots.offset_top = 14
	_dots.offset_bottom = 26
	_dots.draw.connect(func() -> void:
		for i: int in frame_count():
			var c := Vector2(7.0 + i * 14.0, 6.0)
			var r: float = 3.0 if i == index else 2.0
			var col: Color = UiKit.GOLD if i == index else (Color(0.75, 0.62, 0.35, 0.85) if i < index else Color(0.55, 0.5, 0.55, 0.6))
			_dots.draw_rect(Rect2(c - Vector2(r + 1, r + 1), Vector2(r + 1, r + 1) * 2.0), Color(0, 0, 0, 0.6))
			_dots.draw_rect(Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0), col))
	_root.add_child(_dots)


## "Tocá para seguir": arriba de la franja del subtítulo, latiendo, solo hasta el primer toque.
func _build_tip() -> void:
	_tip = UiText.label(tr("PROLOGUE_TAP"), UiText.SIZE, UiKit.GOLD, 4)
	_tip.name = "Tip"
	_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_tip.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_tip.offset_left = -220
	_tip.offset_right = -14
	_tip.offset_top = -104
	_tip.offset_bottom = -84
	_tip.visible = false
	_root.add_child(_tip)


## El logo del final, sobre negro, un instante antes de la creación del personaje.
func _build_logo() -> void:
	_logo_layer = Control.new()
	_logo_layer.name = "LogoCard"
	_logo_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_logo_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var logo: TextureRect = GameTitle.logo_rect(0)
	logo.set_anchors_preset(Control.PRESET_CENTER)
	var size := Vector2(logo.texture.get_width(), logo.texture.get_height())
	logo.offset_left = -floorf(size.x / 2.0)
	logo.offset_right = logo.offset_left + size.x
	logo.offset_top = -floorf(size.y / 2.0) - 8
	logo.offset_bottom = logo.offset_top + size.y
	_logo_layer.add_child(logo)
	_loading = UiText.label(tr("LOADING"), UiText.SIZE, Color(0.85, 0.8, 0.7), 4)
	_loading.name = "Loading"
	_loading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_loading.set_anchors_preset(Control.PRESET_CENTER)
	_loading.offset_left = -120
	_loading.offset_right = 120
	_loading.offset_top = logo.offset_bottom + 10
	_loading.offset_bottom = _loading.offset_top + 22
	_loading.visible = false
	_logo_layer.add_child(_loading)
	_logo_layer.visible = false
	_root.add_child(_logo_layer)


## Mientras se prepara: tres cuadraditos dorados que laten en ronda, en el centro (algo se mueve y se ve que carga).
func _build_spinner() -> void:
	_spinner = Control.new()
	_spinner.name = "Spinner"
	_spinner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_spinner.set_anchors_preset(Control.PRESET_CENTER)
	_spinner.offset_left = -20
	_spinner.offset_right = 20
	_spinner.offset_top = -6
	_spinner.offset_bottom = 6
	_spinner.draw.connect(func() -> void:
		var beat: float = Time.get_ticks_msec() / 1000.0 * 3.0
		for k: int in 3:
			var a: float = 0.35 + 0.65 * clampf(1.0 - absf(fposmod(beat - k, 3.0) - 0.5), 0.0, 1.0)
			_spinner.draw_rect(Rect2(Vector2(2 + k * 12, 3), Vector2(6, 6)), Color(UiKit.GOLD, a)))
	_root.add_child(_spinner)


func spinner_visible() -> bool:
	return _spinner.visible


## Partículas de un plano (lo que se mueve aunque la imagen esté quieta). Viven en el plano: fundan con él.
func _particles(kind: String) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.name = "Particles_" + kind
	var view: Vector2 = _root.size if _root.size.x > 0.0 else Vector2(640, 360)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	var ramp := Gradient.new()
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	match kind:
		"brasas":
			# Chispas que suben y se apagan (antorchas, fogón).
			p.amount = 28
			p.lifetime = 3.5
			p.position = Vector2(view.x / 2.0, view.y * 0.85)
			p.emission_rect_extents = Vector2(view.x * 0.45, view.y * 0.12)
			p.direction = Vector2(0, -1)
			p.spread = 25.0
			p.gravity = Vector2(4, -10)
			p.initial_velocity_min = 8.0
			p.initial_velocity_max = 22.0
			p.scale_amount_min = 1.0
			p.scale_amount_max = 2.0
			p.material = add
			var c := Color(1.0, 0.62, 0.25)
			ramp.offsets = PackedFloat32Array([0.0, 0.15, 0.7, 1.0])
			ramp.colors = PackedColorArray([Color(c, 0), Color(c, 0.95), Color(1.0, 0.4, 0.15, 0.6), Color(1.0, 0.3, 0.1, 0)])
		"polvo":
			# Polvo que flota en el aire, apenas iluminado.
			p.amount = 40
			p.lifetime = 8.0
			p.position = view / 2.0
			p.emission_rect_extents = view / 2.0
			p.direction = Vector2(1, -0.3)
			p.spread = 60.0
			p.gravity = Vector2(0, 1.0)
			p.initial_velocity_min = 3.0
			p.initial_velocity_max = 9.0
			p.scale_amount_min = 1.0
			p.scale_amount_max = 1.5
			p.material = add
			var c := Color(1.0, 0.92, 0.7)
			ramp.offsets = PackedFloat32Array([0.0, 0.3, 0.7, 1.0])
			ramp.colors = PackedColorArray([Color(c, 0), Color(c, 0.45), Color(c, 0.45), Color(c, 0)])
		"luz":
			# Motas doradas que salen de la grieta del sello.
			p.amount = 24
			p.lifetime = 3.0
			p.position = Vector2(view.x * 0.56, view.y * 0.62)
			p.emission_rect_extents = Vector2(14, view.y * 0.22)
			p.direction = Vector2(0, -1)
			p.spread = 70.0
			p.gravity = Vector2(0, -6)
			p.initial_velocity_min = 6.0
			p.initial_velocity_max = 18.0
			p.scale_amount_min = 1.0
			p.scale_amount_max = 2.0
			p.material = add
			var c := Color(1.0, 0.88, 0.5)
			ramp.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
			ramp.colors = PackedColorArray([Color(c, 0), Color(c, 1.0), Color(c, 0)])
		"niebla", "niebla_oscura":
			# Manchas grandes y suaves que cruzan despacio (niebla de noche, o la oscuridad que entra).
			var dark: bool = kind == "niebla_oscura"
			p.texture = _soft_texture()
			p.amount = 9 if dark else 7
			p.lifetime = 14.0
			p.position = Vector2(view.x / 2.0, view.y * (0.55 if dark else 0.75))
			p.emission_rect_extents = Vector2(view.x * 0.6, view.y * (0.35 if dark else 0.2))
			p.direction = Vector2(1, 0)
			p.spread = 10.0
			p.gravity = Vector2.ZERO
			p.initial_velocity_min = 6.0
			p.initial_velocity_max = 14.0
			p.scale_amount_min = 3.0
			p.scale_amount_max = 5.0
			var c := Color(0.05, 0.05, 0.1) if dark else Color(0.7, 0.75, 0.85)
			var a: float = 0.5 if dark else 0.14
			ramp.offsets = PackedFloat32Array([0.0, 0.3, 0.7, 1.0])
			ramp.colors = PackedColorArray([Color(c, 0), Color(c, a), Color(c, a), Color(c, 0)])
	p.color_ramp = ramp
	p.preprocess = p.lifetime
	return p


## Mancha redonda y suave para la niebla (una sola textura para todo el prólogo).
static func _soft_texture() -> GradientTexture2D:
	if _soft == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
		_soft = GradientTexture2D.new()
		_soft.gradient = g
		_soft.fill = GradientTexture2D.FILL_RADIAL
		_soft.fill_from = Vector2(0.5, 0.5)
		_soft.fill_to = Vector2(1.0, 0.5)
		_soft.width = 64
		_soft.height = 64
	return _soft
