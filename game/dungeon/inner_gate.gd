class_name InnerGate
extends StaticBody2D
## Reja dentro de una sala (letra R del plano): parte la sala o encierra un cofre. Una tira horizontal de R se ve de
## frente (barrotes de pie sobre la fila); una vertical, de costado, como las puertas de los costados. Lleva la gema
## del color de la palanca o la placa que la abre (docs/diseno/mazmorra-zona1.md, §6). Abierta, se hunde entera en una
## ranura a ras del piso: se pasa por arriba.
## El origen es la esquina de abajo a la izquierda de la tira, para ordenarse por profundidad con el jugador.

## Con cerrojo: se abre con una llave chica (botón de acción) y no con palancas.
signal unlock(gate: InnerGate)
## Cambió de verdad (cerrarse puede demorar, si hay alguien encima).
signal changed

var color_id: String = "azul"
var locked: bool = false
var _use: Interactable
var tiles: int = 1
var vertical: bool = false
var is_open: bool = false
var _p: float = 0.0
var _shape: CollisionShape2D
var _tween: Tween
## R3.12a: se tiene que cerrar, pero hay alguien parado encima.
var _closing: bool = false
var _track: Node2D
## La gema del medio, con luz propia (DungeonBits.gem_layer), y dónde va (INF: no se ve).
var _gem: Node2D
var _gem_at: Vector2 = Vector2.INF
var _track_gem: Node2D


func _ready() -> void:
	_gem = DungeonBits.gem_layer(self, _draw_gem)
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
	_track = Node2D.new()
	_track.name = "Track"
	_track.z_index = -13
	_track.draw.connect(_draw_track)
	add_child(_track)
	_track_gem = DungeonBits.gem_layer(_track, _draw_track_gem)
	if locked:
		_use = Interactable.new()
		_use.verb = Interactable.Verb.OPEN
		_use.reach = 34.0
		_use.position = Vector2(30, 0) if vertical else Vector2(span / 2.0, 14)
		_use.bubble_offset = Vector2(0, -50)
		_use.enabled = not is_open
		_use.used.connect(func() -> void: unlock.emit(self))
		add_child(_use)


## Abre o cierra. Con alguien parado encima no se cierra: espera a que salga (nadie queda adentro de la reja).
func set_open(v: bool, animate: bool = true) -> void:
	_closing = false
	if v == is_open:
		return
	if not v and is_inside_tree() and _occupied():
		_closing = true
		return
	is_open = v
	_shape.set_deferred("disabled", v)
	if _use:
		_use.enabled = not v
	changed.emit()
	if _tween:
		_tween.kill()
	if not animate or not is_inside_tree():
		_set_p(1.0 if v else 0.0)
		return
	_tween = create_tween()
	_tween.tween_method(_set_p, _p, 1.0 if v else 0.0, Door.ANIM).set_trans(Tween.TRANS_QUAD)


func _set_p(x: float) -> void:
	_p = x
	queue_redraw()
	if _track:
		_track.queue_redraw()


func _physics_process(_delta: float) -> void:
	if _closing and not _occupied():
		set_open(false)


## Si el jugador o un enemigo está en el lugar de la reja.
func _occupied() -> bool:
	var q := PhysicsShapeQueryParameters2D.new()
	q.shape = _shape.shape
	q.transform = _shape.global_transform
	q.collision_mask = Player.PLAYER_LAYER | Player.ENEMY_LAYER
	return not get_world_2d().direct_space_state.intersect_shape(q, 1).is_empty()


