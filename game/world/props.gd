class_name Props
## Detalles de los edificios que se dibujan o se animan por código (docs/diseno/mundo.md §5). Cada uno es un Node2D
## con el origen en su base, para ordenarse por profundidad con lo demás. Los valores visuales están acá porque son
## dibujo; los de juego (cada cuánto, cuánto suena) van en la receta de la región.

const POTION: Texture2D = preload("res://assets/propio/pocion.png")


## Yunque con martillazos: cada `every` segundos salta un abanico de chispas y suena un "tang" que se oye más fuerte
## cerca (AudioStreamPlayer2D). `hit` avisa en cada golpe (Bruno levanta el martillo sincronizado).
class Sparks extends Node2D:
	signal hit
	var every: float = 0.9
	var sound: AudioStream
	var _t: float = 0.0
	var _p: CPUParticles2D
	var _audio: AudioStreamPlayer2D

	func _ready() -> void:
		_p = CPUParticles2D.new()
		_p.emitting = false
		_p.one_shot = true
		_p.amount = 14
		_p.lifetime = 0.45
		_p.explosiveness = 0.95
		_p.direction = Vector2(0, -1)
		_p.spread = 70.0
		_p.gravity = Vector2(0, 260)
		_p.initial_velocity_min = 50.0
		_p.initial_velocity_max = 110.0
		_p.scale_amount_min = 1.0
		_p.scale_amount_max = 1.6
		var ramp := Gradient.new()
		ramp.colors = PackedColorArray([Color(1, 0.95, 0.6), Color(1, 0.5, 0.15, 0)])
		_p.color_ramp = ramp
		var add := CanvasItemMaterial.new()
		add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		_p.material = add
		_p.z_index = 30
		add_child(_p)
		_audio = AudioStreamPlayer2D.new()
		_audio.stream = sound
		_audio.bus = &"SFX"
		_audio.max_distance = 520.0
		_audio.volume_db = -8.0
		add_child(_audio)

	func _process(delta: float) -> void:
		_t += delta
		if _t >= every:
			_t -= every
			strike()

	func strike() -> void:
		_p.restart()
		_p.emitting = true
		if _audio.stream:
			_audio.pitch_scale = randf_range(0.95, 1.08)
			_audio.play()
		hit.emit()

	func strikes_per_minute() -> float:
		return 60.0 / every


## Vapor que sube de la pileta cuando se templa una pieza (cada 20 a 30 s).
class Steam extends Node2D:
	var every: Vector2 = Vector2(20, 30)
	var _wait: float = 4.0
	var _p: CPUParticles2D

	func _ready() -> void:
		_p = CPUParticles2D.new()
		_p.emitting = false
		_p.one_shot = true
		_p.amount = 22
		_p.lifetime = 2.2
		_p.explosiveness = 0.6
		_p.direction = Vector2(0, -1)
		_p.spread = 25.0
		_p.gravity = Vector2(0, -12)
		_p.initial_velocity_min = 10.0
		_p.initial_velocity_max = 22.0
		_p.scale_amount_min = 2.0
		_p.scale_amount_max = 4.0
		_p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		_p.emission_rect_extents = Vector2(18, 2)
		var ramp := Gradient.new()
		ramp.colors = PackedColorArray([Color(1, 1, 1, 0.5), Color(1, 1, 1, 0)])
		_p.color_ramp = ramp
		_p.z_index = 30
		add_child(_p)

	func _process(delta: float) -> void:
		_wait -= delta
		if _wait <= 0.0:
			_wait = randf_range(every.x, every.y)
			puff()

	func puff() -> void:
		_p.restart()
		_p.emitting = true


## Cartel colgante de un brazo de hierro: fondo con un icono, que se mece apenas con el viento.
class HangingSign extends Node2D:
	var back: Sprite2D
	var icon: Sprite2D
	var _t: float = 0.0
	var _board: Node2D

	func _ready() -> void:
		_board = Node2D.new()
		add_child(_board)
		for s: Sprite2D in [back, icon]:
			if s:
				s.centered = true
				s.position = Vector2(0, 22)
				_board.add_child(s)
		_t = randf() * 10.0

	func _process(delta: float) -> void:
		_t += delta
		_board.rotation = sin(_t * 1.6) * 0.06
		queue_redraw()

	func _draw() -> void:
		var arm := Color(0.16, 0.12, 0.12)
		draw_line(Vector2(-14, 0), Vector2(14, 0), arm, 2.0)
		draw_line(Vector2(-10, 0), Vector2(-10, 6).rotated(_board.rotation), arm, 1.0)
		draw_line(Vector2(10, 0), Vector2(10, 6).rotated(_board.rotation), arm, 1.0)


