class_name AltarOfTen
extends Node2D
## R3.12c: el altar de los Diez, en un claro del bosque al oeste del camino del norte. Un retablo de piedra con los diez
## sellos tallados en arco y la llama en el medio, la mesa con su brasero, diez velas encendidas, ofrendas frescas y
## flores; adelante, una ronda de losas con las cinco marcas (el orden de las piedras rúnicas). Lleva hasta él un
## sendero de lajas con faroles de piedra y matas de flores, y un letrero en el camino.
## Son diez sellos, diez rayos y diez velas: nada puede sugerir otro (docs/diseno/historia.md §2; tests/altar_test.gd).
## El arte es de tools/arte/altar.js; el lugar, de recipe.secretos (tools/mapas/region.js). Lo arma Secrets.

const DATA_PATH: String = "res://data/art/altar.json"
## Cada cosa que va delante del retablo: pieza y dónde apoya (desde la base de la mesa).
const FRONT: Array = [["mata_a", -148, 4], ["mata_b", 146, 4], ["velas_a", -98, 36], ["velas_b", 98, 36], ["ofrenda_canasto", -46, 31], ["ofrenda_recuerdos", 45, 30], ["ramo", 0, 28]]
## Lo que choca: del fondo del retablo a las ofrendas.
const SOLID: Rect2 = Rect2(-126, -62, 252, 96)
const BOWL: Vector2 = Vector2(0, -72)
const SLAB_AT: Vector2 = Vector2(0, 66)
## Luces de noche (dónde, tamaño y fuerza): el brasero y los dos grupos de velas bañan la piedra.
const LIGHTS: Array = [[Vector2(0, -84), 2.0, 0.8], [Vector2(-98, 6), 1.2, 0.65], [Vector2(98, 6), 1.2, 0.65]]
## La cámara se corre para que el retablo entre entero: desde `x` px de la losa empieza y a `y` px está del todo.
const FRAME: Vector2 = Vector2(260, 90)
const FRAME_WEIGHT: float = 0.6
const LANTERN: float = 0.6
const CARVED: Color = Color(0.17, 0.16, 0.21)
const CARVED_EDGE: Color = Color(0.84, 0.82, 0.82, 0.8)

static var _data: Dictionary = {}

var village: Village
var flames: Array[CandleFlames] = []
var look: Interactable
var _beam: Sunbeams
var _eye: Marker2D
var _fireflies: CPUParticles2D


static func data() -> Dictionary:
	if _data.is_empty():
		_data = (JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH)) as Dictionary)["altar_diez"]
	return _data


static func rect(piece: String) -> Rect2:
	var p: Array = data()["piezas"][piece]
	return Rect2(p[0], p[1], p[2], p[3])


## Una pieza parada con el pie en (0, 0).
static func sprite(piece: String) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load(data()["png"])
	s.region_enabled = true
	s.region_rect = rect(piece)
	s.centered = false
	s.position = Vector2(-roundf(s.region_rect.size.x / 2.0), -s.region_rect.size.y)
	return s


## Arma el altar con la base de la mesa en `at` y, desde `e` (recipe.secretos), el sendero: losas, faroles, matas y letrero
## (cada uno [x, y, pieza] en píxeles).
func build(v: Village, at: Vector2, e: Dictionary, order: Array) -> void:
	village = v
	name = "AltarOfTen"
	position = at
	_floor(at, e, order)
	var back := sprite("retablo")
	back.name = "Retablo"
	add_child(back)
	var fire := BowlFire.new()
	fire.position = BOWL
	add_child(fire)
	for f: Array in FRONT:
		var s := sprite(str(f[0]))
		s.name = str(f[0])
		s.position += Vector2(f[1], f[2])
		add_child(s)
		if str(f[0]).begins_with("mata"):
			village._sway(s, 0.3)
		var wicks: Array = (data()["mechas"] as Dictionary).get(f[0], [])
		if not wicks.is_empty():
			var fl := CandleFlames.new()
			fl.position = s.position
			fl.points.assign(wicks.map(func(p: Array) -> Vector2: return Vector2(p[0], p[1])))
			add_child(fl)
			flames.append(fl)
	var body := StaticBody2D.new()
	body.collision_layer = Village.WALL_LAYER
	village._rect_shape_local(body, SOLID)
	add_child(body)
	for l: Array in LIGHTS:
		village._add_lamp_light(self, l[0]).texture_scale = l[1]
		village._lamps.back()[1] = l[2]
	_eye = Marker2D.new()
	_eye.position = Vector2(0, -50)
	add_child(_eye)
	village.add_child(self)
	_ambient()
	look = Interactable.new()
	look.name = "LookAltar"
	look.verb = Interactable.Verb.LOOK
	look.reach = 58.0
	look.position = at + Vector2(0, 22)
	look.bubble_offset = Vector2(0, -36)
	look.area = Rect2(-115, -198, 230, 214)
	village.add_child(look)
	_trail(e)


