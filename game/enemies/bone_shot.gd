class_name BoneShot
extends Arrow
## M5.4b: hueso que tira el Rey Esqueleto en abanico (fase 2). Vuela recto como la flecha del arquero y se comporta
## igual (la espada lo parte, el esquive lo atraviesa, se clava en paredes y columnas); solo cambia el dibujo: un hueso
## que gira en el aire.

const BONE: Color = Color("#e8e0cc")
const BONE_DARK: Color = Color("#a89c84")

var _roll: float = 0.0


func _ready() -> void:
	super()
	rotation = 0.0


func _physics_process(delta: float) -> void:
	super(delta)
	_roll += delta * 14.0
	queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, _roll - rotation)
	draw_line(Vector2(-6, 0), Vector2(6, 0), OUT, 4.0)
	for s: float in [-1.0, 1.0]:
		draw_circle(Vector2(6 * s, -1.5), 2.6, OUT)
		draw_circle(Vector2(6 * s, 1.5), 2.6, OUT)
	draw_line(Vector2(-5, 0), Vector2(5, 0), BONE, 2.0)
	for s: float in [-1.0, 1.0]:
		draw_circle(Vector2(6 * s, -1.5), 1.6, BONE)
		draw_circle(Vector2(6 * s, 1.5), 1.6, BONE_DARK)
	draw_set_transform(Vector2.ZERO)
