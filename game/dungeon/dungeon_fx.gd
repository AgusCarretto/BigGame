class_name DungeonFx
extends RefCounted
## Efectos de los puzzles de la mazmorra:
## - humo: avisa dónde va a aparecer la oleada siguiente (partículas propias de 2 a 4 px);
## - polvo: cae de la pared al pegarle a un muro falso o al romperse una pared;
## - explosión: la hoja "Explosion 7" (BenHickling, CC0), con un destello de luz.

const HOJAS: String = "res://data/art/hojas.json"


static func _pixel(size: int) -> ImageTexture:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	img.fill(Color.WHITE)
	return ImageTexture.create_from_image(img)


static func _once(p: CPUParticles2D, life: float) -> void:
	p.one_shot = true
	p.emitting = true
	p.finished.connect(p.queue_free)
	p.lifetime = life


## Humo gris que sube y se abre durante `seconds` (el aviso de la oleada).
static func smoke(parent: Node, at: Vector2, seconds: float) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.position = at
	p.z_index = 5
	p.amount = 26
	p.texture = _pixel(4)
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 9.0
	p.direction = Vector2.UP
	p.spread = 35.0
	p.gravity = Vector2(0, -22)
	p.initial_velocity_min = 6.0
	p.initial_velocity_max = 18.0
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.6
	var g := Gradient.new()
	g.set_color(0, Color(0.75, 0.7, 0.68, 0.0))
	g.add_point(0.2, Color(0.72, 0.68, 0.66, 0.75))
	g.set_color(g.get_point_count() - 1, Color(0.5, 0.47, 0.46, 0.0))
	p.color_ramp = g
	p.lifetime = 0.9
	p.emitting = true
	parent.add_child(p)
	# Sale humo mientras dura el aviso; después se deja de emitir y se borra.
	parent.get_tree().create_timer(seconds, false).timeout.connect(func() -> void:
		if is_instance_valid(p):
			p.emitting = false
			p.get_tree().create_timer(1.0, false).timeout.connect(p.queue_free))
	return p


## Polvo y piedritas que caen desde `rect` (la cara de una pared).
static func dust(parent: Node, rect: Rect2, amount: int = 18) -> void:
	var p := CPUParticles2D.new()
	p.position = rect.get_center()
	p.z_index = 6
	p.amount = amount
	p.texture = _pixel(2)
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = rect.size / 2.0
	p.direction = Vector2.DOWN
	p.spread = 20.0
	p.gravity = Vector2(0, 160)
	p.initial_velocity_min = 4.0
	p.initial_velocity_max = 20.0
	p.explosiveness = 0.7
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.5
	var g := Gradient.new()
	g.set_color(0, Color(0.72, 0.64, 0.55, 0.95))
	g.set_color(1, Color(0.55, 0.48, 0.4, 0.0))
	p.color_ramp = g
	parent.add_child(p)
	_once(p, 0.7)


## Explosión animada con destello. Se borra sola.
class Explosion extends Node2D:
	const FPS: float = 40.0
	const LAST_FRAME: int = 44
	## R2.3: los dos primeros cuadros de la hoja son una mancha blanca: se arranca en el tercero, y la luz sube de a
	## poco (antes empezaba en 2,2 y quemaba la sala de blanco un cuadro).
	const FIRST_FRAME: int = 2
	const LIGHT_PEAK: float = 1.3
	const LIGHT_RISE: float = 0.06
	const FIRE: Color = Color(1.0, 0.58, 0.26)
	const EMBER: Color = Color(1.0, 0.86, 0.72)
	const WARM_FRAMES: int = 10
	const SMOKE_FROM: int = 22
	var _tex: Texture2D
	var _cols: int = 10
	var _cell: float = 100.0
	var _t: float = 0.0
	var _light: PointLight2D

	func _ready() -> void:
		z_index = 8
		# Su propia luz no la aclara a ella: sumada al fuego, el centro quedaba blanco (ronda 1 del pulido).
		light_mask = 0
		var hojas: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DungeonFx.HOJAS))
		var h: Dictionary = hojas["explosion"]
		_tex = load(h["png"])
		_cols = int(h["columnas"])
		_cell = float(h["cuadro"])
		_light = PointLight2D.new()
		_light.texture = FirePiece._glow()
		_light.color = Color(1.0, 0.7, 0.35)
		_light.texture_scale = 5.0
		_light.energy = 0.0
		add_child(_light)

	func _process(delta: float) -> void:
		_t += delta
		_light.energy = LIGHT_PEAK * (_t / LIGHT_RISE if _t < LIGHT_RISE else maxf(0.0, 1.0 - (_t - LIGHT_RISE) / 0.55))
		if frame() > LAST_FRAME:
			queue_free()
			return
		queue_redraw()

	func frame() -> int:
		return FIRST_FRAME + int(_t * FPS)

	func _draw() -> void:
		var f: int = mini(frame(), LAST_FRAME)
		var src := Rect2((f % _cols) * _cell, (f / _cols) * _cell, _cell, _cell)
		# La hoja apoya la explosión abajo del cuadro: el centro del estallido queda cerca del piso.
		# Los primeros cuadros de la hoja son casi blancos: se tiñen de fuego y van aclarando (R2.3).
		var k: float = clampf(float(f - FIRST_FRAME) / float(WARM_FRAMES), 0.0, 1.0)
		# Pulido M5.2: el humo del final (cuadros oscuros de borde negro) se desvanece en vez de quedar como una mancha.
		var fade: float = 1.0 - clampf(float(f - SMOKE_FROM) / float(LAST_FRAME - SMOKE_FROM), 0.0, 1.0) * 0.85
		draw_texture_rect_region(_tex, Rect2(Vector2(-_cell / 2.0, -_cell * 0.78), Vector2(_cell, _cell)), src, Color(FIRE.lerp(EMBER, k), fade))


