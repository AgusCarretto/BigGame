class_name TouchControls
extends CanvasLayer
## Controles táctiles: joystick que aparece donde toca el primer dedo en la mitad izquierda, y botones de
## ataque, esquive, objeto y bomba (TouchScreenButton con su acción: cada dedo va por su lado). El de bomba aparece solo
## en la mazmorra y con la bolsa (Player.bombs_enabled, M5.2).
## R3.2: el botón de acción va aparte del de ataque y aparece solo cuando hay algo para usar (o mientras se pesca), con
## un ícono de lo que hace (hablar, entrar, abrir, levantar, pescar...) y el verbo chico debajo.
## Con mouse también andan (project.godot emula toques).

const STICK_RADIUS: float = 34.0
const ATTACK_RADIUS: float = 36.0
const SMALL_RADIUS: float = 26.0
const ACTION_RADIUS: float = 30.0
const MARGIN: float = 16.0
const FILL: Color = Color(1, 1, 1, 0.16)
const LINE: Color = Color(1, 1, 1, 0.55)
const READY: Color = Color(1.0, 0.85, 0.45, 0.9)
const POTION_ICON: Texture2D = preload("res://assets/propio/pocion.png")
const BOMB_ICON: Texture2D = preload("res://assets/propio/bomba.png")

var player: Player

var _stick_index: int = -1
var _stick_base: Vector2
var _stick_pos: Vector2
var _buttons: Dictionary = {} # acción -> TouchScreenButton
## Qué dice el botón de acción ("Hablar", "Entrar"...) y qué ícono lleva; vacío = no hay nada para usar.
var interact_text: String = ""
var interact_verb: int = -1
@onready var _draw_node: Node2D = $Draw


func _ready() -> void:
	add_to_group(&"touch_controls")
	for spec: Array in [[&"attack", ATTACK_RADIUS], [&"action", ACTION_RADIUS], [&"dodge", SMALL_RADIUS], [&"item", SMALL_RADIUS], [&"bomb", SMALL_RADIUS]]:
		var b := TouchScreenButton.new()
		b.action = spec[0]
		var shape := CircleShape2D.new()
		shape.radius = spec[1]
		b.shape = shape
		b.passby_press = false
		add_child(b)
		_buttons[spec[0]] = b
	_buttons[&"bomb"].visible = false
	_buttons[&"dodge"].visible = false
	_buttons[&"action"].visible = false
	_draw_node.draw.connect(_on_draw)
	get_viewport().size_changed.connect(_layout)
	_layout()


## Lo que ocupa cada botón en pantalla (acción -> Rect2), para que nada se les encime.
func button_rects() -> Dictionary:
	var out: Dictionary = {}
	for action: StringName in _buttons:
		var b: TouchScreenButton = _buttons[action]
		if not b.visible:
			continue
		var r: float = (b.shape as CircleShape2D).radius
		out[action] = Rect2(b.position - Vector2(r, r), Vector2(r, r) * 2.0)
	return out


## El botón de acción: el verbo y el ícono de lo que hay para usar, o nada (se esconde).
func set_interact(target: Interactable) -> void:
	interact_text = target.verb_text() if is_instance_valid(target) else ""
	interact_verb = int(target.verb) if is_instance_valid(target) else -1


## Se ve si hay algo para usar, o mientras se pesca (mantenerlo recoge la línea).
func sync_action() -> void:
	var fishing: bool = player != null and is_instance_valid(player) and player.state == Player.State.FISH
	_buttons[&"action"].visible = interact_text != "" or fishing


func _bubble_hit(pos: Vector2) -> bool:
	var inter: Node = get_tree().get_first_node_in_group(&"interaction")
	return inter != null and inter.call("bubble_hit", pos)


