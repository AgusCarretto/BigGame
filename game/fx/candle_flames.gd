class_name CandleFlames
extends Node2D
## R3.12b: llamitas de velas, dibujadas a píxel y vivas: cada una se inclina, crece y parpadea a su ritmo, con un halo
## suave. Un solo nodo dibuja todas las de un mueble o un altar (`points`: la punta de la mecha de cada una).
## Con luz propia: ni la noche ni las luces las apagan. Las usan la casa (Interior) y el altar del bosque (Secrets).

const OUTER: Color = Color(1.0, 0.5, 0.18)
const MIDDLE: Color = Color(1.0, 0.8, 0.34)
const CORE: Color = Color(1.0, 0.98, 0.82)
## Filas de abajo hacia arriba: ancho de afuera, del medio y del centro.
const ROWS: Array = [[2, 2, 1], [4, 2, 2], [4, 4, 2], [4, 2, 2], [2, 2, 0], [2, 0, 0], [1, 0, 0]]

var points: Array[Vector2] = []
## Tamaño del halo (px); 0: sin halo.
var halo: float = 9.0
var _t: float = 0.0
var _frame: int = -1


func _ready() -> void:
	light_mask = 0
	var mat := CanvasItemMaterial.new()
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = mat


func _process(delta: float) -> void:
	_t += delta
	# Doce cuadros por segundo alcanzan para el pixel art; entre uno y otro no se redibuja.
	var f: int = int(_t * 12.0)
	if f != _frame:
		_frame = f
		queue_redraw()


func _draw() -> void:
	for i: int in points.size():
		var p: Vector2 = points[i].round()
		var a: float = _frame * 0.9 + i * 2.4
		var lean: float = sin(a * 0.45) * 0.9 + sin(a * 0.83 + i) * 0.5
		var tall: int = 6 if sin(a * 0.7 + i * 1.3) > -0.2 else 5
		if halo > 0.0:
			var k: float = 0.5 + 0.5 * sin(a * 0.6)
			draw_circle(p + Vector2(0, -3), halo, Color(1.0, 0.62, 0.25, 0.07 + 0.02 * k))
			draw_circle(p + Vector2(0, -3), halo * 0.55, Color(1.0, 0.72, 0.35, 0.12 + 0.03 * k))
		for r: int in mini(ROWS.size(), tall + 1):
			var x: float = p.x + roundf(lean * r / 4.0)
			_row(x, p.y - r - 1, int(ROWS[r][0]), OUTER)
			_row(x, p.y - r - 1, int(ROWS[r][1]), MIDDLE)
			_row(x, p.y - r - 1, int(ROWS[r][2]), CORE)


func _row(x: float, y: float, w: int, c: Color) -> void:
	if w > 0:
		draw_rect(Rect2(x - floorf(w / 2.0), y, w, 1), c)
