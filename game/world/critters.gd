class_name Critters
extends Node2D
## Los animales de la región (hito 4, data/vida.json "animales"; arte propio de tools/arte/animales.js):
## - gallinas en sus corrales: caminan, se quedan, picotean y se escapan corriendo si el jugador se acerca; de noche
##   están adentro (no se ven);
## - patos en el lago: nadan despacio de un punto a otro dejando onditas, se mecen y a veces meten la cabeza;
## - mariposas de día sobre las flores cerca de la cámara (de noche quedan las luciérnagas).

const SHEET: Texture2D = preload("res://assets/propio/animales.png")
const S: int = 32

var village: Village
var cfg: Dictionary
var hens: Array[Hen] = []
var ducks: Array[Duck] = []
var butterflies: Array[Butterfly] = []
var _flowers: Array[Vector2i] = []
var _lake: Array[Vector2i] = []
var _rng := RandomNumberGenerator.new()


func setup(v: Village, c: Dictionary, flowers: Array[Vector2i], lake: Array[Vector2i]) -> void:
	village = v
	cfg = c
	_flowers = flowers
	_lake = lake


func _ready() -> void:
	name = "Critters"
	y_sort_enabled = true
	_rng.seed = 9090


## Los animales nacen cuando la región ya tiene su grilla de caminar (se arma un par de cuadros después).
func _process(_delta: float) -> void:
	if not village.people_ready():
		return
	set_process(false)
	_spawn()


func spawned() -> bool:
	return not is_processing()


func _spawn() -> void:
	for pen: Dictionary in cfg["gallinas"]:
		var area := Rect2(Vector2(pen["area"][0], pen["area"][1]) * 32.0, Vector2(float(pen["area"][2]) - float(pen["area"][0]) + 1.0, float(pen["area"][3]) - float(pen["area"][1]) + 1.0) * 32.0)
		for i: int in int(pen["cuantas"]):
			var h := Hen.new()
			h.critters = self
			h.area = area
			h.position = _free_point(area)
			add_child(h)
			hens.append(h)
	for i: int in int(cfg["patos"]):
		if _lake.is_empty():
			break
		var d := Duck.new()
		d.critters = self
		d.position = lake_point()
		add_child(d)
		ducks.append(d)
	for i: int in int(cfg["mariposas"]):
		var b := Butterfly.new()
		b.critters = self
		b.tint = Color(cfg["colores_mariposa"][i % cfg["colores_mariposa"].size()])
		add_child(b)
		butterflies.append(b)


## Cuánto de día es (1 de día, 0 de noche).
func daylight() -> float:
	return 1.0 - Clock.night(Progress.hour, Clock.seals())


func player_pos() -> Vector2:
	var p: Node2D = get_tree().get_first_node_in_group(&"player") as Node2D
	return p.global_position if p else Vector2.INF


func view() -> Rect2:
	var cam: Camera2D = get_viewport().get_camera_2d()
	if cam == null:
		return Rect2()
	var half: Vector2 = get_viewport_rect().size / cam.zoom / 2.0
	return Rect2(cam.get_screen_center_position() - half, half * 2.0)


func _free_point(area: Rect2) -> Vector2:
	for i: int in 30:
		var p := Vector2(_rng.randf_range(area.position.x, area.end.x), _rng.randf_range(area.position.y, area.end.y))
		if village.walkable(p):
			return p
	return area.get_center()


func free_point(area: Rect2) -> Vector2:
	return _free_point(area)


func lake_point() -> Vector2:
	var c: Vector2i = _lake[_rng.randi() % _lake.size()]
	return (Vector2(c) + Vector2(_rng.randf_range(0.2, 0.8), _rng.randf_range(0.2, 0.8))) * 32.0


## Una flor cerca de `p` (dentro de la vista), o INF.
func flower_near(area: Rect2) -> Vector2:
	for i: int in 24:
		var c: Vector2i = _flowers[_rng.randi() % _flowers.size()] if not _flowers.is_empty() else Vector2i(-1, -1)
		var p := (Vector2(c) + Vector2(0.5, 0.5)) * 32.0
		if c.x >= 0 and area.has_point(p):
			return p
	return Vector2.INF


func ripple(p: Vector2, size: float) -> void:
	if village.water_life:
		village.water_life.ripple(p, size)


static func sprite(row: int) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = SHEET
	s.region_enabled = true
	s.region_rect = Rect2(0, row * S, S, S)
	s.centered = false
	return s


static func show_frame(s: Sprite2D, row: int, col: int) -> void:
	s.region_rect = Rect2(col * S, row * S, S, S)


