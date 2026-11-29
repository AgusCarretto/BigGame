extends Node2D
## Antorcha de pared: el tile del atlas, una luz cálida que titila y chispas.

const LIGHT_COLOR: Color = Color(1.0, 0.72, 0.42)
const ENERGY: float = 1.25
const FLICKER: float = 0.18

@onready var _light: PointLight2D = $Light
var _noise := FastNoiseLite.new()
var _t: float = randf() * 100.0


func _ready() -> void:
	var tiles: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/art/tiles.json"))
	var a: Dictionary = tiles["antorcha"]
	var sprite: Sprite2D = $Sprite
	sprite.texture = load(a["png"])
	sprite.region_enabled = true
	var s: int = int(a["tamano"])
	var cell: Array = a["tiles"]["antorcha"]
	sprite.region_rect = Rect2(cell[0] * s, cell[1] * s, s, s)
	_light.color = LIGHT_COLOR
	var grad := Gradient.new()
	grad.set_color(0, Color(1, 1, 1, 1))
	grad.set_color(1, Color(1, 1, 1, 0))
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 256
	tex.height = 256
	_light.texture = tex
	_noise.frequency = 2.0


func _process(delta: float) -> void:
	_t += delta
	_light.energy = ENERGY + _noise.get_noise_1d(_t * 10.0) * FLICKER * 2.0
