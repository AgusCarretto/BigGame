class_name Interactable
extends Node2D
## Algo que se usa con el botón de acción: un NPC (hablar), una puerta o la entrada (entrar), una salida de la
## mazmorra (bajar o volver), un cofre (abrir). Nada se abre solo al pasar: cuando es lo más cercano al jugador y
## está a su alcance, aparece un globito blanco encima (que también se puede tocar) y el botón de acción (R3.2: aparte
## del de ataque) muestra qué hace. Quién está a tiro lo decide Interaction; este nodo va en los pies del NPC o en la base de la puerta.

signal used

## Jerarquía (R2.1): la historia en dorado, los servicios (tienda, herrería, casa) en blanco y lo que solo adorna
## (mirar, tocar, golpear) más apagado, para que no todo pida lo mismo.
enum Tier { NORMAL, STORY, SERVICE, AMBIENT }
const TIER_TINT: Dictionary = {Tier.NORMAL: Color(1, 1, 1), Tier.STORY: Color(1.0, 0.84, 0.38), Tier.SERVICE: Color(1, 1, 1), Tier.AMBIENT: Color(0.78, 0.78, 0.82, 0.8)}

enum Verb { TALK, ENTER, DOWN, BACK, OPEN, REST, EXIT, KNOCK, LOOK, TOUCH, FEED, FISH, TAKE, READ, PULL, UP, PUSH }

const BUBBLES: Texture2D = preload("res://assets/propio/globos.png")
const VERB_KEYS: Dictionary = {Verb.TALK: "VERB_TALK", Verb.ENTER: "VERB_ENTER", Verb.DOWN: "VERB_DOWN", Verb.BACK: "VERB_BACK", Verb.OPEN: "VERB_OPEN", Verb.REST: "VERB_REST", Verb.EXIT: "VERB_EXIT", Verb.KNOCK: "VERB_KNOCK", Verb.LOOK: "VERB_LOOK", Verb.TOUCH: "VERB_TOUCH", Verb.FEED: "VERB_FEED", Verb.FISH: "VERB_FISH", Verb.TAKE: "VERB_TAKE", Verb.READ: "VERB_READ", Verb.PULL: "VERB_PULL", Verb.UP: "VERB_UP", Verb.PUSH: "VERB_PUSH"}
## Cuadro del globito: puntos (hablar), flecha arriba (entrar, volver, abrir), flecha abajo (bajar).
const BUBBLE_FRAME: Dictionary = {Verb.TALK: 0, Verb.ENTER: 1, Verb.DOWN: 2, Verb.BACK: 1, Verb.OPEN: 1, Verb.REST: 0, Verb.EXIT: 2, Verb.KNOCK: 1, Verb.LOOK: 0, Verb.TOUCH: 1, Verb.FEED: 0, Verb.FISH: 1, Verb.TAKE: 1, Verb.READ: 0, Verb.PULL: 1, Verb.UP: 2, Verb.PUSH: 1}
const TAP_SIZE: Vector2 = Vector2(30, 28)

var verb: Verb = Verb.TALK
## Hasta qué distancia de los pies del jugador se puede usar (px).
var reach: float = 36.0
## Dónde va el globito, relativo a este nodo (sobre la cabeza o la puerta).
var bubble_offset: Vector2 = Vector2(0, -62)
var enabled: bool = true
## R3.12b: lo que ocupa dibujado, alrededor de su punto (vacío: 32 px de ancho y hasta el globito). Los botones táctiles
## y el HUD se vuelven transparentes si lo tapan (Hud.world_rects).
var area: Rect2 = Rect2()
var tier: Tier = Tier.NORMAL:
	set(value):
		tier = value
		if _bubble:
			_bubble.modulate = TIER_TINT[tier]

var _bubble: Sprite2D
var _tap: Button
var _focused: bool = false
var _t: float = 0.0
var _tween: Tween


## Lo que ocupa (local): `area` o, si no se puso, una figura de 32 px de ancho hasta el globito.
func drawn_rect() -> Rect2:
	if area.has_area():
		return area
	var h: float = maxf(24.0, -bubble_offset.y)
	return Rect2(Vector2(-16, -h), Vector2(32, h + 4))


func _ready() -> void:
	add_to_group(&"interactables")
	_bubble = Sprite2D.new()
	_bubble.texture = BUBBLES
	_bubble.hframes = 3
	_bubble.frame = BUBBLE_FRAME[verb]
	_bubble.position = bubble_offset
	_bubble.z_index = 60
	_bubble.z_as_relative = false
	_bubble.scale = Vector2.ZERO
	_bubble.visible = false
	_bubble.modulate = TIER_TINT[tier]
	add_child(_bubble)
	# Tocar el globito es lo mismo que el botón de acción.
	_tap = Button.new()
	_tap.flat = true
	_tap.focus_mode = Control.FOCUS_NONE
	for st: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		_tap.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	_tap.size = TAP_SIZE
	_tap.position = bubble_offset - TAP_SIZE / 2.0
	_tap.z_index = 60
	_tap.z_as_relative = false
	_tap.visible = false
	_tap.pressed.connect(interact)
	add_child(_tap)


func verb_text() -> String:
	return tr(VERB_KEYS[verb])


func is_focused() -> bool:
	return _focused


func bubble_visible() -> bool:
	return _bubble.visible


func set_focused(on: bool) -> void:
	if on == _focused:
		return
	_focused = on
	_tap.visible = on
	if _tween:
		_tween.kill()
	_tween = create_tween()
	if on:
		_bubble.visible = true
		_tween.tween_property(_bubble, "scale", Vector2.ONE, 0.18).from(Vector2(0.3, 0.3)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		_tween.tween_property(_bubble, "scale", Vector2.ZERO, 0.1)
		_tween.tween_callback(func() -> void: _bubble.visible = false)


## R3.8b: esconde el globito un rato sin perder el foco (mientras se empuja una piedra, el globito taparía al jugador).
func hide_bubble(on: bool) -> void:
	_bubble.self_modulate.a = 0.0 if on else 1.0
	_tap.visible = _focused and not on


func interact() -> void:
	if enabled:
		used.emit()


## Lo que ocupa el globito en pantalla (para que el joystick no se active al tocarlo).
func bubble_screen_rect() -> Rect2:
	var xf: Transform2D = get_global_transform_with_canvas()
	var a: Vector2 = xf * (bubble_offset - TAP_SIZE / 2.0)
	var b: Vector2 = xf * (bubble_offset + TAP_SIZE / 2.0)
	return Rect2(a, b - a).abs()


func _process(delta: float) -> void:
	if not _bubble.visible:
		return
	_t += delta
	_bubble.position.y = bubble_offset.y + round(sin(_t * 3.0) * 1.5)
