class_name Incursion
## Una bajada desde la aldea (docs/decisiones-m4.md). Vive en Progress.incursion y se guarda con la partida.
## - Lo PERMANENTE (puzzles, puertas, atajos, llaves, cofres únicos, élites) está en DungeonState y no cambia.
## - Lo de la INCURSIÓN: los enemigos vencidos y los cofres comunes ya abiertos de cada piso, y la semilla que sortea
##   qué enemigo sale en cada lugar y qué trae cada cofre común. Dentro de la misma incursión, lo limpio sigue limpio
##   (aunque salgas de la sala o del piso). Bajar por la boca de la mazmorra empieza una incursión nueva.
## - La bolsa: lo que juntaste en esta incursión y no tenés puesto (materiales en Progress.run_mats, objetos con
##   "bolsa" en Progress.items y las pociones y pergaminos levantados, en "bolsa"). Se pierde al morir.

static func active() -> bool:
	return bool(Progress.incursion.get("activa", false))


## Bajada nueva desde la aldea: semilla nueva, nada vencido, nada abierto. Cierra el portal del pergamino.
static func start() -> void:
	var n: int = int(Progress.incursion.get("id", 0)) + 1
	Progress.incursion = {"activa": true, "id": n, "semilla": randi(), "pisos": {}, "lugar": "", "vida": 0, "revividas": 0, "bolsa": {}}
	Progress.portal = {}


static func id() -> int:
	return int(Progress.incursion.get("id", 0))


## Lugar de la mazmorra donde está el jugador ("" si está en la aldea). Sirve para retomar al abrir el juego.
static func place() -> String:
	return str(Progress.incursion.get("lugar", ""))


static func set_place(p: String, hp: int = 0) -> void:
	if active():
		Progress.incursion["lugar"] = p
		Progress.incursion["vida"] = hp


static func saved_hp() -> int:
	return int(Progress.incursion.get("vida", 0))


static func floor_data(p: String) -> Dictionary:
	if not Progress.incursion.get("pisos") is Dictionary:
		Progress.incursion["pisos"] = {}
	var pisos: Dictionary = Progress.incursion["pisos"]
	if not pisos.get(p) is Dictionary:
		pisos[p] = {}
	var d: Dictionary = pisos[p]
	for k: String in ["muertos", "cofres"]:
		if not d.get(k) is Array:
			d[k] = []
	if not d.get("salas") is Dictionary:
		d["salas"] = {}
	return d


## Cada enemigo del plano se reconoce por el lugar donde aparece.
static func enemy_key(pos: Vector2) -> String:
	return "%d,%d" % [roundi(pos.x), roundi(pos.y)]


static func is_dead(p: String, key: String) -> bool:
	return active() and (floor_data(p)["muertos"] as Array).has(key)


## `room`: la sala donde estaba (para devolverle sus enemigos si se cerró el juego en medio de esa pelea).
static func mark_dead(p: String, key: String, room: String = "") -> void:
	if active() and key != "" and not is_dead(p, key):
		(floor_data(p)["muertos"] as Array).append(key)
		(floor_data(p)["salas"] as Dictionary)[key] = room


## La pelea en curso al guardar: el piso y la sala con enemigos vivos ("" si no hay pelea).
static func set_fight(p: String, room: String) -> void:
	if active():
		Progress.incursion["pelea"] = {"piso": p, "sala": room} if room != "" else {}


static func fight() -> Dictionary:
	var f: Variant = Progress.incursion.get("pelea", {})
	return f if f is Dictionary else {}


## Al abrir el juego en medio de una pelea: los enemigos de esa sala vuelven todos (la pelea no cuenta como hecha).
## Devuelve cuántos vuelven.
static func reset_fight() -> int:
	var f: Dictionary = fight()
	Progress.incursion["pelea"] = {}
	if not active() or f.is_empty():
		return 0
	var d: Dictionary = floor_data(str(f["piso"]))
	var back: Array = (d["muertos"] as Array).filter(func(k: Variant) -> bool: return str((d["salas"] as Dictionary).get(k, "")) == str(f["sala"]))
	for k: Variant in back:
		(d["muertos"] as Array).erase(k)
		(d["salas"] as Dictionary).erase(k)
	return back.size()


static func chest_taken(p: String, cid: String) -> bool:
	return active() and (floor_data(p)["cofres"] as Array).has(cid)


static func take_chest(p: String, cid: String) -> void:
	if active() and not chest_taken(p, cid):
		(floor_data(p)["cofres"] as Array).append(cid)


## Generador propio de un sorteo: el mismo lugar, en la misma incursión, sale siempre igual.
static func rng(p: String, salt: String) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash([int(Progress.incursion.get("semilla", 0)), p, salt])
	return r


