class_name HitFx
extends Node2D
## Sensación de golpe: pausa de impacto (hitstop), sacudida y empujón de cámara, chispas y números flotantes.
## El destello lo hace cada personaje (CharacterVisual.flash); acá solo se apaga con "reducir efectos".
## La pausa se mide con reloj real, porque frena el tiempo del juego. Los valores salen de combat.json (feel).

const ENEMY_DAMAGE: Color = Color(1, 1, 1)
## R2.2: lo que recibe el jugador va en rojo fuerte y con "-", para no confundirlo con lo que pega.
const PLAYER_DAMAGE: Color = Color(1.0, 0.22, 0.22)
const HEAL: Color = Color(0.45, 1.0, 0.5)
const STOP_SCALE: float = 0.0

var camera: GameCamera
## Velocidad del juego fuera de las pausas (la muerte la baja para la cámara lenta).
var base_time_scale: float = 1.0

var _feel: Dictionary
var _stop_until_ms: int = 0
var _stopping: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	z_index = 100
	_feel = CombatData.player()["feel"]
	Engine.time_scale = base_time_scale


func _exit_tree() -> void:
	Engine.time_scale = 1.0


## Número, pausa de impacto (la del paso del combo, o la de recibir daño) y sacudida.
func impact(target: Node2D, amount: int, color: Color = ENEMY_DAMAGE, stop: float = -1.0) -> void:
	# R3.7a: lo que recibe el jugador, en corazones ("-1/2" con un corazoncito), como en el HUD.
	if color == PLAYER_DAMAGE:
		number(target, "-" + Hearts.text(amount), color, true)
	else:
		number(target, str(amount), color)
	hitstop(stop if stop >= 0.0 else float(_feel["hurt_hitstop"]))
	if camera:
		camera.shake(float(_feel["shake"]), float(_feel["shake_time"]))


## R3.7b: el color del golpe crítico (data/atributos.json → critico).
static func crit_color() -> Color:
	return Color(str(Attributes.crit()["color"]))


## R3.7b: un golpe crítico de la Suerte: número dorado con "!", pausa un poco más larga, sacudida más fuerte y chispas
## doradas de más (las chispas no salen con "Reducir efectos"; el número y la pausa, sí).
func crit_impact(target: Node2D, amount: int, stop: float, at: Vector2, dir: Vector2) -> void:
	var c: Dictionary = Attributes.crit()
	number(target, str(amount) + "!", crit_color(), false, true)
	hitstop(stop + float(c["pausa_extra"]))
	if camera:
		camera.shake(float(_feel["shake"]) * 1.5, float(_feel["shake_time"]))
	sparks(at, dir, crit_color(), float(c["chispas"]))


func heal_number(target: Node2D, amount: int) -> void:
	number(target, "+" + Hearts.text(amount), HEAL, true)


## Números a la vista como mucho, y ventana (segundos reales) en la que los golpes al mismo blanco se suman en un
## solo número: con muchos enemigos en pantalla los textos no tapan la pelea.
const MAX_NUMBERS: int = 6
const MERGE_WINDOW: float = 0.25

var _numbers: Array[Label] = []


func live_numbers() -> int:
	_numbers.assign(_numbers.filter(func(l: Variant) -> bool: return is_instance_valid(l) and not (l as Label).is_queued_for_deletion()))
	return _numbers.size()


## `big`: en el tamaño grande de la letra (el crítico).
func number(target: Node2D, text: String, color: Color, heart: bool = false, big: bool = false) -> void:
	var now: int = Time.get_ticks_msec()
	live_numbers()
	if text.is_valid_int():
		for l: Label in _numbers:
			var same: bool = int(l.get_meta("target")) == target.get_instance_id() and l.get_meta("color") == color
			if same and now - int(l.get_meta("t")) < int(MERGE_WINDOW * 1000.0):
				l.text = str(int(l.text) + int(text))
				l.set_meta("t", now)
				return
	while _numbers.size() >= MAX_NUMBERS:
		_numbers.pop_front().queue_free()
	var label := Label.new()
	label.set_meta("target", target.get_instance_id())
	label.set_meta("color", color)
	label.set_meta("t", now)
	_numbers.append(label)
	label.text = text
	var ls := LabelSettings.new()
	ls.font = UiText.font()
	ls.font_size = UiText.BIG if big else UiText.SIZE
	ls.font_color = color
	ls.outline_size = 4
	ls.outline_color = Color(0.1, 0.05, 0.1)
	label.label_settings = ls
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.size = Vector2(80, 36) if big else Vector2(40, 18)
	label.position = target.global_position + (Vector2(-40 + randi_range(-4, 4), -74) if big else Vector2(-20 + randi_range(-6, 6), -58))
	if heart:
		# El corazoncito al lado del número (lleno; arte de HeartArt, sin escalar).
		var w: float = UiText.font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiText.SIZE).x
		label.size = Vector2(w + HeartArt.W + 3, 18)
		label.position.x = roundf(target.global_position.x - label.size.x / 2.0) + randi_range(-6, 6)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		var icon := TextureRect.new()
		icon.texture = HeartArt.heart(4)
		icon.position = Vector2(w + 3, 4)
		icon.modulate = Color(1, 1, 1) if color != HEAL else Color(0.75, 1.0, 0.8)
		label.add_child(icon)
	add_child(label)
	var t := label.create_tween()
	t.tween_property(label, "position:y", label.position.y - 16, 0.55).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	t.parallel().tween_property(label, "modulate:a", 0.0, 0.25).set_delay(0.35)
	t.tween_callback(label.queue_free)


## Chispas en el punto de impacto, saliendo en la dirección del golpe.
func sparks(at: Vector2, dir: Vector2, tint: Color = Color(0, 0, 0, 0), amount_mult: float = 1.0) -> void:
	if _reduce_effects():
		return
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = maxi(1, roundi(int(_feel["sparks"]) * amount_mult))
	p.lifetime = 0.22
	p.direction = dir if dir != Vector2.ZERO else Vector2.UP
	p.spread = 55.0
	p.initial_velocity_min = float(_feel["spark_speed"][0])
	p.initial_velocity_max = float(_feel["spark_speed"][1])
	p.damping_min = 300.0
	p.damping_max = 500.0
	p.gravity = Vector2(0, 120)
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.0
	var c := Color(_feel["spark_color"]) if tint.a <= 0.0 else tint
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	ramp.colors = PackedColorArray([Color(1, 1, 1, 1), c, Color(c, 0.0)])
	p.color_ramp = ramp
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	p.material = mat
	p.global_position = at
	p.emitting = true
	add_child(p)
	get_tree().create_timer(0.6, true, false, true).timeout.connect(p.queue_free)


func hitstop(seconds: float) -> void:
	if seconds <= 0.0:
		return
	_stop_until_ms = maxi(_stop_until_ms, Time.get_ticks_msec() + int(seconds * 1000.0))
	_stopping = true
	Engine.time_scale = STOP_SCALE


func set_base_time_scale(value: float) -> void:
	base_time_scale = value
	if not _stopping:
		Engine.time_scale = value


func _process(_delta: float) -> void:
	var reduce: bool = _reduce_effects()
	CharacterVisual.flash_enabled = not reduce
	if camera:
		camera.reduce_effects = reduce
	if _stopping and Time.get_ticks_msec() >= _stop_until_ms:
		_stopping = false
		Engine.time_scale = base_time_scale


func _reduce_effects() -> bool:
	var settings: Node = get_node_or_null("/root/Settings")
	return settings != null and settings.get("reduce_effects") == true
