class_name Ground
extends Node2D
## El piso de la región en una sola pieza (ground.gdshader): pasto, tierra y agua por píxel del juego desde una máscara
## de una celda por texel. Reemplaza a las capas de tiles de pasto, tierra y agua, que dejaban todo en cuadrados de 32.
## La máscara:
## - r = cuánta tierra: 1 en caminos, campos y donde se para algo sobre tierra; en los caminos sin salida baja de a poco
##   (el camino se angosta y se desarma en el pasto) y a lo largo de cada camino varía un poco (se ensancha y angosta);
## - g = agua;
## - b = plaza (empedrado, con el pasto metiéndose entre las juntas cerca del borde).
## Se suaviza un poco antes de subirla (los giros quedan redondeados) y el shader la tuerce con ruido.

const SHADER: Shader = preload("res://game/world/ground.gdshader")
const COBBLE: Texture2D = preload("res://assets/propio/empedrado.png")
## R3.12b: cuánto sigue el pasto más allá del borde este y del sur (la cámara se corre por los botones táctiles).
const BEYOND: Vector2 = Vector2(96, 32)
## Celdas de tierra arada (campos y huerta): van en el alfa de la máscara.
var tilled_cells: Dictionary = {}

var mask: Image
var _size: Vector2i
var _tile: float = 32.0


## `ground`: celda -> "pasto" | "tierra" | "agua" | "plaza" | "roca"; `paths`: las celdas de camino (para el desvanecido).
func setup(ground: Dictionary, size: Vector2i, tile: float, paths: Dictionary, atlas: Texture2D, terr: Dictionary, pieces: Dictionary, cfg: Dictionary) -> void:
	_size = size
	_tile = tile
	name = "Ground"
	z_index = -22
	mask = Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	var fade: Dictionary = _path_fade(paths)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2024
	for y: int in size.y:
		for x: int in size.x:
			var c := Vector2i(x, y)
			var kind: String = ground.get(c, "pasto")
			var dirt: float = 0.0
			if paths.has(c):
				dirt = float(fade.get(c, 1.0)) * (0.92 + 0.16 * sin(x * 0.35 + y * 0.21) * sin(x * 0.13 - y * 0.29))
			elif kind in ["tierra", "roca"] and not tilled_cells.has(c):
				dirt = 1.0
			var water: float = 1.0 if kind == "agua" else 0.0
			var plaza: float = 1.0 if kind == "plaza" else 0.0
			mask.set_pixel(x, y, Color(clampf(dirt, 0.0, 1.0), water, plaza, 1.0 if tilled_cells.has(c) else 0.0))
	_soften()
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("mask", ImageTexture.create_from_image(mask))
	mat.set_shader_parameter("noise", _noise())
	mat.set_shader_parameter("atlas", atlas)
	mat.set_shader_parameter("cobble", COBBLE)
	if cfg.has("tilled_tex"):
		mat.set_shader_parameter("tilled", cfg["tilled_tex"])
		mat.set_shader_parameter("tilled_tile", cfg["tilled_tile"])
	mat.set_shader_parameter("map_cells", Vector2(size))
	var grass: Array = terr["pasto"]
	var weights: Array = terr["pesos"]
	var total: float = 0.0
	for w: float in weights:
		total += w
	var cdf := PackedFloat32Array()
	var acc: float = 0.0
	for w: float in weights:
		acc += w / total
		cdf.append(acc)
	mat.set_shader_parameter("grass_tiles", _origins(grass, pieces))
	mat.set_shader_parameter("grass_cdf", cdf)
	mat.set_shader_parameter("dirt_tiles", _origins(terr["tierra"], pieces))
	mat.set_shader_parameter("water_tile", Vector2((pieces["w"] as Array)[0], (pieces["w"] as Array)[1]))
	for k: String in ["warp_px", "wind_band", "waves", "glints"]:
		if not cfg.has(k) or not (cfg[k] is float or cfg[k] is int):
			continue
		if cfg.has(k):
			mat.set_shader_parameter(k, float(cfg[k]))
	material = mat


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, Vector2(_size) * _tile + BEYOND), Color.WHITE)


## Cuánta tierra en cada celda de camino: en los extremos sin salida (una sola vecina de camino) baja de a poco en las
## últimas celdas, así el camino se angosta y se desarma en el pasto en vez de cortarse en cuadrado.
func _path_fade(paths: Dictionary) -> Dictionary:
	var dist: Dictionary = {}
	var queue: Array[Vector2i] = []
	for c: Vector2i in paths:
		var n: int = 0
		for d: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			if paths.has(c + d):
				n += 1
		if n <= 1:
			dist[c] = 0
			queue.append(c)
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		if int(dist[c]) >= 4:
			continue
		for d: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var k: Vector2i = c + d
			if paths.has(k) and not dist.has(k):
				dist[k] = int(dist[c]) + 1
				queue.append(k)
	var out: Dictionary = {}
	for c: Vector2i in dist:
		out[c] = 0.5 + 0.12 * float(dist[c])
	return out


## Suaviza la máscara (mitad la celda, mitad el promedio de sus 4 vecinas): los giros quedan redondeados.
func _soften() -> void:
	var src: Image = mask.duplicate()
	for y: int in _size.y:
		for x: int in _size.x:
			var c: Color = src.get_pixel(x, y)
			var acc := Color(0, 0, 0, 0)
			for d: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
				var p: Vector2i = Vector2i(clampi(x + d.x, 0, _size.x - 1), clampi(y + d.y, 0, _size.y - 1))
				acc += src.get_pixelv(p)
			var r: float = c.r * 0.6 + acc.r / 4.0 * 0.4
			# El agua casi no se suaviza: su borde tiene que coincidir con el choque de la orilla.
			var g: float = c.g * 0.85 + acc.g / 4.0 * 0.15
			var b: float = c.b * 0.7 + acc.b / 4.0 * 0.3
			var a: float = c.a * 0.75 + acc.a / 4.0 * 0.25
			mask.set_pixel(x, y, Color(r, g, b, a))


static func _origins(names: Array, pieces: Dictionary) -> PackedVector2Array:
	var out := PackedVector2Array()
	for n: String in names:
		var p: Array = pieces[n]
		out.append(Vector2(p[0], p[1]))
	while out.size() < 6:
		out.append(out[out.size() - 1])
	return out


## Ruido suave (64×64 al azar, con filtro lineal y repetido): tuerce los bordes y arma los manchones.
static func _noise() -> ImageTexture:
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	var r := RandomNumberGenerator.new()
	r.seed = 77
	for y: int in 64:
		for x: int in 64:
			img.set_pixel(x, y, Color(r.randf(), r.randf(), r.randf(), 1.0))
	return ImageTexture.create_from_image(img)


## Para los tests: qué terreno se dibuja en un píxel (lo mismo que decide el shader, sin el ruido fino).
func cell_mask(c: Vector2i) -> Color:
	return mask.get_pixelv(c)
