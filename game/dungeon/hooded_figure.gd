class_name HoodedFigure
extends Node2D
## M5.3, la Encapuchada del piso 4 (letra h; historia.md §11.8): de espaldas al fondo de la sala, la capa apenas se
## mueve. Cuando el jugador se acerca a `radio` px, se da vuelta y levanta la mano (la luz pálida del sello): avisa
## (`triggered`; DungeonFloor baja las rejas y llama a los esqueletos) y se desvanece en jirones oscuros. Vuelve a estar
## mientras la sala no se limpie. Valores en data/puzzles.json → encapuchada.

signal triggered(fig: HoodedFigure)

const TEX: Texture2D = preload("res://assets/propio/encapuchada.png")
const SEAL: Color = Color(1.0, 0.95, 0.78)

var player: Node2D
var cfg: Dictionary = {}
var _sprite: Sprite2D
var _glow: Sprite2D
var _wisps: CPUParticles2D
var _t: float = 0.0
## 0 de espaldas, 1 se da vuelta, 2 mano arriba, 3 se desvanece.
var _step: int = 0
var _step_t: float = 0.0


func _ready() -> void:
	var sh := GroundShadow.new()
	sh.size = Vector2(26, 8)
	sh.alpha = 0.35
	sh.moves = false
	sh.show_behind_parent = true
	add_child(sh)
	_sprite = Sprite2D.new()
	_sprite.texture = TEX
	_sprite.hframes = 4
	_sprite.centered = false
	_sprite.position = Vector2(-16, -46)
	add_child(_sprite)
	_glow = Sprite2D.new()
	_glow.texture = FirePiece._glow()
	_glow.scale = Vector2.ONE * 0.35
	_glow.position = Vector2(10, -37)
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_glow.material = mat
	_glow.modulate = Color(SEAL, 0.0)
	add_child(_glow)
	_wisps = CPUParticles2D.new()
	_wisps.emitting = false
	_wisps.amount = 26
	_wisps.lifetime = 1.3
	_wisps.position = Vector2(0, -22)
	_wisps.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_wisps.emission_rect_extents = Vector2(9, 18)
	_wisps.direction = Vector2.UP
	_wisps.spread = 25.0
	_wisps.gravity = Vector2(0, -20)
	_wisps.initial_velocity_min = 6.0
	_wisps.initial_velocity_max = 16.0
	_wisps.scale_amount_min = 1.0
	_wisps.scale_amount_max = 3.0
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Color(0.16, 0.18, 0.22, 0.9), Color(0.08, 0.08, 0.1, 0.0)])
	_wisps.color_ramp = ramp
	add_child(_wisps)


func gone() -> bool:
	return _step >= 3


func _process(delta: float) -> void:
	_t += delta
	_step_t += delta
	match _step:
		0:
			_sprite.frame = int(_t / 0.7) % 2
			if player and is_instance_valid(player) and player.global_position.distance_to(global_position) < float(cfg.get("radio", 90.0)):
				_step = 1
				_step_t = 0.0
				_sprite.frame = 2
		1:
			if _step_t >= float(cfg.get("vuelta", 0.35)):
				_step = 2
				_step_t = 0.0
				_sprite.frame = 3
				triggered.emit(self)
		2:
			_glow.modulate.a = minf(1.0, _step_t / 0.15) * 0.9
			if _step_t >= float(cfg.get("mano", 0.7)):
				_step = 3
				_step_t = 0.0
				_wisps.emitting = true
		3:
			var k: float = clampf(_step_t / float(cfg.get("desvanece", 1.2)), 0.0, 1.0)
			_sprite.modulate.a = 1.0 - k
			_sprite.position.y = -46.0 - roundf(k * 4.0)
			_glow.modulate.a = 0.9 * (1.0 - k)
			if k >= 1.0:
				_wisps.emitting = false
				if _step_t > float(cfg.get("desvanece", 1.2)) + _wisps.lifetime:
					queue_free()