## Lo chato: la ronda de losas, la losa de las marcas y las lajas del sendero (debajo de todos).
func _floor(at: Vector2, e: Dictionary, order: Array) -> void:
	for l: Array in e.get("losas", []):
		var s := sprite(str(l[2]))
		s.position = Vector2(l[0], l[1]) - (s.region_rect.size / 2.0).round()
		village._floor_deco.add_child(s)
	var ring := sprite("piso")
	ring.name = "AltarFloor"
	ring.position = at + Vector2(-165, -48)
	village._floor_deco.add_child(ring)
	var slab := sprite("losa_marcas")
	slab.position = at + SLAB_AT - (slab.region_rect.size / 2.0).round()
	village._floor_deco.add_child(slab)
	var marks := Marks.new()
	marks.name = "AltarMarks"
	marks.order = order
	marks.position = at + SLAB_AT
	village._floor_deco.add_child(marks)


func _trail(e: Dictionary) -> void:
	for l: Array in e.get("matas", []):
		var n := Node2D.new()
		n.name = "TrailFlowers"
		n.position = Vector2(l[0], l[1])
		var s := sprite(str(l[2]))
		n.add_child(s)
		village.add_child(n)
		village._sway(s, 0.3)
	for l: Array in e.get("faroles", []):
		var lamp := _post("farol", Vector2(l[0], l[1]), Vector2(18, 9))
		lamp.name = "StoneLantern"
		village._add_lamp_light(lamp, Vector2(0, -22))
		village._lamps.back()[1] = LANTERN
	if e.has("letrero"):
		var at := Vector2(e["letrero"][0], e["letrero"][1])
		_post("letrero", at, Vector2(10, 7)).name = "AltarSign"
		var read := Interactable.new()
		read.name = "ReadAltarSign"
		read.verb = Interactable.Verb.READ
		read.reach = 30.0
		read.position = at + Vector2(0, 2)
		read.bubble_offset = Vector2(0, -60)
		read.area = Rect2(-23, -50, 46, 52)
		read.tier = Interactable.Tier.AMBIENT
		read.used.connect(func() -> void: village.secret_message.emit(tr("ALTAR_SIGN")))
		village.add_child(read)


func _post(piece: String, at: Vector2, hit: Vector2) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.collision_layer = Village.WALL_LAYER
	body.position = at
	village._shadow(body, Vector2(rect(piece).size.x, 8), Vector2(3, -2))
	body.add_child(sprite(piece))
	village._rect_shape_local(body, Rect2(-hit.x / 2.0, -hit.y, hit.x, hit.y))
	village.add_child(body)
	return body


## Lo que se mueve: rayos de sol entre los árboles, pétalos que caen y, de noche, luciérnagas.
func _ambient() -> void:
	_beam = Sunbeams.new()
	_beam.z_index = 6
	add_child(_beam)
	var petals := _particles(10, 9.0, Vector2(170, 20), Color(1.0, 0.93, 0.96, 0.9), 2.0)
	petals.name = "Petals"
	petals.position = Vector2(0, -150)
	petals.direction = Vector2(0.4, 1)
	petals.spread = 25.0
	petals.initial_velocity_min = 14.0
	petals.initial_velocity_max = 24.0
	petals.gravity = Vector2(2, 1)
	add_child(petals)
	_fireflies = _particles(18, 5.0, Vector2(165, 90), Color(1.0, 0.9, 0.5, 1.0), 2.0)
	_fireflies.name = "AltarFireflies"
	_fireflies.position = Vector2(0, -20)
	_fireflies.direction = Vector2(0, -1)
	_fireflies.spread = 180.0
	_fireflies.initial_velocity_min = 3.0
	_fireflies.initial_velocity_max = 9.0
	_fireflies.gravity = Vector2.ZERO
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	add.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_fireflies.material = add
	add_child(_fireflies)


func _particles(amount: int, life: float, extents: Vector2, c: Color, px: float) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.z_index = 5
	p.amount = amount
	p.lifetime = life
	p.preprocess = life
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = extents
	p.scale_amount_min = px * 0.5
	p.scale_amount_max = px
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.2, 0.8, 1.0])
	ramp.colors = PackedColorArray([Color(c, 0.0), c, c, Color(c, 0.0)])
	p.color_ramp = ramp
	return p


func _process(_delta: float) -> void:
	var night: float = village.day_night.night if village and village.day_night else 0.0
	_beam.modulate.a = clampf(1.0 - night * 1.6, 0.0, 1.0)
	_beam.visible = _beam.modulate.a > 0.01
	_fireflies.modulate.a = night
	_fireflies.visible = night > 0.02
	_frame_view()


