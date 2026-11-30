class_name SwordTrail
extends Node2D
## Estela del espadazo: un arco de luz que se abre en la dirección del golpe mientras dura el cuadro activo y
## después se apaga. Se suma (blend aditivo) al barrido que ya trae el arte de la espada.

var aim: Vector2 = Vector2.RIGHT
var sweep_dir: float = 1.0
var arc_deg: float = 130.0
var radius: float = 24.0
var width: float = 6.0
var alpha: float = 0.4
var color: Color = Color.WHITE
var grow_time: float = 0.06
var fade_time: float = 0.14

var _t: float = 0.0


func _ready() -> void:
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = mat
	z_index = 40


func _process(delta: float) -> void:
	_t += delta
	if _t >= grow_time + fade_time:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var grow: float = clampf(_t / maxf(0.001, grow_time), 0.0, 1.0)
	var fade: float = 1.0 - clampf((_t - grow_time) / maxf(0.001, fade_time), 0.0, 1.0)
	var half: float = deg_to_rad(arc_deg) / 2.0
	var base: float = aim.angle()
	var a0: float = base - half * sweep_dir
	var a1: float = a0 + deg_to_rad(arc_deg) * grow * sweep_dir
	var steps: int = 14
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	var colors_o := PackedColorArray()
	var colors_i := PackedColorArray()
	for i in steps + 1:
		var k: float = float(i) / steps
		var a: float = lerpf(a0, a1, k)
		var w: float = width * (0.25 + 0.75 * k)
		var c := Color(color, alpha * fade * k)
		outer.append(Vector2.from_angle(a) * radius)
		inner.append(Vector2.from_angle(a) * (radius - w))
		colors_o.append(c)
		colors_i.append(Color(c, c.a * 0.3))
	for i in steps:
		var quad := PackedVector2Array([outer[i], outer[i + 1], inner[i + 1], inner[i]])
		draw_polygon(quad, PackedColorArray([colors_o[i], colors_o[i + 1], colors_i[i + 1], colors_i[i]]))
