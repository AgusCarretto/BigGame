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
	## Solo pega si Bruno está trabajando en el yunque (lo decide Townsfolk).
	var active: bool = true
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
		if not active:
			return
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
	var _tex: ImageTexture

	func _ready() -> void:
		_tex = ImageTexture.create_from_image(Craft.boat())

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var bob: float = round(sin(_t * 1.5) * 1.0)
		# Reflejo: el casco oscuro y ondulado, partido en franjas que se corren.
		for i: int in 6:
			var off: float = round(sin(_t * 2.0 + i) * 1.5)
			draw_rect(Rect2(-34 + off + i, 6 + i * 2 + bob, 60 - i * 6, 2), Color(0.05, 0.08, 0.12, 0.28 - i * 0.04))
		draw_texture(_tex, Vector2(-38, -16 + bob))
		# La línea del agua contra el casco.
		draw_rect(Rect2(-34, 13 + bob, 64, 1), Color(0.75, 0.9, 1.0, 0.35))


## Pilote del muelle: madera hundida en el agua, con la parte mojada más oscura, reflejo y onditas que van y vienen.
class DockPost extends Node2D:
	var _t: float = 0.0

	func _ready() -> void:
		_t = position.x * 0.1

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var out := Color(0.12, 0.08, 0.06)
		draw_rect(Rect2(-4, -10, 8, 14), out)
		draw_rect(Rect2(-3, -10, 6, 7), Color(0.45, 0.3, 0.19))
		draw_rect(Rect2(-3, -10, 1, 7), Color(0.58, 0.4, 0.26))
		draw_rect(Rect2(-3, -3, 6, 6), Color(0.24, 0.2, 0.18))
		for i: int in 4:
			draw_rect(Rect2(-3 + round(sin(_t * 2.2 + i) * 1.0), 4 + i * 2, 6, 1), Color(0.08, 0.1, 0.14, 0.35 - i * 0.07))
		var w: float = 6.0 + sin(_t * 1.7) * 1.5
		draw_rect(Rect2(-w, 3, w * 2.0, 1), Color(0.8, 0.93, 1.0, 0.45))
		draw_rect(Rect2(-w - 2, 5, 3, 1), Color(0.8, 0.93, 1.0, 0.25))
		draw_rect(Rect2(w - 1, 5, 3, 1), Color(0.8, 0.93, 1.0, 0.25))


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


## Dibujo hecho por código para los interiores ("dibujo" en data/rooms/interiores.json). El origen es su base.
static func drawing(kind: String) -> Node2D:
	match kind:
		"libro": return BookOfTen.new()
		"mapa": return MapSheet.new()
		"redes": return FishNet.new()
		"canas": return FishingRods.new()
		"gato": return Cat.new()
		"dibujo_chicos": return KidsDrawing.new()
		"hierbas": return HerbBundles.new()
		"placa_pez": return FishPlaque.new()
		"pilotes": return Stilts.new()
		"frascos": return FlaskShelf.new()
		"tiza": return Chalk.new()
	return Node2D.new()


## El Libro de los Diez: abierto en un atril, con un brillo cálido que respira.
class BookOfTen extends Node2D:
	var _t: float = 0.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var wood := Color(0.36, 0.22, 0.13)
		draw_rect(Rect2(-3, -30, 6, 30), wood)
		draw_rect(Rect2(-12, -2, 24, 3), wood.darkened(0.2))
		draw_colored_polygon(PackedVector2Array([Vector2(-20, -34), Vector2(20, -34), Vector2(16, -28), Vector2(-16, -28)]), wood.lightened(0.1))
		var glow: float = 0.18 + 0.08 * sin(_t * 1.6)
		draw_circle(Vector2(0, -40), 22.0, Color(1.0, 0.85, 0.45, glow * 0.5))
		var page := Color(0.96, 0.92, 0.8)
		draw_colored_polygon(PackedVector2Array([Vector2(-18, -36), Vector2(-1, -38), Vector2(-1, -46), Vector2(-17, -45)]), page)
		draw_colored_polygon(PackedVector2Array([Vector2(1, -38), Vector2(18, -36), Vector2(17, -45), Vector2(1, -46)]), page.darkened(0.05))
		draw_line(Vector2(0, -46), Vector2(0, -37), Color(0.5, 0.35, 0.2), 1.0)
		for i: int in 3:
			draw_line(Vector2(-15, -43 + i * 2), Vector2(-4, -43.5 + i * 2), Color(0.3, 0.25, 0.25, 0.7), 1.0)
			draw_line(Vector2(4, -43.5 + i * 2), Vector2(15, -43 + i * 2), Color(0.3, 0.25, 0.25, 0.7), 1.0)
		# La página que falta: un borde roto en el medio.
		draw_line(Vector2(2, -45), Vector2(4, -40), Color(0.75, 0.68, 0.55), 1.0)
		draw_rect(Rect2(-19, -35, 38, 2), Color(0.45, 0.12, 0.1))


