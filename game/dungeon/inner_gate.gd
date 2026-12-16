class_name InnerGate
extends StaticBody2D
## Reja dentro de una sala (letra R del plano): parte la sala o encierra un cofre. Una tira horizontal de R se ve de
## frente (barrotes de pie sobre la fila); una vertical, de costado, como las puertas de los costados. Lleva la gema
## del color de la palanca o la placa que la abre (docs/diseno/mazmorra-zona1.md, §6). Abierta, los barrotes suben.
## El origen es la esquina de abajo a la izquierda de la tira, para ordenarse por profundidad con el jugador.

## Con cerrojo: se abre con una llave chica (botón de acción) y no con palancas.
signal unlock(gate: InnerGate)

var color_id: String = "azul"
var locked: bool = false
var _use: Interactable
var tiles: int = 1
var vertical: bool = false
var is_open: bool = false
var _p: float = 0.0
var _shape: CollisionShape2D
var _tween: Tween


func _ready() -> void:
	collision_layer = Room.WALL_LAYER | Interaction.SIGHT_LAYER
	collision_mask = 0
	_p = 1.0 if is_open else 0.0
	_shape = CollisionShape2D.new()
	var r := RectangleShape2D.new()
	var span: float = tiles * 32.0
	r.size = Vector2(32, span) if vertical else Vector2(span, 32)
	_shape.shape = r
	_shape.position = Vector2(16, -span / 2.0) if vertical else Vector2(span / 2.0, -16)
	_shape.disabled = is_open
	add_child(_shape)
	if locked:
		_use = Interactable.new()
		_use.verb = Interactable.Verb.OPEN
		_use.reach = 34.0
		_use.position = Vector2(30, 0) if vertical else Vector2(span / 2.0, 14)
		_use.bubble_offset = Vector2(0, -50)
		_use.enabled = not is_open
		_use.used.connect(func() -> void: unlock.emit(self))
		add_child(_use)


func set_open(v: bool, animate: bool = true) -> void:
	if v == is_open:
		return
	is_open = v
	_shape.set_deferred("disabled", v)
	if _use:
		_use.enabled = not v
	if _tween:
		_tween.kill()
	if not animate or not is_inside_tree():
		_p = 1.0 if v else 0.0
		queue_redraw()
		return
	_tween = create_tween()
	_tween.tween_method(func(x: float) -> void:
		_p = x
		queue_redraw(), _p, 1.0 if v else 0.0, Door.ANIM).set_trans(Tween.TRANS_QUAD)


func _draw() -> void:
	var span: float = tiles * 32.0
	var gem: Color = Door.GEMS.get(color_id, Door.GEMS["azul"])
	if vertical:
		# De costado: rieles de piedra arriba y abajo, la hoja de barrotes en el medio de la columna.
		_rail(Rect2(2, -span - 10, 28, 6))
		_rail(Rect2(2, -4, 28, 5))
		var h: float = (span + 4.0) * (1.0 - _p)
		if h > 2.0:
			_bars(Rect2(6, -span - 4, 20, h), 6.0, gem)
		return
	# De frente: postes en las puntas y barrotes de 44 px de alto (asoman sobre la fila de atrás).
	var top: float = -44.0
	_rail(Rect2(-2, top - 4, span + 4, 5))
	for x: float in [-3.0, span - 3.0]:
		draw_rect(Rect2(x, top - 4, 6, 46), Door.OUT)
		draw_rect(Rect2(x + 1, top - 3, 4, 44), Door.STONE)
		draw_rect(Rect2(x + 1, top - 3, 1, 44), Door.STONE_LIGHT)
	var h2: float = 44.0 * (1.0 - _p)
	if h2 > 2.0:
		_bars(Rect2(3, top, span - 6, h2), 8.0, gem)


func _rail(r: Rect2) -> void:
	draw_rect(r, Door.OUT)
	draw_rect(r.grow(-1), Door.STONE)
	draw_rect(Rect2(r.position + Vector2(1, 1), Vector2(r.size.x - 2, 1)), Door.STONE_LIGHT)


## Barrotes de arriba hacia abajo en r, con dos travesaños y la gema en el medio.
func _bars(r: Rect2, step: float, gem: Color) -> void:
	draw_rect(r, Color(0, 0, 0, 0.22))
	var x: float = r.position.x + 1.0
	while x < r.end.x - 2.0:
		draw_rect(Rect2(x, r.position.y, 4, r.size.y), Door.OUT)
		draw_rect(Rect2(x + 1, r.position.y, 2, r.size.y - 1), Door.IRON)
		draw_rect(Rect2(x + 1, r.position.y, 1, r.size.y - 1), Door.IRON_LIGHT)
		draw_rect(Rect2(x + 1, r.end.y - 1, 2, 2), Door.IRON_LIGHT)
		x += step
	var full: float = (tiles * 32.0 + 4.0) if vertical else 44.0
	for frac: float in [0.25, 0.7]:
		var y: float = r.end.y - full * (1.0 - frac)
		if y > r.position.y:
			draw_rect(Rect2(r.position.x, y, r.size.x, 4), Door.OUT)
			draw_rect(Rect2(r.position.x + 1, y + 1, r.size.x - 2, 2), Door.IRON)
	var gy: float = r.end.y - full * 0.5
	if gy > r.position.y + 6.0 and locked:
		# Candado chico en vez de gema.
		var k := Vector2(r.get_center().x, gy).floor()
		draw_rect(Rect2(k + Vector2(-2, -7), Vector2(5, 4)), Door.OUT)
		draw_rect(Rect2(k + Vector2(-4, -4), Vector2(9, 8)), Door.OUT)
		draw_rect(Rect2(k + Vector2(-3, -3), Vector2(7, 6)), Door.IRON_LIGHT)
		draw_rect(Rect2(k + Vector2(0, -1), Vector2(1, 3)), Door.OUT)
	elif gy > r.position.y + 6.0:
		var c := Vector2(r.get_center().x, gy).floor()
		draw_rect(Rect2(c - Vector2(7, 6), Vector2(14, 12)), Door.OUT)
		draw_rect(Rect2(c - Vector2(6, 5), Vector2(12, 10)), Door.IRON)
		draw_rect(Rect2(c - Vector2(3, 3), Vector2(6, 6)), gem.darkened(0.25))
		draw_rect(Rect2(c - Vector2(2, 2), Vector2(4, 4)), gem)
		draw_rect(Rect2(c - Vector2(2, 2), Vector2(2, 1)), gem.lightened(0.5))