## R3.9a: el retrato del HUD (abre la pantalla de personaje) tampoco mueve el joystick.
func _portrait_hit(pos: Vector2) -> bool:
	var hud: Node = get_tree().get_first_node_in_group(&"hud")
	if hud == null or not ("portrait" in hud):
		return false
	var p: Variant = hud.get("portrait")
	return p is HudPortrait and (p as HudPortrait).is_visible_in_tree() and (p as HudPortrait).touch_rect().has_point(pos)


## El botón de bomba: solo si el jugador puede poner bombas (en la mazmorra y con la bolsa).
func sync_bomb() -> void:
	_buttons[&"bomb"].visible = player != null and is_instance_valid(player) and player.bombs_enabled


## R3.7c: el botón del dash no se ve hasta que se aprende.
func sync_dash() -> void:
	_buttons[&"dodge"].visible = player != null and is_instance_valid(player) and player.can_dash()


func attack_button_center() -> Vector2:
	return _buttons[&"attack"].position


func _layout() -> void:
	var size: Vector2 = get_viewport().get_visible_rect().size
	var attack: Vector2 = size - Vector2(MARGIN + ATTACK_RADIUS, MARGIN + ATTACK_RADIUS)
	_buttons[&"attack"].position = attack
	_buttons[&"dodge"].position = attack + Vector2(-ATTACK_RADIUS - SMALL_RADIUS - 14, 10)
	_buttons[&"item"].position = attack + Vector2(-6, -ATTACK_RADIUS - SMALL_RADIUS - 14)
	_buttons[&"bomb"].position = attack + Vector2(-ATTACK_RADIUS - SMALL_RADIUS - 8, -ATTACK_RADIUS - SMALL_RADIUS + 2)
	# A la izquierda del esquive, en la fila de abajo: el pulgar llega sin estirarse y no se confunde con la espada.
	_buttons[&"action"].position = _buttons[&"dodge"].position + Vector2(-SMALL_RADIUS - ACTION_RADIUS - 14, -6)


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		# Tocar el globito de algo para usar no mueve el joystick (el globito lo atiende solo).
		var on_bubble: bool = t.pressed and (_bubble_hit(t.position) or _portrait_hit(t.position))
		if t.pressed and not on_bubble and _stick_index == -1 and t.position.x < get_viewport().get_visible_rect().size.x * 0.5:
			_stick_index = t.index
			_stick_base = t.position
			_stick_pos = t.position
			_update_stick()
		elif not t.pressed and t.index == _stick_index:
			_stick_index = -1
			_update_stick()
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		if d.index == _stick_index:
			_stick_pos = d.position
			_update_stick()


## Suelta el joystick (al cerrar el menú: el dedo que se levantó con el juego en pausa no llegó a soltarlo).
func release_stick() -> void:
	_stick_index = -1
	_update_stick()


func _update_stick() -> void:
	var v: Vector2 = Vector2.ZERO
	if _stick_index != -1:
		v = ((_stick_pos - _stick_base) / STICK_RADIUS).limit_length(1.0)
		if v.length() < 0.15:
			v = Vector2.ZERO
	if player:
		player.move_input = v


## Botones que se marcan con un anillo dorado que late (la primera pelea enseña atacar y esquivar).
var hints: Array[StringName] = []
var _hint_t: float = 0.0


func hint(actions: Array[StringName]) -> void:
	hints = actions
	_hint_t = 0.0


func _process(delta: float) -> void:
	_hint_t += delta
	sync_bomb()
	sync_dash()
	sync_action()
	_draw_node.queue_redraw()


