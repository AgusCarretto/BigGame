class_name Health
extends RefCounted
## Vida con invulnerabilidad por tiempo. El dueño llama a tick(delta) en su _physics_process.

signal damaged(amount: int, from: Vector2)
signal healed(amount: int)
signal changed(hp: int, max_hp: int)
signal died

var hp: int = 1
var max_hp: int = 1
var _invuln_left: float = 0.0
var _dead: bool = false


func setup(value: int) -> void:
	max_hp = maxi(1, value)
	hp = max_hp
	_dead = false
	_invuln_left = 0.0
	changed.emit(hp, max_hp)


func tick(delta: float) -> void:
	_invuln_left = maxf(0.0, _invuln_left - delta)


## false si no hizo nada (invulnerable, muerto o daño ≤ 0).
func apply_damage(amount: int, from: Vector2) -> bool:
	if _dead or amount <= 0 or is_invulnerable():
		return false
	hp = maxi(0, hp - amount)
	damaged.emit(amount, from)
	changed.emit(hp, max_hp)
	if hp == 0:
		_dead = true
		died.emit()
	return true


## Devuelve lo que curó de verdad (0 si estaba llena o muerto).
func heal(amount: int) -> int:
	if _dead or amount <= 0:
		return 0
	var real: int = mini(amount, max_hp - hp)
	if real > 0:
		hp += real
		healed.emit(real)
		changed.emit(hp, max_hp)
	return real


func make_invulnerable(seconds: float) -> void:
	_invuln_left = maxf(_invuln_left, seconds)


func is_invulnerable() -> bool:
	return _invuln_left > 0.0


func is_dead() -> bool:
	return _dead


func is_full() -> bool:
	return hp >= max_hp


## Revivir (pagando en la pantalla de muerte): vuelve a estar viva con `value` de vida.
func revive(value: int) -> void:
	_dead = false
	hp = clampi(value, 1, max_hp)
	changed.emit(hp, max_hp)


## Fija la vida (entre pisos se conserva la de la bajada). No revive ni mata: queda entre 1 y el máximo.
func set_hp(value: int) -> void:
	if _dead:
		return
	hp = clampi(value, 1, max_hp)
	changed.emit(hp, max_hp)