## M5.1: onda expansiva de la caída grande de la Baba Reina: un anillo en el piso que se abre hasta `radius` y se
## apaga, más un segundo anillo, más tenue, detrás.
static func shockwave(parent: Node, at: Vector2, radius: float) -> Node2D:
	var ring := Shockwave.new()
	ring.name = "Shockwave"
	ring.radius = radius
	parent.add_child(ring)
	ring.global_position = at
	return ring


class Shockwave extends Node2D:
	var radius: float = 56.0
	## Colores de los dos anillos (el de la Reina es verde; el de las explosiones, polvo).
	var tint: Color = Color(0.85, 1.0, 0.75)
	var tint_back: Color = Color(0.6, 0.9, 0.55)
	var _t: float = 0.0
	const LIFE: float = 0.45

	func _ready() -> void:
		z_index = -11

	func _process(delta: float) -> void:
		_t += delta
		if _t >= LIFE:
			queue_free()
		queue_redraw()

	func _draw() -> void:
		var k: float = clampf(_t / LIFE, 0.0, 1.0)
		var e: float = 1.0 - pow(1.0 - k, 3.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.5))
		draw_arc(Vector2.ZERO, radius * e, 0.0, TAU, 48, Color(tint, 0.8 * (1.0 - k)), 3.0)
		draw_arc(Vector2.ZERO, radius * e * 0.7, 0.0, TAU, 40, Color(tint_back, 0.45 * (1.0 - k)), 2.0)


## Pulido M5.2: la explosión deja el piso quemado un rato (mancha oscura de borde irregular, con brasas que se apagan)
## y levanta un anillo de polvo del tamaño de su alcance. Antes solo quedaba el humo de la hoja.
static func blast_marks(parent: Node, at: Vector2, radius: float) -> void:
	var ring := shockwave(parent, at, radius)
	ring.set("tint", Color(0.95, 0.82, 0.62))
	ring.set("tint_back", Color(0.7, 0.58, 0.44))
	var s := Scorch.new()
	s.name = "Scorch"
	parent.add_child(s)
	s.global_position = at


class Scorch extends Node2D:
	const LIFE: float = 9.0
	var _t: float = 0.0
	var _blobs: Array = []
	var _embers: Array = []

	func _ready() -> void:
		z_index = -17
		for i: int in 9:
			var a: float = TAU * float(i) / 9.0 + randf_range(-0.3, 0.3)
			_blobs.append([Vector2.from_angle(a) * Vector2(randf_range(5, 11), randf_range(3, 6)), randf_range(4.0, 7.0)])
		for i: int in 6:
			_embers.append(Vector2(randf_range(-12, 12), randf_range(-6, 6)).round())

	func _process(delta: float) -> void:
		_t += delta
		if _t >= LIFE:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var fade: float = clampf((LIFE - _t) / 2.5, 0.0, 1.0)
		var dark := Color(0.08, 0.05, 0.04, 0.5 * fade)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.55))
		draw_circle(Vector2.ZERO, 11.0, dark)
		draw_set_transform(Vector2.ZERO)
		for b: Array in _blobs:
			draw_circle((b[0] as Vector2).round(), float(b[1]) * 0.6, Color(dark, dark.a * 0.7))
		var glow: float = clampf(1.0 - _t / 2.2, 0.0, 1.0)
		if glow > 0.0:
			for i: int in _embers.size():
				var on: bool = sin(_t * 9.0 + float(i) * 1.7) > -0.3
				if on:
					draw_rect(Rect2(_embers[i], Vector2.ONE), Color(1.0, 0.55 + 0.3 * glow, 0.2, glow))
