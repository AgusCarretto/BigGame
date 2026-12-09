class_name PressurePlate
extends Node2D
## Placa de presión de la mazmorra (docs/diseno/mazmorra-zona1.md, §6): una losa de piedra con un rombo grabado que se
## hunde con un "clic" cuando algo la aprieta (el jugador, un bloque, un barril o un enemigo que camina; los
## murciélagos vuelan y no la aprietan). Quién la aprieta lo decide RoomPuzzle; la placa solo se dibuja y suena.
## Dibujada por código (arte propio), con los colores de piedra de las puertas.

signal changed(plate: PressurePlate, down: bool)

var tile: Vector2i
var down: bool = false
## M5.1, placa de baba (letra q del plano): solo la aprieta una baba, que se queda pegada encima. Losa verdosa con
## una gota grabada en vez del rombo.
var slime_only: bool = false
var sfx: Callable
var _sink: float = 0.0
var _tween: Tween


func _ready() -> void:
	z_index = -12
	_sink = 1.0 if down else 0.0


func set_down(v: bool) -> void:
	if v == down:
		return
	down = v
	if sfx.is_valid():
		sfx.call("click", 1.25 if v else 0.85)
	if _tween:
		_tween.kill()
	if not is_inside_tree():
		_sink = 1.0 if v else 0.0
		return
	_tween = create_tween()
	_tween.tween_method(func(x: float) -> void:
		_sink = x
		queue_redraw(), _sink, 1.0 if v else 0.0, 0.08)
	changed.emit(self, v)


## Dónde la aprieta algo que está parado en esa posición (pies), con un margen hacia adentro.
func covers(pos: Vector2, margin: float) -> bool:
	return Rect2(position - Vector2(16, 16), Vector2(32, 32)).grow(-margin).has_point(pos)


func _draw() -> void:
	if slime_only:
		_draw_slime_plate()
		return
	var out := Door.OUT
	# Marco hundido en el piso.
	draw_rect(Rect2(-14, -14, 28, 28), out)
	draw_rect(Rect2(-13, -13, 26, 26), Door.STONE_DARK)
	# La losa: alta (borde claro arriba, sombra abajo) o hundida 2 px y más oscura.
	var s: float = roundf(_sink * 2.0)
	var top := Door.STONE.lerp(Door.STONE_DARK, _sink * 0.4)
	draw_rect(Rect2(-12, -12 + s, 24, 22 - s), top)
	draw_rect(Rect2(-12, -12 + s, 24, 1), Door.STONE_LIGHT.lerp(top, _sink))
	if s < 2.0:
		draw_rect(Rect2(-12, 10, 24, 2 - s), Door.STONE_DARK.darkened(0.3))
	# Rombo grabado: se ilumina apenas al apretarla.
	var c := Vector2(0, -1 + s)
	var glow := Color(0.98, 0.85, 0.45).lerp(Door.STONE_DARK, 1.0 - _sink)
	for i: int in 5:
		draw_rect(Rect2(c + Vector2(-i, -5 + i), Vector2(1, 1)), glow)
		draw_rect(Rect2(c + Vector2(i, -5 + i), Vector2(1, 1)), glow)
		draw_rect(Rect2(c + Vector2(-i, 5 - i), Vector2(1, 1)), glow)
		draw_rect(Rect2(c + Vector2(i, 5 - i), Vector2(1, 1)), glow)


const GOO: Color = Color(0.45, 0.78, 0.36)
const GOO_DARK: Color = Color(0.2, 0.4, 0.22)


func _draw_slime_plate() -> void:
	# Marco hundido con un borde de baba seca (verde) que se ve desde lejos.
	draw_rect(Rect2(-14, -14, 28, 28), Door.OUT)
	draw_rect(Rect2(-13, -13, 26, 26), GOO_DARK)
	var s: float = roundf(_sink * 2.0)
	var top := Door.STONE.lerp(GOO_DARK, 0.25 + _sink * 0.3)
	draw_rect(Rect2(-12, -12 + s, 24, 22 - s), top)
	draw_rect(Rect2(-12, -12 + s, 24, 1), Door.STONE_LIGHT.lerp(top, _sink))
	if s < 2.0:
		draw_rect(Rect2(-12, 10, 24, 2 - s), Door.STONE_DARK.darkened(0.3))
	# Chorreaduras de baba en las esquinas.
	for p: Vector2 in [Vector2(-12, -12), Vector2(9, -12), Vector2(-12, 7), Vector2(10, 8)]:
		draw_rect(Rect2(p + Vector2(0, s), Vector2(3, 2)), GOO.darkened(0.2))
	# Gota grabada: se ilumina al apretarla.
	var c := Vector2(0, -1 + s)
	var glow := Color(0.75, 1.0, 0.55).lerp(GOO_DARK, 1.0 - _sink)
	var rows: Array[Vector2i] = [Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 1), Vector2i(-2, 2), Vector2i(-3, 3), Vector2i(-3, 3), Vector2i(-3, 3), Vector2i(-2, 2)]
	for i: int in rows.size():
		var y: float = c.y - 4 + i
		draw_rect(Rect2(c.x + rows[i].x, y, 1, 1), glow)
		draw_rect(Rect2(c.x + rows[i].y - 1, y, 1, 1), glow)
	draw_rect(Rect2(c.x - 2, c.y + 4, 4, 1), glow)
