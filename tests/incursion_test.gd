extends "res://tests/test_base.gd"
## Reglas de bajada (hito M4) sin escena: lo permanente y lo de la incursión, la bolsa, morir, revivir, el cofre de
## guardado y las zonas.


func _initialize() -> void:
	var e: Dictionary = Progress.econ()

	_section("incursión: lo permanente queda y lo de la incursión se vuelve a sortear")
	Progress.new_game()
	Incursion.start()
	var first_id: int = Incursion.id()
	_check(Incursion.active(), "bajar empieza una incursión")
	Incursion.mark_dead("zona1_piso1", "100,200")
	Incursion.take_chest("zona1_piso1", "eco:0")
	DungeonState.set_open("zona1_piso1", "2,1,N")
	DungeonState.set_cleared("zona1_piso1", "babas")
	DungeonState.open_chest("zona1_piso1", "placas:0")
	_check(Incursion.is_dead("zona1_piso1", "100,200"), "en la misma incursión el enemigo vencido sigue vencido")
	_check(Incursion.chest_taken("zona1_piso1", "eco:0"), "y el cofre común sigue abierto")
	Incursion.set_place("zona1_piso1", 40)
	Progress.from_dict(Progress.to_dict())
	_check(Incursion.is_dead("zona1_piso1", "100,200") and Incursion.place() == "zona1_piso1" and Incursion.saved_hp() == 40, "la incursión sobrevive a guardar y cargar")
	Incursion.finish_safe()
	Incursion.start()
	_check(Incursion.id() == first_id + 1, "otra bajada es otra incursión")
	_check(not Incursion.is_dead("zona1_piso1", "100,200"), "los enemigos vuelven")
	_check(not Incursion.chest_taken("zona1_piso1", "eco:0"), "los cofres comunes se vuelven a abrir")
	_check(DungeonState.is_open("zona1_piso1", "2,1,N") and DungeonState.is_cleared("zona1_piso1", "babas") and DungeonState.chest_opened("zona1_piso1", "placas:0"), "lo permanente (puertas, salas limpias, cofres únicos) queda")
	# El sorteo: la misma incursión da siempre lo mismo; otra puede dar distinto.
	var table: Dictionary = {"E": {"E": 1, "B": 1, "M": 1}}
	var picks: Array = []
	for k: int in 30:
		picks.append(Incursion.pick("zona1_piso1", str(k), "E", table))
	var again: Array = []
	for k: int in 30:
		again.append(Incursion.pick("zona1_piso1", str(k), "E", table))
	_check(picks == again, "el sorteo es estable dentro de la incursión")
	_check(picks.has("E") and picks.has("B") and picks.has("M"), "y reparte entre las opciones de la tabla")
	var differs: bool = false
	for t: int in 5:
		Incursion.start()
		var other: Array = []
		for k: int in 30:
			other.append(Incursion.pick("zona1_piso1", str(k), "E", table))
		differs = differs or other != picks
	_check(differs, "otra incursión sortea otros enemigos")
	_check_eq(Incursion.pick("zona1_piso1", "1", "W", table), "W", "lo que no está en la tabla no cambia")
	var loot: Dictionary = Incursion.chest_loot("zona1_piso1", "eco:0", 30, 1)
	_check(int(loot["oro"]) >= 30, "el cofre común trae al menos su oro base (%d)" % int(loot["oro"]))
	_check(loot == Incursion.chest_loot("zona1_piso1", "eco:0", 30, 1), "y lo mismo dentro de la incursión")

	_section("muerte: se pierde la bolsa y una parte del oro; el equipo y el cofre quedan")
	Progress.new_game()
	Progress.banked = 200
	Progress.mats = {"hueso": 4}
	Progress.storage["oro"] = 500
	Progress.storage["materiales"] = {"ala": 2}
	Incursion.start()
	Progress.run_gold = 100
	Progress.add_run_mat("hueso", 3)
	var bag_sword: int = Progress.add_item("espada_osea", true)
	var bag_armor: int = Progress.add_item("jubon", true)
	Progress.equip(bag_armor)
	var worn_weapon: Dictionary = Progress.equipped_item("arma")
	Progress.potions = 3
	Progress.scrolls = 1
	Progress.bombs = 4
	# R3.11b: en riesgo solo lo juntado en esta bajada (las pociones, los pergaminos y las bombas no se pierden).
	_check_eq(Incursion.bag_size(), 3 + 1, "en riesgo: 3 huesos y la espada sin poner")
	_check(Progress.is_bag_item(bag_sword), "lo levantado en la incursión es de la bolsa")
	var lost: Dictionary = Incursion.lose()
	var expect: int = floori(100 * float(e["perdida_oro"]))
	_check_eq(lost["oro"], expect, "pierde el %d%% del oro de la bajada (%d de 100)" % [roundi(float(e["perdida_oro"]) * 100), expect])
	_check_eq(Progress.banked, 200 + 100 - expect, "el oro guardado en la aldea queda entero")
	_check_eq(Progress.run_mats.size(), 0, "pierde los materiales de la bolsa")
	_check_eq(Progress.mat_count("hueso"), 4, "los materiales de antes quedan")
	_check(not Progress.items.any(func(it: Dictionary) -> bool: return it["id"] == "espada_osea"), "pierde el objeto que no tenía puesto")
	_check(Progress.items.any(func(it: Dictionary) -> bool: return it["id"] == "jubon"), "el objeto que se puso no se pierde")
	_check_eq(Progress.equipped_item("arma"), worn_weapon, "el arma puesta sigue puesta")
	_check_eq(Progress.equipped_item("armadura")["id"], "jubon", "y la armadura también")
	_check(Progress.potions == 3 and Progress.scrolls == 1 and Progress.bombs == 4, "las pociones, el pergamino y las bombas no se pierden")
	_check(not lost.has("pociones") and not lost.has("pergaminos"), "y no figuran entre lo perdido")
	_check(Storage.gold() == 500 and Storage.mat("ala") == 2, "el cofre de guardado no se toca")
	_check(not Incursion.active(), "la incursión termina")

	_section("volver a salvo: la bolsa pasa a ser tuya")
	Progress.new_game()
	Incursion.start()
	Progress.run_gold = 40
	Progress.add_run_mat("ala", 2)
	var it_i: int = Progress.add_item("espada_osea", true)
	_check_eq(Incursion.finish_safe(), 40, "suma el oro de la bajada")
	_check(not Progress.is_bag_item(it_i) and Progress.mat_count("ala") == 2, "objetos y materiales quedan")
	_check_eq(Incursion.bag_size(), 0, "nada en riesgo")
	_check(not Incursion.active(), "y la incursión termina")

	_section("revivir")
	Progress.new_game()
	Incursion.start()
	var c: Dictionary = e["revivir"]
	var cost1: int = roundi(float(c["base"]) + float(c["por_piso"]) * 1)
	_check_eq(Incursion.revive_cost(1), cost1, "piso 1: base + extra por piso (%d)" % cost1)
	_check(Incursion.revive_cost(3) > cost1, "más hondo, más caro")
	Progress.banked = cost1 - 11
	Progress.run_gold = 10
	_check(not Incursion.can_revive(1), "sin oro suficiente no deja")
	_check(not Incursion.revive(1), "ni cobra")
	_check(Progress.banked == cost1 - 11 and Progress.run_gold == 10, "el oro queda igual")
	Progress.run_gold = 11
	_check(Incursion.revive(1), "con lo justo revive")
	_check_eq(Progress.total_gold(), 0, "descuenta el costo exacto")
	_check_eq(Incursion.revive_cost(1), roundi(cost1 * float(c["factor_repetido"])), "revivir otra vez en la misma bajada cuesta más")
	Incursion.start()
	_check_eq(Incursion.revive_cost(1), cost1, "en una bajada nueva vuelve al precio base")

	_section("cofre de guardado")
	Progress.new_game()
	Progress.banked = 120
	Progress.mats = {"hueso": 5}
	Progress.potions = 3
	Progress.scrolls = 2
	var spare: int = Progress.add_item("espada_osea")
	_check_eq(Storage.deposit_gold(80), 80, "guarda oro")
	_check_eq(Storage.deposit_gold(999), 40, "como mucho lo que lleva")
	_check(Progress.banked == 0 and Storage.gold() == 120, "el oro pasa al cofre")
	_check_eq(Storage.withdraw_gold(20), 20, "y se saca")
	_check_eq(Storage.deposit_mat("hueso", 3), 3, "guarda materiales")
	_check(Storage.deposit_item(spare), "guarda un objeto")
	_check(not Storage.deposit_item(int(Progress.equipped["arma"])), "lo puesto no se guarda")
	_check_eq(Storage.deposit("pociones", 2), 2, "guarda pociones")
	_check_eq(Storage.deposit("pergaminos", 5), 2, "y pergaminos (los que tiene)")
	Progress.from_dict(Progress.to_dict())
	_check(Storage.gold() == 100 and Storage.mat("hueso") == 3 and Storage.items().size() == 1 and Storage.count("pociones") == 2 and Storage.count("pergaminos") == 2, "el cofre persiste al guardar y cargar")
	_check(Progress.banked == 20 and Progress.mat_count("hueso") == 2 and Progress.potions == 1, "y lo que lleva encima también")
	Progress.potions = int(e["pociones_max"]) - 1
	_check_eq(Storage.withdraw("pociones", 2), 1, "no saca más pociones de las que puede llevar")
	_check(Storage.withdraw_item(0) and Storage.items().is_empty(), "saca el objeto")
	_check(Progress.items.any(func(it: Dictionary) -> bool: return it["id"] == "espada_osea"), "y vuelve a lo que lleva")
	Progress.from_dict({"v": Progress.PARTIDA_V, "guardado": {"oro": -3, "objetos": [{"id": "nada"}], "materiales": {"hueso": -1}}})
	_check(Storage.gold() == 0 and Storage.items().is_empty() and Storage.mat("hueso") == 0, "un cofre roto se corrige")

	_section("zonas: solo las alcanzadas")
	Zones.set_data([
		{"id": 1, "nombre": "Z1", "piso_inicio": 1, "pisos": 5},
		{"id": 2, "nombre": "Z2", "piso_inicio": 6, "pisos": 5},
		{"id": 3, "nombre": "Z3", "piso_inicio": 11, "pisos": 5},
	])
	Progress.new_game()
	_check_eq(Zones.unlocked().map(func(z: Dictionary) -> int: return int(z["id"])), [1], "al principio, solo la zona 1")
	_check_eq(Zones.on_boss_defeated(3), 0, "un piso del medio no abre nada")
	_check_eq(Zones.on_boss_defeated(5), 2, "el jefe del piso 5 abre la zona 2")
	_check_eq(Zones.unlocked().map(func(z: Dictionary) -> int: return int(z["piso_inicio"])), [1, 6], "la 2 empieza en el piso 6")
	Progress.from_dict(Progress.to_dict())
	_check_eq(Zones.unlocked().size(), 2, "las zonas alcanzadas se guardan")
	_check_eq(Zones.on_boss_defeated(15), 0, "la 3 no se abre sin pasar por la 2")
	_check_eq(Zones.on_boss_defeated(10), 3, "el jefe del 10 abre la 3")
	_check_eq(Zones.of_floor(7), 2, "el piso 7 es de la zona 2")
	Zones.set_data([])
	_check_eq(Zones.all().size(), 1, "con los datos del juego hay una sola zona")
	_finish()