## Cuanto más cerca del altar, más sube la cámara: parado en la losa se lo ve entero (los diez sellos).
func _frame_view() -> void:
	var cam: GameCamera = get_viewport().get_camera_2d() as GameCamera
	if cam == null or cam.target == null or (cam.focus != null and cam.focus != _eye):
		return
	var d: float = cam.target.global_position.distance_to(global_position + SLAB_AT)
	cam.focus = _eye
	cam.focus_weight = FRAME_WEIGHT * smoothstep(FRAME.x, FRAME.y, d)


## El fuego del brasero: una llama ancha a píxel, con lenguas que suben y chispas, a doce cuadros por segundo.
class BowlFire extends Node2D:
	const TONES: Array[Color] = [Color(0.86, 0.29, 0.12), Color(1.0, 0.52, 0.16), Color(1.0, 0.8, 0.32), Color(1.0, 0.97, 0.78)]
	var _t: float = 0.0
	var _frame: int = -1

	func _ready() -> void:
		light_mask = 0
		var mat := CanvasItemMaterial.new()
		mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		material = mat

	func _process(delta: float) -> void:
		_t += delta
		if int(_t * 12.0) != _frame:
			_frame = int(_t * 12.0)
			queue_redraw()

	func _draw() -> void:
		var f: float = _frame
		draw_circle(Vector2(0, -8), 26.0, Color(1.0, 0.6, 0.25, 0.07))
		draw_circle(Vector2(0, -7), 15.0, Color(1.0, 0.7, 0.35, 0.1))
		for tone: int in TONES.size():
			var k: float = 1.0 - tone * 0.24
			for x: int in range(-9, 10):
				var u: float = absf(x) / (9.5 * k)
				if u >= 1.0:
					continue
				var tongue: float = 0.72 + 0.28 * sin(x * 0.9 + f * 0.8) + 0.16 * sin(x * 1.9 - f * 1.3)
				var h: int = int(21.0 * k * sqrt(1.0 - u) * (1.0 - u * 0.35) * tongue)
				if h > 0:
					draw_rect(Rect2(x, -h, 1, h), TONES[tone])
		for i: int in 3:
			var life: float = fmod(f / 12.0 * 0.7 + i * 0.37, 1.0)
			draw_rect(Rect2(roundf(sin(i * 2.1 + life * 4.0) * 5.0), roundf(-16.0 - life * 24.0), 1, 1), Color(1.0, 0.75, 0.35, 1.0 - life))


## Las cinco marcas talladas en la losa, en su orden; resueltas las piedras, brillan.
class Marks extends Node2D:
	var order: Array = []
	var lit: bool = false

	func _process(_delta: float) -> void:
		var now: bool = bool(Progress.secrets.get("runas", false))
		if now != lit:
			lit = now
			queue_redraw()

	func _draw() -> void:
		for i: int in order.size():
			var rows: Array = Secrets.GLYPHS[int(order[i])]
			var at := Vector2(-40 + i * 18, -7)
			for pass_: int in 2:
				for y: int in rows.size():
					for x: int in 5:
						if str(rows[y])[x] == "1":
							draw_rect(Rect2(at + Vector2(x, y) * 2.0 + Vector2(1 - pass_, 1 - pass_), Vector2(2, 2)), AltarOfTen.CARVED_EDGE if pass_ == 0 else (Secrets.RUNE_LIT if lit else AltarOfTen.CARVED))


## Rayos de sol que bajan entre las copas: franjas oblicuas que se desvanecen y respiran.
class Sunbeams extends Node2D:
	const BEAMS: Array = [[-150, 34, 0.11], [-92, 52, 0.15], [-10, 26, 0.09], [44, 60, 0.13]]
	var _t: float = 0.0

	func _ready() -> void:
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = mat

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		for i: int in BEAMS.size():
			var x: float = BEAMS[i][0]
			var w: float = BEAMS[i][1]
			var a: float = float(BEAMS[i][2]) * (0.75 + 0.25 * sin(_t * 0.5 + i * 1.7))
			var top := Color(1.0, 0.95, 0.72, a)
			var low := Color(1.0, 0.92, 0.65, 0.0)
			var slant := Vector2(110, 250)
			var p := Vector2(x, -210)
			# Dos mitades: el borde se apaga hacia los costados.
			draw_polygon(PackedVector2Array([p, p + Vector2(w / 2.0, 0), p + Vector2(w / 2.0, 0) + slant, p + slant]), PackedColorArray([Color(top, 0.0), top, low, low]))
			draw_polygon(PackedVector2Array([p + Vector2(w / 2.0, 0), p + Vector2(w, 0), p + Vector2(w, 0) + slant, p + Vector2(w / 2.0, 0) + slant]), PackedColorArray([top, Color(top, 0.0), low, low]))
