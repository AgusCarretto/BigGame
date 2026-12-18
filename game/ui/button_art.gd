class_name ButtonArt
## R3.12b: el arte de los botones táctiles (assets/propio/botones.png, de tools/arte/botones.js): un disco con aro de
## bronce biselado (luz arriba, sombra abajo) para cada botón, hundido al apretarlo, y un ícono con volumen y contorno.
## Todo se dibuja a 1:1 sobre la base de 640×360, así la escala entera de la pantalla lo deja nítido en el celular.

const TEX: Texture2D = preload("res://assets/propio/botones.png")
const DATA_PATH: String = "res://data/art/botones.json"
## El cuerpo y el ícono de cada botón (el de acción elige su ícono según el verbo).
const BODY: Dictionary = {&"attack": "boton_ataque", &"action": "boton_accion", &"dodge": "boton_dash", &"item": "boton_pocion", &"bomb": "boton_bomba"}
const ICON: Dictionary = {&"attack": "espada", &"dodge": "dash", &"item": "pocion", &"bomb": "bomba"}
const VERB_ICON: Dictionary = {
	Interactable.Verb.TALK: "hablar", Interactable.Verb.ENTER: "entrar", Interactable.Verb.DOWN: "bajar",
	Interactable.Verb.BACK: "subir", Interactable.Verb.OPEN: "abrir", Interactable.Verb.REST: "descansar",
	Interactable.Verb.EXIT: "salir", Interactable.Verb.KNOCK: "golpear", Interactable.Verb.LOOK: "mirar",
	Interactable.Verb.TOUCH: "mano", Interactable.Verb.FEED: "alimentar", Interactable.Verb.FISH: "pescar",
	Interactable.Verb.TAKE: "mano", Interactable.Verb.READ: "leer", Interactable.Verb.PULL: "palanca",
	Interactable.Verb.UP: "subir", Interactable.Verb.PUSH: "empujar",
}
## Sin nada para usar (sin pociones, sin bombas): apagado y sin color.
const EMPTY: Color = Color(0.42, 0.42, 0.5, 0.75)
const EMPTY_BODY: Color = Color(0.6, 0.58, 0.64, 0.85)
## La recarga: lo que falta, tapado con esta sombra (como la aguja de un reloj), y el filo que avanza.
const COOLING: Color = Color(0.03, 0.02, 0.06, 0.62)
const EDGE: Color = Color(1.0, 0.9, 0.6, 0.9)

static var _pieces: Dictionary = {}


static func rect(piece: String) -> Rect2:
	if _pieces.is_empty():
		_pieces = (JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH)) as Dictionary)["piezas"]
	var p: Array = _pieces.get(piece, [0, 0, 0, 0])
	return Rect2(p[0], p[1], p[2], p[3])


static func verb_icon(verb: int) -> String:
	return str(VERB_ICON.get(verb, "mano"))


## El cuerpo del botón, centrado en `c`.
static func draw_body(n: CanvasItem, c: Vector2, action: StringName, pressed: bool, has: bool = true) -> void:
	_draw(n, c, str(BODY[action]) + ("_apretado" if pressed else ""), Color.WHITE if has else EMPTY_BODY)


## El ícono, centrado; apretado baja 1 px con el botón.
static func draw_icon(n: CanvasItem, c: Vector2, icon: String, pressed: bool, has: bool = true) -> void:
	_draw(n, c + Vector2(0, 1 if pressed else 0), icon, Color.WHITE if has else EMPTY)


## La recarga: el sector que falta (de arriba hacia la derecha, como un reloj) oscuro, con el filo claro.
static func draw_cooldown(n: CanvasItem, c: Vector2, r: float, progress: float) -> void:
	if progress >= 1.0:
		return
	var from: float = -PI / 2.0 + TAU * clampf(progress, 0.0, 1.0)
	var to: float = -PI / 2.0 + TAU
	var pts := PackedVector2Array([c])
	var steps: int = maxi(2, int((to - from) / 0.16))
	for i: int in steps + 1:
		pts.append(c + Vector2.from_angle(lerpf(from, to, float(i) / steps)) * r)
	if to - from > 0.02:
		n.draw_colored_polygon(pts, COOLING)
	n.draw_line(c, c + Vector2.from_angle(from) * r, EDGE, 1.0)


## Cuántas quedan: una chapita abajo a la derecha con el número.
static func draw_count(n: CanvasItem, c: Vector2, r: float, amount: int) -> void:
	var font: Font = UiText.font()
	var text: String = str(amount)
	var w: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiText.SIZE).x
	var mid: Vector2 = (c + Vector2(r, r) * 0.74).round()
	_draw(n, mid, "chapa", Color.WHITE)
	var at := Vector2(roundf(mid.x - w / 2.0 + 0.5), mid.y + 5)
	n.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiText.SIZE, Color(1.0, 0.95, 0.8) if amount > 0 else Color(0.75, 0.72, 0.75))


## El joystick: la base y la perilla (a es la opacidad: en reposo, más baja).
static func draw_stick(n: CanvasItem, base: Vector2, knob: Vector2, a: float) -> void:
	_draw(n, base, "palanca_base", Color(1, 1, 1, a))
	_draw(n, knob, "palanca_perilla", Color(1, 1, 1, a))


static func _draw(n: CanvasItem, c: Vector2, piece: String, tint: Color) -> void:
	var src: Rect2 = rect(piece)
	n.draw_texture_rect_region(TEX, Rect2((c - src.size / 2.0).round(), src.size), src, tint)