## Mapa a medio dibujar sobre la mesa de Simón (aldea, lago y bosque), con un tintero.
class MapSheet extends Node2D:
	func _draw() -> void:
		var paper := Color(0.93, 0.87, 0.72)
		draw_colored_polygon(PackedVector2Array([Vector2(-26, -30), Vector2(24, -32), Vector2(27, -8), Vector2(-24, -6)]), paper)
		draw_arc(Vector2(-12, -18), 7.0, 0.0, TAU, 14, Color(0.35, 0.55, 0.75), 2.0)
		draw_line(Vector2(-4, -20), Vector2(14, -24), Color(0.5, 0.35, 0.2), 1.0)
		draw_line(Vector2(14, -24), Vector2(18, -12), Color(0.5, 0.35, 0.2), 1.0)
		for p: Vector2 in [Vector2(6, -26), Vector2(10, -27), Vector2(16, -28), Vector2(20, -26)]:
			draw_circle(p, 2.0, Color(0.3, 0.5, 0.3))
		draw_rect(Rect2(2, -16, 4, 3), Color(0.6, 0.2, 0.15))
		draw_rect(Rect2(20, -14, 5, 6), Color(0.12, 0.1, 0.14))
		draw_line(Vector2(22, -14), Vector2(28, -24), Color(0.95, 0.95, 0.9), 1.0)


## Red de pesca colgada en la pared, con flotadores.
class FishNet extends Node2D:
	func _draw() -> void:
		var rope := Color(0.78, 0.7, 0.52, 0.9)
		var w: float = 60.0
		var h: float = 40.0
		for i: int in 7:
			var x: float = -w / 2.0 + i * w / 6.0
			draw_line(Vector2(x, -h), Vector2(x * 0.8, 0), rope, 1.0)
		for j: int in 5:
			var y: float = -h + j * h / 4.0
			var k: float = 1.0 - 0.2 * (j / 4.0)
			draw_line(Vector2(-w / 2.0 * k, y), Vector2(w / 2.0 * k, y + sin(j) * 2.0), rope, 1.0)
		draw_line(Vector2(-w / 2.0 - 2, -h), Vector2(w / 2.0 + 2, -h), Color(0.4, 0.28, 0.16), 2.0)
		for p: Vector2 in [Vector2(-18, -h + 2), Vector2(4, -h + 2), Vector2(22, -h + 2)]:
			draw_circle(p, 3.0, Color(0.9, 0.35, 0.25))


## Dos cañas de pescar apoyadas en la pared.
class FishingRods extends Node2D:
	func _draw() -> void:
		for i: int in 2:
			var x: float = -8.0 + i * 14.0
			draw_line(Vector2(x, 0), Vector2(x + 10, -78), Color(0.55, 0.4, 0.22) if i == 0 else Color(0.72, 0.6, 0.35), 2.0)
			draw_circle(Vector2(x + 2, -14), 3.0, Color(0.25, 0.25, 0.3))
			draw_line(Vector2(x + 10, -78), Vector2(x + 12, -50), Color(0.9, 0.9, 0.9, 0.5), 1.0)


## El gato de Don Elías, enroscado y respirando.
class Cat extends Node2D:
	var _t: float = 0.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var fur := Color(0.92, 0.6, 0.3)
		var breath: float = 1.0 + 0.05 * sin(_t * 2.2)
		draw_set_transform(Vector2(0, -5), 0.0, Vector2(breath, 1.0))
		draw_circle(Vector2.ZERO, 8.0, fur)
		draw_circle(Vector2(-3, -1), 5.0, fur.lightened(0.1))
		draw_set_transform(Vector2.ZERO)
		draw_circle(Vector2(6, -8), 4.5, fur)
		draw_colored_polygon(PackedVector2Array([Vector2(3, -11), Vector2(5, -15), Vector2(7, -11)]), fur.darkened(0.15))
		draw_colored_polygon(PackedVector2Array([Vector2(7, -11), Vector2(9, -15), Vector2(10, -10)]), fur.darkened(0.15))
		draw_line(Vector2(5, -8), Vector2(7, -8), Color(0.2, 0.12, 0.1), 1.0)
		draw_arc(Vector2(-6, -2), 6.0, 0.5, 2.6, 8, fur.darkened(0.25), 2.0)


