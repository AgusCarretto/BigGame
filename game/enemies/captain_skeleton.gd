class_name CaptainSkeleton
extends SkeletonBoss
## Élite del piso 1: el Capitán Esqueleto (docs/diseno/mazmorra-zona1.md, §11, sala 10). Un esqueleto más grande, con
## escudo y aura roja. Números en data/enemies.json ("capitan"). El escudo (docs/decisiones-m4-5.md):
## - Con la guardia arriba, los golpes de frente rebotan en el escudo: no hacen daño, saltan chispas y suena el hierro.
##   Cada bloqueo lo raja un poco más; al bloquear `escudo_aguante` golpes se parte en astillas, el Capitán se tambalea
##   y desde ahí pelea sin escudo (más rápido y embiste más).
## - La guardia se abre (escudo bajo, con una flecha dorada arriba de la cabeza: "pegale ahora"):
##   - después de su tajo, mientras vuelve a ponerse en guardia (`guardia_tajo`);
##   - cuando la embestida choca contra una columna o una pared: queda aturdido 2 s, el escudo en el piso, y recibe el
##     doble de daño.
## - De costado o de atrás siempre le entra entero.
## - A media vida llama a dos esqueletos (señal `summon`).
## Usa el tajo y la embestida del Rey Esqueleto, pero no el golpe al piso.

signal summon(points: Array)
## Un golpe rebotó en el escudo (dónde, para las chispas).
signal blocked(at: Vector2)
## Se partió el escudo.
signal shield_broken(at: Vector2)
## Empujón con el escudo después de varios bloqueos seguidos (R2.3).
signal shield_pushed(at: Vector2)

const SHIELD_TEX: Texture2D = preload("res://assets/propio/escudo_capitan.png")
const OPEN_MARK: Color = Color(1.0, 0.86, 0.35)

var stunned: float = 0.0
var shield_hp: int = 0
var shield_max: int = 0
## Segundos que le quedan con la guardia baja después del tajo.
var guard_open: float = 0.0
## Si el último golpe recibido lo frenó el escudo (Main muestra chispas y "¡Bloquea!" en vez del número).
var last_blocked: bool = false
## R2.3: el escudo cuenta un bloqueo por segundo como mucho (golpear sin parar no lo rompe más rápido), y con
## `escudo_empujon_tras` bloqueos seguidos empuja al jugador con el escudo.
var block_streak: int = 0
## Segundos (de juego) desde el último bloqueo que contó.
var since_block: float = 100.0
var _summoned: bool = false
## Qué letras llama con summon (M5.4a: el Caballero del Juramento llama arqueros y gusanos).
var summon_letters: Array = ["E", "E"]
## Color del aura y de su luz (el Caballero del Juramento es dorado).
var aura_color: Color = Color(1.0, 0.2, 0.15)
var light_color: Color = Color(1.0, 0.3, 0.25)
## Tamaño del escudo (el dibujo se escala así) y cuánto más arriba van las estrellas y la flecha dorada (M5.4b: el Rey
## es más grande).
var shield_scale: float = 1.4
var mark_lift: float = 0.0
var _aura: Node2D
var _shield: Sprite2D
var _cracks: Node2D
var _jolt: float = 0.0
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
	_shield = Sprite2D.new()
	_shield.name = "Shield"
	_shield.texture = SHIELD_TEX
	_shield.offset = Vector2(0, -SHIELD_TEX.get_height() / 2.0)
	add_child(_shield)
	_cracks = Node2D.new()
	_cracks.draw.connect(_draw_cracks)
	_shield.add_child(_cracks)


func _ready() -> void:
	super()
	shield_max = int(cfg.get("escudo_aguante", 8))
	shield_hp = shield_max
	# Hueso tibio, un poco más oscuro que el esqueleto común: bajo su luz roja no se quema en blanco (pulido M4.5).
	_visual.modulate = Color(0.86, 0.74, 0.7)
	var light := PointLight2D.new()
	light.texture = FirePiece._glow()
	light.color = light_color
	light.energy = 0.35
	light.texture_scale = 1.4
	light.position = Vector2(0, -20)
	add_child(light)
	_place_shield()


func has_shield() -> bool:
	return shield_hp > 0


## Si el escudo frena los golpes de frente ahora mismo.
func guard_up() -> bool:
	return has_shield() and stunned <= 0.0 and guard_open <= 0.0 and not is_dead()


## Una bomba cerca (M5.2, mazmorra-zona1.md §7): el escudo no la frena; queda aturdido, con la guardia abierta
## ("bomba_aturde" segundos).
func bombed(_at: Vector2) -> void:
	if is_dead():
		return
	stunned = maxf(stunned, float(cfg.get("bomba_aturde", 3.0)))
	velocity = Vector2.ZERO


