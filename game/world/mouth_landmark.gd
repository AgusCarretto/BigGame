class_name MouthLandmark
extends RefCounted
## La boca de la mazmorra como hito (mundo.md §3.4, R2.1): dos braseros encendidos sobre pedestales tallados,
## columnas de piedra a medio enterrar a los costados del arco, raíces que cuelgan, escalones que bajan con luz
## cálida al fondo, la piedra partida con la ronda de los Diez y una columna de humo que sube por encima de las
## copas (se ve desde el camino del norte). Todo dibujado por código (arte propio), en la base del arco.

const OUT: Color = Color(0.16, 0.12, 0.1)
const STONE: Array[Color] = [Color(0.36, 0.33, 0.3), Color(0.52, 0.48, 0.42), Color(0.66, 0.61, 0.53), Color(0.78, 0.73, 0.64)]
const MOSS: Color = Color(0.35, 0.45, 0.22)
const FIRE_LIGHT: Color = Color(1.0, 0.68, 0.36)


## Arma todo alrededor de `base` (el pie del centro del arco) dentro de la aldea.
static func build(v: Village, base: Vector2) -> void:
	for side: float in [-1.0, 1.0]:
		_column(v, base + Vector2(side * 44.0, 2.0), side)
		_brazier(v, base + Vector2(side * 66.0, 22.0))
	_steps(v, base)
	_roots(v, base)
	_stone(v, base + Vector2(-104.0, 34.0))
	# Luz cálida desde adentro: "luminoso aunque sea una cueva".
	var inner := PointLight2D.new()
	inner.name = "MouthGlow"
	inner.texture = v._light_texture()
	inner.color = Color(1.0, 0.62, 0.3)
	inner.energy = 0.7
	inner.texture_scale = 0.9
	inner.position = base + Vector2(0, -16)
	v.add_child(inner)
	# El aliento de la cueva: la boca queda contra el borde norte del mapa, así que el humo que sube no se ve. En
	# cambio, la cueva exhala una bruma tibia que baja despacio por el camino y se ve desde lejos.
	var breath := _smoke(18.0, 11.0, 0.32, Vector2.DOWN, Vector2(1.5, -0.6), 9.0, 15.0)
	breath.name = "MouthPlume"
	breath.amount = 26
	breath.spread = 28.0
	breath.z_index = 2
	breath.position = base + Vector2(0, -6)
	v.add_child(breath)


## Columna tallada a medio enterrar, contra el acantilado, rota arriba y con musgo al pie.
static func _column(v: Village, at: Vector2, side: float) -> void:
	var body := StaticBody2D.new()
	body.name = "MouthColumn"
	body.collision_layer = Village.WALL_LAYER
	body.position = at
	v._rect_shape_local(body, Rect2(-7, -6, 14, 6))
	v._shadow(body, Vector2(20, 6), Vector2(0, -1))
	var d := Painter.new()
	d.paint = func(n: Node2D, _t: float) -> void:
		var top: float = -46.0 if side < 0 else -40.0
		n.draw_rect(Rect2(-7, top, 14, -top), OUT)
		n.draw_rect(Rect2(-6, top + 1, 12, -top - 1), STONE[1])
		n.draw_rect(Rect2(-6, top + 1, 3, -top - 1), STONE[2])
		n.draw_rect(Rect2(3, top + 1, 3, -top - 1), STONE[0])
		# Acanaladuras.
		for x: int in [-2, 1]:
			n.draw_rect(Rect2(x, top + 4, 1, -top - 8), STONE[0])
		# Capitel roto: un borde dentado arriba.
		n.draw_rect(Rect2(-8, top, 16, 3), OUT)
		n.draw_rect(Rect2(-7, top + 1, 14, 1), STONE[3])
		for x: int in [-6, -2, 3]:
			n.draw_rect(Rect2(x, top - 2, 3, 2), STONE[2] if x < 0 else STONE[1])
		# Una grieta y el musgo al pie (medio enterrada).
		n.draw_line(Vector2(-3, top + 10), Vector2(1, top + 18), STONE[0], 1.0)
		n.draw_line(Vector2(1, top + 18), Vector2(-1, top + 24), STONE[0], 1.0)
		n.draw_rect(Rect2(-8, -5, 16, 5), Color(0.42, 0.33, 0.22))
		n.draw_rect(Rect2(-7, -6, 5, 2), MOSS)
		n.draw_rect(Rect2(2, -5, 4, 2), MOSS.darkened(0.2))
	body.add_child(d)
	v.add_child(body)


