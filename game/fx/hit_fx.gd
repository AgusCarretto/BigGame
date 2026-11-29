class_name HitFx
extends Node2D
## Sensación de golpe: pausa mínima (hitstop), sacudida de cámara y números flotantes.
## El destello lo hace cada personaje (CharacterVisual.flash); acá solo se apaga con "reducir efectos".
## La pausa y la sacudida se miden con reloj real, porque frenan el tiempo del juego.

const NUMBER_FONT: Font = preload("res://assets/fonts/VT323Digits.ttf")
const ENEMY_DAMAGE: Color = Color(1, 1, 1)
const PLAYER_DAMAGE: Color = Color(1.0, 0.35, 0.3)
const HEAL: Color = Color(0.45, 1.0, 0.5)
const STOP_SCALE: float = 0.0

var camera: Camera2D
## Velocidad del juego fuera de las pausas (la muerte la baja para la cámara lenta).
var base_time_scale: float = 1.0

var _feel: Dictionary
var _stop_until_ms: int = 0
var _stopping: bool = false
var _shake_amount: float = 0.0
var _shake_until_ms: int = 0
var _shake_len_ms: int = 1


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	z_index = 100
	_feel = CombatData.player()["feel"]
	Engine.time_scale = base_time_scale


func _exit_tree() -> void:
	Engine.time_scale = 1.0


func impact(target: Node2D, amount: int, color: Color = ENEMY_DAMAGE) -> void:
	number(target, str(amount), color)
	hitstop(float(_feel["hitstop"]))
	shake(float(_feel["shake"]), float(_feel["shake_time"]))


func heal_number(target: Node2D, amount: int) -> void:
	number(target, str(amount), HEAL)


func number(target: Node2D, text: String, color: Color) -> void:
	var label := Label.new()
	label.text = text
	var ls := LabelSettings.new()
	ls.font = NUMBER_FONT
	ls.font_size = 16
	ls.font_color = color
	ls.outline_size = 3
	ls.outline_color = Color(0.1, 0.05, 0.1)
	label.label_settings = ls
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.size = Vector2(40, 18)
	label.position = target.global_position + Vector2(-20 + randf_range(-6, 6), -58)
	add_child(label)
	var t := label.create_tween()
	t.tween_property(label, "position:y", label.position.y - 16, 0.55).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	t.parallel().tween_property(label, "modulate:a", 0.0, 0.25).set_delay(0.35)
	t.tween_callback(label.queue_free)


func hitstop(seconds: float) -> void:
	if seconds <= 0.0:
		return
	_stop_until_ms = maxi(_stop_until_ms, Time.get_ticks_msec() + int(seconds * 1000.0))
	_stopping = true
	Engine.time_scale = STOP_SCALE


func shake(amount: float, seconds: float) -> void:
	if _reduce_effects() or camera == null:
		return
	_shake_amount = maxf(_shake_amount if Time.get_ticks_msec() < _shake_until_ms else 0.0, amount)
	_shake_len_ms = maxi(1, int(seconds * 1000.0))
	_shake_until_ms = Time.get_ticks_msec() + _shake_len_ms


func set_base_time_scale(value: float) -> void:
	base_time_scale = value
	if not _stopping:
		Engine.time_scale = value


func _process(_delta: float) -> void:
	var now: int = Time.get_ticks_msec()
	CharacterVisual.flash_enabled = not _reduce_effects()
	if _stopping and now >= _stop_until_ms:
		_stopping = false
		Engine.time_scale = base_time_scale
	if camera:
		if now < _shake_until_ms:
			var k: float = float(_shake_until_ms - now) / _shake_len_ms
			camera.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _shake_amount * k
		else:
			camera.offset = Vector2.ZERO


func _reduce_effects() -> bool:
	var settings: Node = get_node_or_null("/root/Settings")
	return settings != null and settings.get("reduce_effects") == true
