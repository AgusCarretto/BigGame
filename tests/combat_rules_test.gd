extends "res://tests/test_base.gd"
## Vida, elección del blanco y recargas: reglas puras, sin escena.


class FakeEnemy extends Node2D:
	var health := Health.new()
	func get_health() -> Health:
		return health


func _initialize() -> void:
	_section("Health")
	var h := Health.new()
	h.setup(50)
	var died: Array[int] = [0]
	h.died.connect(func() -> void: died[0] += 1)
	_check(h.apply_damage(20, Vector2.ZERO), "recibe daño")
	_check_eq(h.hp, 30, "30 de vida")
	h.make_invulnerable(0.5)
	_check(not h.apply_damage(10, Vector2.ZERO), "invulnerable: no recibe")
	h.tick(0.6)
	_check(h.apply_damage(100, Vector2.ZERO), "pasa la invulnerabilidad")
	_check_eq(h.hp, 0, "no baja de 0")
	_check(not h.apply_damage(5, Vector2.ZERO), "muerto: no recibe más")
	_check_eq(died[0], 1, "died una sola vez")
	var h2 := Health.new()
	h2.setup(40)
	var died2: Array[int] = [0]
	h2.died.connect(func() -> void: died2[0] += 1)
	h2.apply_damage(40, Vector2.ZERO)
	h2.apply_damage(40, Vector2.ZERO)
	_check_eq(died2[0], 1, "dos golpes mortales el mismo cuadro: died una vez")
	var h3 := Health.new()
	h3.setup(100)
	_check_eq(h3.heal(30), 0, "con vida llena no cura")
	h3.apply_damage(50, Vector2.ZERO)
	_check_eq(h3.heal(80), 50, "cura hasta el máximo")
	_check_eq(h3.hp, 100, "vida llena")

	_section("Targeting")
	var a := FakeEnemy.new(); a.position = Vector2(50, 0); a.health.setup(10)
	var b := FakeEnemy.new(); b.position = Vector2(20, 0); b.health.setup(10)
	var c := FakeEnemy.new(); c.position = Vector2(300, 0); c.health.setup(10)
	var cands: Array[Node2D] = [a, b, c]
	_check(Targeting.nearest(Vector2.ZERO, cands, 90.0) == b, "elige el más cercano")
	b.health.apply_damage(10, Vector2.ZERO)
	_check(Targeting.nearest(Vector2.ZERO, cands, 90.0) == a, "ignora a los muertos")
	_check(Targeting.nearest(Vector2(200, 200), cands, 90.0) == null, "nadie en el radio: null")
	var empty: Array[Node2D] = []
	_check(Targeting.nearest(Vector2.ZERO, empty, 90.0) == null, "sin candidatos: null")
	for n: Node in [a, b, c]:
		n.free()

	_section("Cooldown")
	var cd := Cooldown.new()
	_check(cd.ready(), "arranca lista")
	cd.start(1.0)
	_check(not cd.ready(), "recién empezada no está lista")
	cd.tick(0.25)
	_check_near(cd.progress(), 0.25, "progreso 25%")
	cd.tick(0.8)
	_check(cd.ready(), "lista al terminar")
	_check_near(cd.progress(), 1.0, "progreso 100%")
	_finish()