## Estante con frascos de colores que brillan por dentro y destellan cada tanto.
class FlaskShelf extends Node2D:
	const COLORS: Array[Color] = [Color(1.0, 0.35, 0.35), Color(0.4, 0.6, 1.0), Color(0.45, 1.0, 0.5), Color(1.0, 0.85, 0.35), Color(0.8, 0.5, 1.0)]
	var count: int = 5
	var _flasks: Array[Sprite2D] = []
	var _t: float = 0.0

	func _ready() -> void:
		for i: int in count:
			var s := Sprite2D.new()
			s.texture = POTION
			s.modulate = COLORS[i % COLORS.size()]
			s.position = Vector2(-36 + i * 18, -30)
			add_child(s)
			_flasks.append(s)

	func _process(delta: float) -> void:
		_t += delta
		for i: int in _flasks.size():
			var k: float = maxf(0.0, sin(_t * 2.0 + i * 1.7))
			_flasks[i].self_modulate = Color(1, 1, 1).lerp(Color(1.6, 1.6, 1.6), pow(k, 12.0))


## Tendedero: soga entre dos postes y ropa que flamea.
class Clothesline extends Node2D:
	const CLOTH: Array[Color] = [Color(0.92, 0.88, 0.8), Color(0.55, 0.7, 0.9), Color(0.9, 0.55, 0.5), Color(0.95, 0.85, 0.5)]
	var width: float = 90.0
	var _t: float = 0.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var post := Color(0.36, 0.24, 0.16)
		draw_rect(Rect2(-2, -40, 3, 40), post)
		draw_rect(Rect2(width - 1, -40, 3, 40), post)
		var y: float = -36.0
		draw_line(Vector2(0, y), Vector2(width, y + 2), Color(0.85, 0.8, 0.7), 1.0)
		for i: int in 4:
			var x: float = 10.0 + i * (width - 20.0) / 3.0 - 7.0
			var sway: float = sin(_t * 3.0 + i) * 2.5
			var c: Color = CLOTH[i]
			var pts := PackedVector2Array([Vector2(x, y + 1), Vector2(x + 14, y + 1), Vector2(x + 14 + sway, y + 17), Vector2(x + sway, y + 17)])
			draw_colored_polygon(pts, c)
			draw_line(pts[3], pts[2], c.darkened(0.25), 1.0)


## Torre de piedra con techo cónico y un telescopio arriba (la casa de Don Elías).
class Tower extends Node2D:
	var width: float = 72.0
	var height: float = 176.0

	func _draw() -> void:
		var w: float = width
		var stone := Color(0.62, 0.6, 0.62)
		var dark := Color(0.42, 0.4, 0.45)
		var base := Rect2(-w / 2.0, -height, w, height)
		draw_rect(base, stone)
		# Hiladas de piedra, desplazadas en cada fila.
		for row: int in int(height / 10.0):
			var y: float = -height + row * 10.0
			draw_line(Vector2(-w / 2.0, y), Vector2(w / 2.0, y), dark, 1.0)
			var off: float = 9.0 if row % 2 == 0 else 0.0
			var x: float = -w / 2.0 + off
			while x < w / 2.0:
				draw_line(Vector2(x, y), Vector2(x, y + 10), dark, 1.0)
				x += 18.0
		draw_rect(Rect2(w / 2.0 - 10, -height, 10, height), Color(0, 0, 0, 0.18))
		draw_rect(base, Color(0.22, 0.2, 0.24), false, 2.0)
		# Ventana con luz cálida.
		draw_rect(Rect2(-8, -height + 56, 16, 22), Color(0.2, 0.15, 0.12))
		draw_rect(Rect2(-6, -height + 58, 12, 18), Color(1.0, 0.82, 0.45, 0.85))
		# Techo cónico de tejas.
		var roof := PackedVector2Array([Vector2(-w / 2.0 - 8, -height + 2), Vector2(w / 2.0 + 8, -height + 2), Vector2(0, -height - 58)])
		draw_colored_polygon(roof, Color(0.62, 0.25, 0.2))
		draw_colored_polygon(PackedVector2Array([Vector2(0, -height - 58), Vector2(w / 2.0 + 8, -height + 2), Vector2(w / 4.0, -height + 2)]), Color(0.45, 0.17, 0.14))
		for k: int in 4:
			var yy: float = -height - 44 + k * 13.0
			var half: float = (w / 2.0 + 8) * (yy + height + 58) / 60.0
			draw_line(Vector2(-half, yy), Vector2(half, yy), Color(0.4, 0.15, 0.12), 1.0)
		# Telescopio en la punta, apuntando al cielo.
		var tip := Vector2(0, -height - 56)
		draw_line(tip + Vector2(0, -2), tip + Vector2(14, -18), Color(0.75, 0.6, 0.3), 4.0)
		draw_line(tip + Vector2(10, -12), tip + Vector2(20, -24), Color(0.55, 0.4, 0.2), 5.0)
		draw_line(tip, tip + Vector2(-6, 8), Color(0.3, 0.22, 0.15), 2.0)
		draw_line(tip, tip + Vector2(6, 8), Color(0.3, 0.22, 0.15), 2.0)


