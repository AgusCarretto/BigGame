extends "res://tests/test_base.gd"
## @lento
## M5.4b: el Rey Esqueleto en la Sala del Rey del piso 5 (docs/decisiones-m5.md, sección M5.4b). La sala (trono,
## tumbas, sello, portal escondido), la puerta grande que se cierra, la presentación, cada fase (escudo; tumbas y
## huesos; sin escudo, combo y salto con piedras), los cambios de fase (nunca se saltean, no reciben daño y siempre
## terminan), lo que no lo deja trabado, las reglas del M4 (pergamino bloqueado; cerrar el juego en medio: la sala
## vuelve entera), el remate y el sello roto para siempre.

var main: Main
var df: DungeonFloor
var king: SkeletonKing
var cfg: Dictionary


func _frames(n: int) -> void:
	for i: int in n:
		await process_frame


func _real(s: float) -> void:
	await create_timer(s, true, false, true).timeout


func _kings() -> Array:
	return df.enemies_in("jefe").filter(func(e: Variant) -> bool: return e is SkeletonKing)


func _minions() -> int:
	return main.get_tree().get_nodes_in_group("rey_esbirros").filter(func(e: Variant) -> bool: return is_instance_valid(e) and not (e as Enemy).is_dead()).size()


func _count(group: String, cls: Variant) -> int:
	return main.get_tree().get_nodes_in_group(group).filter(func(e: Variant) -> bool: return is_instance_of(e, cls)).size()


## Un golpe por la espalda (el escudo no lo frena).
func _behind(dmg: int) -> void:
	var aim: Vector2 = king.get("_aim")
	king.apply_hit(dmg, king.global_position - aim * 20.0, 0)


## El jugador adentro de la Sala del Rey, abajo al centro.
func _enter_hall() -> void:
	var r: Rect2 = df.room_rect("jefe")
	main.player.global_position = Vector2(r.get_center().x, r.end.y - 110.0)
	main.player.reset_physics_interpolation()
	await _real(0.4)


func _big_door() -> Door:
	for d: Dictionary in df.plan.doors:
		if d["tipo"] == "grande":
			return df.doors[d["id"]]
	return null


func _start_floor() -> void:
	main.call("_new_incursion", 5)
	await _real(0.7)
	df = main.room as DungeonFloor
	var p: Player = main.player
	p.get_health().set("max_hp", 99999)
	p.get_health().set_hp(99999)