## El dibujo de dos chicos con espadas de palo (Simón y vos), pegado en la pared.
class KidsDrawing extends Node2D:
	func _draw() -> void:
		draw_rect(Rect2(-14, -22, 28, 20), Color(0.96, 0.94, 0.86))
		var ink := Color(0.25, 0.3, 0.55)
		for x: float in [-6.0, 6.0]:
			draw_arc(Vector2(x, -16), 2.5, 0, TAU, 8, ink, 1.0)
			draw_line(Vector2(x, -13), Vector2(x, -8), ink, 1.0)
			draw_line(Vector2(x, -8), Vector2(x - 2, -4), ink, 1.0)
			draw_line(Vector2(x, -8), Vector2(x + 2, -4), ink, 1.0)
		draw_line(Vector2(-4, -11), Vector2(0, -16), Color(0.6, 0.35, 0.15), 1.0)
		draw_line(Vector2(4, -11), Vector2(0, -15), Color(0.6, 0.35, 0.15), 1.0)
		draw_circle(Vector2(10, -19), 2.0, Color(1.0, 0.8, 0.2))
		draw_rect(Rect2(-2, -23, 4, 2), Color(0.8, 0.7, 0.5, 0.8))


## Ramos de hierbas secándose, colgados de un palo.
class HerbBundles extends Node2D:
	func _draw() -> void:
		draw_line(Vector2(-36, -40), Vector2(36, -40), Color(0.4, 0.28, 0.16), 2.0)
		var greens: Array[Color] = [Color(0.45, 0.6, 0.3), Color(0.6, 0.55, 0.3), Color(0.5, 0.45, 0.6), Color(0.35, 0.5, 0.3)]
		for i: int in 4:
			var x: float = -27.0 + i * 18.0
			draw_line(Vector2(x, -40), Vector2(x, -36), Color(0.7, 0.6, 0.4), 1.0)
			draw_colored_polygon(PackedVector2Array([Vector2(x - 3, -36), Vector2(x + 3, -36), Vector2(x + 6, -22), Vector2(x - 6, -22)]), greens[i])
			draw_line(Vector2(x - 4, -24), Vector2(x + 4, -24), greens[i].darkened(0.25), 1.0)


## La placa de madera de Ramiro, con el lugar vacío para el Viejo Bigotes.
class FishPlaque extends Node2D:
	func _draw() -> void:
		draw_rect(Rect2(-26, -26, 52, 22), Color(0.45, 0.3, 0.18))
		draw_rect(Rect2(-26, -26, 52, 22), Color(0.25, 0.16, 0.1), false, 2.0)
		draw_rect(Rect2(-18, -20, 36, 10), Color(0.36, 0.24, 0.15))
		draw_circle(Vector2(-22, -15), 1.5, Color(0.8, 0.75, 0.6))
		draw_circle(Vector2(22, -15), 1.5, Color(0.8, 0.75, 0.6))