## Qué enemigo sale en un lugar: la letra del plano o una de su tabla de sorteo ({"E": {"E": 4, "B": 1}}).
static func pick(p: String, key: String, letter: String, table: Dictionary) -> String:
	var opts: Variant = table.get(letter)
	if not active() or not opts is Dictionary or (opts as Dictionary).is_empty():
		return letter
	var total: float = 0.0
	for k: String in opts:
		total += float(opts[k])
	var roll: float = rng(p, "enemigo:" + key).randf() * total
	for k: String in opts:
		roll -= float(opts[k])
		if roll < 0.0:
			return k
	return letter


## Lo que trae un cofre común en esta incursión: {"oro", "pocion", "pergamino", "material"}.
static func chest_loot(p: String, cid: String, base_gold: int, floor_n: int) -> Dictionary:
	var cfg: Dictionary = Progress.econ()["cofre_comun"]
	var r: RandomNumberGenerator = rng(p, "cofre:" + cid)
	var range_: Array = cfg["oro"]
	var gold: int = base_gold + r.randi_range(int(range_[0]), int(range_[1])) - int(range_[0])
	gold = roundi(gold * (1.0 + float(Progress.econ()["oro_extra_por_piso"]) * maxi(0, floor_n - 1)))
	var mats: Array = (Progress.prog()["materiales"] as Dictionary).keys()
	var out: Dictionary = {
		"oro": gold,
		"pocion": r.randf() < float(cfg["pocion"]),
		"pergamino": r.randf() < float(cfg["pergamino"]),
		"material": mats[r.randi() % mats.size()] if r.randf() < float(cfg["material"]) else "",
	}
	# M5.2: con la bolsa, a veces bombas (el sorteo va al final: no cambia lo de antes).
	var nb: Array = Progress.econ()["bombas"]["cofre"]
	var roll: float = r.randf()
	var n: int = r.randi_range(int(nb[0]), int(nb[1]))
	out["bombas"] = n if Progress.has_bombs() and roll < float(cfg.get("bombas", 0.0)) else 0
	return out


# --- Bolsa ---

static func bag() -> Dictionary:
	if not Progress.incursion.get("bolsa") is Dictionary:
		Progress.incursion["bolsa"] = {}
	return Progress.incursion["bolsa"]


## Una poción o un pergamino levantado en la mazmorra: queda en la bolsa hasta volver.
static func add_to_bag(kind: String, n: int = 1) -> void:
	bag()[kind] = int(bag().get(kind, 0)) + n


static func bag_count(kind: String) -> int:
	return int(bag().get(kind, 0)) if active() else 0


## Cuántas cosas están en riesgo (para la pantalla de muerte).
static func bag_size() -> int:
	var n: int = 0
	for id: String in Progress.run_mats:
		n += int(Progress.run_mats[id])
	for i: int in Progress.items.size():
		if Progress.is_bag_item(i) and not Progress.is_equipped(i):
			n += 1
	n += mini(bag_count("pocion"), Progress.potions) + mini(bag_count("pergamino"), Progress.scrolls)
	return n


# --- Volver y morir ---

## Lo que lleva encima pasa a ser suyo (en la aldea ya no corre riesgo). La incursión sigue (portal) o termina.
static func bank_bag() -> int:
	Progress.incursion["bolsa"] = {}
	for it: Dictionary in Progress.items:
		it.erase("bolsa")
	return Progress.bank_run()


## Volver a pie o por un portal de salida: se guarda todo y la incursión termina.
static func finish_safe() -> int:
	var got: int = bank_bag()
	end()
	return got


## Morir y volver a la aldea: se pierde la bolsa y una parte del oro que llevás encima. La incursión termina.
static func lose() -> Dictionary:
	var lost: Dictionary = Progress.die(bag_count("pocion"), bag_count("pergamino"))
	end()
	return lost


static func end() -> void:
	Progress.incursion["activa"] = false
	Progress.incursion["lugar"] = ""
	Progress.incursion["bolsa"] = {}
	Progress.incursion["bendiciones"] = []
	Progress.portal = {}


# --- Revivir ---

static func revives() -> int:
	return int(Progress.incursion.get("revividas", 0))


## Base alta más un extra por piso; cada vez que reviviste en esta bajada lo multiplica.
static func revive_cost(floor_n: int) -> int:
	var c: Dictionary = Progress.econ()["revivir"]
	var base: float = float(c["base"]) + float(c["por_piso"]) * maxi(1, floor_n)
	return roundi(base * pow(float(c["factor_repetido"]), revives()))


static func can_revive(floor_n: int) -> bool:
	return Progress.total_gold() >= revive_cost(floor_n)


## Paga con el oro que llevás encima (primero el juntado en la bajada). False si no alcanza.
static func revive(floor_n: int) -> bool:
	var cost: int = revive_cost(floor_n)
	if Progress.total_gold() < cost:
		return false
	var from_run: int = mini(cost, Progress.run_gold)
	Progress.run_gold -= from_run
	Progress.banked -= cost - from_run
	Progress.incursion["revividas"] = revives() + 1
	return true
