class_name OptionsPanel
extends PanelContainer
## Opciones: volumen de la música y de los sonidos (y la voz), "Reducir efectos", vibración, contador de FPS e idioma. Cambia el autoload
## Settings, que se guarda solo y avisa a Audio. Se abre desde el título y desde el Menú del juego.

signal closed

const STEP: float = 0.1
const LANGUAGES: Array[String] = ["es", "en"]
const LANGUAGE_NAMES: Dictionary = {"es": "Español", "en": "English"}

var _values: Dictionary = {}


func _ready() -> void:
	name = "Options"
	add_theme_stylebox_override("panel", UiKit.panel_style())
	set_anchors_preset(Control.PRESET_CENTER)
	offset_left = -150
	offset_right = 150
	offset_top = -130
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	add_child(v)
	_stepper(v, &"music_volume", tr("OPTIONS_MUSIC"))
	_stepper(v, &"sfx_volume", tr("OPTIONS_SFX"))
	_toggle(v, &"reduce_effects", tr("OPTIONS_REDUCE"))
	_toggle(v, &"vibration", tr("OPTIONS_VIBRATION"))
	_toggle(v, &"show_fps", tr("OPTIONS_FPS"))
	_toggle(v, &"language", tr("OPTIONS_LANGUAGE"))
	var back := UiKit.button(tr("OPTIONS_BACK"), Vector2(120, 32))
	back.name = "Back"
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.pressed.connect(close)
	v.add_child(back)
	visible = false


func open() -> void:
	_refresh()
	visible = true


func close() -> void:
	visible = false
	closed.emit()


static func settings() -> Node:
	return (Engine.get_main_loop() as SceneTree).root.get_node_or_null("Settings")


## Sube (+1) o baja (-1) un volumen un 10%.
func step(key: StringName, dir: int) -> void:
	var s: Node = settings()
	if s:
		s.set(key, snappedf(float(s.get(key)) + STEP * dir, 0.01))
	_refresh()


func toggle(key: StringName) -> void:
	var s: Node = settings()
	if s == null:
		return
	if key == &"language":
		var now: String = str(s.get("language"))
		if now == "":
			now = TranslationServer.get_locale().substr(0, 2)
		s.set("language", LANGUAGES[(LANGUAGES.find(now) + 1) % LANGUAGES.size()])
	else:
		s.set(key, not bool(s.get(key)))
	_refresh()


func value_text(key: StringName) -> String:
	return str((_values[key] as Control).get("text"))


func _row(parent: Container, text: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var l := UiText.label(text)
	l.custom_minimum_size = Vector2(130, 0)
	row.add_child(l)
	parent.add_child(row)
	return row


func _stepper(parent: Container, key: StringName, text: String) -> void:
	var row := _row(parent, text)
	var minus := UiKit.button("-", Vector2(32, 30))
	minus.name = String(key) + "_down"
	minus.pressed.connect(step.bind(key, -1))
	row.add_child(minus)
	var val := UiText.label("")
	val.custom_minimum_size = Vector2(54, 0)
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	row.add_child(val)
	_values[key] = val
	var plus := UiKit.button("+", Vector2(32, 30))
	plus.name = String(key) + "_up"
	plus.pressed.connect(step.bind(key, 1))
	row.add_child(plus)


func _toggle(parent: Container, key: StringName, text: String) -> void:
	var row := _row(parent, text)
	var b := UiKit.button("", Vector2(118, 30), UiKit.GOLD)
	b.name = String(key)
	b.pressed.connect(toggle.bind(key))
	row.add_child(b)
	_values[key] = b


func _refresh() -> void:
	var s: Node = settings()
	if s == null:
		return
	for key: StringName in [&"music_volume", &"sfx_volume"]:
		(_values[key] as Label).text = "%d%%" % roundi(float(s.get(key)) * 100.0)
	for key: StringName in [&"reduce_effects", &"vibration", &"show_fps"]:
		(_values[key] as Button).text = tr("OPTIONS_ON") if bool(s.get(key)) else tr("OPTIONS_OFF")
	var lang: String = str(s.get("language"))
	if lang == "":
		lang = TranslationServer.get_locale().substr(0, 2)
	(_values[&"language"] as Button).text = LANGUAGE_NAMES.get(lang, lang)
