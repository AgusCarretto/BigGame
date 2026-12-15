extends "res://tests/test_base.gd"
## v0.3: materiales (se guardan al volver, se pierden al morir), anciano (vende y paga hazañas) y guardado.


func _initialize() -> void:
	_section("materiales de la bajada")
	Progress.new_game()
	Progress.add_run_mat("hueso", 3)
	Progress.add_run_mat("ala")
	_check_eq(Progress.mat_count("hueso"), 0, "mientras bajás no están guardados")
	Progress.bank_run()
	_check_eq(Progress.mat_count("hueso"), 3, "al volver se guardan")
	_check_eq(Progress.mat_count("ala"), 1, "todos los tipos")
	Progress.add_run_mat("gelatina", 2)
	Progress.die()
	_check_eq(Progress.mat_count("gelatina"), 0, "al morir se pierden los de la bajada")
	_check_eq(Progress.mat_count("hueso"), 3, "los guardados quedan")

	_section("botín por enemigo")
	var bones: int = 0
	for i in 400:
		if Progress.material_drop("skeleton") == "hueso":
			bones += 1
	var p: float = float(Progress.prog()["botin"]["skeleton"]["prob"])
	_check(absf(bones / 400.0 - p) < 0.1, "el esqueleto suelta huesos más o menos con su probabilidad (%d de 400)" % bones)
	_check_eq(Progress.material_drop("nadie"), "", "un enemigo sin botín no suelta nada")

	_section("anciano: vender")
	Progress.banked = 0
	var got: int = Progress.sell_mat("hueso")
	_check_eq(got, 3 * Progress.mat_price("hueso"), "paga cada hueso a su precio")
	_check_eq(Progress.banked, got, "el oro va a lo guardado")
	_check_eq(Progress.mat_count("hueso"), 0, "y se lleva los huesos")

	_section("hazañas")
	Progress.new_game()
	_check(Progress.pending_milestones().is_empty(), "al empezar no hay ninguna")
	Progress.add_kill("skeleton")
	var pend: Array = Progress.pending_milestones()
	_check(pend.any(func(m: Dictionary) -> bool: return m["id"] == "primer_esqueleto"), "primer esqueleto cumplida")
	Progress.reach(4)
	_check(Progress.pending_milestones().any(func(m: Dictionary) -> bool: return m["id"] == "piso_4"), "llegar al piso 4 cumplida")
	var expected: int = 0
	for m: Dictionary in Progress.pending_milestones():
		expected += int(m["premio"])
	_check_eq(Progress.claim_milestones(), expected, "cobra todas las pendientes")
	_check(Progress.pending_milestones().is_empty(), "no se cobran dos veces")
	TranslationServer.set_locale("es")
	var floor_name: String = Main.milestone_name({"nombre": "MS_FLOOR", "piso": 4})
	_check(floor_name == "MS_FLOOR" or floor_name.contains("4"), "el nombre dice el piso (%s)" % floor_name)

	_section("guardado")
	Progress.mats = {"ala": 2}
	var d: Dictionary = Progress.to_dict()
	Progress.new_game()
	Progress.from_dict(d)
	_check_eq(Progress.mat_count("ala"), 2, "materiales")
	_check_eq(int(Progress.kills.get("skeleton", 0)), 1, "enemigos vencidos")
	_check(Progress.claimed.has("piso_4"), "hazañas cobradas")
	Progress.from_dict({"v": Progress.PARTIDA_V, "materiales": {"ala": -3}, "hitos": "roto"})
	_check(Progress.mat_count("ala") == 0 and Progress.claimed.is_empty(), "valores rotos se corrigen")

	_section("herrería")
	Progress.new_game()
	var c1: Dictionary = Progress.upgrade_cost("arma")
	_check(int(c1["oro"]) > 0 and not c1["materiales"].is_empty(), "mejorar la espada cuesta oro y materiales")
	_check(not Progress.can_upgrade("arma"), "sin nada no alcanza")
	_check(Progress.upgrade_missing("arma").has("oro"), "dice cuánto oro falta")
	Progress.banked = 9999
	Progress.mats = {"hueso": 99, "ala": 99, "gelatina": 99}
	_check(Progress.upgrade("arma"), "con todo, mejora")
	_check_eq(int(Progress.equipped_item("arma")["nivel"]), 1, "la espada queda +1")
	_check_eq(Progress.banked, 9999 - int(c1["oro"]), "cobra el oro")
	_check_eq(Progress.mat_count("hueso"), 99 - int(c1["materiales"]["hueso"]), "y los materiales")
	_check(int(Progress.player_stats()["dano"]) > 0, "el jugador pega más")
	_check_eq(int(Progress.player_stats()["nivel_arma"]), 1, "y la espada se ve mejorada")
	var max_lv: int = (Progress.prog()["herreria"]["arma"] as Array).size()
	while Progress.upgrade("arma"):
		pass
	_check_eq(int(Progress.equipped_item("arma")["nivel"]), max_lv, "llega al máximo")
	_check(Progress.upgrade_cost("arma").is_empty(), "y ahí no se puede más")
	_finish()
