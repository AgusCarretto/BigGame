class_name DayNight
extends Node
## El día y la noche en la región (Clock, data/dia.json): el color del ambiente según la hora (con la noche estirada
## por los sellos), los faroles que se prenden al atardecer, las ventanas que se iluminan, el polen de día y las
## luciérnagas de noche alrededor de la cámara, los pájaros o los grillos, y la música de noche.

const DAY_SOUND: AudioStream = preload("res://assets/propio/ambiente_dia.wav")
const NIGHT_SOUND: AudioStream = preload("res://assets/propio/ambiente_noche.wav")
## Volumen de los ambientes (sobre el bus de efectos).
const AMBIENT_DB: float = -14.0

var ambient: CanvasModulate
## [PointLight2D, energía de noche]: faroles, ventanas encendidas, farol grande, muelle.
var lamps: Array = []
## Brillos de las ventanas (Node2D que se dibujan aditivos): su alfa sigue a la noche.
var windows: Array[Node2D] = []
var pollen: CPUParticles2D
var fireflies: CPUParticles2D
## Cuánto es de noche ahora (0 día, 1 noche).
var night: float = 0.0

var _day: AudioStreamPlayer
var _night: AudioStreamPlayer
var _night_music: bool = false


func _ready() -> void:
	fireflies = CPUParticles2D.new()
	fireflies.name = "Fireflies"
	fireflies.z_index = 50
	fireflies.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	fireflies.emission_rect_extents = Vector2(400, 240)
	fireflies.amount = 36
	fireflies.lifetime = 6.0
	fireflies.preprocess = 6.0
	fireflies.gravity = Vector2.ZERO
	fireflies.direction = Vector2(0, -1)
	fireflies.spread = 180.0
	fireflies.initial_velocity_min = 2.0
	fireflies.initial_velocity_max = 8.0
	fireflies.scale_amount_min = 1.5
	fireflies.scale_amount_max = 2.5
	fireflies.local_coords = false
	var c := Color(1.0, 0.93, 0.45)
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.15, 0.3, 0.45, 0.6, 0.8, 1.0])
	ramp.colors = PackedColorArray([Color(c, 0), Color(c, 0.95), Color(c, 0.25), Color(c, 1.0), Color(c, 0.3), Color(c, 0.85), Color(c, 0)])
	fireflies.color_ramp = ramp
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	fireflies.material = add
	add_child(fireflies)
	_day = _loop(DAY_SOUND)
	_night = _loop(NIGHT_SOUND)
	update(0.0, true)


func _loop(stream: AudioStream) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	if stream is AudioStreamWAV:
		var wav: AudioStreamWAV = (stream as AudioStreamWAV).duplicate()
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_end = int(wav.get_length() * wav.mix_rate)
		stream = wav
	p.stream = stream
	p.bus = &"SFX"
	p.volume_db = -80.0
	add_child(p)
	if DisplayServer.get_name() != "headless":
		p.play()
	return p


func _process(delta: float) -> void:
	update(delta)


## Aplica la hora actual (Progress.hour). `now`: sin transición (al armar la región).
func update(_delta: float, now: bool = false) -> void:
	var h: float = Progress.hour
	var seals: int = Clock.seals()
	night = Clock.night(h, seals)
	if ambient:
		ambient.color = Clock.ambient(h, seals)
	for l: Array in lamps:
		var light: PointLight2D = l[0]
		if is_instance_valid(light):
			light.energy = float(l[1]) * (0.08 + 1.4 * night)
			light.visible = night > 0.02
	for w: Node2D in windows:
		if is_instance_valid(w):
			w.modulate.a = night
	if pollen:
		pollen.modulate.a = 1.0 - night
	fireflies.modulate.a = night
	fireflies.emitting = night > 0.05
	var cam: Camera2D = get_viewport().get_camera_2d()
	if cam:
		fireflies.global_position = cam.get_screen_center_position()
	_day.volume_db = AMBIENT_DB + linear_to_db(maxf(0.001, 1.0 - night))
	_night.volume_db = AMBIENT_DB + linear_to_db(maxf(0.001, night))
	var want_night: bool = night > 0.6 if not _night_music else night > 0.4
	if want_night != _night_music or now:
		_night_music = want_night
		var audio: Node = get_node_or_null("/root/Audio")
		if audio and not now:
			audio.call("play_music", "aldea_noche" if want_night else "aldea")
		elif audio and want_night:
			audio.call("play_music", "aldea_noche")


func night_music() -> bool:
	return _night_music


## El brillo de las ventanas de una casa: rectángulos cálidos (aditivos) sobre los vidrios.
class WindowGlow extends Node2D:
	var rects: Array[Rect2] = []

	func _ready() -> void:
		var add := CanvasItemMaterial.new()
		add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = add
		modulate.a = 0.0

	func _draw() -> void:
		for r: Rect2 in rects:
			draw_rect(r, Color(1.0, 0.72, 0.32, 0.85))
			draw_rect(r.grow(3), Color(1.0, 0.6, 0.25, 0.18))
