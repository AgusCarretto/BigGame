extends "res://tests/test_base.gd"
## Oro, pociones y castigos: volver vivo guarda todo; morir pierde la bajada y una parte de lo guardado;
## la tienda cobra y respeta el máximo; el guardado ida y vuelta; el oro crece con el piso; el reparto en monedas.


func _initialize() -> void:
	var e: Dictionary = Progress.econ()
	_section("partida nueva")
	Progress.new_game()
	_check_eq(Progress.banked, int(e["oro_inicial"]), "oro inicial de data")
	_check_eq(Progress.potions, int(e["pociones_iniciales"]), "pociones iniciales de data")

	_section("volver vivo")
	Progress.banked = 100
	Progress.run_gold = 40
	_check_eq(Progress.bank_run(), 40, "suma lo de la bajada")
	_check_eq(Progress.banked, 140, "queda todo")
	_check_eq(Progress.run_gold, 0, "bajada en cero")

	_section("morir")
	Progress.run_gold = 30
	var lost: Dictionary = Progress.die()
	var expected_bank_loss: int = floori(140 * float(e["perdida_guardado"]))
	_check_eq(lost["run"], 30, "pierde todo lo de la bajada")
	_check_eq(lost["bank"], expected_bank_loss, "pierde una parte del guardado")
	_check_eq(Progress.banked, 140 - expected_bank_loss, "queda el resto")
	_check_eq(Progress.run_gold, 0, "bajada en cero")

	_section("tienda")
	Progress.banked = Progress.potion_price() * 2 - 1
	Progress.potions = 0
	_check(Progress.buy_potion(), "compra con oro suficiente")
	_check_eq(Progress.potions, 1, "suma una poción")
	_check(not Progress.buy_potion(), "sin oro suficiente no compra")
	Progress.banked = 9999
	Progress.potions = int(e["pociones_max"])
	_check(not Progress.buy_potion(), "con el máximo de pociones no compra")
	_check_eq(Progress.banked, 9999, "y no cobra")

	_section("guardado")
	Progress.banked = 77
	Progress.potions = 2
	Progress.deepest = 3
	var d: Dictionary = Progress.to_dict()
	Progress.new_game()
	Progress.from_dict(d)
	_check(Progress.banked == 77 and Progress.potions == 2 and Progress.deepest == 3, "oro, pociones y piso máximo vuelven")
	Progress.from_dict({"oro": -5, "pociones": 999})
	_check(Progress.banked == 0 and Progress.potions == int(e["pociones_max"]), "valores rotos se corrigen")

	_section("oro por piso y monedas")
	var cfg := {"gold": [10, 10]}
	_check_eq(Progress.gold_for(cfg, 1), 10, "piso 1: lo de data")
	_check(Progress.gold_for(cfg, 4) > 10, "más hondo, más oro")
	var parts: Array[int] = Coin.split(23, 6)
	_check_eq(parts.size(), 6, "hasta 6 monedas")
	_check_eq(parts.reduce(func(a: int, b: int) -> int: return a + b, 0), 23, "suman el total")
	_check_eq(Coin.split(0, 6).size(), 0, "sin oro, sin monedas")

	_section("desde el último portal")
	Progress.new_game()
	_check_eq(Progress.portal_start(4), 0, "sin portal: solo el piso 1")
	Progress.portal_floor = 2
	_check_eq(Progress.portal_start(4), 3, "volviste del 2: podés empezar en el 3")
	Progress.portal_floor = 4
	_check_eq(Progress.portal_start(4), 4, "nunca más hondo que el último piso")
	Progress.from_dict(Progress.to_dict())
	_check_eq(Progress.portal_floor, 4, "se guarda")
	_finish()