## Gallina: quieta, camina a un punto del corral, picotea; si el jugador se acerca corre para el otro lado.
class Hen extends Node2D:
	const ROW: int = 0
	var critters: Critters
	var area: Rect2
	var state: String = "quieta"
	var _t: float = 0.0
	var _target: Vector2
	var _anim: float = 0.0
	var _s: Sprite2D
	var _rng := RandomNumberGenerator.new()

	func _ready() -> void:
		_rng.seed = hash(position)
		_s = Critters.sprite(ROW)
		_s.position = Vector2(-16, -30)
		add_child(_s)
		var sh := GroundShadow.new()
		sh.size = Vector2(20, 6)
		sh.alpha = 0.3
		sh.position = Vector2(0, -1)
		add_child(sh)
		_t = _rng.randf_range(0.5, 2.0)

	func _process(delta: float) -> void:
		visible = critters.daylight() > 0.3
		if not visible:
			return
		_anim += delta
		var me: Vector2 = global_position
		var pl: Vector2 = critters.player_pos()
		var scare: float = float(critters.cfg["susto_gallina"])
		if pl != Vector2.INF and me.distance_to(pl) < scare and state != "corre":
			_flee(me, pl, scare)
		match state:
			"quieta":
				Critters.show_frame(_s, ROW, 1 if fmod(_anim, 3.0) > 2.6 else 0)
				_t -= delta
				if _t <= 0.0:
					_choose()
			"picotea":
				Critters.show_frame(_s, ROW, 4 + (int(_anim * 6.0) % 2))
				_t -= delta
				if _t <= 0.0:
					_choose()
			"camina", "corre":
				var speed: float = 70.0 if state == "corre" else 22.0
				var step: Vector2 = (_target - me).limit_length(speed * delta)
				var blocked: bool = not critters.village.walkable(me + step.normalized() * 6.0)
				if blocked and state == "corre" and pl != Vector2.INF and _flee(me, pl, scare):
					return
				# Llegó si está cerca del destino (no si el paso del cuadro es chico: a 120 Hz siempre lo es).
				if me.distance_to(_target) < 1.5 or blocked:
					state = "quieta"
					_t = _rng.randf_range(0.6, 1.5)
				else:
					position += step
					_s.flip_h = step.x < 0.0
					Critters.show_frame(_s, ROW, 2 + (int(_anim * (14.0 if state == "corre" else 7.0)) % 2))

	## Huye del jugador: derecho para el otro lado o, si ahí hay algo, en diagonal o de costado. Arrinconada, se queda.
	func _flee(me: Vector2, pl: Vector2, scare: float) -> bool:
		var away: Vector2 = (me - pl).normalized() if me != pl else Vector2.RIGHT
		for deg: float in [0.0, 45.0, -45.0, 90.0, -90.0, 135.0, -135.0]:
			var dir: Vector2 = away.rotated(deg_to_rad(deg))
			if critters.village.walkable(me + dir * 10.0) and critters.village.walkable(me + dir * 24.0):
				state = "corre"
				_target = me + dir * scare * 1.4
				return true
		return false

	func _choose() -> void:
		var r: float = _rng.randf()
		if r < 0.4:
			state = "picotea"
			_t = _rng.randf_range(0.8, 2.0)
		elif r < 0.75:
			state = "camina"
			_target = critters.free_point(area)
		else:
			state = "quieta"
			_t = _rng.randf_range(1.0, 3.0)


## Pato: nada despacio hacia un punto del lago, con onditas detrás; se mece y a veces mete la cabeza.
class Duck extends Node2D:
	const ROW: int = 1
	var critters: Critters
	var _target: Vector2
	var _t: float = 0.0
	var _wake: float = 0.0
	var _dive: float = 0.0
	var _s: Sprite2D
	var _rng := RandomNumberGenerator.new()

	func _ready() -> void:
		_rng.seed = hash(position) + 3
		_s = Critters.sprite(ROW)
		_s.position = Vector2(-16, -27)
		add_child(_s)
		_target = critters.lake_point()

	func _process(delta: float) -> void:
		_t += delta
		if _dive > 0.0:
			_dive -= delta
			Critters.show_frame(_s, ROW, 2)
			return
		var to: Vector2 = _target - position
		if to.length() < 4.0:
			_target = critters.lake_point() if _rng.randf() < 0.6 else position + Vector2(_rng.randf_range(-40, 40), _rng.randf_range(-24, 24))
			if _rng.randf() < 0.3:
				_dive = _rng.randf_range(1.0, 2.0)
				critters.ripple(global_position, 8.0)
			return
		var step: Vector2 = to.limit_length(9.0 * delta)
		# Solo por el agua: si el paso sale del agua honda, elige otro punto.
		if not critters.village.is_deep(global_position + step.normalized() * 10.0):
			_target = critters.lake_point()
			return
		position += step
		_s.flip_h = step.x < 0.0
		Critters.show_frame(_s, ROW, int(_t * 1.6) % 2)
		_wake -= delta
		if _wake <= 0.0:
			_wake = 0.7
			critters.ripple(global_position - step.normalized() * 6.0, 5.0)


## Mariposa: aletea alrededor de una flor cerca de la cámara; solo de día. Si la flor queda lejos, busca otra.
class Butterfly extends Node2D:
	const ROW: int = 2
	var critters: Critters
	var tint: Color = Color.WHITE
	var _home: Vector2 = Vector2.INF
	var _t: float = 0.0
	var _phase: float = 0.0
	var _s: Sprite2D
	var _rng := RandomNumberGenerator.new()

	func _ready() -> void:
		_rng.seed = hash(tint.to_html())
		_phase = _rng.randf() * TAU
		z_index = 20
		_s = Critters.sprite(ROW)
		_s.position = Vector2(-16, -16)
		_s.modulate = tint
		add_child(_s)

	func _process(delta: float) -> void:
		var day: float = critters.daylight()
		var view: Rect2 = critters.view()
		if day < 0.5 or not view.has_area():
			visible = false
			_home = Vector2.INF
			return
		if _home == Vector2.INF or not view.grow(64).has_point(_home):
			_home = critters.flower_near(view)
			if _home == Vector2.INF:
				visible = false
				return
			position = _home + Vector2(_rng.randf_range(-20, 20), -18)
		visible = true
		_t += delta
		# Vuelo errático alrededor de la flor: dos senos de distinta frecuencia y un poco de subibaja.
		var goal: Vector2 = _home + Vector2(sin(_t * 0.9 + _phase) * 22.0 + sin(_t * 2.3) * 6.0, -14.0 + sin(_t * 1.7 + _phase) * 8.0)
		position = position.lerp(goal, minf(1.0, delta * 2.0))
		var flap: int = int(_t * 14.0 + _phase) % 4
		Critters.show_frame(_s, ROW, [0, 1, 2, 1][flap])
