class_name OathKnight
extends CaptainSkeleton
## M5.4a, élite del piso 5 (letra j): el Caballero del Juramento, guardia de la puerta del Rey. Es el examen del piso:
## - un Capitán dorado, más grande y con más vida, con el escudo del emblema de los Diez;
## - la espada no le raja el escudo (rebota siempre de frente); **solo las bombas**: cada una lo aturde y lo raja
##   `bomba_raja` (con `escudo_aguante` 2 bombas lo parten). De costado, de atrás o con la guardia abierta le entra;
## - a media vida llama dos arqueros (`refuerzos`) y al cuarto de vida, dos gusanos de roca (`refuerzos_2`).
## Números en data/enemies.json → caballero.

const KNIGHT_SHIELD: Texture2D = preload("res://assets/propio/escudo_juramento.png")

var _second_call: bool = false


func _init() -> void:
	super()
	enemy_id = "caballero"
	death_color = Color(1.0, 0.9, 0.6)
	_visual.scale = Vector2(1.5, 1.5)
	aura_color = Color(1.0, 0.72, 0.2)
	light_color = Color(1.0, 0.78, 0.35)
	_shield.texture = KNIGHT_SHIELD


func _ready() -> void:
	super()
	summon_letters = cfg.get("refuerzos", ["a", "a"])
	# Hueso dorado pálido: se distingue del Capitán (rojizo) y no se quema bajo su luz.
	_visual.modulate = Color(0.92, 0.84, 0.62)


func _block_cracks() -> int:
	return 0


## La bomba lo aturde (como al Capitán) y le raja el escudo; con las rajaduras justas, se parte.
func bombed(at: Vector2) -> void:
	if is_dead():
		return
	super(at)
	if not has_shield():
		return
	shield_hp -= int(cfg.get("bomba_raja", 1))
	_cracks.queue_redraw()
	if shield_hp <= 0:
		_break_shield()
		stunned = maxf(stunned, float(cfg.get("bomba_aturde", 3.0)))


func apply_hit(damage: int, from: Vector2, knockback: float) -> void:
	super(damage, from, knockback)
	if not _second_call and not is_dead() and _health.hp <= _health.max_hp * float(cfg.get("refuerzos_2_vida", 0.25)):
		_second_call = true
		summon_letters = cfg.get("refuerzos_2", ["g", "g"])
		var pts: Array = []
		for side: float in [-1.0, 1.0]:
			pts.append(global_position + _aim.orthogonal() * 64.0 * side + _aim * 30.0)
		summon.emit(pts)
