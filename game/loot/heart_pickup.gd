class_name HeartPickup
extends Node2D
## R3.7a: un pedazo de corazón suelto en el mundo (el del estanque escondido): flota apenas sobre su sombra, titila y
## suelta brillitos rojos. Quien lo arma pone al lado su Interactable (Levantar) y lo saca al levantarlo.

const ICON: Texture2D = preload("res://assets/propio/icono_fragmento_corazon.png")

var _sprite: Sprite2D
var _t: float = 0.0


func _ready() -> void:
	var shadow := Polygon2D.new()
	var pts := PackedVector2Array()
	for i: int in 12:
		pts.append(Vector2.from_angle(TAU * i / 12.0) * Vector2(6, 2))
	shadow.polygon = pts
	shadow.color = Color(0, 0, 0, 0.3)
	add_child(shadow)
	_sprite = Sprite2D.new()
	_sprite.texture = ICON
	_sprite.position = Vector2(0, -12)
	add_child(_sprite)
	var sparks := CPUParticles2D.new()
	sparks.name = "Sparkle"
	sparks.position = Vector2(0, -12)
	sparks.amount = 6
	sparks.lifetime = 1.2
	sparks.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	sparks.emission_sphere_radius = 9.0
	sparks.gravity = Vector2(0, -10)
	sparks.initial_velocity_min = 0.0
	sparks.initial_velocity_max = 4.0
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Color(1.0, 0.75, 0.75, 0.95), Color(1.0, 0.4, 0.45, 0.0)])
	sparks.color_ramp = ramp
	add_child(sparks)


func _process(delta: float) -> void:
	_t += delta
	# Sube y baja de a un píxel entero (nada de posiciones sueltas: el arte queda nítido).
	_sprite.position.y = -12.0 - roundf(sin(_t * 2.4) * 1.5)
	_sprite.modulate = Color(1, 1, 1).lerp(Color(1.4, 1.2, 1.2), 0.5 + 0.5 * sin(_t * 5.0))
