class_name CreationPanel
extends CanvasLayer
## Creación del personaje, antes de la primera aldea: chico o chica, nombre y color de piel, pelo y ropa (rampas de
## data/art/apariencia.json sobre el shader de paleta). A la izquierda, el personaje girando en el lugar con los
## colores elegidos; tocarlo prueba la espada. Pausa el juego mientras está abierto. Al confirmar guarda en
## Progress y avisa `done`.

signal done

const GOLD: Color = Color(1.0, 0.88, 0.55)
const BG: Color = Color(0.07, 0.045, 0.09)
## Centro de los pies del personaje de muestra y su escala (64 px × 3).
const PREVIEW_FEET: Vector2 = Vector2(138, 262)
const PREVIEW_SCALE: float = 3.0
## Cada cuánto gira un cuarto de vuelta (segundos).
const TURN_EVERY: float = 0.9
const TURN_ORDER: Array[int] = [CharacterVisual.DOWN, CharacterVisual.RIGHT, CharacterVisual.UP, CharacterVisual.LEFT]
const SWATCH: Vector2 = Vector2(30, 30)
const GROUP_KEYS: Dictionary = {"piel": "CREATE_SKIN", "pelo": "CREATE_HAIR", "ropa": "CREATE_CLOTHES"}

var body: String = "chico"
var look: Dictionary = {}

var _root: Control
var _preview: CharacterVisual
var _name_edit: LineEdit
var _name_label: Label
var _body_buttons: Dictionary = {}
var _swatches: Dictionary = {} # grupo -> {color id -> Button}
var _turn_t: float = 0.0
var _turn_i: int = 0
var _trying_sword: bool = false
var _web: RefCounted


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.draw.connect(_draw_backdrop)
	add_child(_root)

	var title := _label(tr("CREATE_TITLE"), UiText.BIG, GOLD)
	title.position = Vector2(0, 8)
	title.size = Vector2(640, 26)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_root.add_child(title)

	# Muestra: el personaje en un pedestal, girando. Un botón invisible encima la hace tocable.
	_preview = CharacterVisual.new()
	_preview.position = PREVIEW_FEET
	_preview.scale = Vector2.ONE * PREVIEW_SCALE
	_preview.anim_finished.connect(func(_a: String) -> void:
		_trying_sword = false
		_preview.play("walk", Vector2.ZERO, 0.8))
	_root.add_child(_preview)
	var tap := Button.new()
	tap.flat = true
	tap.focus_mode = Control.FOCUS_NONE
	tap.position = PREVIEW_FEET - Vector2(70, 170)
	tap.size = Vector2(140, 180)
	tap.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	tap.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
	tap.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
	tap.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	tap.pressed.connect(try_sword)
	_root.add_child(tap)
	_name_label = _label("", UiText.SIZE, Color.WHITE)
	_name_label.position = Vector2(PREVIEW_FEET.x - 120, PREVIEW_FEET.y + 14)
	_name_label.size = Vector2(240, 22)
	_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_root.add_child(_name_label)

	# Opciones a la derecha: una fila por cosa, con su nombre a la izquierda.
	var col := VBoxContainer.new()
	col.position = Vector2(276, 48)
	col.size = Vector2(350, 0)
	col.add_theme_constant_override("separation", 10)
	_root.add_child(col)

	var group := ButtonGroup.new()
	var bodies := HBoxContainer.new()
	bodies.add_theme_constant_override("separation", 8)
	for id: String in CharacterVisual.appearance()["cuerpos"]:
		var b := Button.new()
		b.text = tr("BODY_BOY") if id == "chico" else tr("BODY_GIRL")
		b.toggle_mode = true
		b.button_group = group
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(104, 32)
		b.add_theme_font_size_override("font_size", UiText.SIZE)
		b.pressed.connect(pick_body.bind(id))
		# El elegido, con borde y letra dorados (como las muestras de color); el otro, apagado.
		var on := StyleBoxFlat.new()
		on.bg_color = Color(0.2, 0.15, 0.22)
		on.set_border_width_all(2)
		on.border_color = GOLD
		on.set_corner_radius_all(3)
		for st: String in ["pressed", "hover_pressed"]:
			b.add_theme_stylebox_override(st, on)
		for c: String in ["font_pressed_color", "font_hover_pressed_color"]:
			b.add_theme_color_override(c, GOLD)
		b.add_theme_color_override("font_color", Color(0.75, 0.72, 0.68))
		bodies.add_child(b)
		_body_buttons[id] = b
	col.add_child(_row(tr("CREATE_BODY"), bodies))

	_name_edit = LineEdit.new()
	_name_edit.max_length = Progress.NAME_MAX
	_name_edit.placeholder_text = tr("CREATE_NAME_HINT")
	_name_edit.custom_minimum_size = Vector2(216, 32)
	_name_edit.add_theme_font_size_override("font_size", UiText.SIZE)
	_name_edit.text_changed.connect(func(_t: String) -> void: _refresh_name())
	_name_edit.text_submitted.connect(func(_t: String) -> void: _name_edit.release_focus())
	if OS.has_feature("web"):
		# En el celular, el teclado solo aparece con un campo del navegador (core/web_text_dialog.gd).
		_name_edit.editable = false
		_name_edit.gui_input.connect(func(e: InputEvent) -> void:
			if (e is InputEventMouseButton or e is InputEventScreenTouch) and not e.pressed:
				_ask_name_web())
	col.add_child(_row(tr("CREATE_NAME"), _name_edit))

	for g: String in CharacterVisual.appearance()["grupos"]:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 4)
		_swatches[g] = {}
		for c: Dictionary in CharacterVisual.appearance()["grupos"][g]["colores"]:
			var s := Button.new()
			s.custom_minimum_size = SWATCH
			s.focus_mode = Control.FOCUS_NONE
			s.pressed.connect(pick_color.bind(g, c["id"]))
			line.add_child(s)
			_swatches[g][c["id"]] = s
		col.add_child(_row(tr(GROUP_KEYS.get(g, g)), line))

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	var rnd := Button.new()
	rnd.text = tr("CREATE_RANDOM")
	rnd.focus_mode = Control.FOCUS_NONE
	rnd.custom_minimum_size = Vector2(110, 36)
	rnd.add_theme_font_size_override("font_size", UiText.SIZE)
	rnd.pressed.connect(randomize_look)
	actions.add_child(rnd)
	var go := Button.new()
	go.text = tr("CREATE_START")
	go.focus_mode = Control.FOCUS_NONE
	go.custom_minimum_size = Vector2(196, 36)
	go.add_theme_font_size_override("font_size", UiText.SIZE)
	go.add_theme_color_override("font_color", GOLD)
	go.pressed.connect(confirm)
	actions.add_child(go)
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 6)
	col.add_child(spacer)
	col.add_child(actions)
	_root.visible = false


