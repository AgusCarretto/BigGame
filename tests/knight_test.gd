extends "res://tests/test_base.gd"
## @lento
## M5.4a: el Caballero del Juramento, élite del piso 5 (docs/decisiones-m5.md). La espada rebota en su escudo sin
## rajarlo (y al tercer bloqueo, la pista de las bombas); cada bomba lo aturde y lo raja, y con dos se parte; a media
## vida llama dos arqueros y al cuarto, dos gusanos; al caer, el remate con su cartel.

var main: Main


func _frames(n: int) -> void:
	for i: int in n:
		await process_frame


func _real(s: float) -> void:
	await create_timer(s, true, false, true).timeout


func _archers() -> int:
	return main.get_tree().get_nodes_in_group("enemies").filter(func(e: Variant) -> bool: return e is ArcherSkeleton and not (e as Enemy).is_dead()).size()


func _worms() -> int:
	return main.get_tree().get_nodes_in_group("enemies").filter(func(e: Variant) -> bool: return e is RockWorm and not e is BigWorm and not (e as Enemy).is_dead()).size()


func _initialize() -> void:
	main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _frames(3)
	Progress.new_game()
	Progress.hero = {"cuerpo": "chica", "nombre": "Alma"}
	main.go_to("aldea")
	await _real(0.5)
	main.call("_new_incursion", 1)
	await _real(0.6)
	var p: Player = main.player
	p.get_health().set("max_hp", 99999)
	p.get_health().set_hp(99999)
	var cfg: Dictionary = CombatData.enemy("caballero")
	var stage0: String = Story.stage()

	_section("el Caballero")
	var k: OathKnight = main.call("_spawn", "j", p.global_position + Vector2(0, -90))
	await _frames(3)
	_check(k != null and k is CaptainSkeleton, "es un Capitán (escudo, tajo y embestida)")
	_check_eq(k.get_health().hp, int(Difficulty.scaled(cfg, "caballero", Progress.floor_number)["max_hp"]), "vida del Caballero (data/enemies.json y la curva del piso)")
	_check(k.get_health().hp > int(CombatData.enemy("capitan")["max_hp"]), "más que el Capitán")
	_check_eq(k.shield_max, int(cfg["escudo_aguante"]), "el escudo aguanta %d bombas" % int(cfg["escudo_aguante"]))
	main.call("_boss_setup", k)
	_check(main.boss_bar != null and main.boss_bar.get("_name") != null and (main.boss_bar.get("_name") as Label).text == tr("KNIGHT_NAME"), "la barra dice su nombre")

	_section("la espada no le raja el escudo")
	k.set("_aim", (p.global_position - k.global_position).normalized())
	var hp0: int = k.get_health().hp
	for i: int in 4:
		k.set("since_block", 5.0)
		k.set("guard_open", 0.0)
		k.apply_hit(40, k.global_position + k.get("_aim") * 20.0, 0)
		await _frames(1)
	_check_eq(k.get_health().hp, hp0, "de frente rebota: sin daño")
	_check_eq(k.shield_hp, k.shield_max, "y el escudo queda entero")
	_check(k.last_blocked, "bloquea")

	_section("las bombas sí")
	k.bombed(k.global_position)
	_check(k.stunned > 0.0, "una bomba lo aturde")
	_check_eq(k.shield_hp, k.shield_max - int(cfg["bomba_raja"]), "y le raja el escudo")
	_check(k.is_open(), "con la guardia abierta")
	k.set("stunned", 0.0)
	k.bombed(k.global_position)
	_check(not k.has_shield(), "con la segunda bomba se parte")
	_check(k.stunned >= float(cfg["bomba_aturde"]) - 0.01, "y queda aturdido")
	k.set("stunned", 0.0)

	_section("llama arqueros y después gusanos")
	var a0: int = _archers()
	var w0: int = _worms()
	k.apply_hit(int(k.get_health().max_hp * 0.55), k.global_position - k.get("_aim") * 20.0, 0)
	await _real(1.2)
	_check_eq(_archers(), a0 + 2, "a media vida, dos arqueros")
	k.apply_hit(int(k.get_health().max_hp * 0.25), k.global_position - k.get("_aim") * 20.0, 0)
	await _real(1.2)
	_check_eq(_worms(), w0 + 2, "al cuarto de vida, dos gusanos")

	_section("el remate")
	for i: int in 40:
		if k.is_dead():
			break
		k.apply_hit(200, k.global_position - k.get("_aim") * 20.0, 0)
		await physics_frame
	await _real(0.4)
	_check(k.is_dead(), "cae")
	_check(main.hud.get_children().any(func(n: Node) -> bool: return n is VictoryBanner), "con su cartel")
	_check_eq(Story.stage(), stage0, "sin tocar la historia (no es el Capitán)")
	_check_eq(str(Progress.item_def("coraza_juramento").get("ranura", "")), "armadura", "su botín es una armadura")
	_check(int(Progress.item_def("coraza_juramento")["defensa"]) > int(Progress.item_def("coraza_cristal")["defensa"]), "mejor que la Coraza de Cristal")
	# Que terminen de sonar los golpes: cerrar con un sonido a medias deja recursos en uso.
	await _real(1.0)
	_finish()