## Farol enorme colgado sobre la puerta (el nombre y el cartel de la posada), con su luz.
class BigLantern extends Node2D:
	var _t: float = 0.0
	var light: PointLight2D

	func _process(delta: float) -> void:
		_t += delta
		if light:
			light.energy = 0.9 + 0.08 * sin(_t * 7.0) + 0.04 * sin(_t * 17.0)
		rotation = sin(_t * 1.2) * 0.03

	func _draw() -> void:
		var iron := Color(0.14, 0.11, 0.12)
		draw_line(Vector2(0, -18), Vector2(0, 0), iron, 2.0)
		var body := Rect2(-10, 0, 20, 26)
		draw_rect(body, Color(1.0, 0.8, 0.4))
		draw_rect(Rect2(-7, 3, 14, 20), Color(1.0, 0.93, 0.65))
		draw_rect(body, iron, false, 2.0)
		draw_line(Vector2(0, 0), Vector2(0, 26), iron, 1.0)
		draw_colored_polygon(PackedVector2Array([Vector2(-13, 0), Vector2(13, 0), Vector2(0, -9)]), iron)
		draw_rect(Rect2(-12, 26, 24, 3), iron)


## Bote atado al muelle, que se mece en el agua.
class Boat extends Node2D:
	var _t: float = 0.0

	func _process(delta: float) -> void:
		_t += delta
		position.y += (sin(_t * 1.5) * 0.6 - sin((_t - delta) * 1.5) * 0.6)
		queue_redraw()

	func _draw() -> void:
		var wood := Color(0.5, 0.32, 0.18)
		var hull := PackedVector2Array([Vector2(-30, -10), Vector2(30, -10), Vector2(22, 4), Vector2(-22, 4)])
		draw_colored_polygon(hull, wood)
		draw_colored_polygon(PackedVector2Array([Vector2(-26, -10), Vector2(26, -10), Vector2(20, -4), Vector2(-20, -4)]), Color(0.32, 0.2, 0.12))
		draw_line(Vector2(-30, -10), Vector2(30, -10), wood.lightened(0.25), 2.0)
		draw_line(Vector2(-6, -7), Vector2(6, -7), Color(0.6, 0.42, 0.25), 3.0)
		draw_line(Vector2(-24, 6), Vector2(24, 6), Color(0.7, 0.85, 1.0, 0.4), 1.0)


## Alero sobre postes: techo de tablas que cubre la fragua de afuera.
class Shed extends Node2D:
	var width: float = 140.0
	var depth: float = 28.0
	var height: float = 54.0

	func _draw() -> void:
		var post := Color(0.38, 0.25, 0.16)
		for x: float in [-width / 2.0 + 4, width / 2.0 - 6]:
			draw_rect(Rect2(x, -height, 4, height), post)
		var top: float = -height - 6
		var roof := PackedVector2Array([Vector2(-width / 2.0 - 8, top - depth), Vector2(width / 2.0 + 8, top - depth), Vector2(width / 2.0 + 12, top + 8), Vector2(-width / 2.0 - 12, top + 8)])
		draw_colored_polygon(roof, Color(0.5, 0.34, 0.22))
		for k: int in 6:
			var y: float = top - depth + 4 + k * (depth + 8) / 6.0
			draw_line(Vector2(-width / 2.0 - 10, y), Vector2(width / 2.0 + 10, y), Color(0.38, 0.24, 0.15), 1.0)
		draw_line(Vector2(-width / 2.0 - 12, top + 8), Vector2(width / 2.0 + 12, top + 8), Color(0.28, 0.17, 0.1), 2.0)
