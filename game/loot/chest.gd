class_name Chest
extends Area2D
## Cofre que deja el jefe: cae con un rebote y un brillo. Al tocarlo se abre, sale el premio flotando hacia arriba
## con destellos y avisa `opened`. Una sola vez.

signal opened

const TEXTURE: Texture2D = preload("res://assets/propio/cofre.png")
const PLAYER_LAYER: int = 2

## Ícono de lo que hay adentro (sube al abrirlo).
var prize_icon: Texture2D
var is_open: bool = false
## Si cae con un rebote al aparecer (el del jefe, o el que aparece al limpiar una sala); los cofres puestos en la sala no.
var drop: bool = true
## El cofre de la llave grande brilla más (se ve de lejos).
var shiny: bool = false
## R2.2: el cofre que guarda una llave lo anuncia (la llave flota y titila arriba mientras está cerrado).
var hint_icon: Texture2D
var _sprite: Sprite2D
var _light: PointLight2D
var _hint: Sprite2D
var _t: float = 0.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = PLAYER_LAYER
	monitorable = false
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(30, 20)
	shape.shape = rect
	shape.position = Vector2(0, -6)
	add_child(shape)
	var sh := GroundShadow.new()
	sh.size = Vector2(26, 7)
	sh.alpha = 0.4
	add_child(sh)
	_sprite = Sprite2D.new()
	_sprite.texture = TEXTURE
	_sprite.hframes = 2
	_sprite.position = Vector2(0, -10)
	add_child(_sprite)
	_light = PointLight2D.new()
	var grad := Gradient.new()
	grad.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 64
	tex.height = 64
	_light.texture = tex
	_light.color = Color(1.0, 0.85, 0.4)
	_light.energy = 1.25 if shiny else 0.7
	_light.texture_scale = 2.0 if shiny else 1.0
	_light.position = Vector2(0, -10)
	add_child(_light)
	# Cae desde arriba con un rebote.
	if drop and not is_open:
		_drop()
	if is_open:
		_sprite.frame = 1
		_light.energy = 0.35
	# Se abre con el botón de acción ("Abrir"), no al tocarlo.
	var it := Interactable.new()
	it.name = "Use"
	it.verb = Interactable.Verb.OPEN
	it.reach = 30.0
	it.bubble_offset = Vector2(0, -40)
	it.enabled = not is_open
	it.used.connect(open)
	add_child(it)
	if hint_icon and not is_open:
		_hint = Sprite2D.new()
		_hint.name = "KeyHint"
		_hint.texture = hint_icon
		_hint.position = Vector2(0, -30)
		_hint.z_index = 20
		add_child(_hint)


func _process(delta: float) -> void:
	if _hint == null:
		return
	_t += delta
	_hint.position.y = -30.0 + round(sin(_t * 2.6) * 2.0)
	_hint.modulate = Color(1, 1, 1, 0.75 + 0.25 * sin(_t * 5.0))
	_light.energy = (1.25 if shiny else 0.7) + 0.25 * sin(_t * 3.0)


func _drop() -> void:
	_sprite.position.y = -50.0
	var t := create_tween()
	t.tween_property(_sprite, "position:y", -10.0, 0.35).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.tween_property(_sprite, "position:y", -16.0, 0.12).set_ease(Tween.EASE_OUT)
	t.tween_property(_sprite, "position:y", -10.0, 0.12).set_ease(Tween.EASE_IN)


func open() -> void:
	if is_open:
		return
	is_open = true
	var it: Interactable = get_node_or_null("Use")
	if it:
		it.enabled = false
	_sprite.frame = 1
	_light.energy = 1.3
	if _hint:
		_hint.queue_free()
		_hint = null
	var sparks := CPUParticles2D.new()
	sparks.position = Vector2(0, -14)
	sparks.one_shot = true
	sparks.explosiveness = 0.8
	sparks.amount = 20
	sparks.lifetime = 0.8
	sparks.direction = Vector2.UP
	sparks.spread = 50.0
	sparks.gravity = Vector2(0, 60)
	sparks.initial_velocity_min = 30.0
	sparks.initial_velocity_max = 80.0
	sparks.color = Color(1.0, 0.9, 0.5)
	sparks.emitting = true
	add_child(sparks)
	if prize_icon:
		var prize := Sprite2D.new()
		prize.texture = prize_icon
		prize.position = Vector2(0, -16)
		prize.z_index = 20
		add_child(prize)
		var t := create_tween()
		t.tween_property(prize, "position:y", -48.0, 0.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		t.tween_interval(0.9)
		t.tween_property(prize, "modulate:a", 0.0, 0.4)
	opened.emit()