func is_open() -> bool:
	return _root.visible


## Abre con el personaje guardado, o con el chico por defecto si todavía no hay.
func open() -> void:
	body = Progress.hero_body()
	look = Progress.hero_look()
	_name_edit.text = Progress.hero_name()
	_root.visible = true
	get_tree().paused = true
	_rebuild_preview()
	_refresh()


func close() -> void:
	if not _root.visible:
		return
	_root.visible = false
	get_tree().paused = false


func pick_body(id: String) -> void:
	if id == body:
		return
	# Al cambiar de cuerpo se conservan los colores elegidos.
	body = id
	_rebuild_preview()
	_refresh()


func pick_color(group: String, color: String) -> void:
	look[group] = color
	_preview.apply_look(look)
	_refresh()


func set_hero_name(s: String) -> void:
	_name_edit.text = Progress.clean_name(s)
	_refresh_name()


func hero_name() -> String:
	return Progress.clean_name(_name_edit.text)


## Cuerpo y colores al azar (el nombre no se toca).
func randomize_look() -> void:
	var a: Dictionary = CharacterVisual.appearance()
	var bodies: Array = a["cuerpos"]
	var new_body: String = bodies[randi() % bodies.size()]
	for g: String in a["grupos"]:
		var colors: Array = a["grupos"][g]["colores"]
		look[g] = colors[randi() % colors.size()]["id"]
	if new_body != body:
		body = new_body
		_rebuild_preview()
	else:
		_preview.apply_look(look)
	_refresh()


