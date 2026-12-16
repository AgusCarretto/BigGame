extends "res://tests/test_base.gd"
## R3.8a: la herrería no cobra nada que no dé algo, y lo que pide se puede juntar.
## - Cada mejora de cada espada suma daño; la coraza no tiene mejoras (sube de tier con la forja) y cada tier resta más.
## - Lo que se espera tener al llegar a cada piso (data/dificultad.json → equipo: mejora y defensa) se paga con lo que
##   dan los pisos anteriores recorridos una vez: oro de los enemigos (promedio, con el extra por piso) y de los cofres
##   comunes, y materiales de los enemigos (prob. de data/progresion.json → botin). Sin contar vasijas, ventas ni
##   encargos, que suman más. Imprime la tabla (docs/decisiones-r3.8.md la copia).


func _initialize() -> void:
	var prog: Dictionary = Progress.prog()
	_section("nada se cobra sin dar algo")
	for id: String in prog["objetos"]:
		var d: Dictionary = prog["objetos"][id]
		if str(d["ranura"]) != "arma":
			continue
		var levels: int = (prog["herreria"]["arma"] as Array).size() + 1
		var ok: bool = true
		for lv: int in levels:
			var a: int = int(Progress.item_stats({"id": id, "nivel": lv})["dano"])
			var b: int = int(Progress.item_stats({"id": id, "nivel": lv + 1})["dano"])
			ok = ok and b > a
		_check(ok, "%s: cada mejora (+1 a +%d) suma daño" % [id, levels])
	_check(not (prog["herreria"] as Dictionary).has("armadura") and not (prog["herreria"]["sexto"] as Dictionary).has("armadura"), "la coraza no tiene mejoras (sin niveles vacíos)")
	Progress.new_game()
	_check(Progress.upgrade_cost("armadura").is_empty(), "y la herrería no le cobra ninguna")
	var prev: int = int(Progress.item_stats(Progress.equipped_item("armadura"))["defensa"])
	for f: Dictionary in prog["forja"]["coraza"]:
		var q: int = int(Progress.item_def(str(f["objeto"]))["defensa"])
		_check(q > prev, "forjar %s resta más (%d → %d cuartos)" % [f["objeto"], prev, q])
		prev = q

	_section("lo que pide se junta en los pisos de antes")
	var dif: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/dificultad.json"))["pisos"]
	var have: Dictionary = {"oro": 0.0}
	var spent: Dictionary = {"oro": 0.0}
	var level: int = 0
	var armor_tier: int = 0
	print("  piso | llega con | junta en el piso (oro, hueso, ala, gelatina) | gasta hasta acá | sobra")
	for n: int in range(1, 6):
		var want: Dictionary = dif[str(n)]["equipo"]
		# Lo que se espera al llegar al piso n: mejoras de la espada y tier de la coraza (por su defensa).
		while level < int(want["mejora"]):
			_spend(spent, prog["herreria"]["arma"][level])
			level += 1
		while armor_tier < (prog["forja"]["coraza"] as Array).size() and int(Progress.item_def(str(prog["forja"]["coraza"][armor_tier]["objeto"]))["defensa"]) <= int(want["defensa"]):
			_spend(spent, prog["forja"]["coraza"][armor_tier])
			armor_tier += 1
		var short: Array[String] = []
		for k: String in spent:
			if float(spent[k]) > float(have.get(k, 0.0)) + 0.001:
				short.append("%s %.0f/%.0f" % [k, float(have.get(k, 0.0)), float(spent[k])])
		_check(short.is_empty(), "al llegar al piso %d (espada +%d, defensa %d) ya se pudo pagar%s" % [n, level, int(want["defensa"]), "" if short.is_empty() else ": falta " + ", ".join(short)])
		var got: Dictionary = _floor_loot(n)
		for k: String in got:
			have[k] = float(have.get(k, 0.0)) + float(got[k])
		print("  %d | +%d, %d/4 | %.0f, %.0f, %.0f, %.0f | %.0f oro | %.0f oro" % [n, level, int(want["defensa"]), got.get("oro", 0.0), got.get("hueso", 0.0), got.get("ala", 0.0), got.get("gelatina", 0.0), spent["oro"], float(have["oro"]) - float(spent["oro"])])
	# El jefe del piso 5 se espera con la Coraza Honda (se forja con la placa del Caballero, del mismo piso).
	var boss: Dictionary = dif["5"].get("equipo_jefe", {})
	if not boss.is_empty():
		while level < int(boss["mejora"]):
			_spend(spent, prog["herreria"]["arma"][level])
			level += 1
		while armor_tier < (prog["forja"]["coraza"] as Array).size() and int(Progress.item_def(str(prog["forja"]["coraza"][armor_tier]["objeto"]))["defensa"]) <= int(boss["defensa"]):
			_spend(spent, prog["forja"]["coraza"][armor_tier])
			armor_tier += 1
		var short: Array[String] = []
		for k: String in spent:
			if float(spent[k]) > float(have.get(k, 0.0)) + 0.001:
				short.append("%s %.0f/%.0f" % [k, float(have.get(k, 0.0)), float(spent[k])])
		_check(short.is_empty(), "y para el Rey (espada +%d, defensa %d), con los cinco pisos%s" % [level, int(boss["defensa"]), "" if short.is_empty() else ": falta " + ", ".join(short)])
		print("  sobra para el Rey: %s" % str(have.keys().map(func(k: String) -> String: return "%s %.0f" % [k, float(have[k]) - float(spent.get(k, 0.0))])))
	_finish()