## Si ahora se le puede pegar de frente (para la flecha dorada).
func is_open() -> bool:
	return not is_dead() and (stunned > 0.0 or (has_shield() and guard_open > 0.0))


func _speedup() -> float:
	return super() * (1.0 if has_shield() else float(cfg.get("sin_escudo_rapidez", 1.2)))


func _choose(dist: float) -> int:
	if dist <= float(cfg["tajo_alcance"]) * 0.9:
		return Attack.SWEEP
	var chance: float = float(cfg.get("embestida_chance", 0.03) if has_shield() else cfg.get("sin_escudo_embestida", 0.06))
	if dist >= 70.0 and dist <= float(cfg["sight"]) and randf() < chance:
		return Attack.CHARGE
	return -1


func _act(p: Player) -> void:
	super(p)
	# Al tirar el tajo baja el escudo, y tarda en volver a cubrirse.
	if attack == Attack.SWEEP and has_shield():
		guard_open = float(cfg.get("guardia_tajo", 1.0))


func _think(delta: float) -> void:
	_t += delta
	since_block += delta
	_jolt = maxf(0.0, _jolt - delta * 6.0)
	guard_open = maxf(0.0, guard_open - delta)
	_aura.queue_redraw()
	if stunned > 0.0:
		stunned -= delta
		velocity = Vector2.ZERO
		_visual.play("idle")
		_visual.set_tint(0.0)
		if stunned <= 0.0:
			state = State.RECOVER
			_timer = 0.3
		_place_shield()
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
	_place_shield()


func apply_hit(damage: int, from: Vector2, knockback: float) -> void:
	last_blocked = false
	var to_hit: Vector2 = from - global_position
	var front: bool = to_hit.length() > 1.0 and absf(_aim.angle_to(to_hit)) <= deg_to_rad(float(cfg.get("escudo_arco", 110.0))) / 2.0
	if stunned > 0.0:
		damage *= 2
	elif front and guard_up():
		# El escudo frena el golpe: no hay daño. Se raja un poco (una vez por segundo como mucho) y retrocede apenas.
		last_blocked = true
		_jolt = 1.0
		blocked.emit(shield_point())
		if since_block < float(cfg.get("escudo_cuenta_cada", 1.0)):
			return
		if since_block > float(cfg.get("escudo_racha_corta", 2.5)):
			block_streak = 0
		since_block = 0.0
		shield_hp -= _block_cracks()
		block_streak += 1
		_cracks.queue_redraw()
		if shield_hp <= 0:
			_break_shield()
		elif block_streak >= int(cfg.get("escudo_empujon_tras", 3)):
			_shield_push()
		return
	block_streak = 0
	super(damage, from, knockback)
	if not _summoned and not is_dead() and _health.hp <= _health.max_hp * 0.5:
		_summoned = true
		var pts: Array = []
		for side: float in [-1.0, 1.0]:
			pts.append(global_position + _aim.orthogonal() * 56.0 * side)
		summon.emit(pts)


## Cuánto raja el escudo un bloqueo (el Caballero del Juramento: nada; solo las bombas).
func _block_cracks() -> int:
	return 1


## Empuja con el escudo: el jugador sale despedido hacia atrás (poco daño) y el Capitán da un paso adelante.
func _shield_push() -> void:
	block_streak = 0
	_jolt = 2.0
	var p: Player = target()
	if p:
		var dir: Vector2 = (p.global_position - global_position).normalized()
		knock = dir * 40.0
		p.shove(dir * float(cfg.get("escudo_empujon_fuerza", 260.0)), int(cfg.get("escudo_empujon_dano", 4)), global_position)
	shield_pushed.emit(shield_point())


## Dónde está el escudo (para las chispas del bloqueo).
func shield_point() -> Vector2:
	return _shield.global_position + Vector2(0, -12)


## Se parte: astillas y trozos de hierro, el Capitán se tambalea y sigue sin escudo.
func _break_shield() -> void:
	shield_hp = 0
	stunned = float(cfg.get("rotura_aturdido", 1.4))
	state = State.RECOVER
	velocity = Vector2.ZERO
	var at: Vector2 = shield_point()
	for k: int in 2:
		var p := CPUParticles2D.new()
		p.one_shot = true
		p.explosiveness = 0.95
		p.amount = 14 if k == 0 else 6
		p.lifetime = 0.7
		p.direction = Vector2.UP
		p.spread = 80.0
		p.gravity = Vector2(0, 260)
		p.initial_velocity_min = 50.0
		p.initial_velocity_max = 110.0
		p.scale_amount_min = 1.5 if k == 0 else 2.0
		p.scale_amount_max = 3.0
		p.color = Color(0.56, 0.17, 0.13) if k == 0 else Color(0.42, 0.42, 0.47)
		p.position = at - global_position
		p.emitting = true
		add_child(p)
		get_tree().create_timer(1.0).timeout.connect(p.queue_free)
	_shield.visible = false
	shield_broken.emit(at)


