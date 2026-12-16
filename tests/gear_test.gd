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
	Progress.mats["ala"] = 20
	Progress.banked = 500
	_check(Progress.can_forge() and Progress.forge(), "con todo, se forja")
	_check_eq(str(Progress.equipped_item("armadura")["id"]), "cota_hueso", "la Cota de Hueso")
	_check_eq(Progress.mat_count("placa_capitan"), 0, "se llevó la placa")
	_check_eq(str(Progress.forge_next().get("objeto", "")), "coraza_honda", "la próxima es la Coraza Honda")

	_section("corazones y accesorio")
	var base: int = int(Progress.player_stats()["corazones"])
	var ids: Array = (Progress.prog()["corazones"]["pedazos"] as Dictionary).keys()
	for i: int in 3:
		_check_eq(Progress.add_heart_piece(ids[i]), 1, "pedazo %d de 4" % (i + 1))
	_check_eq(Progress.add_heart_piece(ids[3]), 2, "el cuarto completa un corazón")
	_check_eq(int(Progress.player_stats()["corazones"]), base + 1, "y hay uno más")
	Progress.equip(Progress.add_item("amuleto_marta"))
	_check_eq(int(Progress.player_stats()["pocion_corazones"]), 1, "el Amuleto de Marta: un corazón más por poción")
	_check_eq(str(Progress.equipped_item("arma")["id"]), "hoja_juramento", "y no saca la espada")

	_section("la cadena: el cuaderno de Leo")
	Progress.story["rey"] = 2
	_check(not Quests.unlocked("cuaderno_1"), "antes de la charla con Elías, cerrada")
	Progress.story["rey"] = 3
	_check(Quests.unlocked("cuaderno_1"), "después, Leo la ofrece")
	var pieces: int = Progress.heart_pieces.size()
	Quests.reward("cuaderno_1")
	_check_eq(Progress.heart_pieces.size(), pieces, "su premio ya no es un pedazo de corazón (R3.7a)")

	_finish()
