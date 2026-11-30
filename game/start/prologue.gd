class_name Prologue
extends CanvasLayer
## Prólogo (historia.md §11.1, datos en data/prologo.json): cuadros de imagen que entran con un fundido y se acercan
## despacio, un subtítulo por cuadro que aparece al ritmo de la voz en off (provisoria, TTS) y música suave. "Saltar"
## siempre a la vista. Al terminar (o al saltar) funde a negro y avisa con `finished`.

signal finished

const DATA_PATH: String = "res://data/prologo.json"
const VOICE_DIR: String = "res://assets/voz/%s/%s.wav"
const END_FADE: float = 0.8

var data: Dictionary
var index: int = -1
var _root: Control
var _images: Array[TextureRect] = []
var _subtitle: Label
var _black: ColorRect
var _voice: AudioStreamPlayer
var _skip: Button
var _done: bool = false
var _t: float = 0.0
var _length: float = 0.0
var _tweens: Array[Tween] = []


func _ready() -> void:
	layer = 12
	data = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)
	var back := ColorRect.new()
	back.color = Color(0.02, 0.01, 0.03)
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(back)
	for i: int in 2:
		var img := TextureRect.new()
		img.set_anchors_preset(Control.PRESET_FULL_RECT)
		img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		img.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		img.modulate.a = 0.0
		_root.add_child(img)
		_images.append(img)
	# Franja oscura abajo para que el subtítulo se lea sobre cualquier imagen.
	var band := ColorRect.new()
	band.color = Color(0.02, 0.01, 0.03, 0.55)
	band.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	band.offset_top = -64
	_root.add_child(band)
	_subtitle = UiText.label("", UiText.SIZE, Color(0.97, 0.93, 0.84))
	_subtitle.name = "Subtitle"
	_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_subtitle.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_subtitle.offset_top = -60
	_subtitle.offset_bottom = -6
	_subtitle.offset_left = 40
	_subtitle.offset_right = -40
	_root.add_child(_subtitle)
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
	_voice.bus = &"SFX"
	add_child(_voice)
	var audio: Node = get_node_or_null("/root/Audio")
	if audio:
		audio.call("play_music", "prologo", 1.0, true)
	_next()


func frame_count() -> int:
	return (data["cuadros"] as Array).size()


func subtitle() -> String:
	return _subtitle.text


func skip_visible() -> bool:
	return _skip.is_visible_in_tree()


## La voz del cuadro `i` en el idioma actual (en inglés si no hay en ese idioma).
func voice_path(i: int) -> String:
	var lang: String = "es" if TranslationServer.get_locale().begins_with("es") else "en"
	var id: String = data["cuadros"][i]["voz"]
	var p: String = VOICE_DIR % [lang, id]
	return p if ResourceLoader.exists(p) else VOICE_DIR % ["en", id]


## Cuánto dura el cuadro `i`: la voz más la pausa, nunca menos del mínimo.
func frame_length(i: int) -> float:
	var stream: AudioStream = load(voice_path(i))
	var voice: float = stream.get_length() if stream else 0.0
	return maxf(float(data["minimo"]), voice + float(data["pausa"]))


func skip() -> void:
	if _done:
		return
	_done = true
	for t: Tween in _tweens:
		t.kill()
	_voice.stop()
	var tw := create_tween()
	tw.tween_property(_black, "modulate:a", 1.0, END_FADE)
	tw.tween_callback(func() -> void: finished.emit())


func _process(delta: float) -> void:
	if _done or index < 0:
		return
	_t += delta
	if _t >= _length:
		_next()


func _next() -> void:
	index += 1
	if index >= frame_count():
		skip()
		return
	var cfg: Dictionary = data["cuadros"][index]
	var img: TextureRect = _images[index % 2]
	var old: TextureRect = _images[(index + 1) % 2]
	img.texture = load(cfg["imagen"])
	_root.move_child(img, 2)
	img.pivot_offset = _root.size / 2.0
	img.scale = Vector2.ONE
	_t = 0.0
	_length = frame_length(index)
	var fade: float = float(data["fundido"])
	var tw := create_tween().set_parallel()
	tw.tween_property(img, "modulate:a", 1.0, fade)
	tw.tween_property(old, "modulate:a", 0.0, fade)
	tw.tween_property(img, "scale", Vector2.ONE * float(data["zoom"]), _length + fade).set_trans(Tween.TRANS_SINE)
	_tweens.append(tw)
	# Subtítulo: entra con la voz, letra a letra, y termina un poco antes que ella.
	_subtitle.text = tr(cfg["texto"])
	_subtitle.visible_ratio = 0.0
	var stream: AudioStream = load(voice_path(index))
	var talk: float = stream.get_length() if stream else _length - 1.0
	var st := create_tween()
	st.tween_interval(0.3)
	st.tween_property(_subtitle, "visible_ratio", 1.0, maxf(0.5, talk * 0.85))
	_tweens.append(st)
	if stream:
		_voice.stream = stream
		_voice.play()