## El escudo según hacia dónde mira y si está en guardia, bajo, en el piso (aturdido) o roto.
func _place_shield() -> void:
	if not has_shield() or is_dead():
		_shield.visible = false
		return
	_shield.visible = true
	var s: float = shield_scale
	var k: float = shield_scale / 1.4
	var f: int = CharacterVisual.dir_to_facing(_aim)
	var pos := Vector2.ZERO
	var rot: float = 0.0
	var sx: float = s
	var behind: bool = false
	match f:
		CharacterVisual.DOWN:
			pos = Vector2(9, -14)
		CharacterVisual.UP:
			pos = Vector2(-9, -14)
			behind = true
		CharacterVisual.LEFT:
			pos = Vector2(-12, -13)
			sx = s * 0.6
		_:
			pos = Vector2(12, -13)
			sx = s * 0.6
	pos *= k
	if stunned > 0.0:
		# Se le cayó: tirado en el piso, al costado.
		pos = Vector2(16 if f != CharacterVisual.RIGHT else -16, 2) * k
		rot = 1.35
		sx = s
		behind = true
	elif guard_open > 0.0:
		# Bajo y hacia un costado, abierto.
		pos += Vector2(signf(pos.x) * 4.0, 10.0) * k
		rot = 0.55 * signf(pos.x)
	pos += -_aim * 2.0 * _jolt
	_shield.position = pos
	_shield.rotation = rot
	_shield.scale = Vector2(sx, s)
	_shield.z_index = -1 if behind else 1
	_shield.modulate = Color(0.95, 0.88, 0.86).lerp(Color(1.6, 1.6, 1.8), _jolt * 0.6)


## Rajaduras que crecen con cada bloqueo (en el espacio del dibujo del escudo).
func _draw_cracks() -> void:
	if shield_max <= 0:
		return
	var dmg: float = 1.0 - float(shield_hp) / shield_max
	var c := Color(0.1, 0.04, 0.03, 0.95)
	var lines: Array = [
		[Vector2(-1, -21), Vector2(1, -17), Vector2(0, -14)],
		[Vector2(-7, -10), Vector2(-4, -9), Vector2(-3, -6)],
		[Vector2(6, -16), Vector2(4, -12), Vector2(5, -9), Vector2(3, -6)],
		[Vector2(-5, -4), Vector2(-2, -2), Vector2(0, 1)],
		[Vector2(2, -6), Vector2(5, -3), Vector2(4, 0)],
	]
	var n: int = int(round(dmg * lines.size()))
	for i: int in mini(n, lines.size()):
		var pts: Array = lines[i]
		for j: int in pts.size() - 1:
			_cracks.draw_line((pts[j] as Vector2), (pts[j + 1] as Vector2), c, 1.0)


## Aura roja que late bajo los pies, estrellitas si está aturdido y la flecha dorada cuando se le puede pegar.
func _draw_aura() -> void:
	var a: float = 0.22 + 0.08 * sin(_t * 4.0)
	for i: int in 3:
		_aura.draw_set_transform(Vector2(0, -2), 0.0, Vector2(1.0, 0.45))
		_aura.draw_circle(Vector2.ZERO, 22.0 - i * 6.0, Color(aura_color, a * (0.5 + i * 0.25)))
	_aura.draw_set_transform(Vector2.ZERO)
	if stunned > 0.0:
		for i: int in 3:
			var ang: float = _t * 5.0 + i * TAU / 3.0
			# Arriba de la calavera (el Capitán es 1,4 veces más grande).
			var p := Vector2(cos(ang) * 13.0, -88.0 - mark_lift + sin(ang) * 4.0).floor()
			_aura.draw_rect(Rect2(p - Vector2(1, 0), Vector2(3, 1)), Color(1, 0.95, 0.5))
			_aura.draw_rect(Rect2(p - Vector2(0, 1), Vector2(1, 3)), Color(1, 0.95, 0.5))
	if is_open():
		var bob: float = floorf(2.0 * sin(_t * 8.0))
		var top := Vector2(0, -100 - mark_lift + bob)
		var tri := PackedVector2Array([top + Vector2(-5, 0), top + Vector2(5, 0), top + Vector2(0, 6)])
		_aura.draw_colored_polygon(PackedVector2Array([tri[0] + Vector2(-1, -1), tri[1] + Vector2(1, -1), tri[2] + Vector2(0, 2)]), Color(0.25, 0.12, 0.0, 0.9))
		_aura.draw_colored_polygon(tri, OPEN_MARK)
