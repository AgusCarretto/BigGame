class_name ReturnPortal
extends Node2D
## El portal del pergamino de regreso (docs/decisiones-m4.md), parado en el piso donde está su origen (los pies):
## - canalizar: un anillo de runas se dibuja en el piso alrededor del jugador, gira cada vez más rápido y suben motas;
## - cortar (un golpe interrumpe): el anillo se rompe en chispas y se apaga;
## - abrir: se rasga una grieta de luz ovalada (borde dorado, celeste adentro, remolinos blancos) con chispas y luz;
## - quieto: el portal abierto en la plaza, que respira, con su botón "Volver";
## - cerrar: la grieta se aplasta en una línea con un destello y se borra.

signal used

enum Phase { CHANNEL, BROKEN, OPENING, OPEN, CLOSING }

const GLOW: Color = Color(0.55, 0.9, 1.0)
const RIM: Color = Color(1.0, 0.84, 0.45)
const DEEP: Color = Color(0.16, 0.26, 0.52)
const HEIGHT: float = 48.0

var phase: Phase = Phase.CHANNEL
var channel_time: float = 1.2
var _t: float = 0.0
var _k: float = 0.0 # avance de la fase (0..1)
var _ring: float = 0.0 # cuánto se ve el anillo
var _rift: float = 0.0 # cuánto se abrió la grieta
var _light: PointLight2D
var _motes: CPUParticles2D
var _sparks: CPUParticles2D
var _use: Interactable


func _ready() -> void:
	_light = PointLight2D.new()
	var grad := Gradient.new()
	grad.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 128
	tex.height = 128
	_light.texture = tex
	_light.color = GLOW
	_light.energy = 0.0
	_light.texture_scale = 1.2
	_light.position = Vector2(0, -18)
	add_child(_light)
	_motes = _particles(GLOW, 26, 1.1)
	_motes.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE_SURFACE
	_motes.emission_sphere_radius = 16.0
	_motes.gravity = Vector2(0, -40)
	_motes.scale_amount_max = 2.0
	_motes.emitting = phase == Phase.CHANNEL
	_sparks = _particles(RIM, 18, 0.9)
	_sparks.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_sparks.emission_rect_extents = Vector2(8, 20)
	_sparks.position = Vector2(0, -HEIGHT / 2.0)
	_sparks.gravity = Vector2(0, -16)
	_sparks.initial_velocity_min = 6.0
	_sparks.initial_velocity_max = 22.0
	_sparks.spread = 180.0
	_sparks.emitting = false
	if phase == Phase.OPEN:
		_rift = 1.0
		_ring = 0.6
		_sparks.emitting = true


func _particles(color: Color, amount: int, life: float) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.amount = amount
	p.lifetime = life
	p.direction = Vector2.UP
	p.spread = 25.0
	p.initial_velocity_min = 4.0
	p.initial_velocity_max = 14.0
	p.scale_amount_min = 1.0
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Color(1, 1, 1, 0.95), Color(color, 0.8), Color(color, 0.0)])
	p.color_ramp = ramp
	p.z_index = 2
	add_child(p)
	return p


## Canaliza `seconds` (el anillo se dibuja de a poco).
func channel(seconds: float) -> void:
	channel_time = maxf(0.1, seconds)
	phase = Phase.CHANNEL
	_t = 0.0
	_k = 0.0
	if _motes:
		_motes.emitting = true


## Un golpe cortó la canalización.
func fizzle() -> void:
	phase = Phase.BROKEN
	_k = 0.0
	_motes.emitting = false
	var burst := _particles(Color(1.0, 0.6, 0.5), 20, 0.5)
	burst.one_shot = true
	burst.explosiveness = 0.95
	burst.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE_SURFACE
	burst.emission_sphere_radius = 17.0
	burst.initial_velocity_min = 30.0
	burst.initial_velocity_max = 60.0
	burst.spread = 180.0
	burst.emitting = true


## Se abre la grieta. Se espera con await (0,45 s).
func open() -> void:
	phase = Phase.OPENING
	_k = 0.0
	_motes.emitting = false
	_sparks.emitting = true
	await get_tree().create_timer(0.45, true, false, true).timeout