## Pilotes de madera debajo de la cabaña de Ramiro.
class Stilts extends Node2D:
	var width: float = 150.0

	## Baranda del porche de la cabaña: postes con luz y sombra, capuchón, dos rieles con veta, amarres de soga y la
	## parte de abajo de los pilotes mojada, con su onda.
	func _draw() -> void:
		var out := Color(0.13, 0.08, 0.06)
		var wood := Color(0.46, 0.31, 0.19)
		var n: int = 6
		var left: float = -width / 2.0
		for rail_y: float in [-22.0, -12.0]:
			draw_rect(Rect2(left, rail_y - 1, width, 5), out)
			draw_rect(Rect2(left + 1, rail_y, width - 2, 3), wood)
			draw_rect(Rect2(left + 1, rail_y, width - 2, 1), wood.lightened(0.22))
			for gx: int in range(int(left) + 6, int(width / 2.0) - 4, 13):
				draw_rect(Rect2(gx, rail_y + 1, 4, 1), wood.darkened(0.2))
		for i: int in n:
			var x: float = round(left + i * width / (n - 1))
			draw_rect(Rect2(x - 4, -30, 8, 42), out)
			draw_rect(Rect2(x - 3, -29, 6, 32), wood)
			draw_rect(Rect2(x - 3, -29, 2, 32), wood.lightened(0.18))
			draw_rect(Rect2(x + 2, -29, 1, 32), wood.darkened(0.25))
			draw_rect(Rect2(x - 4, -32, 8, 3), wood.darkened(0.3))
			draw_rect(Rect2(x - 3, -32, 6, 1), wood.lightened(0.1))
			draw_rect(Rect2(x - 3, 3, 6, 8), Color(0.24, 0.2, 0.18))
			for ry: float in [-21.0, -11.0]:
				draw_rect(Rect2(x - 4, ry, 8, 1), Color(0.78, 0.68, 0.48))
				draw_rect(Rect2(x - 4, ry + 1, 8, 1), Color(0.55, 0.46, 0.3))
			draw_rect(Rect2(x - 7, 11, 14, 1), Color(0.75, 0.9, 1.0, 0.4))


## Toldo a rayas sobre una ventana, con el borde festoneado y una sombra debajo.
class Awning extends Node2D:
	var width: float = 64.0
	var colors: Array[Color] = [Color(0.92, 0.45, 0.2), Color(0.98, 0.9, 0.75)]

	func _draw() -> void:
		var w: float = width
		var top: float = -26.0
		var bottom: float = -6.0
		var stripes: int = 8
		for i: int in stripes:
			var x0: float = -w / 2.0 + i * w / stripes
			var x1: float = x0 + w / stripes
			var spread: float = 4.0
			var pts := PackedVector2Array([Vector2(x0 + 2, top), Vector2(x1 + 2, top), Vector2(x1 + (x1 / (w / 2.0)) * spread, bottom), Vector2(x0 + (x0 / (w / 2.0)) * spread, bottom)])
			draw_colored_polygon(pts, colors[i % 2])
			draw_circle(Vector2((x0 + x1) / 2.0 + ((x0 + x1) / w) * spread, bottom), w / stripes / 2.0, colors[i % 2])
		draw_line(Vector2(-w / 2.0 + 2, top), Vector2(w / 2.0 + 2, top), Color(0.35, 0.2, 0.15), 2.0)
		draw_rect(Rect2(-w / 2.0 - 2, bottom + 4, w + 8, 3), Color(0, 0, 0, 0.18))


## Dibujos de tiza en la pared del árbol hueco: dos chicos, un lago y un pez enorme, y la letra de nene: "S y {nombre}
## estuvieron acá. Algún día vamos a pescar al Viejo Bigotes." (secreto 2).
class Chalk extends Node2D:
	const CHALK: Color = Color(0.93, 0.92, 0.86)

	func _ready() -> void:
		var l := UiText.label(TranslationServer.translate("CHALK_TEXT") % Progress.display_name(), UiText.SIZE, CHALK, 0)
		l.name = "ChalkText"
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size = Vector2(196, 40)
		l.position = Vector2(-40, -60)
		add_child(l)

	func _px(p: Vector2, w: float = 1.0, h: float = 1.0) -> void:
		draw_rect(Rect2(p, Vector2(w, h)), CHALK)

	func _draw() -> void:
		# Dos chicos de palito tomados de la mano.
		for x: float in [-120.0, -104.0]:
			draw_arc(Vector2(x, -52), 3.0, 0.0, TAU, 10, CHALK, 1.0)
			_px(Vector2(x, -49), 1, 9)
			_px(Vector2(x - 2, -40), 1, 4)
			_px(Vector2(x + 2, -40), 1, 4)
		_px(Vector2(-117, -46), 10, 1)
		# El lago y el pez enorme (el Viejo Bigotes, con sus bigotes).
		draw_arc(Vector2(-112, -22), 18.0, PI, TAU, 16, CHALK, 1.0)
		_px(Vector2(-130, -22), 37, 1)
		draw_arc(Vector2(-76, -30), 9.0, 0.0, TAU, 14, CHALK, 1.0)
		_px(Vector2(-67, -33), 5, 1)
		_px(Vector2(-67, -27), 5, 1)
		_px(Vector2(-86, -30), 1, 1)
		_px(Vector2(-90, -35), 1, 10)
		_px(Vector2(-79, -32), 2, 2)
