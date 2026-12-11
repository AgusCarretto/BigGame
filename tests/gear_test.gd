extends "res://tests/test_base.gd"
## R3.1: la progresión de objetos (docs/diseno/progresion.md). Una espada y una coraza que suben de tier; la forja de
## Bruno; los cofres de élite (material, fragmento) y del jefe (tier); la Corona como trofeo; el accesorio; la primera
## parte de la cadena de Leo; y una partida de antes de R3.1 que se adapta sin perder nada.


func _initialize() -> void:
	_section("partida nueva")
	Progress.new_game()
	_check_eq(Progress.items.size(), 2, "una espada y una coraza")
	_check_eq(str(Progress.equipped_item("arma")["id"]), "espada_corta", "espada corta puesta")
	_check_eq(str(Progress.equipped_item("armadura")["id"]), "jubon", "jubón puesto")
	_check_eq(Progress.line_tier("espada"), 0, "espada en tier 0")

	_section("ningún élite da equipo")
	for n: int in range(1, 6):
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/rooms/zona1/piso%d.json" % n))
		for r: Dictionary in data["salas"]:
			for c: Dictionary in r.get("cofres", []):
				_check(str(c["contenido"]) != "equipo", "piso %d, %s: sin equipo" % [n, r["id"]])

	_section("la espada sube con el jefe, conserva las mejoras")
	Progress.equipped_item("arma")["nivel"] = 2
	Progress.set_tier("hoja_juramento")
	_check_eq(str(Progress.equipped_item("arma")["id"]), "hoja_juramento", "ahora es la Hoja del Juramento")
	_check_eq(int(Progress.equipped_item("arma")["nivel"]), 2, "con su +2")
	_check_eq(Progress.items.size(), 2, "sigue habiendo una sola espada")
	_check_eq(str(Progress.player_stats()["estela"]), "#ffd36a", "con su estela dorada")

	_section("la forja de la coraza")
	_check(not Progress.forge_shown(), "sin la Placa del Capitán, la forja no aparece")
	Progress.mats["placa_capitan"] = 1
	_check(Progress.forge_shown(), "con la placa, aparece")
	_check(not Progress.can_forge(), "pero falta lo demás")
	Progress.mats["hueso"] = 20
	Progress.banked = 500
	_check(Progress.can_forge() and Progress.forge(), "con todo, se forja")
	_check_eq(str(Progress.equipped_item("armadura")["id"]), "cota_hueso", "la Cota de Hueso")
	_check_eq(Progress.mat_count("placa_capitan"), 0, "se llevó la placa")
	_check_eq(str(Progress.forge_next().get("objeto", "")), "coraza_honda", "la próxima es la Coraza Honda")

	_section("corazones y accesorio")
	var base: int = int(Progress.player_stats()["vida"])
	for i: int in 3:
		_check(not Progress.add_heart_fragment(), "fragmento %d de 4" % (i + 1))
	_check(Progress.add_heart_fragment(), "el cuarto completa un corazón")
	_check_eq(int(Progress.player_stats()["vida"]), base + int(Progress.prog()["corazones"]["vida"]), "y da vida")
	Progress.equip(Progress.add_item("amuleto_marta"))
	_check_eq(float(Progress.player_stats()["cura_pocion"]), 0.3, "el Amuleto de Marta: pociones +30 %")
	_check_eq(str(Progress.equipped_item("arma")["id"]), "hoja_juramento", "y no saca la espada")

	_section("la cadena: el cuaderno de Leo")
	Progress.story["rey"] = 2
	_check(not Quests.unlocked("cuaderno_1"), "antes de la charla con Elías, cerrada")
	Progress.story["rey"] = 3
	_check(Quests.unlocked("cuaderno_1"), "después, Leo la ofrece")
	var frags: int = Progress.heart_frags
	Quests.reward("cuaderno_1")
	_check_eq(Progress.heart_frags, frags + 1, "su premio: un fragmento de corazón")

	_section("una partida de antes de R3.1")
	Progress.new_game()
	DungeonState.open_chest("zona1_piso1", "elite:0")
	DungeonState.open_chest("zona1_piso2", "elite:0")
	DungeonState.open_chest("zona1_piso3", "elite:0")
	DungeonState.open_chest("zona1_piso4", "elite:0")
	DungeonState.open_chest("zona1_piso5", "elite:0")
	var old: Dictionary = Progress.to_dict()
	old.erase("equipo_v")
	old.erase("corazones")
	old["objetos"] = [
		{"id": "espada_corta", "nivel": 1}, {"id": "jubon", "nivel": 3}, {"id": "coraza_capitan", "nivel": 0},
		{"id": "hoja_reina", "nivel": 0}, {"id": "coraza_cristal", "nivel": 1}, {"id": "hoja_gemela", "nivel": 4},
		{"id": "coraza_juramento", "nivel": 0},
	]
	old["puesto"] = {"arma": 5, "armadura": 6}
	old["materiales"] = {"hueso": 4, "corona_rey": 1}
	(old["misiones"] as Dictionary)["cosmeticos"] = ["amuleto"]
	Progress.from_dict(old)
	_check_eq(str(Progress.equipped_item("arma")["id"]), "espada_corta", "sin el Rey, la espada sigue en tier 0")
	_check_eq(int(Progress.equipped_item("arma")["nivel"]), 4, "con la mejor mejora que tenía (+4)")
	_check_eq(str(Progress.equipped_item("armadura")["id"]), "coraza_honda", "las placas de los tres élites: Coraza Honda")
	_check_eq(int(Progress.equipped_item("armadura")["nivel"]), 3, "con la mejor mejora de armadura (+3)")
	_check_eq(Progress.heart_frags, 2, "la Reina y los gemelos: dos fragmentos")
	_check(Progress.trophies.has("corona_rey") and Progress.mat_count("corona_rey") == 0, "la Corona pasa a trofeo")
	_check(Progress.items.any(func(it: Dictionary) -> bool: return it["id"] == "amuleto_marta"), "el amuleto, a accesorio")
	_check(not Progress.items.any(func(it: Dictionary) -> bool: return bool(Progress.item_def(it["id"]).get("legado", false))), "no quedan piezas viejas")
	_check_eq(Progress.mat_count("hueso"), 4, "los materiales comunes, intactos")
	_check_eq(Progress.gear_v, Progress.GEAR_V, "y queda adaptada")
	var again: Dictionary = Progress.to_dict()
	Progress.from_dict(again)
	_check_eq(Progress.heart_frags, 2, "cargarla de nuevo no repite la adaptación")
	_finish()
