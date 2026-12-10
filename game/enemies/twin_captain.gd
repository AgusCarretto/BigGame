class_name TwinCaptain
extends CaptainSkeleton
## M5.3, élite del piso 4: dos Capitanes Esqueleto que se turnan para embestir (letra t; mazmorra-zona1.md §12). Cada
## uno es un Capitán con escudo, con menos vida y sin refuerzos (data/enemies.json → gemelo). El turno: el que lo tiene
## embiste cuando pasaron `turno_espera` s y está lejos; al terminar la embestida (o quedar aturdido) se lo pasa al otro.
## El que no tiene el turno solo tira tajos de cerca, así el jugador siempre sabe de quién cuidarse: el del turno
## lleva una marca roja arriba de la cabeza. Si cae uno, el otro se enoja: embiste más seguido y es más rápido.

## El del turno se marca con un rombo rojo; el otro, con nada.
const TURN_MARK: Color = Color(1.0, 0.3, 0.25)

var partner: TwinCaptain
var has_turn: bool = false
var _turn_wait: float = 0.0
var _charging: bool = false
var _mark: Node2D


func _init() -> void:
	super()
	enemy_id = "gemelo"
	_mark = Node2D.new()
	_mark.name = "TurnMark"
	_mark.z_index = 3
	_mark.draw.connect(_draw_mark)
	add_child(_mark)


func _ready() -> void:
	super()
	# Sin refuerzos: la pelea ya es de a dos.
	_summoned = true
	_turn_wait = float(cfg.get("turno_espera", 2.0))


## Une a los dos: el primero arranca con el turno.
static func pair(a: TwinCaptain, b: TwinCaptain) -> void:
	a.partner = b
	b.partner = a
	a.has_turn = true
	b.has_turn = false


func alone() -> bool:
	return partner == null or not is_instance_valid(partner) or partner.is_dead()


func raging() -> bool:
	return alone() or super()


func _speedup() -> float:
	return super() * (float(cfg.get("sin_pareja_rapidez", 1.25)) if alone() else 1.0)


func _choose(dist: float) -> int:
	# El del turno, cuando ya le toca, no se queda a tirar tajos: retrocede para embestir.
	var ready: bool = has_turn and not alone() and _turn_wait <= float(cfg.get("turno_carrera", 0.6))
	if dist <= float(cfg["tajo_alcance"]) * 0.9 and not ready:
		return Attack.SWEEP
	if alone():
		if dist >= float(cfg.get("embestida_minima", 60.0)) and randf() < float(cfg.get("sin_pareja_embestida", 0.05)):
			return Attack.CHARGE
		return -1
	if has_turn and _turn_wait <= 0.0 and dist >= float(cfg.get("embestida_minima", 60.0)) and dist <= float(cfg["sight"]):
		return Attack.CHARGE
	return -1


## Lo mínimo para embestir: si lleva un rato con el turno sin lograr distancia (arrinconado), embiste más de cerca.
func _charge_min() -> float:
	var m: float = float(cfg.get("embestida_minima", 60.0))
	return m * 0.5 if _turn_wait < -float(cfg.get("turno_apuro", 2.0)) else m


## El del turno, cuando ya le toca, retrocede para tomar carrera; el otro aprieta de cerca.
func _chase_velocity(to: Vector2) -> Vector2:
	if has_turn and not alone() and _turn_wait <= float(cfg.get("turno_carrera", 0.6)) and to.length() < float(cfg.get("embestida_carrera", 110.0)):
		return -to.normalized() * float(cfg["speed"]) * 0.8 * _speedup()
	return super(to)


func _act(p: Player) -> void:
	super(p)
	if attack == Attack.CHARGE:
		_charging = true


func _think(delta: float) -> void:
	_turn_wait -= delta
	_mark.queue_redraw()
	super(delta)
	# Terminó la embestida (o lo frenó una pared): el turno pasa al otro.
	if _charging and (state != State.ACT or stunned > 0.0):
		_charging = false
		_pass_turn()


func _pass_turn() -> void:
	if alone():
		return
	has_turn = false
	partner.has_turn = true
	partner._turn_wait = float(partner.cfg.get("turno_espera", 2.0))


func _on_death() -> void:
	super()
	# Si cae el que tenía el turno, lo toma el otro.
	if has_turn and not alone():
		_pass_turn()


func _draw_mark() -> void:
	if is_dead() or not (has_turn and not alone()):
		return
	var y: float = -62.0 + roundf(sin(Time.get_ticks_msec() / 160.0))
	var pts := PackedVector2Array([Vector2(0, y - 4), Vector2(3, y), Vector2(0, y + 4), Vector2(-3, y)])
	_mark.draw_colored_polygon(pts, TURN_MARK)
	_mark.draw_polyline(pts + PackedVector2Array([pts[0]]), Color(0.15, 0.02, 0.02), 1.0)