func _on_draw() -> void:
	var n := _draw_node
	if _stick_index != -1:
		n.draw_circle(_stick_base, STICK_RADIUS, FILL)
		n.draw_arc(_stick_base, STICK_RADIUS, 0, TAU, 32, LINE, 1.0)
		var knob: Vector2 = _stick_base + (_stick_pos - _stick_base).limit_length(STICK_RADIUS)
		n.draw_circle(knob, 12, Color(1, 1, 1, 0.45))
	for action: StringName in _buttons:
		var b: TouchScreenButton = _buttons[action]
		if not b.visible:
			continue
		var r: float = (b.shape as CircleShape2D).radius
		var c: Vector2 = b.position
		n.draw_circle(c, r, Color(1, 1, 1, 0.3) if b.is_pressed() else FILL)
		n.draw_arc(c, r, 0, TAU, 40, LINE, 1.0)
		if hints.has(action):
			var pulse: float = 0.5 + 0.5 * sin(_hint_t * 6.0)
			n.draw_arc(c, r + 3.0 + pulse * 2.0, 0, TAU, 40, Color(1.0, 0.82, 0.3, 0.55 + 0.4 * pulse), 2.0)
		var progress: float = _cooldown_progress(action)
		if progress < 1.0:
			n.draw_arc(c, r - 2, -PI / 2, -PI / 2 + TAU * progress, 40, READY, 2.0)
		match action:
			&"attack":
				_draw_sword(n, c)
			&"action":
				n.draw_arc(c, r, 0, TAU, 40, Color(1.0, 0.85, 0.45, 0.8), 1.5)
				var fishing: bool = player != null and player.state == Player.State.FISH
				ActionIcon.draw_icon(n, c + Vector2(0, -3), fishing and Fishing.reeling, Interactable.Verb.FISH if fishing else interact_verb)
				var text: String = interact_text if interact_text != "" and not fishing else tr("VERB_REEL" if Fishing.reeling else "VERB_FISH")
				var font: Font = UiText.font()
				var w: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiText.SIZE).x
				var at: Vector2 = c + Vector2(-w / 2.0, -r - 6)
				n.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiText.SIZE, 4, UiText.OUTLINE)
				n.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiText.SIZE, Color(1.0, 0.95, 0.8))
			&"dodge":
				for dx: float in [-5.0, 3.0]:
					n.draw_polyline(PackedVector2Array([c + Vector2(dx - 3, -7), c + Vector2(dx + 4, 0), c + Vector2(dx - 3, 7)]), LINE, 2.0)
			&"item":
				n.draw_texture_rect(POTION_ICON, Rect2(c - Vector2(16, 16), Vector2(32, 32)), false, Color(1, 1, 1, 0.9 if player == null or player.potions > 0 else 0.3))
				if player:
					n.draw_string(ThemeDB.fallback_font, c + Vector2(r - 10, r - 2), str(player.potions), HORIZONTAL_ALIGNMENT_LEFT, -1, UiText.SIZE, Color.WHITE)
			&"bomb":
				var has: bool = player != null and player.bombs > 0
				n.draw_texture_rect_region(BOMB_ICON, Rect2(c - Vector2(16, 16), Vector2(32, 32)), Rect2(0, 0, 16, 16), Color(1, 1, 1, 0.9 if has else 0.3))
				if player:
					n.draw_string(ThemeDB.fallback_font, c + Vector2(r - 10, r - 2), str(player.bombs), HORIZONTAL_ALIGNMENT_LEFT, -1, UiText.SIZE, Color.WHITE)


func _draw_sword(n: Node2D, c: Vector2) -> void:
	n.draw_line(c + Vector2(-11, 11), c + Vector2(11, -11), Color(0.9, 0.92, 1.0, 0.9), 3.0)
	n.draw_line(c + Vector2(-10, 3), c + Vector2(-3, 10), Color(0.95, 0.8, 0.4, 0.9), 3.0)
	n.draw_line(c + Vector2(-14, 14), c + Vector2(-10, 10), Color(0.6, 0.4, 0.25, 0.9), 3.0)


func _cooldown_progress(action: StringName) -> float:
	if player == null:
		return 1.0
	match action:
		&"dodge":
			return player.dodge_cooldown().progress()
		&"item":
			return player.potion_cooldown().progress()
		&"bomb":
			return player.bomb_cooldown().progress()
	return 1.0
