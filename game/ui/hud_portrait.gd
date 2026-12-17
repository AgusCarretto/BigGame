class_name HudPortrait
extends Button
## R3.9a: el retrato del personaje en el marco del HUD, arriba a la izquierda: su cara con el pelo, la piel y la ropa
## de la creación, en un marquito de cuero y oro (las piezas del menú). Abre la pantalla de personaje; también la
## tecla C y el botón Select/View del mando (CharacterScreen). Con puntos para repartir lleva "+N" en dorado y el
## marco respira suave. (La experiencia va en la fila de abajo del HUD: una rayita acá se leía como un error.)
## El área de toque es más grande que el dibujo (TOUCH_PAD): el pulgar no tiene que acertar justo.

const SIZE: float = 36.0
## Lo que el toque se extiende afuera del dibujo (a la izquierda y arriba llega al borde de la pantalla).
const TOUCH_PAD: Vector2 = Vector2(6, 6)
## Dónde quedan los pies del personaje dentro del hueco de 30×30 (así la cara queda en el medio).
const FEET: Vector2 = Vector2(15, 48)
const INNER: Rect2 = Rect2(3, 3, 30, 30)
## Un ciclo del pulso con puntos (segundos).
const PULSE: float = 1.6

var points: int = 0
## Si se ve (el HUD lo baja un poco cuando algo importante pasa debajo).
var _visual: CharacterVisual
var _over: Control
var _t: float = 0.0
var _look: String = ""
var _pop: float = 0.0


func _ready() -> void:
	name = "Portrait"
	focus_mode = Control.FOCUS_NONE
	size = Vector2(SIZE, SIZE)
	custom_minimum_size = size
	var up: StyleBoxTexture = MenuArt.style("boton", 3)
	var down: StyleBoxTexture = MenuArt.style("boton_abajo", 3)
	for st: String in ["normal", "hover", "focus", "disabled"]:
		add_theme_stylebox_override(st, up)
	for st: String in ["pressed", "hover_pressed"]:
		add_theme_stylebox_override(st, down)
	var hole := Panel.new()
	hole.name = "Hole"
	hole.add_theme_stylebox_override("panel", MenuArt.style("hueco", 0))
	hole.position = INNER.position
	hole.size = INNER.size
	hole.clip_contents = true
	hole.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hole)
	_visual = CharacterVisual.new()
	_visual.name = "Face"
	_visual.position = FEET
	hole.add_child(_visual)
	_over = Control.new()
	_over.name = "Over"
	_over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_over.size = size
	_over.draw.connect(_on_draw_over)
	add_child(_over)
	refresh_look()


## El área que atiende el toque (más grande que el dibujo).
func touch_rect() -> Rect2:
	return get_global_rect().grow_individual(TOUCH_PAD.x, TOUCH_PAD.y, TOUCH_PAD.x, TOUCH_PAD.y)


func _has_point(point: Vector2) -> bool:
	return Rect2(-TOUCH_PAD, size + TOUCH_PAD * 2.0).has_point(point)


## Vuelve a armar la cara si cambió el personaje (cuerpo o colores).
func refresh_look() -> void:
	var key: String = Progress.hero_body() + str(Progress.hero_look())
	if key == _look:
		return
	_look = key
	_visual.build(Progress.hero_body())
	_visual.apply_look(Progress.hero_look())
	_visual.set_hidden("weapon", true)
	_visual.play("idle", Vector2.DOWN)


## Puntos para repartir.
func set_state(p: int) -> void:
	if p > points:
		_pop = 1.0
	points = p
	_over.queue_redraw()


## Un saltito (cuando llega un punto volando: R3.9b).
func pop() -> void:
	_pop = 1.0


func _process(delta: float) -> void:
	_t = fmod(_t + delta, PULSE * 100.0)
	_pop = move_toward(_pop, 0.0, delta * 3.0)
	if points > 0 or _pop > 0.0:
		_over.queue_redraw()


func _on_draw_over() -> void:
	if points <= 0:
		return
	# Con puntos: el borde respira en dorado (suave, nunca parpadea).
	var k: float = 0.5 + 0.5 * sin(_t / PULSE * TAU)
	var gold := Color(UiKit.GOLD, 0.25 + 0.45 * k + 0.3 * _pop)
	_over.draw_rect(Rect2(Vector2(-1, -1), size + Vector2(2, 2)), gold, false, 1.0)
	_over.draw_rect(Rect2(Vector2(0, 0), size), Color(gold, gold.a * 0.5), false, 1.0)
	# "+N" adentro, abajo a la derecha, sobre una placa oscura (afuera casi tocaba el "Nv" del HUD).
	var font: Font = UiText.font()
	var text: String = "+%d" % points
	var tw: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiText.SIZE).x
	var at := Vector2(size.x - tw - 2, size.y - 3 - roundf(_pop * 2.0))
	_over.draw_rect(Rect2(at + Vector2(-2, -11), Vector2(tw + 4, 13)), Color(0.05, 0.03, 0.07, 0.8))
	_over.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiText.SIZE, 4, UiText.OUTLINE)
	_over.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiText.SIZE, UiKit.GOLD.lerp(Color.WHITE, _pop * 0.6))
