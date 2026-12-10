extends "res://tests/test_base.gd"
## @lento
## M5.2, las bombas (mazmorra-zona1.md §7): la bolsa sale del cofre grande; el botón aparece solo en la mazmorra y con
## la bolsa; la bomba titila y explota a su tiempo; rompe paredes agrietadas (las de los pisos 1 y 2 abren sus nichos),
## lastima poquito al jugador, explota en cadena, le baja el escudo al Capitán y saca al gusano de abajo de la tierra.
## Recarga en lo de Rosa y en los cofres chicos; se guarda y no se pierde al morir.

var main: Main
var df: DungeonFloor


func _initialize() -> void:
	main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _frames(3)
	Progress.new_game()
	Progress.hero = {"cuerpo": "chico", "nombre": "Agus"}
	main.go_to("aldea")
	await _real(0.5)

	_section("sin la bolsa no hay bombas")
	_check(not Progress.has_bombs(), "una partida nueva no tiene la bolsa")
	_check(not main.player.bombs_enabled, "en la aldea no se pueden poner")
	_check(not main.controls.button_rects().has(&"bomb"), "y el botón no está")
	main.call("_new_incursion", 2)
	await _real(0.6)
	df = main.room as DungeonFloor
	_check(not main.player.bombs_enabled and not main.player.try_bomb(), "en la mazmorra, sin la bolsa, tampoco")

	_section("el cofre grande: la bolsa")
	main.call("_on_special", "bombas")
	await _frames(3)
	_check(Progress.has_bombs() and Progress.bombs == int(Progress.econ()["bombas"]["bolsa"]), "la bolsa llega llena (%d)" % Progress.bombs)
	_check(main.player.bombs_enabled and main.player.bombs == Progress.bombs, "el jugador ya puede usarlas")
	_check(main.controls.button_rects().has(&"bomb"), "aparece el botón de bomba")
	_check(main.controls.hints.has(&"bomb"), "marcado con el anillo dorado")
	_check(main.dialog.is_open(), "y un cartel explica cómo se usan")
	main.dialog.close()
	var rects: Dictionary = main.controls.button_rects()
	for a: StringName in rects:
		if a != &"bomb":
			_check(not (rects[&"bomb"] as Rect2).grow(-2).intersects(rects[a]), "el botón de bomba no pisa al de %s" % a)

	_section("poner una bomba")
	await _goto("entrada")
	var p: Player = main.player
	p.get_health().set_hp(p.get_health().max_hp)
	var before: int = Progress.bombs
	_check(p.try_bomb(), "se pone una")
	await _frames(2)
	_check_eq(Progress.bombs, before - 1, "se gasta una de la bolsa")
	var bombs: Array = get_nodes_in_group(&"bombs")
	_check_eq(bombs.size(), 1, "queda en el piso")
	var b: Bomb = bombs[0]
	_check(b.global_position.distance_to(p.global_position) <= 16.0, "delante de los pies")
	_check(not p.try_bomb(), "en recarga no se pone otra enseguida")
	await _real(0.6)
	_check(p.try_bomb(), "pasada la recarga, otra")
	await _real(0.6)
	_check(not p.try_bomb(), "con dos encendidas, no una tercera")
	var hp: int = p.get_health().hp
	await _real(1.2)
	_check_eq(get_nodes_in_group(&"bombs").size(), 0, "a su tiempo explotan")
	_check(p.get_health().hp < hp and hp - p.get_health().hp <= 2 * int(df.values["bomba"]["dano_jugador"]), "al jugador lo lastiman poquito")

	_section("en cadena")
	var b1 := Bomb.new()
	b1.fuse = 0.2
	var b2 := Bomb.new()
	b2.fuse = 10.0
	df.add_child(b1)
	df.add_child(b2)
	b1.global_position = df.room_rect("entrada").get_center() + Vector2(-60, 0)
	b2.global_position = b1.global_position + Vector2(20, 0)
	b1.boom.connect(func(at: Vector2) -> void: df.explode(at, "bomba"))
	b2.boom.connect(func(at: Vector2) -> void: df.explode(at, "bomba"))
	await _real(0.6)
	_check(not is_instance_valid(b2) or b2.is_queued_for_deletion(), "otra bomba cerca explota enseguida")

	_section("rompe la pared agrietada del piso 2 (para volver con bombas)")
	var crack: Dictionary = {}
	for d: Dictionary in df.plan.doors:
		if d["tipo"] == "agrietada" and (d["a"] == "polvo" or d["b"] == "polvo"):
			crack = d
	_check(not crack.is_empty(), "la sala del polvo tiene su pared agrietada")
	var door: Door = df.doors[crack["id"]]
	_check(not door.is_open, "cerrada")
	var gap: Rect2 = FloorPlan.gap_px(crack)
	df.explode(gap.get_center() + Vector2(-30, 0), "bomba")
	await _frames(2)
	_check(door.is_open and DungeonState.is_open(df.floor_id, crack["id"]), "una bomba al lado la abre para siempre")

	_section("el Capitán no frena la bomba con el escudo")
	var at: Vector2 = df.room_rect("entrada").get_center()
	var cap: CaptainSkeleton = main.call("_spawn", "W", at + Vector2(40, 0))
	await _frames(2)
	var chp: int = cap.get_health().hp
	df.explode(cap.global_position + Vector2(0, -6), "bomba")
	await _frames(1)
	_check(cap.stunned > 0.0, "queda aturdido (con la guardia abierta)")
	_check(cap.get_health().hp < chp, "y la bomba le hace daño")
	cap.apply_hit(9999, cap.global_position + Vector2(0, 30), 0.0)

	_section("saca al gusano de abajo de la tierra")
	var w: RockWorm = main.call("_spawn", "g", at + Vector2(-50, 30))
	await _frames(2)
	_check(w.burrowed, "el gusano empieza bajo tierra")
	var whp: int = w.get_health().hp
	w.apply_hit(30, w.global_position + Vector2(0, 20), 0.0)
	_check_eq(w.get_health().hp, whp, "bajo tierra la espada no lo toca")
	df.explode(w.global_position, "bomba")
	await _frames(1)
	_check(not w.burrowed and w.is_stunned(), "la bomba lo saca aturdido")
	_check(w.get_health().hp < whp, "y lo lastima")
	w.apply_hit(9999, w.global_position + Vector2(0, 20), 0.0)

	_section("recargar")
	Progress.bombs = 2
	Progress.banked = 0
	_check(not Progress.can_buy_bombs(), "sin oro no se compran")
	Progress.banked = 200
	_check(Progress.buy_bombs(), "Rosa vende un paquete")
	_check_eq(Progress.bombs, 2 + int(Progress.econ()["bombas"]["paquete"]), "de %d" % int(Progress.econ()["bombas"]["paquete"]))
	Progress.bombs = Progress.bomb_bag - 1
	Progress.buy_bombs()
	_check_eq(Progress.bombs, Progress.bomb_bag, "nunca más de lo que entra en la bolsa")
	_check(not Progress.can_buy_bombs(), "con la bolsa llena no se compran")
	var loot: Dictionary = Incursion.chest_loot(df.floor_id, "x:1", 10, 2)
	_check(loot.has("bombas"), "los cofres chicos pueden traer bombas")
	Progress.grow_bomb_bag()
	_check_eq(Progress.bomb_bag, int(Progress.econ()["bombas"]["bolsa"]) + int(Progress.econ()["bombas"]["bolsa_grande"]), "la Bolsa grande suma lugar")

	_section("se guarda y no se pierde al morir")
	Progress.bombs = 7
	var d: Dictionary = Progress.to_dict()
	Progress.bombs = 0
	Progress.bomb_bag = 0
	Progress.from_dict(d)
	_check(Progress.bombs == 7 and Progress.has_bombs(), "guardadas con la partida")
	Progress.die()
	_check_eq(Progress.bombs, 7, "morir no se las lleva")

	_section("de vuelta en la aldea")
	main.go_to("aldea")
	await _real(0.5)
	_check(not main.player.bombs_enabled, "en la aldea el botón no está")
	_finish()


func _goto(id: String) -> void:
	main.player.global_position = df.room_rect(id).get_center() + Vector2(40, 30)
	main.player.reset_physics_interpolation()
	for i in 4:
		await physics_frame
	await _frames(2)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _real(seconds: float) -> void:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
