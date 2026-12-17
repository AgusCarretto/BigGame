class_name Prologue
extends CanvasLayer
## Prólogo (historia.md §11.1). Una narración por idioma (provisoria) y planos que la acompañan (R2.6):
## - data/prologo.json: los planos, cada uno con sus capas (de atrás hacia adelante, con su profundidad para el
##   parallax) y su movimiento (zoom y paneo, de punta a punta del plano, sin parar);
## - data/prologo_tiempos.json (tools/audio/prologo_voz.ps1): por idioma, el audio y cuándo empieza y termina cada
##   plano. Los cortes caen en las pausas de la voz, con un fundido cruzado corto; el último plano termina con la voz.
## El reloj es la voz misma (posición de reproducción), así la imagen nunca se adelanta ni se atrasa. "Saltar" está
## a la vista desde el principio. Al terminar (o al saltar) funde a negro y avisa con `finished`.
## La voz y las imágenes de los primeros planos se piden en segundo plano desde el título (`prefetch`), para que el
## arranque no se trabe. Las de cada plano siguiente se piden cuando se arma el anterior y se liberan cuando el plano
## termina: en memoria de video hay a lo sumo tres planos (hito iPhone).

signal finished

const DATA_PATH: String = "res://data/prologo.json"
const TIMES_PATH: String = "res://data/prologo_tiempos.json"
const SKIP_FADE: float = 0.6
## Cuántos planos pide el título por adelantado; los demás, de a uno, dos planos antes.
const AHEAD: int = 2

## Lo pedido en segundo plano y todavía no usado.
static var _requested: Array[String] = []
## La voz de cada idioma, una vez cargada. En la web el navegador guarda cada sonido que sonó (modo sample) y Godot
## 4.7 no lo suelta: si se volviera a cargar, sería otra copia. Así, ver el prólogo dos veces no la duplica.
static var _voices: Dictionary = {}

var data: Dictionary
## Lo del idioma que suena: {"audio", "duracion", "frases", "planos"}.
var times: Dictionary
var lang: String = "es"
## El plano que se está viendo (el último que empezó a entrar).
var index: int = -1
var _root: Control
var _planes: Dictionary = {} # índice -> Control con sus capas
var _black: ColorRect
var _voice: AudioStreamPlayer
var _skip: Button
var _done: bool = false
var _t: float = 0.0
var _started: bool = false


## El idioma de la voz: el de Opciones; si no se eligió, el del sistema. Español salvo que sea inglés.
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
	layer = 12
	data = load_json(DATA_PATH)
	lang = voice_language()
	times = times_for(lang)
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)
	var back := ColorRect.new()
	back.color = Color(0.02, 0.01, 0.03)
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(back)
	_black = ColorRect.new()
	_black.color = Color(0.02, 0.01, 0.03)
	_black.set_anchors_preset(Control.PRESET_FULL_RECT)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_black.modulate.a = 0.0
	_root.add_child(_black)
	_skip = UiKit.button(tr("SKIP"), Vector2(84, 30))
	_skip.name = "Skip"
	_skip.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_skip.offset_left = -96
	_skip.offset_right = -12
	_skip.offset_top = 10
	_skip.pressed.connect(skip)
	_root.add_child(_skip)
	_voice = AudioStreamPlayer.new()
	_voice.name = "Voice"
	_voice.bus = &"SFX"
	_voice.stream = _voice_stream(str(times["audio"]))
	add_child(_voice)
	var audio: Node = get_node_or_null("/root/Audio")
	if audio:
		audio.call("play_music", "prologo", 1.0, true)
	_update()
	_voice.play()
	_started = true


func frame_count() -> int:
	return (data["planos"] as Array).size()


## Cuánto dura el audio de este idioma (la voz entera).
func length() -> float:
	return float(times["duracion"])


func audio_path() -> String:
	return str(times["audio"])


## Cuándo empieza y termina el plano `i` (sin contar los fundidos).
func frame_start(i: int) -> float:
	return float(times["planos"][i]["desde"])


func frame_end(i: int) -> float:
	return float(times["planos"][i]["hasta"])


func frame_length(i: int) -> float:
	return frame_end(i) - frame_start(i)


## El reloj del prólogo (s desde que empezó la voz).
func time() -> float:
	return _t


func skip_visible() -> bool:
	return _skip.is_visible_in_tree()


## Salta a `seconds` (herramientas de captura).
func seek(seconds: float) -> void:
	_t = clampf(seconds, 0.0, length())
	_voice.play(_t)
	_update()


## Al irse (terminó o se saltó), lo pedido para planos que ya no se van a ver no queda en memoria.
func _exit_tree() -> void:
	drop_prefetch()


func skip() -> void:
	if _done:
		return
	_done = true
	var tw := create_tween().set_parallel()
	tw.tween_property(_black, "modulate:a", 1.0, SKIP_FADE)
	tw.tween_property(_voice, "volume_db", -40.0, SKIP_FADE)
	tw.chain().tween_callback(func() -> void:
		_voice.stop()
		finished.emit())


func _process(delta: float) -> void:
	if _done or not _started:
		return
	# El reloj avanza solo y se corrige con la posición de la voz (si el audio corre), así no se desfasan.
	_t += delta
	if _voice.playing:
		var pos: float = _voice.get_playback_position()
		if pos > 0.0 and absf(pos - _t) > 0.08:
			_t = pos
	_update()
	# Termina con la voz: el fundido final cierra justo cuando ella termina.
	var end_fade: float = float(data["fundido_final"])
	_black.modulate.a = clampf((_t - (length() - end_fade)) / end_fade, 0.0, 1.0)
	if _t >= length():
		_done = true
		_voice.stop()
		finished.emit()


## Arma, mueve y desvanece los planos según el reloj.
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
		var alpha: float = clampf((_t - a0) / fade, 0.0, 1.0)
		node.modulate.a = alpha
		node.visible = _t >= a0
		if _t >= a0:
			index = i
		_move(i, node, clampf((_t - a0) / (a1 - a0), 0.0, 1.0))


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
	# El plano que viene después del siguiente se pide ahora: cuando haga falta, ya está.
	var planes: Array = data["planos"]
	for j: int in range(i + 1, mini(i + AHEAD + 1, planes.size())):
		_request_plane(planes[j])
	_root.add_child(node)
	# Los planos que entran van arriba de los que salen; el negro y "Saltar", arriba de todo.
	_root.move_child(node, 1 + _planes.size())
	_root.move_child(_black, -1)
	_root.move_child(_skip, -1)
	return node


## Movimiento continuo de punta a punta del plano: zoom y paneo, cada capa según su profundidad.
func _move(i: int, node: Control, u: float) -> void:
	var plane: Dictionary = data["planos"][i]
	var z: Array = plane.get("zoom", [1.0, 1.0])
	var p: Array = plane.get("paneo", [[0, 0], [0, 0]])
	var s: float = lerpf(float(z[0]), float(z[1]), u)
	var pan := Vector2(lerpf(float(p[0][0]), float(p[1][0]), u), lerpf(float(p[0][1]), float(p[1][1]), u))
	for c: Node in node.get_children():
		var img := c as TextureRect
		img.pivot_offset = _root.size / 2.0
		img.scale = Vector2.ONE * s
		img.position = pan * float(img.get_meta(&"depth", 1.0))
