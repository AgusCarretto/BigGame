class_name CaptainSkeleton
extends SkeletonBoss
## Élite del piso 1: el Capitán Esqueleto (docs/diseno/mazmorra-zona1.md, §11, sala 10). Un esqueleto más grande, con
## escudo y aura roja. Números en data/enemies.json ("capitan").
## - Se cubre de frente: los golpes de adelante casi no le hacen daño (hay que esquivar y pegarle de costado o de atrás).
## - Embestida con escudo en línea recta, avisada con un brillo de 0,8 s. Si choca contra una columna o una pared,
##   queda aturdido 2 s y recibe el doble de daño.
## - A media vida llama a dos esqueletos (señal `summon`).
## Usa el tajo y la embestida del Rey Esqueleto, pero no el golpe al piso.

signal summon(points: Array)

var stunned: float = 0.0
var _summoned: bool = false
var _aura: Node2D
var _t: float = 0.0


func _init() -> void:
	super()
	enemy_id = "capitan"
	death_color = Color(1.0, 0.8, 0.75)
	_visual.scale = Vector2(1.4, 1.4)
	(get_node("Feet").shape as CircleShape2D).radius = 9.0
	_aura = Node2D.new()
	_aura.name = "Aura"
	_aura.z_index = -1
	_aura.draw.connect(_draw_aura)
	add_child(_aura)
	move_child(_aura, 0)


func _ready() -> void:
	super()
	_visual.modulate = Color(1.0, 0.88, 0.84)
	var light := PointLight2D.new()
	light.texture = FirePiece._glow()
	light.color = Color(1.0, 0.3, 0.25)
	light.energy = 0.5
	light.texture_scale = 1.6
	light.position = Vector2(0, -20)
	add_child(light)


func _choose(dist: float) -> int:
	if dist <= float(cfg["tajo_alcance"]) * 0.9:
		return Attack.SWEEP
	if dist >= 70.0 and dist <= float(cfg["sight"]) and randf() < float(cfg.get("embestida_chance", 0.03)):
		return Attack.CHARGE
	return -1


func _think(delta: float) -> void:
	_t += delta
	_aura.queue_redraw()
	if stunned > 0.0:
		stunned -= delta
		velocity = Vector2.ZERO
		_visual.play("idle")
		_visual.set_tint(0.0)
		if stunned <= 0.0:
			state = State.RECOVER
			_timer = 0.3
		return
	super(delta)
	# La embestida termina contra una columna o una pared: queda aturdido.
	if state == State.ACT and attack == Attack.CHARGE and get_slide_collision_count() > 0:
		for i: int in get_slide_collision_count():
			var c: KinematicCollision2D = get_slide_collision(i)
			if c.get_collider() is StaticBody2D or c.get_collider() is TileMapLayer:
				stunned = float(cfg.get("aturdido", 2.0))
				velocity = Vector2.ZERO
				knock = -_aim * 60.0
				break


func apply_hit(damage: int, from: Vector2, knockback: float) -> void:
	var to_hit: Vector2 = from - global_position
	if stunned > 0.0:
		damage *= 2
	elif to_hit.length() > 1.0 and absf(_aim.angle_to(to_hit)) <= deg_to_rad(float(cfg.get("escudo_arco", 110.0))) / 2.0:
		# El escudo frena el golpe de frente.
		damage = maxi(1, roundi(damage * float(cfg.get("escudo_dano", 0.15))))
		knockback = 0.0
	super(damage, from, knockback)
	if not _summoned and not is_dead() and _health.hp <= _health.max_hp * 0.5:
		_summoned = true
		var pts: Array = []
		for side: float in [-1.0, 1.0]:
			pts.append(global_position + _aim.orthogonal() * 56.0 * side)
		summon.emit(pts)


## Aura roja que late bajo los pies, y estrellitas si está aturdido.
func _draw_aura() -> void:
	var a: float = 0.22 + 0.08 * sin(_t * 4.0)
	for i: int in 3:
		_aura.draw_set_transform(Vector2(0, -2), 0.0, Vector2(1.0, 0.45))
		_aura.draw_circle(Vector2.ZERO, 22.0 - i * 6.0, Color(1.0, 0.2, 0.15, a * (0.5 + i * 0.25)))
	_aura.draw_set_transform(Vector2.ZERO)
	if stunned > 0.0:
		for i: int in 3:
			var ang: float = _t * 5.0 + i * TAU / 3.0
			var p := Vector2(cos(ang) * 12.0, -62.0 + sin(ang) * 4.0).floor()
			_aura.draw_rect(Rect2(p - Vector2(1, 0), Vector2(3, 1)), Color(1, 0.95, 0.5))
			_aura.draw_rect(Rect2(p - Vector2(0, 1), Vector2(1, 3)), Color(1, 0.95, 0.5))