## Prueba la espada: un tajo hacia donde mira y vuelve a caminar.
func try_sword() -> void:
	if _trying_sword:
		return
	_trying_sword = true
	_preview.play_for("slash", Vector2.ZERO, 0.45)


func confirm() -> void:
	var n: String = hero_name()
	if n == "":
		n = tr("NAME_DEFAULT_BOY") if body == "chico" else tr("NAME_DEFAULT_GIRL")
	Progress.set_hero(body, n, look)
	close()
	done.emit()


func preview() -> CharacterVisual:
	return _preview


func _process(delta: float) -> void:
	if not _root.visible or _trying_sword:
		return
	_turn_t += delta
	if _turn_t >= TURN_EVERY:
		_turn_t -= TURN_EVERY
		_turn_i = (_turn_i + 1) % TURN_ORDER.size()
		_preview.facing = TURN_ORDER[_turn_i]


func _rebuild_preview() -> void:
	_trying_sword = false
	_preview.build(body)
	_preview.apply_look(look)
	_preview.facing = TURN_ORDER[_turn_i]
	_preview.play("walk", Vector2.ZERO, 0.8)


func _refresh() -> void:
	for id: String in _body_buttons:
		(_body_buttons[id] as Button).set_pressed_no_signal(id == body)
	for g: String in _swatches:
		for c: String in _swatches[g]:
			_style_swatch(_swatches[g][c], g, c, look.get(g, "") == c)
	_refresh_name()


func _refresh_name() -> void:
	var n: String = hero_name()
	_name_label.text = n if n != "" else (tr("NAME_DEFAULT_BOY") if body == "chico" else tr("NAME_DEFAULT_GIRL"))
	_name_label.modulate.a = 1.0 if n != "" else 0.55


func _style_swatch(b: Button, group: String, color: String, selected: bool) -> void:
	var ramp: Array = CharacterVisual.look_ramp(group, color)
	var tone: Array = ramp[4] if ramp.size() > 4 else [128, 128, 128]
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color8(int(tone[0]), int(tone[1]), int(tone[2]))
	sb.set_corner_radius_all(3)
	sb.set_border_width_all(3 if selected else 2)
	sb.border_color = GOLD if selected else Color(0.05, 0.03, 0.06)
	if selected:
		sb.set_expand_margin_all(2)
	for state: String in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(state, sb)


func _row(title: String, content: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var l := _label(title, UiText.SIZE, Color(0.9, 0.86, 0.78))
	l.custom_minimum_size = Vector2(64, 0)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(l)
	row.add_child(content)
	return row


func _label(text: String, size_: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size_)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.05, 0.02, 0.06))
	l.add_theme_constant_override("outline_size", 3)
	return l


func _ask_name_web() -> void:
	if _web == null:
		_web = preload("res://core/web_platform.gd").new()
	_web.call("ask_text", tr("CREATE_NAME"), tr("CREATE_NAME_WEB"), {"accept": tr("ACCEPT"), "cancel": tr("CANCEL")},
		func(t: String) -> void: set_hero_name(t))


## Fondo: oscuro, con un halo cálido y el pedestal donde está parado el personaje.
func _draw_backdrop() -> void:
	# Toda la pantalla (en un celular ancho la vista mide más de 640: antes quedaba una franja del mundo a la derecha).
	_root.draw_rect(Rect2(Vector2.ZERO, _root.size.max(Vector2(640, 360))), BG)
	for i: int in range(10, 0, -1):
		var k: float = float(i) / 10.0
		_root.draw_circle(PREVIEW_FEET - Vector2(0, 70), 40.0 + 90.0 * k, Color(0.55, 0.38, 0.22, 0.035))
	_root.draw_line(Vector2(262, 48), Vector2(262, 330), Color(0.79, 0.66, 0.42, 0.35), 1.0)
	var pts := PackedVector2Array()
	for i: int in 33:
		var a: float = TAU * i / 32.0
		pts.append(PREVIEW_FEET + Vector2(cos(a) * 46.0, sin(a) * 12.0))
	_root.draw_colored_polygon(pts, Color(0.22, 0.17, 0.24))
	_root.draw_polyline(pts, Color(0.79, 0.66, 0.42, 0.7), 1.0)
