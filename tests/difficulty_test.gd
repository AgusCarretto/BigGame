extends "res://tests/test_base.gd"
## R3.1 y R3.7a: la curva de dificultad (data/dificultad.json, docs/diseno/progresion.md §7). Con el equipo esperado de cada piso,
## todos sus enemigos caen en su rango de golpes para vencerlos y de daño que sacan; ninguna sala pone más enemigos a la
## vez que los del piso; la agresividad no baja de un piso al siguiente y ningún aviso queda más corto que aviso_min.
## También: el enemigo de un piso sale con esos números y los de CombatData no se tocan.

## Letras del plano que son enemigos (Main.ENEMY_IDS) y su id en data/enemies.json.
const LETTERS: Dictionary = {"E": "skeleton", "M": "bat", "B": "slime", "W": "capitan", "I": "reina", "g": "gusano", "w": "gusano_grande", "a": "arquero", "t": "gemelo", "j": "caballero", "k": "rey", "c": ""}


func _initialize() -> void:
	var d: Dictionary = Difficulty.data()
	var prev_ag: float = 0.0
	for n: int in range(1, 6):
		_section("piso %d" % n)
		var f: Dictionary = Difficulty.floor_cfg(n)
		_check(not f.is_empty(), "el piso tiene su curva")
		_check(float(f["agresividad"]) >= prev_ag, "la agresividad no baja (%.2f)" % float(f["agresividad"]))
		prev_ag = float(f["agresividad"])
		var plan := FloorPlan.load_floor("res://data/rooms/zona1/piso%d.json" % n)
		var ids: Dictionary = {}
		var most: int = 0
		var most_room: String = ""
		for r: Dictionary in plan.rooms:
			var first: int = 0
			for letter: String in LETTERS:
				var k: int = FloorPlan.letters(r, letter).size()
				first += k
				if k > 0 and LETTERS[letter] != "":
					ids[LETTERS[letter]] = true
			var waves: Array = [first]
			for w: Variant in r["cfg"].get("oleadas", []):
				waves.append((w as Array).size())
				for letter: Variant in w:
					if LETTERS.get(str(letter), "") != "":
						ids[LETTERS[str(letter)]] = true
			for size: int in waves:
				if size > most:
					most = size
					most_room = str(r["id"])
		for letter: String in (plan.data.get("sorteo", {}) as Dictionary):
			for other: String in plan.data["sorteo"][letter]:
				if LETTERS.get(other, "") != "":
					ids[LETTERS[other]] = true
		if n == 2:
			ids["babita"] = true
		_check(most <= int(f["simultaneos"]), "a lo sumo %d enemigos a la vez (el máximo es %d, en %s)" % [int(f["simultaneos"]), most, most_room])
		for id: String in ids:
			var cls: String = Difficulty.enemy_class(id)
			_check(cls != "", "%s tiene clase" % id)
			if cls == "":
				continue
			var hits: int = Difficulty.hits_to_kill(id, n)
			var hr: Array = d["golpes"][cls]
			_check(hits >= int(hr[0]) and hits <= int(hr[1]), "%s (%s): %d golpes, entre %d y %d" % [id, cls, hits, int(hr[0]), int(hr[1])])
			var q: int = Difficulty.damage_quarters(id, n)
			var dr: Array = d["dano"][cls]
			_check(q >= int(dr[0]) and q <= int(dr[1]), "%s: su golpe más fuerte saca %d cuartos, entre %d y %d" % [id, q, int(dr[0]), int(dr[1])])
			for k: String in Difficulty.scaled(CombatData.enemy(id), id, n):
				var v: Variant = Difficulty.scaled(CombatData.enemy(id), id, n)[k]
				if (k == "damage" or (k.ends_with("_dano") and not k in Difficulty.NOT_DAMAGE)) and (v is int or v is float):
					_check(int(v) % Hearts.QUARTER == 0, "%s.%s es de cuartos enteros (%d)" % [id, k, int(v)])
			var sc: Dictionary = Difficulty.scaled(CombatData.enemy(id), id, n)
			if sc.has("windup"):
				_check(float(sc["windup"]) >= float(d["aviso_min"]) - 0.001, "%s: el aviso dura %.2f s" % [id, float(sc["windup"])])

	_section("el enemigo de un piso sale con esos números")
	var base_hp: int = int(CombatData.enemy("skeleton")["max_hp"])
	var e: Enemy = load("res://game/enemies/skeleton.tscn").instantiate()
	e.floor_level = 5
	root.add_child(e)
	await process_frame
	_check_eq(e.get_health().max_hp, int(Difficulty.scaled(CombatData.enemy("skeleton"), "skeleton", 5)["max_hp"]), "el esqueleto del piso 5 tiene la vida del piso 5")
	_check_eq(int(CombatData.enemy("skeleton")["max_hp"]), base_hp, "y los números de data/enemies.json no cambian")
	e.queue_free()
	_finish()