## El portal de la plaza: abierto y quieto, con su botón.
func make_usable(verb: Interactable.Verb = Interactable.Verb.BACK) -> void:
	phase = Phase.OPEN
	_rift = 1.0
	_ring = 0.6
	if _sparks:
		_sparks.emitting = true
	_use = Interactable.new()
	_use.name = "Use"
	_use.verb = verb
	_use.reach = 30.0
	_use.bubble_offset = Vector2(0, -60)
	_use.used.connect(func() -> void: used.emit())
	add_child(_use)


func use_point() -> Interactable:
	return _use


## Se cierra y se borra.
func close() -> void:
	phase = Phase.CLOSING
	_k = 0.0
	_sparks.emitting = false
	_motes.emitting = false


func is_open() -> bool:
	return phase == Phase.OPEN or phase == Phase.OPENING


func _process(delta: float) -> void:
	_t += delta
	match phase:
		Phase.CHANNEL:
			_k = minf(1.0, _k + delta / channel_time)
			_ring = _k
			_light.energy = 0.4 + 0.6 * _k
		Phase.BROKEN:
			_k += delta / 0.3
			_ring = maxf(0.0, 1.0 - _k)
			_light.energy = _ring * 0.6
			if _k >= 1.0:
				queue_free()
		Phase.OPENING:
			_k = minf(1.0, _k + delta / 0.45)
			_rift = ease(_k, 0.4)
			_ring = maxf(0.6, 1.0 - _k * 0.4)
			_light.energy = 0.7 + 0.3 * _rift
		Phase.OPEN:
			_light.energy = 0.9 + 0.12 * sin(_t * 3.0)
		Phase.CLOSING:
			_k += delta / 0.35
			_rift = maxf(0.0, 1.0 - _k)
			_ring = maxf(0.0, 0.6 - _k)
			_light.energy = 1.0 * _rift + (0.6 if _k < 0.2 else 0.0)
			if _k >= 1.3:
				queue_free()
	queue_redraw()


func _draw() -> void:
	# Anillo de runas en el piso (achatado: está apoyado).
	if _ring > 0.0:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.5))
		var spin: float = _t * (1.0 + 4.0 * _ring if phase == Phase.CHANNEL else 0.8)
		var a: float = _ring
		draw_circle(Vector2.ZERO, 20.0, Color(GLOW, 0.14 * a))
		draw_arc(Vector2.ZERO, 20.0, spin, spin + TAU * minf(1.0, _ring * 1.2), 40, Color(GLOW, 0.9 * a), 1.5)
		draw_arc(Vector2.ZERO, 15.0, -spin * 1.3, -spin * 1.3 + TAU * _ring, 32, Color(RIM, 0.75 * a), 1.0)
		for i: int in 10:
			var ang: float = TAU * i / 10.0 + spin * 0.5
			if float(i) / 10.0 > _ring:
				continue
			var p: Vector2 = Vector2.from_angle(ang) * 17.5
			draw_rect(Rect2(p - Vector2(1, 2), Vector2(2, 4)), Color(1, 1, 1, 0.85 * a))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# La grieta de luz, parada sobre el piso.
	if _rift > 0.0:
		var c := Vector2(0, -HEIGHT / 2.0)
		var w: float = 0.46 * _rift
		var pulse: float = 1.0 + 0.04 * sin(_t * 4.0)
		draw_set_transform(c, 0.0, Vector2(w * pulse, 1.0))
		draw_circle(Vector2.ZERO, HEIGHT / 2.0 + 2.0, Color(RIM, 0.35))
		draw_circle(Vector2.ZERO, HEIGHT / 2.0, Color(RIM, 0.95))
		draw_circle(Vector2.ZERO, HEIGHT / 2.0 - 2.0, GLOW)
		draw_circle(Vector2.ZERO, HEIGHT / 2.0 - 5.0, DEEP.lerp(GLOW, 0.25))
		for i: int in 3:
			var r: float = 7.0 + 5.5 * i
			var s: float = _t * (2.6 - 0.6 * i) + i * 1.7
			draw_arc(Vector2.ZERO, r, s, s + 2.3, 18, Color(1, 1, 1, 0.55 - 0.12 * i), 2.0)
		draw_circle(Vector2.ZERO, 4.0 + 1.5 * sin(_t * 5.0), Color(1, 1, 1, 0.9))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if phase == Phase.CLOSING and _k < 0.25:
			draw_rect(Rect2(c + Vector2(-14, -1), Vector2(28, 2)), Color(1, 1, 1, 1.0 - _k * 4.0))
