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
	Progress.from_dict({"materiales": {"ala": -3}, "hitos": "roto"})
	_check(Progress.mat_count("ala") == 0 and Progress.claimed.is_empty(), "valores rotos se corrigen")
	_finish()