## Brasero: pedestal de piedra tallada, cuenco de hierro y fuego vivo, con luz, chispas y humo.
static func _brazier(v: Village, at: Vector2) -> void:
	var body := StaticBody2D.new()
	body.name = "MouthBrazier"
	body.collision_layer = Village.WALL_LAYER
	body.position = at
	v._rect_shape_local(body, Rect2(-8, -6, 16, 6))
	v._shadow(body, Vector2(22, 7), Vector2(0, -1))
	var d := Painter.new()
	d.paint = func(n: Node2D, t: float) -> void:
		# Pedestal: base ancha, fuste y moldura.
		n.draw_rect(Rect2(-9, -6, 18, 6), OUT)
		n.draw_rect(Rect2(-8, -5, 16, 5), STONE[1])
		n.draw_rect(Rect2(-8, -5, 16, 1), STONE[3])
		n.draw_rect(Rect2(-6, -22, 12, 17), OUT)
		n.draw_rect(Rect2(-5, -21, 10, 16), STONE[1])
		n.draw_rect(Rect2(-5, -21, 3, 16), STONE[2])
		n.draw_rect(Rect2(3, -21, 2, 16), STONE[0])
		n.draw_rect(Rect2(-8, -25, 16, 4), OUT)
		n.draw_rect(Rect2(-7, -24, 14, 2), STONE[2])
		# Cuenco de hierro.
		n.draw_rect(Rect2(-10, -31, 20, 7), OUT)
		n.draw_rect(Rect2(-9, -30, 18, 5), Color(0.27, 0.22, 0.2))
		n.draw_rect(Rect2(-9, -30, 18, 1), Color(0.45, 0.38, 0.32))
		n.draw_rect(Rect2(-8, -26, 16, 1), Color(0.16, 0.12, 0.11))
		# Brasas.
		for i: int in 5:
			var glow: float = 0.5 + 0.5 * sin(t * 5.0 + i * 1.7)
			n.draw_rect(Rect2(-7 + i * 3, -32, 2, 2), Color(1.0, 0.45 + glow * 0.3, 0.15))
		# Llamas: tres capas que titilan.
		var layers: Array = [[Color(0.86, 0.26, 0.12), 9.0, 15.0], [Color(1.0, 0.56, 0.16), 6.5, 11.0], [Color(1.0, 0.88, 0.45), 3.5, 6.5]]
		for li: int in layers.size():
			var col: Color = layers[li][0]
			var w: float = layers[li][1]
			var h: float = float(layers[li][2]) + sin(t * 9.0 + li) * 1.5 + sin(t * 13.7) * 1.0
			var sway: float = sin(t * 3.1 + li * 0.8) * 1.5
			n.draw_colored_polygon(PackedVector2Array([Vector2(-w, -31), Vector2(w, -31), Vector2(w * 0.4 + sway, -31 - h * 0.6), Vector2(sway * 1.4, -31 - h), Vector2(-w * 0.4 + sway, -31 - h * 0.6)]), col)
	body.add_child(d)
	var light := PointLight2D.new()
	light.texture = v._light_texture()
	light.color = FIRE_LIGHT
	light.energy = 1.1
	light.texture_scale = 1.4
	light.position = Vector2(0, -36)
	body.add_child(light)
	v._flicker.append([light, light.energy])
	var embers := CPUParticles2D.new()
	embers.position = Vector2(0, -36)
	embers.amount = 6
	embers.lifetime = 1.1
	embers.direction = Vector2.UP
	embers.spread = 25.0
	embers.gravity = Vector2(0, -20)
	embers.initial_velocity_min = 12.0
	embers.initial_velocity_max = 26.0
	embers.scale_amount_min = 1.0
	embers.scale_amount_max = 2.0
	embers.color = Color(1.0, 0.7, 0.3)
	body.add_child(embers)
	var smoke := _smoke(6.0, 6.5, 0.35)
	smoke.position = Vector2(0, -44)
	body.add_child(smoke)
	v.add_child(body)


## Humo que sube despacio y se abre, dibujado por encima de las copas (z alto).
static func _smoke(width: float, life: float, alpha: float, dir: Vector2 = Vector2.UP, gravity: Vector2 = Vector2(4, -6), v_min: float = 22.0, v_max: float = 34.0) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.z_index = 70
	p.z_as_relative = false
	p.amount = 18
	p.lifetime = life
	p.preprocess = life
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(width, 2)
	p.direction = dir
	p.spread = 8.0
	p.gravity = gravity
	p.initial_velocity_min = v_min
	p.initial_velocity_max = v_max
	p.scale_amount_min = 3.0
	p.scale_amount_max = 5.0
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.5))
	grow.add_point(Vector2(1, 2.4))
	p.scale_amount_curve = grow
	var fade := Gradient.new()
	fade.set_color(0, Color(0.85, 0.8, 0.74, alpha))
	fade.set_color(1, Color(0.7, 0.68, 0.66, 0.0))
	p.color_ramp = fade
	p.texture = _puff()
	return p


static var _puff_tex: Texture2D


static func _puff() -> Texture2D:
	if _puff_tex == null:
		var img := Image.create(6, 6, false, Image.FORMAT_RGBA8)
		for y: int in 6:
			for x: int in 6:
				var d: float = Vector2(x - 2.5, y - 2.5).length()
				img.set_pixel(x, y, Color(1, 1, 1, 1.0 if d < 2.0 else (0.5 if d < 2.9 else 0.0)))
		_puff_tex = ImageTexture.create_from_image(img)
	return _puff_tex


