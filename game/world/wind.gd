class_name Wind
extends Node2D
## El viento de la región (hito 4): mece árboles, arbustos, juncos, cultivos y pasto alto (shader en el sprite: la base
## quieta y la punta corrida), pasa una franja clara por el pasto y hace caer hojas cerca de los árboles. Valores en
## data/vida.json ("viento").

const SWAY: Shader = preload("res://game/world/wind_sway.gdshader")
const GRASS: Shader = preload("res://game/world/wind_grass.gdshader")
const DATA_PATH: String = "res://data/vida.json"
const CHECK_EVERY: float = 0.5

static var _materials: Dictionary = {}
static var _cfg: Dictionary = {}

## Dónde hay árboles (para que las hojas caigan solo cerca de ellos).
var trees: PackedVector2Array = []
var _leaves: CPUParticles2D
var _t: float = 0.0


static func cfg() -> Dictionary:
	if _cfg.is_empty():
		_cfg = (JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH)) as Dictionary)["viento"]
	return _cfg


## Un material por alto y fuerza (se comparte: los árboles iguales se dibujan juntos).
## `birch`: abedul (el mismo árbol, recoloreado: tronco blanco con manchas y copa más clara).
static func sway_material(height: float, strength: float, birch: bool = false) -> ShaderMaterial:
	var key := Vector3(height, strength, 1.0 if birch else 0.0)
	if not _materials.has(key):
		var m := ShaderMaterial.new()
		m.shader = SWAY
		m.set_shader_parameter("height", height)
		m.set_shader_parameter("amp", float(cfg()["mecer"]) * strength)
		m.set_shader_parameter("birch", birch)
		_materials[key] = m
	return _materials[key]


static func grass_material() -> ShaderMaterial:
	if not _materials.has("pasto"):
		var m := ShaderMaterial.new()
		m.shader = GRASS
		m.set_shader_parameter("strength", float(cfg()["franja"]))
		_materials["pasto"] = m
	return _materials["pasto"]


func _ready() -> void:
	name = "Wind"
	z_index = 35
	_leaves = CPUParticles2D.new()
	_leaves.name = "Leaves"
	_leaves.texture = _leaf_texture()
	_leaves.amount = int(cfg()["hojas"])
	_leaves.lifetime = 7.0
	_leaves.preprocess = 7.0
	_leaves.local_coords = false
	_leaves.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_leaves.emission_rect_extents = Vector2(380, 40)
	_leaves.direction = Vector2(-1, 0.3)
	_leaves.spread = 25.0
	_leaves.initial_velocity_min = 6.0
	_leaves.initial_velocity_max = 16.0
	_leaves.gravity = Vector2(-4, 14)
	_leaves.angular_velocity_min = -140.0
	_leaves.angular_velocity_max = 140.0
	_leaves.angle_min = 0.0
	_leaves.angle_max = 360.0
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Color(0.55, 0.75, 0.3), Color(0.85, 0.75, 0.3), Color(0.8, 0.5, 0.22)])
	_leaves.color_initial_ramp = ramp
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.1, 0.85, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	_leaves.color_ramp = fade
	_leaves.emitting = false
	add_child(_leaves)


func _process(delta: float) -> void:
	var cam: Camera2D = get_viewport().get_camera_2d()
	if cam == null:
		return
	# Las hojas nacen arriba de la pantalla y caen cruzándola.
	_leaves.global_position = cam.get_screen_center_position() + Vector2(60, -230)
	_t += delta
	if _t < CHECK_EVERY:
		return
	_t = 0.0
	_leaves.emitting = trees_near(cam.get_screen_center_position(), 360.0) >= int(cfg()["arboles_para_hojas"])


## Cuántos árboles hay a menos de `radius` de `p`.
func trees_near(p: Vector2, radius: float) -> int:
	var n: int = 0
	var r2: float = radius * radius
	for t: Vector2 in trees:
		if t.distance_squared_to(p) < r2:
			n += 1
	return n


func leaves_falling() -> bool:
	return _leaves.emitting


## Una hojita de 4×3 (se tiñe con el color de cada partícula).
static func _leaf_texture() -> ImageTexture:
	var img := Image.create(4, 3, false, Image.FORMAT_RGBA8)
	for p: Vector2i in [Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1), Vector2i(3, 1), Vector2i(1, 2)]:
		img.set_pixelv(p, Color.WHITE)
	img.set_pixel(2, 2, Color(0.75, 0.75, 0.75))
	return ImageTexture.create_from_image(img)
