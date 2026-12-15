extends "res://tests/test_base.gd"
## R3.7b: Fuerza, Agilidad y Suerte (data/atributos.json, docs/decisiones-r3.7.md). Sin Vida; topes por efecto,
## también con las bendiciones; la recarga del dash solo con el dash aprendido; el crítico y el botín de la Suerte;
## la vista de puntos muestra qué cambia y recién gasta al confirmar; el primer aviso de puntos, una sola vez y en un
## momento tranquilo; y una partida guardada antes de R3.7b se descarta.


func _initialize() -> void:
	_section("los tres atributos")
	_check_eq(Array(Progress.STATS), Attributes.order(), "Progress.STATS es el orden de data/atributos.json")
	_check(not Progress.STATS.has("vida"), "no hay Vida")
	_check_eq(Progress.STATS.size(), 3, "Fuerza, Agilidad y Suerte")
	var prog: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/progresion.json"))
	_check(not prog["experiencia"].has("vida_por_punto") and not prog["experiencia"].has("fuerza_por_punto"), "los valores viven en data/atributos.json, no en progresion.json")
	for stat: String in Attributes.order():
		_check(tr(Attributes.stat_name(stat)) != Attributes.stat_name(stat), "%s tiene nombre traducido" % stat)
		for e: Dictionary in Attributes.cfg()["atributos"][stat]["efectos"]:
			_check(float(e["tope"]) > 0.0 and float(e["por_punto"]) > 0.0, "%s: por punto y tope" % e["clave"])

	_section("topes")
	Progress.new_game()
	var max_pts: int = Attributes.max_points()
	for stat: String in Progress.STATS:
		Progress.points = 99
		for i: int in max_pts + 3:
			Progress.spend(stat)
		_check_eq(int(Progress.spent[stat]), max_pts, "%s no pasa de %d puntos" % [stat, max_pts])
		_check(not Progress.can_spend(stat), "y no se puede gastar más en %s" % stat)
	var st: Dictionary = Progress.player_stats()
	_check(float(st["fuerza"]) <= 1.0 + float(Attributes.effect("dano")["tope"]) + 0.0001, "Fuerza con tope")
	_check(float(st["velocidad"]) <= 1.0 + float(Attributes.effect("movimiento")["tope"]) + 0.0001, "velocidad al caminar con tope")
	_check(float(st["ataque"]) <= 1.0 + float(Attributes.effect("ataque")["tope"]) + 0.0001, "velocidad de ataque con tope")
	_check(float(st["critico"]) <= float(Attributes.effect("critico")["tope"]) + 0.0001, "crítico con tope")
	_check(float(st["botin"]) <= float(Attributes.effect("botin")["tope"]) + 0.0001, "botín con tope")
	_check(float(st["fuerza"]) - 1.0 < 0.5, "diez puntos de Fuerza suben menos de la mitad del daño (la mejora grande es la espada)")
	# Con la bendición de velocidad encima, sigue el tope.
	Incursion.start()
	Progress.incursion["bendiciones"] = ["brisa"]
	var bl: Dictionary = Progress.player_stats()
	_check(float(bl["velocidad"]) <= 1.0 + float(Attributes.effect("movimiento")["tope"]) + 0.0001, "con la bendición de la brisa, la velocidad no pasa el tope")
	Progress.incursion = {}
	_check_eq(Attributes.value("recarga_dash", 5), 0.0, "sin el dash, la Agilidad no toca su recarga")
	_check(Attributes.effects("agilidad").all(func(e: Dictionary) -> bool: return not e.has("requiere")), "ni aparece en la lista")
	Progress.learn_skill("dash")
	_check(Attributes.value("recarga_dash", 5) > 0.0, "con el dash, sí")
	_check(Attributes.effects("agilidad").size() == 3, "y aparece")
	_check(Attributes.value("recarga_dash", 99) <= float(Attributes.effect("recarga_dash")["tope"]), "también con tope")

	_section("textos de porcentaje")
	TranslationServer.set_locale("es")
	_check_eq(Attributes.percent(0.045), "+4,5%", "4,5 % con coma")
	_check_eq(Attributes.percent(0.12), "+12%", "12 % sin decimales")
	_check_eq(Attributes.show(Attributes.effect("critico"), 0.07), "7%", "el crítico sin signo")
	_check_eq(Attributes.show(Attributes.effect("recarga_dash"), 0.09), "-9%", "la recarga con menos")
	TranslationServer.set_locale("en")
	_check_eq(Attributes.percent(0.045), "+4.5%", "en inglés, con punto")
	TranslationServer.set_locale("es")

	_section("suerte: crítico y botín")
	Progress.new_game()
	var base_crit: float = float(Progress.player_stats()["critico"])
	_check(is_equal_approx(base_crit, float(Attributes.effect("critico").get("base", 0.0))), "crítico de base")
	Progress.points = 3
	Progress.spend("suerte")
	_check(float(Progress.player_stats()["critico"]) > base_crit, "un punto de Suerte sube el crítico")
	_check(float(Progress.player_stats()["botin"]) > 0.0, "y el botín")
	var hits: int = 0
	var seed_prog: Dictionary = Progress.prog()["botin"]
	var enemy: String = seed_prog.keys()[0]
	seed(7)
	for i: int in 4000:
		if Progress.material_drop(enemy) != "":
			hits += 1
	Progress.spent["suerte"] = 0
	var hits0: int = 0
	seed(7)
	for i: int in 4000:
		if Progress.material_drop(enemy) != "":
			hits0 += 1
	_check(hits > hits0, "con Suerte caen más materiales (%d contra %d de 4000)" % [hits, hits0])

	_section("partida de antes de R3.7b")
	Progress.new_game()
	Progress.discarded_old = false
	Progress.from_dict({"oro": 50, "repartidos": {"vida": 2, "fuerza": 1, "velocidad": 1}, "personaje": {"cuerpo": "chico", "nombre": "Ana"}, "v": 2})
	_check(Progress.discarded_old, "una partida v2 (con Velocidad) se descarta con aviso")
	_check_eq(Progress.banked, 0, "sin traer nada")
	Progress.discarded_old = false
	Progress.from_dict(Progress.to_dict())
	_check(not Progress.discarded_old, "la de ahora se carga")

	_section("en el juego: crítico, velocidad, vista previa y aviso")
	Main.points_hint = true
	Progress.new_game()
	Progress.hero = {"cuerpo": "chico", "nombre": "Agus"}
	var main: Main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _frames(4)
	main.go_to("pruebas")
	await _real(0.5)
	var p: Player = main.player
	var speed0: float = float(p.stats["velocidad"])
	var atk0: float = float(p.stats["ataque"])
	Progress.points = 2
	Progress.spend("agilidad")
	p.refresh_stats()
	_check(float(p.stats["velocidad"]) > speed0, "la Agilidad sube la velocidad al caminar")
	_check(float(p.stats["ataque"]) > atk0, "y la de ataque")
	p.stats["critico"] = 1.0
	p.roll_crit()
	_check(p.last_crit, "con 100 % de crítico, el tajo es crítico")
	var normal: int = p.strike_damage(false)
	_check_eq(p.strike_damage(true), roundi(normal * float(Attributes.crit()["multiplicador"])), "y pega ×%s" % str(Attributes.crit()["multiplicador"]))
	_check(main.fx.crit_color() == Color(str(Attributes.crit()["color"])), "el número del crítico es dorado")
	p.refresh_stats()

	# La vista de puntos: "+" muestra qué cambia; recién "Confirmar" gasta.
	main.inventory.open_tab("puntos")
	await _frames(2)
	var eq: EquipPage = main.inventory.equip
	var plus: Button = eq.find_child("Plus_fuerza", true, false)
	_check(plus != null, "hay un + para Fuerza")
	var before: int = int(Progress.spent["fuerza"])
	var pts: int = Progress.points
	plus.pressed.emit()
	await _frames(1)
	_check_eq(int(Progress.spent["fuerza"]), before, "tocar + no gasta")
	_check_eq(Progress.points, pts, "ni saca el punto")
	var preview: Label = eq.find_child("Preview_dano", true, false)
	_check(preview != null and preview.text.contains("→"), "muestra el daño de antes y después (%s)" % (preview.text if preview else "nada"))
	var cancel: Button = eq.find_child("PointsCancel", true, false)
	cancel.pressed.emit()
	await _frames(1)
	_check_eq(Progress.points, pts, "cancelar no gasta")
	(eq.find_child("Plus_fuerza", true, false) as Button).pressed.emit()
	await _frames(1)
	(eq.find_child("PointsConfirm", true, false) as Button).pressed.emit()
	await _frames(1)
	_check_eq(int(Progress.spent["fuerza"]), before + 1, "confirmar gasta el punto")
	_check_eq(Progress.points, pts - 1, "y lo saca")
	main.inventory.close()
	await _frames(2)

	# El aviso de puntos: la primera vez, en un momento tranquilo, lleva a Equipo; después, nunca más.
	Progress.story.erase("aviso_puntos")
	Progress.points = 1
	main.check_points_hint()
	_check(not main.dialog.is_open(), "en plena pelea (la sala de pruebas tiene enemigos), no sale")
	main.go_to("casa")
	await _real(1.2)
	_check(main.dialog.is_open() and main.dialog.text() == tr("POINTS_HINT"), "con puntos y sin pelea, sale solo el aviso")
	_check_eq(int(Progress.story.get("aviso_puntos", 0)), 1, "y queda anotado")
	main.dialog.press(0)
	await _frames(2)
	_check(main.inventory.is_open() and main.inventory.equip.points_view, "Ver lleva a Equipo, a repartir")
	main.inventory.close()
	await _frames(2)
	main.check_points_hint()
	_check(not main.dialog.is_open(), "no sale dos veces")
	main.queue_free()
	await _frames(2)
	_finish()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _real(seconds: float) -> void:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