func _draw() -> void:
	_gem_at = Vector2.INF
	_gem.queue_redraw()
	if _p >= 1.0:
		return
	var span: float = tiles * 32.0
	if vertical:
		# De costado: la hoja de barrotes en el medio de la columna, entre dos rieles. Al abrirse se hunde hacia el sur.
		var h: float = (span + 4.0) * (1.0 - _p)
		_rail(Rect2(2, -h - 6, 28, 6))
		if h > 2.0:
			_bars(Rect2(6, -h, 20, h), 6.0)
		_rail(Rect2(2, -4, 28, 5))
		return
	# De frente: postes en las puntas y barrotes de 44 px de alto (asoman sobre la fila de atrás). Al abrirse se hunde
	# entera en la ranura del piso (R3.12a: antes los barrotes subían y quedaba un travesaño flotando, como una baranda
	# que se podía pisar).
	var h2: float = 44.0 * (1.0 - _p)
	if h2 > 2.0:
		_bars(Rect2(3, -h2, span - 6, h2), 8.0)
	_rail(Rect2(-2, -h2 - 4, span + 4, 5))
	for x: float in [-3.0, span - 3.0]:
		draw_rect(Rect2(x, -h2 - 4, 6, h2 + 4), Door.OUT)
		draw_rect(Rect2(x + 1, -h2 - 3, 4, h2 + 2), Door.STONE)
		draw_rect(Rect2(x + 1, -h2 - 3, 1, h2 + 2), Door.STONE_LIGHT)


## La ranura del piso (siempre a ras, debajo de los personajes): una solera de piedra con los agujeros de los barrotes y
## la gema chica del color. Abierta, es lo único que queda de la reja.
func _draw_track() -> void:
	var span: float = tiles * 32.0
	var r := Rect2(10, -span, 12, span) if vertical else Rect2(0, -10, span, 10)
	_track.draw_rect(r, Door.STONE_DARK.darkened(0.25))
	_track.draw_rect(r.grow(-1), Door.STONE_DARK)
	if vertical:
		_track.draw_rect(Rect2(r.position + Vector2(1, 1), Vector2(1, r.size.y - 2)), Door.STONE)
	else:
		_track.draw_rect(Rect2(r.position + Vector2(1, 1), Vector2(r.size.x - 2, 1)), Door.STONE)
	var n: int = int((span - 4.0) / 8.0)
	for k: int in n:
		var at := Vector2(16, -span + 6.0 + k * 8.0) if vertical else Vector2(6.0 + k * 8.0, -5)
		_track.draw_rect(Rect2(at - Vector2(2, 2), Vector2(4, 4)), Door.OUT)
		_track.draw_rect(Rect2(at - Vector2(1, 1), Vector2(2, 2)), Door.IRON)
		_track.draw_rect(Rect2(at - Vector2(1, 1), Vector2(1, 1)), Door.IRON_LIGHT)
	_track_gem.queue_redraw()


func _draw_track_gem(n: Node2D) -> void:
	if locked or _p <= 0.4:
		return
	var span: float = tiles * 32.0
	var gem: Color = Door.GEMS.get(color_id, Door.GEMS["azul"])
	var c := Vector2(16, floorf(-span / 2.0)) if vertical else Vector2(floorf(span / 2.0), -5)
	n.draw_rect(Rect2(c - Vector2(4, 4), Vector2(8, 8)), Door.OUT)
	n.draw_rect(Rect2(c - Vector2(3, 3), Vector2(6, 6)), gem.darkened(0.35))
	n.draw_rect(Rect2(c - Vector2(2, 2), Vector2(4, 4)), gem.darkened(0.1))
	n.draw_rect(Rect2(c - Vector2(2, 2), Vector2(2, 1)), gem.lightened(0.4))


func _rail(r: Rect2) -> void:
	draw_rect(r, Door.OUT)
	draw_rect(r.grow(-1), Door.STONE)
	draw_rect(Rect2(r.position + Vector2(1, 1), Vector2(r.size.x - 2, 1)), Door.STONE_LIGHT)


## Barrotes de arriba hacia abajo en r, con dos travesaños y la gema en el medio.
func _bars(r: Rect2, step: float) -> void:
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
		_gem_at = c


func _draw_gem(n: Node2D) -> void:
	if _gem_at == Vector2.INF:
		return
	var gem: Color = Door.GEMS.get(color_id, Door.GEMS["azul"])
	n.draw_rect(Rect2(_gem_at - Vector2(3, 3), Vector2(6, 6)), gem.darkened(0.25))
	n.draw_rect(Rect2(_gem_at - Vector2(2, 2), Vector2(4, 4)), gem)
	n.draw_rect(Rect2(_gem_at - Vector2(2, 2), Vector2(2, 1)), gem.lightened(0.5))
