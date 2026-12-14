class_name Weather
extends CanvasLayer
## R3.2: el clima del día (data/clima.json): despejado, nublado o lluvia. Se sortea con el número de día (siempre igual
## para ese día) y cambia qué peces pican (data/pesca.json → "clima"). En la región se ve: lluvia que cae en diagonal
## y un velo que oscurece un poco (nublado, menos).

const PATH: String = "res://data/clima.json"
const SALT: int = 7919

static var _cfg: Dictionary = {}
## Para los tests y las capturas: fuerza un clima ("" = el del día).
static var forced: String = ""

var _veil: ColorRect
var _rain: CPUParticles2D
var _shown: String = ""
## El agua del lugar: con lluvia, las gotas hacen onditas (WaterLife.rain).
var water: WaterLife


static func cfg() -> Dictionary:
	if _cfg.is_empty():
		_cfg = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	return _cfg


## El clima de un día: "despejado", "nublado" o "lluvia".
static func of_day(day: int) -> String:
	if forced != "":
		return forced
	if (cfg().get("dias_despejados", []) as Array).has(float(day)):
		return "despejado"
	var r := RandomNumberGenerator.new()
	r.seed = hash([day, SALT])
	var roll: float = r.randf()
	var p: Dictionary = cfg()["probabilidades"]
	if roll < float(p["lluvia"]):
		return "lluvia"
	if roll < float(p["lluvia"]) + float(p["nublado"]):
		return "nublado"
	return "despejado"


static func today() -> String:
	return of_day(Progress.day)


func _ready() -> void:
	layer = 3
	_veil = ColorRect.new()
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	_veil.color = Color(0.1, 0.13, 0.2, 0.0)
	add_child(_veil)
	_rain = CPUParticles2D.new()
	_rain.emitting = false
	_rain.amount = int(cfg()["lluvia"]["gotas"])
	_rain.lifetime = 0.55
	_rain.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_rain.emission_rect_extents = Vector2(400, 10)
	_rain.position = Vector2(340, -20)
	_rain.direction = Vector2(-0.25, 1.0)
	_rain.spread = 2.0
	_rain.gravity = Vector2.ZERO
	_rain.initial_velocity_min = 620.0
	_rain.initial_velocity_max = 700.0
	_rain.scale_amount_min = 1.0
	_rain.scale_amount_max = 1.0
	_rain.color = Color(0.74, 0.82, 0.96, float(cfg()["lluvia"].get("alfa", 0.45)))
	# Gota: una rayita de 1 × 5 px.
	var img := Image.create(1, 5, false, Image.FORMAT_RGBA8)
	img.fill(Color.WHITE)
	_rain.texture = ImageTexture.create_from_image(img)
	add_child(_rain)
	_apply(today())


func _process(_delta: float) -> void:
	var w: String = today()
	if w != _shown:
		_apply(w)


func _apply(w: String) -> void:
	_shown = w
	var dark: float = float(cfg().get(w, {}).get("oscuro", 0.0))
	_veil.color.a = dark
	_rain.emitting = w == "lluvia"
	_rain.visible = w == "lluvia"
	if water and is_instance_valid(water):
		water.rain = float(cfg()["lluvia"].get("onditas_s", 0.0)) if w == "lluvia" else 0.0
