class_name BigWorm
extends RockWorm
## Élite del piso 3 (mazmorra-zona1.md §12): el Gusano de Roca grande, con cristales en el lomo y aura. Letra w.
## - Se esconde bajo tierra y va debajo del jugador; las grietas avisan dónde sale (grandes, con borde rojo).
## - Al salir pega fuerte en un círculo grande (onda, polvo y piedras que caen).
## - Afuera escupe piedras (tres, en abanico, cada una con su círculo de aviso) y muerde si lo tenés cerca.
## - A media vida se enoja: avisa menos tiempo, sale dos veces seguidas y llama a dos gusanos chicos (una vez).
## - Una bomba cerca mientras está abajo lo saca aturdido: es el momento de pegarle (daño aumentado).
## Números en data/enemies.json ("gusano_grande").

## Escupe una piedra de `from` a `to` (Main arma la RockShot).
signal spat(from: Vector2, to: Vector2)
## Llama a los gusanos chicos (lugares).
signal summon(points: Array)

const AURA: Color = Color(0.55, 0.85, 1.0)

var _spit_done: bool = false
var _summoned: bool = false
var _double: bool = false
var _aura: Node2D


func _init() -> void:
	super()
	enemy_id = "gusano_grande"
	sheet = "gusano_grande"
	size_k = 2.0
	crack_rays = 9
	death_color = Color(0.55, 0.75, 0.9)
	_aura = Node2D.new()
	_aura.name = "Aura"
	_aura.z_index = -1
	_aura.draw.connect(_draw_aura)
	add_child(_aura)


func _ready() -> void:
	super()
	fade_delay = 0.3
	var light := PointLight2D.new()
	light.texture = FirePiece._glow()
	light.color = AURA
	light.energy = 0.3
	light.texture_scale = 1.5
	light.position = Vector2(0, -40)
	add_child(light)


func raging() -> bool:
	return _health.hp <= _health.max_hp * float(cfg["enojo_bajo"])


func _think(delta: float) -> void:
	_aura.queue_redraw()
	super(delta)


## Bajo tierra va justo debajo del jugador: avisa cuando llega (o si tarda demasiado, donde esté el jugador).
func _under(p: Player, to: Vector2) -> void:
	if p == null:
		velocity = Vector2.ZERO
		return
	velocity = to.normalized() * float(cfg["bajo_velocidad"]) if to.length() > 4.0 else Vector2.ZERO
	if _timer <= 0.0 and (to.length() <= float(cfg["sale_cerca"]) or _timer <= -float(cfg["bajo_max"])):
		_begin_warn(p.global_position, float(cfg["aviso_enojado" if raging() else "aviso"]))


func _on_up() -> void:
	super()
	_spit_done = false
	if raging() and not _summoned:
		_summoned = true
		var pts: Array = []
		for side: float in [-1.0, 1.0]:
			pts.append(global_position + Vector2(side * 70.0, 10.0))
		summon.emit(pts)


func _up(p: Player, to: Vector2) -> void:
	# A la mitad del rato afuera, escupe las piedras (una vez por salida).
	if not _spit_done and p and _timer <= float(cfg["arriba"]) - 0.5:
		_spit_done = true
		_spit(p)
	if p and to.length() <= float(cfg["morder_alcance"]) and _bite_cd <= 0.0:
		super(p, to)
		return
	if _timer <= 0.0:
		state = State.DIVE
		_timer = DIVE_TIME
		# Enojado, la próxima vez sale enseguida (dos seguidas) y después descansa abajo.
		_double = raging() and not _double


func _go_under(wait: float) -> void:
	super(0.35 if _double else wait)


func _spit(p: Player) -> void:
	# Una al jugador y las otras a los costados (abanico en píxeles: aunque esté cerca, no caen todas juntas).
	var n: int = int(cfg["piedras"])
	var dir: Vector2 = (p.global_position - global_position).normalized()
	if dir == Vector2.ZERO:
		dir = Vector2.DOWN
	for i: int in n:
		var side: float = float(i) - (n - 1) / 2.0
		var to: Vector2 = p.global_position + dir.orthogonal() * side * float(cfg.get("piedra_abanico", 40.0)) + dir * absf(side) * 12.0
		spat.emit(global_position + Vector2(0, -60), to)


func _draw_aura() -> void:
	if _dead or burrowed:
		return
	var a: float = 0.18 + 0.07 * sin(_t * (6.0 if raging() else 3.0))
	var c: Color = AURA.lerp(WARN_COLOR, 0.55) if raging() else AURA
	for i: int in 3:
		_aura.draw_set_transform(Vector2(0, -2), 0.0, Vector2(1.0, 0.45))
		_aura.draw_circle(Vector2.ZERO, 30.0 - i * 7.0, Color(c, a * (0.5 + i * 0.25)))
	_aura.draw_set_transform(Vector2.ZERO)


func debug_shapes() -> Array:
	var shapes: Array = super()
	if state == State.WARN:
		shapes.append([spot, float(cfg["sale_radio"]), Color(1.0, 0.3, 0.3)])
	return shapes
