extends "res://tests/test_base.gd"
## R3.7a: los corazones (docs/decisiones-r3.7.md). Cuartos y redondeo (todo daño y curación al jugador es de cuartos
## enteros, mínimo uno), la coraza resta cuartos y siempre deja pasar uno, la poción cura tres corazones (cuatro con el
## Amuleto de Marta), los pedazos son únicos (cada id una sola vez, cuatro hacen un corazón y llenan la vida) y no se
## pierden al morir, el tope, la partida de una versión anterior se descarta sin tocar las opciones, y el HUD muestra
## los corazones con sus animaciones.


func _initialize() -> void:
	_section("cuartos y redondeo")
	_check_eq(Hearts.HEART, 20, "un corazón son 20 de vida")
	_check_eq(Hearts.QUARTER, 5, "un cuarto son 5")
	_check_eq(Hearts.round_amount(1), 5, "1 → un cuarto (mínimo uno)")
	_check_eq(Hearts.round_amount(7), 5, "7 → un cuarto")
	_check_eq(Hearts.round_amount(8), 10, "8 → dos cuartos")
	_check_eq(Hearts.round_amount(23), 25, "23 → cinco cuartos")
	_check_eq(Hearts.damage(20, 0), 20, "sin coraza, un corazón es un corazón")
	_check_eq(Hearts.damage(20, 1), 15, "la coraza resta un cuarto")
	_check_eq(Hearts.damage(10, 3), 5, "nunca menos de un cuarto")
	_check_eq(Hearts.damage(3, 0), 5, "un golpe chiquito igual saca un cuarto")
	_check_eq(Hearts.text(5), "1/4", "texto: 1/4")
	_check_eq(Hearts.text(10), "1/2", "texto: 1/2")
	_check_eq(Hearts.text(15), "3/4", "texto: 3/4")
	_check_eq(Hearts.text(30), "1 1/2", "texto: 1 1/2")
	_check_eq(Hearts.text(60), "3", "texto: 3")
	var bad: Array = []
	var enemies: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/enemies.json"))
	for id: String in enemies:
		if enemies[id] is Dictionary:
			for k: String in enemies[id]:
				var v: Variant = enemies[id][k]
				if (k == "damage" or (k.ends_with("_dano") and not k in Difficulty.NOT_DAMAGE)) and (v is int or v is float) and int(v) % 5 != 0:
					bad.append("%s.%s" % [id, k])
	_check(bad.is_empty(), "todo el daño de data/enemies.json es de cuartos enteros %s" % str(bad))
	var pz: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/puzzles.json"))
	_check(int(pz["barril"]["dano_jugador"]) % 5 == 0 and int(pz["bomba"]["dano_jugador"]) % 5 == 0, "y el de las explosiones")

	_section("se empieza con cinco")
	Progress.new_game()
	_check_eq(Progress.max_hearts(), 5, "cinco corazones")
	_check_eq(int(Progress.player_stats()["corazones"]), 5, "en las estadísticas")
	_check_eq(Hearts.cap(), 20, "el tope es 20")

	_section("pedazos únicos")
	var ids: Array = (Progress.prog()["corazones"]["pedazos"] as Dictionary).keys()
	_check_eq(ids.size(), 4, "la zona 1 tiene cuatro pedazos")
	_check_eq(Progress.zone_pieces(1), Vector2i(0, 4), "0 de 4")
	_check_eq(Progress.add_heart_piece(ids[0]), 1, "el primero suma")
	_check_eq(Progress.add_heart_piece(ids[0]), 0, "el mismo otra vez no hace nada")
	_check_eq(Progress.add_heart_piece("no_existe"), 0, "uno que no existe tampoco")
	_check_eq(Progress.pieces_toward_next(), 1, "1/4")
	Progress.add_heart_piece(ids[1])
	Progress.add_heart_piece(ids[2])
	_check_eq(Progress.max_hearts(), 5, "con tres, todavía cinco")
	_check_eq(Progress.add_heart_piece(ids[3]), 2, "el cuarto completa un corazón")
	_check_eq(Progress.max_hearts(), 6, "seis corazones")
	_check_eq(Progress.pieces_toward_next(), 0, "y vuelve a 0/4")
	_check(Progress.add_whole_heart("z1_rey"), "el corazón entero del Rey")
	_check(not Progress.add_whole_heart("z1_rey"), "una sola vez")
	_check_eq(Progress.max_hearts(), 7, "siete")
	var saved: Dictionary = Progress.to_dict()
	Progress.new_game()
	Progress.from_dict(saved)
	_check_eq(Progress.heart_pieces.size(), 4, "los pedazos se guardan")
	_check_eq(Progress.max_hearts(), 7, "y los corazones")
	Progress.heart_pieces = []
	for i: int in 80:
		Progress.heart_pieces.append("x%d" % i)
	_check_eq(Progress.max_hearts(), Hearts.cap(), "nunca más que el tope")

	_section("partida vieja: se descarta, las opciones no se tocan")
	Progress.new_game()
	Progress.banked = 999
	var old: Dictionary = Progress.to_dict()
	old.erase("v")
	old["personaje"] = {"cuerpo": "chico", "nombre": "Viejo"}
	old["corazones"] = 3
	_check(not Progress.is_current(old), "sin versión, es vieja")
	Progress.discarded_old = false
	Progress.banked = 5
	Progress.from_dict(old)
	_check(Progress.discarded_old, "se avisa")
	_check(not Progress.has_hero(), "empieza de cero (sin personaje)")
	_check_eq(Progress.banked, int(Progress.econ()["oro_inicial"]), "y con el oro de una partida nueva")
	_check(Progress.is_current(Progress.to_dict()), "la de ahora es de la versión de ahora")
	Progress.discarded_old = false
	_check(Settings.SAVE_SECTION != Progress.SAVE_SECTION, "las opciones van en su propia sección (no se descartan)")

	_section("en el juego: daño, coraza, poción y muerte")
	Progress.new_game()
	Progress.hero = {"cuerpo": "chico", "nombre": "Agus"}
	var main: Main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _frames(4)
	main.go_to("pruebas")
	await _real(0.5)
	var p: Player = main.player
	_check_eq(p.get_health().max_hp, 100, "cinco corazones = 100")
	_check_eq(main.hud.shown_hearts(), 5, "el HUD muestra cinco")
	_check_eq(main.hud.shown_quarters(), 20, "llenos (20 cuartos)")
	p.take_hit(7, p.global_position + Vector2.LEFT)
	_check_eq(p.get_health().hp, 95, "un golpe de 7 saca un cuarto")
	_check_eq(main.hud.heart_quarters(4), 3, "el último corazón queda en 3/4")
	_check(main.hud.heart_fx(4).has("perdio"), "y destella el cuarto perdido")
	await _real(0.7)
	p.take_hit(23, p.global_position + Vector2.LEFT)
	_check_eq(p.get_health().hp, 70, "uno de 23 saca cinco cuartos")
	await _real(0.7)
	Progress.items[1]["nivel"] = 0
	Progress.set_tier("coraza_honda")
	p.refresh_stats()
	_check_eq(int(p.stats["defensa"]), 2, "la Coraza Honda resta dos cuartos")
	p.take_hit(15, p.global_position + Vector2.LEFT)
	_check_eq(p.get_health().hp, 65, "un golpe de tres cuartos llega como uno")
	await _real(0.7)
	p.take_hit(5, p.global_position + Vector2.LEFT)
	_check_eq(p.get_health().hp, 60, "y uno de un cuarto igual saca un cuarto")
	_check_eq(p.potion_hearts(), 3, "la poción cura tres corazones")
	p.get_health().set_hp(20)
	_check(p.try_potion(), "se toma")
	_check_eq(p.get_health().hp, 80, "de 1 a 4 corazones")
	Progress.equip(Progress.add_item("amuleto_marta"))
	p.refresh_stats()
	_check_eq(p.potion_hearts(), 4, "con el Amuleto de Marta, cuatro")
	p.get_health().set_hp(20)
	await _real(float(CombatData.player()["potion"]["cooldown"]) + 0.1)
	_check(p.try_potion(), "se toma otra")
	_check_eq(p.get_health().hp, 100, "de 1 a 5")
	_check_eq(main.hud.heart_quarters(4), 4, "el HUD, lleno")
	_check(main.hud.heart_fx(4).has("lleno"), "y el corazón que se completó brilla")
	p.get_health().set_hp(15)
	_check(main.hud.beating(), "con un corazón o menos, late")
	p.get_health().set_hp(25)
	_check(not main.hud.beating(), "con más, no")

	_section("un pedazo: único y no se pierde al morir")
	main.give_heart("z1_estanque")
	_check(Progress.heart_pieces.has("z1_estanque"), "se suma")
	main.give_heart("z1_estanque")
	_check_eq(Progress.heart_pieces.size(), 1, "dárselo otra vez no suma (los enemigos que reaparecen no lo repiten)")
	for id: String in ["z1_reina", "z1_gemelos"]:
		main.give_heart(id)
	var hp_before: int = p.get_health().max_hp
	main.give_heart("z1_minas")
	_check_eq(p.get_health().max_hp, hp_before + Hearts.HEART, "con el cuarto, un corazón más")
	_check(p.get_health().is_full(), "y la vida llena")
	_check_eq(main.hud.shown_hearts(), 5, "R3.9b: el HUD lo muestra recién en el festejo")
	await _settle_rewards(main)
	_check_eq(main.hud.shown_hearts(), 6, "el HUD muestra seis")
	_check(main.hud.heart_fx(5).has("nuevo"), "el nuevo aparece con su animación")
	Incursion.lose()
	_check_eq(Progress.heart_pieces.size(), 4, "morir no saca pedazos")
	_check_eq(Progress.max_hearts(), 6, "ni corazones")
	main.queue_free()
	await _frames(2)
	_finish()


## R3.9b: saltea los festejos que esperan su turno (uno por premio) hasta que no quede ninguno.
func _settle_rewards(main: Main) -> void:
	for i: int in 40:
		main.skip_reward()
		await _real(0.25)
		if not is_instance_valid(main.reward) and not main.hud.hearts_held():
			return


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _real(seconds: float) -> void:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