## Suma un costo ({oro, materiales}) a lo gastado. Los materiales de élite (la placa, el cristal) los da su élite.
func _spend(spent: Dictionary, cost: Dictionary) -> void:
	spent["oro"] = float(spent["oro"]) + int(cost["oro"])
	for id: String in cost.get("materiales", {}):
		if bool(Progress.prog()["materiales"][id].get("elite", false)):
			continue
		spent[id] = float(spent.get(id, 0.0)) + int(cost["materiales"][id])


## Lo que da el piso n recorrido una vez: los enemigos de las letras y de las oleadas, y los cofres comunes.
func _floor_loot(n: int) -> Dictionary:
	var plan := FloorPlan.load_floor("res://data/rooms/zona1/piso%d.json" % n)
	var out: Dictionary = {"oro": 0.0}
	var econ: Dictionary = Progress.econ()
	var botin: Dictionary = Progress.prog()["botin"]
	var extra: float = 1.0 + float(econ["oro_extra_por_piso"]) * (n - 1)
	for r: Dictionary in plan.rooms:
		var letters: Array = []
		for letter: String in Main.ENEMY_IDS:
			for _c: Vector2i in FloorPlan.letters(r, letter):
				letters.append(letter)
		for wave: Variant in r["cfg"].get("oleadas", []):
			if wave is Array:
				letters.append_array(wave)
		for letter: Variant in letters:
			var id: String = str(Main.ENEMY_IDS.get(str(letter), ""))
			if id == "":
				continue
			var g: Array = CombatData.enemy(id).get("gold", [0, 0])
			out["oro"] = float(out["oro"]) + (int(g[0]) + int(g[1])) / 2.0 * extra
			if botin.has(id) and not bool(Progress.prog()["materiales"].get(str(botin[id]["material"]), {}).get("elite", false)):
				var m: String = str(botin[id]["material"])
				out[m] = float(out.get(m, 0.0)) + float(botin[id]["prob"])
		for c: Dictionary in r["cfg"].get("cofres", []):
			if bool(c.get("comun", false)):
				out["oro"] = float(out["oro"]) + (int(econ["cofre_comun"]["oro"][0]) + int(econ["cofre_comun"]["oro"][1])) / 2.0
			elif str(c["contenido"]) == "oro":
				out["oro"] = float(out["oro"]) + int(c.get("cantidad", 0))
	return out