func _initialize() -> void:
	main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _frames(3)
	Progress.new_game()
	Progress.hero = {"cuerpo": "chico", "nombre": "Kay"}
	main.go_to("aldea")
	await _real(0.5)
	main.dialog.close()
	cfg = CombatData.enemy("rey")
	await _start_floor()

	_section("la Sala del Rey")
	var hall: KingHall = df.king_hall
	_check(hall != null, "tiene trono, tumbas y sello (KingHall)")
	_check_eq(hall.tombs.size(), 4, "cuatro tumbas a los costados")
	_check(not hall.broken and hall.light_on(), "el sello entero y la luz del fondo prendida")
	var portal: RoomExit = main.get("_king_portal")
	_check(portal != null and not portal.is_open, "el portal todavía no está")
	_check_eq(_kings().size(), 1, "el Rey está en su sala")
	king = _kings()[0]
	_check(king.global_position.distance_to(hall.king_spot()) < 2.0, "delante del trono")
	_check_eq(king.get_health().hp, int(cfg["max_hp"]), "con su vida (data/enemies.json → rey)")
	_check(not king.awake, "quieto hasta que entrás")

	_section("entrar: la puerta grande se cierra y el Rey habla")
	DungeonState.give_big_key(df.floor_id)
	var gdoor: Door = _big_door()
	df.call("_on_door_use", gdoor)
	await _frames(2)
	await _enter_hall()
	_check_eq(df.current, "jefe", "en la Sala del Rey")
	await _real(0.3)
	_check(not gdoor.is_open, "la puerta grande se cierra detrás")
	_check(king.awake, "el Rey se despierta")
	_check(main.boss_bar != null and (main.boss_bar.get("_name") as Label).text == tr("KING_NAME"), "la barra dice su nombre")
	var hp0: int = king.get_health().hp
	_behind(100)
	_check_eq(king.get_health().hp, hp0, "durante la presentación no recibe daño")
	Progress.scrolls = 1
	_check_eq(main.scroll_block_reason(), tr("SCROLL_BOSS"), "el pergamino no se puede leer en la pelea")
	await _real(float(cfg["presentacion"]) + 0.2)
	_check(king.vulnerable(), "después, sí")

	_section("fase 1: espada y escudo")
	var p: Player = main.player
	king.set("_aim", (p.global_position - king.global_position).normalized())
	hp0 = king.get_health().hp
	for i: int in 3:
		king.set("since_block", 5.0)
		king.set("guard_open", 0.0)
		king.set("stunned", 0.0)
		king.apply_hit(60, king.global_position + king.get("_aim") * 20.0, 0)
	_check_eq(king.get_health().hp, hp0, "de frente rebota en el escudo")
	_check_eq(king.shield_hp, king.shield_max, "y la espada no lo raja")
	king.bombed(king.global_position)
	_check(king.stunned >= float(cfg["bomba_aturde"]) - 0.01 and king.is_open(), "una bomba le tira el escudo (aturdido, guardia abierta)")
	king.apply_hit(50, king.global_position + king.get("_aim") * 20.0, 0)
	_check(king.get_health().hp < hp0, "y ahí le entra de frente")
	king.set("stunned", 0.0)

	_section("cambio a la fase 2: nunca se saltea")
	_behind(99999)
	var gate2: int = ceili(king.get_health().max_hp * float(cfg["fase2_vida"]))
	_check_eq(king.get_health().hp, gate2, "un golpe enorme se corta en el umbral (%d)" % gate2)
	_check(king.in_transition() and king.phase == 1, "y empieza la transición")
	_behind(500)
	_check_eq(king.get_health().hp, gate2, "en la transición no recibe daño")
	king.bombed(king.global_position)
	_check_eq(king.stunned, 0.0, "ni lo aturde una bomba")
	await _real(float(cfg["transicion"]) + 0.6)
	_check_eq(king.phase, 2, "fase 2")
	_check(not king.in_transition(), "la transición termina sola")
	_check(hall.tombs_open, "las tumbas se abrieron")
	await _real(1.3)
	_check_eq(_minions(), int(cfg["tumbas_max"]), "salen dos esqueletos de las tumbas")
	king.call("_raise_dead")
	king.call("_raise_dead")
	await _real(1.0)
	_check_eq(_minions(), int(cfg["tumbas_max"]), "nunca más de %d a la vez" % int(cfg["tumbas_max"]))
	for e: Node in main.get_tree().get_nodes_in_group("rey_esbirros"):
		_check(not e.has_meta(&"incursion_key"), "los de las tumbas no cuentan para la incursión")
		break

	_section("fase 2: el abanico de huesos")
	for e: Node in main.get_tree().get_nodes_in_group("rey_esbirros"):
		(e as Enemy).apply_hit(9999, (e as Node2D).global_position + Vector2(0, -1), 0)
	await _real(0.2)
	p.global_position = king.global_position + Vector2(0, 160)
	p.reset_physics_interpolation()
	king.call("_start_special", SkeletonKing.Special.BONES)
	_check_eq(king.special(), SkeletonKing.Special.BONES, "avisa con líneas rojas")
	await _real(float(cfg["huesos_aviso"]) + 0.15)
	_check_eq(_count("flechas", BoneShot), int(cfg["huesos_cantidad"]), "y tira %d huesos" % int(cfg["huesos_cantidad"]))
	var bone: BoneShot = main.get_tree().get_nodes_in_group("flechas").filter(func(e: Variant) -> bool: return e is BoneShot)[0]
	_check(bone.is_in_group("golpeables"), "la espada los parte (como las flechas)")
	await _real(1.5)

	_section("cambio a la fase 3: el escudo se parte")
	king.set("_sp", SkeletonKing.Special.NONE)
	king.bombed(king.global_position)
	_check(king.stunned > 0.0, "aturdido por una bomba")
	_behind(99999)
	var gate3: int = ceili(king.get_health().max_hp * float(cfg["fase3_vida"]))
	_check_eq(king.get_health().hp, gate3, "con el doble de daño del aturdido también se corta en el umbral")
	_check(king.in_transition(), "transición")
	await _real(float(cfg["transicion"]) + 0.6)
	_check_eq(king.phase, 3, "fase 3")
	_check(not king.has_shield(), "sin escudo")
	_check_eq(king.stunned, 0.0, "y no queda aturdido por la rotura")
	_check(king.call("_speedup") > 1.0, "más rápido")

	_section("fase 3: combo de tres cortes")
	p.global_position = king.global_position + Vector2(0, 34)
	p.reset_physics_interpolation()
	var php: int = p.get_health().hp
	king.call("_start_special", SkeletonKing.Special.COMBO)
	var combo_t: float = 0.0
	for a: Variant in cfg["combo_avisos"]:
		combo_t += float(a) / float(king.call("_speedup")) + 0.4
	await _real(combo_t)
	_check(p.get_health().hp < php, "el combo pega si te quedás")
	_check_eq(int(king.get("_combo_i")), (cfg["combo_avisos"] as Array).size(), "tres cortes, cada uno con su aviso")
	_check_eq(int(king.get("_sp_step")), 2, "después queda quieto un rato: la ventana para pegarle")
	p.global_position = king.global_position + Vector2(240, 0)
	p.reset_physics_interpolation()
	# Lejos pero dentro de la sala (fuera de ella los enemigos se quedan quietos).
	var waited: float = 0.0
	while king.special() == SkeletonKing.Special.COMBO and waited < float(cfg["combo_recupera"]) * 4.0:
		await _real(0.1)
		waited += 0.1
	_check(king.special() != SkeletonKing.Special.COMBO, "y después vuelve a perseguir")

	_section("fase 3: el salto y las piedras")
	p.global_position = king.global_position + Vector2(140, 60)
	p.reset_physics_interpolation()
	king.call("_start_special", SkeletonKing.Special.LEAP)
	var to: Vector2 = king.get("_leap_to")
	_check(to.distance_to(p.global_position) < 40.0, "el círculo marca dónde cae (donde estabas)")
	await _real(float(cfg["salto_aviso"]) + float(cfg["salto_tiempo"]) + 0.1)
	_check(king.global_position.distance_to(to) < 30.0, "cae ahí (encima del jugador, que lo corre un poco)")
	_check_eq(king.collision_mask & Enemy.WALL_LAYER, Enemy.WALL_LAYER, "y vuelve a chocar con las paredes")
	_check_eq(_count("piedras_rey", FallingRock), int(cfg["rocas"]), "caen %d piedras del techo, con su sombra" % int(cfg["rocas"]))
	await _real(float(cfg["rocas_aviso"]) + 0.6)
	_check_eq(_count("piedras_rey", FallingRock), 0, "y se rompen al caer")

	_section("no se traba")
	var col: Vector2 = Vector2.INF
	for b: StaticBody2D in df.solid_decor():
		if df.room_rect("jefe").has_point(b.global_position):
			col = b.global_position
			break
	if col != Vector2.INF:
		var land: Vector2 = king.call("_landing", col)
		_check(bool(king.call("_free_at", land)), "el salto nunca cae adentro de una columna")
	var outside: Vector2 = king.call("_landing", df.room_rect("jefe").position - Vector2(300, 300))
	_check(df.room_rect("jefe").has_point(outside), "ni afuera de la sala")
	king.set("_sp", SkeletonKing.Special.LEAP)
	king.set("_sp_step", 1)
	king.collision_mask = 0
	king.call("_end_special")
	_check(king.collision_mask != 0, "cortar un salto en el aire lo deja chocando otra vez")

	_section("cerrar el juego en medio de la pelea: la sala vuelve entera")
	main.call("_save")
	var f: Dictionary = Incursion.fight()
	_check_eq(str(f.get("sala", "")), "jefe", "la incursión sabe que había una pelea en la Sala del Rey")
	main.go_to(main.start_place())
	await _real(0.8)
	df = main.room as DungeonFloor
	_check_eq(_kings().size(), 1, "el Rey vuelve")
	king = _kings()[0]
	_check_eq(king.get_health().hp, int(cfg["max_hp"]), "con toda la vida")
	_check(king.phase == 1 and king.has_shield() and not king.awake, "en la fase 1, con escudo, quieto")
	_check(not df.king_hall.tombs_open and not df.king_hall.broken, "las tumbas cerradas y el sello entero")
	var p2: Player = main.player
	p2.get_health().set("max_hp", 99999)
	p2.get_health().set_hp(99999)

	_section("el remate")
	df.call("_on_door_use", _big_door())
	await _enter_hall()
	await _real(float(cfg["presentacion"]) + 0.3)
	var kills0: int = int(Progress.kills.get("boss", 0))
	for i: int in 80:
		if king.is_dead():
			break
		if king.vulnerable():
			_behind(3000)
		await _real(0.15)
	_check(king.is_dead(), "cae")
	await _real(0.2)
	_check_eq(_minions(), 0, "sus esqueletos caen con él")
	_check_eq(int(Progress.kills.get("boss", 0)), kills0 + 1, "cuenta como el jefe (misiones y hazañas)")
	_check_eq(int(Progress.story.get("rey", 0)), 1, "la historia lo sabe")
	_check_eq(Clock.seals(), 1, "un sello roto: la noche se alarga")
	_check(DungeonState.is_cleared(df.floor_id, "jefe"), "la sala queda limpia")
	_check(_big_door().is_open, "y la puerta grande se abre")
	_check(df.chests.has("jefe:0"), "aparece el cofre del jefe")
	_check(king.visible, "de rodillas, dice su última frase")
	await _real(float(CombatData.player()["feel"]["remate"]["rey_frase"]) + 0.8)
	_check(df.king_hall.broken, "el sello se rompe")
	_check(main.hud.get_children().any(func(n: Node) -> bool: return n is VictoryBanner and (n as VictoryBanner).text == tr("KING_DEFEATED")), "\"¡Cae el Rey Esqueleto!\"")
	await _real(float(CombatData.player()["feel"]["remate"]["sello"]) + 1.0)
	_check(not df.king_hall.light_on(), "la luz del fondo se apaga")
	_check(main.hud.get_children().any(func(n: Node) -> bool: return n is VictoryBanner and (n as VictoryBanner).text == tr("ZONE1_DONE")), "\"Zona 1 completada\"")
	portal = main.get("_king_portal")
	_check(portal != null and portal.is_open, "se abre el portal")
	_check_eq(str(Progress.item_def("hoja_juramento").get("ranura", "")), "arma", "su botín: la Hoja del Juramento (R3.1)")
	_check(int(Progress.item_def("hoja_juramento")["dano"]) > int(Progress.item_def("espada_corta")["dano"]), "mejor que la espada corta")
	_check(Progress.heart_whole.has(Main.KING_HEART), "y su corazón entero (R3.7a)")

	_section("el sello queda roto para siempre")
	main.go_to("aldea")
	await _real(0.6)
	main.dialog.close()
	await _start_floor()
	_check(_kings().is_empty(), "el Rey no vuelve en la bajada siguiente")
	_check(df.king_hall.broken and not df.king_hall.light_on(), "el sello sigue roto y la luz apagada")
	portal = main.get("_king_portal")
	_check(portal != null and portal.is_open, "y el portal sigue abierto")
	_finish()
