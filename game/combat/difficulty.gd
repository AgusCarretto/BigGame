class_name Difficulty
## R3.1: la curva de dificultad por piso (data/dificultad.json, docs/diseno/progresion.md §7). Cada piso multiplica la
## vida y el daño de sus enemigos (aparte los élites y el jefe) y acorta sus avisos y esperas (agresividad). También
## calcula, con el equipo esperado del piso, cuántos golpes hacen falta y cuánto saca un golpe (para el test).

const PATH: String = "res://data/dificultad.json"
## Claves con "_dano" que no son daño (un multiplicador).
const NOT_DAMAGE: Array[String] = ["aturdido_dano"]

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	return _data


static func floor_cfg(n: int) -> Dictionary:
	return data()["pisos"].get(str(n), {})


static func enemy_class(id: String) -> String:
	return str(data()["clases"].get(id, ""))


static func is_elite(id: String) -> bool:
	return enemy_class(id) in ["elite", "elite_doble", "jefe"]


## Los números de un enemigo en el piso n (una copia: nunca toca los de CombatData). Sin piso o sin clase, iguales.
static func scaled(cfg: Dictionary, id: String, n: int) -> Dictionary:
	var f: Dictionary = floor_cfg(n)
	if f.is_empty() or enemy_class(id) == "" or cfg.is_empty():
		return cfg
	var out: Dictionary = cfg.duplicate(true)
	var elite: bool = is_elite(id)
	var hp_k: float = float(f["vida_elite" if elite else "vida"])
	var dmg_k: float = float(f["dano_elite" if elite else "dano"])
	var ag: float = float(f["agresividad"])
	for k: String in out:
		if not (out[k] is float or out[k] is int):
			continue
		if k == "max_hp":
			out[k] = maxi(1, roundi(float(out[k]) * hp_k))
		elif k == "damage" or (k.ends_with("_dano") and not k in NOT_DAMAGE):
			out[k] = maxi(1, roundi(float(out[k]) * dmg_k))
		elif k == "windup" or k == "cooldown":
			out[k] = maxf(float(data()["aviso_min"]) if k == "windup" else 0.0, float(out[k]) / ag)
	return out


## Lo que saca en promedio un golpe del combo con el equipo esperado del piso (cada tajo del combo suma el daño del
## arma; el segundo pega dos veces).
static func expected_hit(n: int) -> float:
	var eq: Dictionary = floor_cfg(n)["equipo"]
	var sword: Dictionary = {}
	for id: String in Progress.prog()["objetos"]:
		var d: Dictionary = Progress.prog()["objetos"][id]
		if str(d.get("linea", "")) == "espada" and int(d.get("tier", -1)) == int(eq["espada"]):
			sword = d
	var bonus: float = float(sword.get("dano", 0)) + float(sword.get("dano_por_nivel", 0)) * float(eq["mejora"])
	var total: float = 0.0
	var hits: int = 0
	for st: Dictionary in CombatData.player()["attack"]["steps"]:
		var times: int = (st["active"] as Array).size()
		total += (float(st["damage"]) + bonus) * times
		hits += times
	return total / hits * float(eq["fuerza"])


static func hits_to_kill(id: String, n: int) -> int:
	var cfg: Dictionary = scaled(CombatData.enemy(id), id, n)
	return ceili(float(cfg["max_hp"]) / expected_hit(n))


## El golpe más fuerte del enemigo en el piso, menos la defensa esperada, en % de la vida esperada.
static func damage_pct(id: String, n: int) -> float:
	var cfg: Dictionary = scaled(CombatData.enemy(id), id, n)
	var eq: Dictionary = floor_cfg(n)["equipo"]
	var top: int = 0
	for k: String in cfg:
		if (k == "damage" or (k.ends_with("_dano") and not k in NOT_DAMAGE)) and (cfg[k] is float or cfg[k] is int):
			top = maxi(top, int(cfg[k]))
	return maxf(1.0, top - float(eq["defensa"])) / float(eq["vida"]) * 100.0