## Escalones que bajan adentro del arco, con la luz del fondo.
static func _steps(v: Village, base: Vector2) -> void:
	var d := Painter.new()
	d.z_index = -17
	d.position = base
	d.paint = func(n: Node2D, t: float) -> void:
		var warm: float = 0.55 + 0.1 * sin(t * 1.7)
		n.draw_rect(Rect2(-14, -34, 28, 10), Color(0.95, 0.55, 0.25, 0.35 * warm))
		n.draw_rect(Rect2(-10, -34, 20, 5), Color(1.0, 0.72, 0.38, 0.45 * warm))
		for i: int in 4:
			var y: float = -24.0 + i * 5.0
			var w: float = 14.0 + i * 3.0
			n.draw_rect(Rect2(-w, y, w * 2.0, 5), OUT)
			n.draw_rect(Rect2(-w + 1, y, w * 2.0 - 2, 2), STONE[1].darkened(0.45 - i * 0.1))
			n.draw_rect(Rect2(-w + 1, y + 2, w * 2.0 - 2, 2), STONE[0].darkened(0.5 - i * 0.1))
	v.add_child(d)


## Raíces que cuelgan del arco y se mecen apenas.
static func _roots(v: Village, base: Vector2) -> void:
	var d := Painter.new()
	d.z_index = -17
	d.position = base
	d.paint = func(n: Node2D, t: float) -> void:
		var roots: Array = [[-30.0, 26.0], [-21.0, 14.0], [-9.0, 9.0], [18.0, 17.0], [27.0, 24.0]]
		for i: int in roots.size():
			var x: float = roots[i][0]
			var h: float = roots[i][1]
			var sway: float = sin(t * 1.3 + i) * 1.5
			var pts := PackedVector2Array([Vector2(x, -66), Vector2(x + sway * 0.4, -66 + h * 0.5), Vector2(x + sway, -66 + h)])
			n.draw_polyline(pts, Color(0.3, 0.2, 0.12), 2.0)
			n.draw_polyline(pts, Color(0.45, 0.32, 0.2), 1.0)
			n.draw_rect(Rect2(x + sway - 1, -66 + h - 1, 2, 2), MOSS)
	v.add_child(d)


## La piedra de la boca, partida al medio desde la noche sin luz, con la ronda de los Diez.
static func _stone(v: Village, at: Vector2) -> void:
	var d := Painter.new()
	d.name = "SplitStone"
	d.z_index = -9
	d.position = at
	d.paint = func(n: Node2D, _t: float) -> void:
		for half: float in [-1.0, 1.0]:
			var o := Vector2(half * 3.0, half * 1.0)
			var pts := PackedVector2Array()
			for i: int in 13:
				var a: float = (PI / 2.0) + half * (PI / 2.0) * -1.0 + float(i) / 12.0 * PI
				pts.append(o + Vector2(cos(a) * 16.0, sin(a) * 9.0))
			n.draw_colored_polygon(pts, OUT)
			var inner := PackedVector2Array()
			for p: Vector2 in pts:
				inner.append(o + (p - o) * 0.9)
			n.draw_colored_polygon(inner, STONE[2] if half < 0 else STONE[1])
		# La ronda: diez puntos alrededor de una llama.
		for i: int in 10:
			var a: float = TAU * i / 10.0
			var p := Vector2(cos(a) * 10.0, sin(a) * 5.5)
			p.x += 3.0 if p.x > 0 else -3.0
			n.draw_rect(Rect2(p.round() - Vector2(1, 1), Vector2(2, 2)), STONE[0])
		n.draw_rect(Rect2(-4, -2, 2, 3), Color(0.8, 0.5, 0.25))
		n.draw_rect(Rect2(2, -1, 2, 3), Color(0.8, 0.5, 0.25))
		n.draw_rect(Rect2(-9, 3, 4, 2), MOSS)
	v.add_child(d)
	var it := Interactable.new()
	it.name = "LookSplitStone"
	it.verb = Interactable.Verb.LOOK
	it.tier = Interactable.Tier.AMBIENT
	it.reach = 26.0
	it.position = at
	it.bubble_offset = Vector2(0, -24)
	it.used.connect(func() -> void: v.secret_message.emit(v.tr("MOUTH_STONE_LOOK")))
	v.add_child(it)


## Un nodo que se dibuja con una función (con el tiempo, para animar), solo cuando se ve.
class Painter extends Node2D:
	var paint: Callable
	var _t: float = 0.0
	var _vis: VisibleOnScreenNotifier2D

	func _ready() -> void:
		_vis = VisibleOnScreenNotifier2D.new()
		_vis.rect = Rect2(-80, -90, 160, 110)
		add_child(_vis)

	func _process(delta: float) -> void:
		_t += delta
		if _vis.is_on_screen():
			queue_redraw()

	func _draw() -> void:
		if paint.is_valid():
			paint.call(self, _t)
