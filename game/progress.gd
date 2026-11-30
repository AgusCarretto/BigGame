class_name Progress
## Estado de la partida que sobrevive entre bajadas y se guarda (sección "partida" de Save): oro guardado,
## pociones y piso más profundo. El oro de la bajada (`run_gold`) se suma al guardado al volver por el portal y
## se pierde al morir, junto con una parte del guardado. Los números salen de data/economia.json.

const ECON_PATH: String = "res://data/economia.json"
const SAVE_SECTION: String = "partida"
const PROG_PATH: String = "res://data/progresion.json"

static var banked: int = 0
static var run_gold: int = 0
static var potions: int = 3
static var deepest: int = 0
## Piso más hondo desde el que se volvió vivo por el portal: la entrada deja empezar en el siguiente.
static var portal_floor: int = 0
## 0 = aldea; 1..N = piso de la mazmorra; -1 = sala de pruebas.
static var floor_number: int = 0

## Materiales guardados y los juntados en esta bajada (se guardan al volver, se pierden al morir): id → cantidad.
static var mats: Dictionary = {}
static var run_mats: Dictionary = {}
## Enemigos vencidos en la mazmorra por tipo (para los hitos) e hitos ya cobrados.
static var kills: Dictionary = {}
static var claimed: Array = []

static var _econ: Dictionary = {}
static var _prog: Dictionary = {}


static func econ() -> Dictionary:
	if _econ.is_empty():
		_econ = JSON.parse_string(FileAccess.get_file_as_string(ECON_PATH))
	return _econ


static func prog() -> Dictionary:
	if _prog.is_empty():
		_prog = JSON.parse_string(FileAccess.get_file_as_string(PROG_PATH))
	return _prog


static func new_game() -> void:
	mats = {}
	run_mats = {}
	kills = {}
	claimed = []
	banked = int(econ()["oro_inicial"])
	run_gold = 0
	potions = int(econ()["pociones_iniciales"])
	deepest = 0
	portal_floor = 0
	floor_number = 0


static func total_gold() -> int:
	return banked + run_gold


## Al volver vivo por el portal: todo el oro de la bajada queda.
static func bank_run() -> int:
	var got: int = run_gold
	banked += run_gold
	run_gold = 0
	for id: String in run_mats:
		mats[id] = int(mats.get(id, 0)) + int(run_mats[id])
	run_mats = {}
	return got


## Al morir: se pierde el oro de la bajada y una parte del guardado. Devuelve cuánto se perdió de cada uno.
static func die() -> Dictionary:
	var lost_bank: int = floori(banked * float(econ()["perdida_guardado"]))
	var lost := {"run": run_gold, "bank": lost_bank}
	banked -= lost_bank
	run_gold = 0
	run_mats = {}
	return lost


## Piso donde se puede empezar la bajada además del 1 (0 si todavía no hay portal).
static func portal_start(floors: int) -> int:
	var f: int = mini(portal_floor + 1, floors)
	return f if f > 1 else 0


static func reach(floor_n: int) -> void:
	deepest = maxi(deepest, floor_n)


static func potion_price() -> int:
	return int(econ()["precio_pocion"])


static func can_buy_potion() -> bool:
	return banked >= potion_price() and potions < int(econ()["pociones_max"])


static func buy_potion() -> bool:
	if not can_buy_potion():
		return false
	banked -= potion_price()
	potions += 1
	return true


## Oro que suelta un enemigo en un piso: su rango de data/enemies.json, más un extra por cada piso.
static func gold_for(enemy_cfg: Dictionary, floor_n: int) -> int:
	var r: Array = enemy_cfg.get("gold", [0, 0])
	var base: int = randi_range(int(r[0]), int(r[1]))
	return roundi(base * (1.0 + float(econ()["oro_extra_por_piso"]) * maxi(0, floor_n - 1)))


static func to_dict() -> Dictionary:
	return {"oro": banked, "pociones": potions, "piso_max": deepest, "portal": portal_floor, "materiales": mats.duplicate(), "muertes": kills.duplicate(), "hitos": claimed.duplicate()}


static func from_dict(d: Dictionary) -> void:
	banked = maxi(0, int(d.get("oro", banked)))
	potions = clampi(int(d.get("pociones", potions)), 0, int(econ()["pociones_max"]))
	deepest = maxi(0, int(d.get("piso_max", deepest)))
	portal_floor = maxi(0, int(d.get("portal", portal_floor)))
	mats = _counts(d.get("materiales", mats))
	kills = _counts(d.get("muertes", kills))
	claimed = (d.get("hitos", claimed) as Array).duplicate() if d.get("hitos", claimed) is Array else []


static func _counts(v: Variant) -> Dictionary:
	var out: Dictionary = {}
	if v is Dictionary:
		for k: Variant in v:
			out[str(k)] = maxi(0, int(v[k]))
	return out


# --- Materiales y anciano ---

## Material que suelta un enemigo ("" si no suelta nada esta vez).
static func material_drop(enemy_id: String) -> String:
	var b: Dictionary = prog()["botin"].get(enemy_id, {})
	if b.is_empty() or randf() >= float(b["prob"]):
		return ""
	return b["material"]


static func add_run_mat(id: String, n: int = 1) -> void:
	run_mats[id] = int(run_mats.get(id, 0)) + n


static func mat_count(id: String) -> int:
	return int(mats.get(id, 0))


static func mat_price(id: String) -> int:
	return int(prog()["materiales"][id]["precio"])


## Vende todos los guardados de ese material al anciano. Devuelve el oro que dio.
static func sell_mat(id: String) -> int:
	var got: int = mat_count(id) * mat_price(id)
	mats[id] = 0
	banked += got
	return got


static func add_kill(enemy_id: String) -> void:
	kills[enemy_id] = int(kills.get(enemy_id, 0)) + 1


static func milestone_done(m: Dictionary) -> bool:
	if m.has("matar"):
		return int(kills.get(m["matar"], 0)) >= int(m["cantidad"])
	if m.has("piso"):
		return deepest >= int(m["piso"])
	if m.has("jefe"):
		return int(kills.get(m["jefe"], 0)) >= 1
	return false


## Hitos cumplidos que el anciano todavía no pagó.
static func pending_milestones() -> Array:
	return (prog()["hitos"] as Array).filter(func(m: Dictionary) -> bool: return milestone_done(m) and not claimed.has(m["id"]))


## Cobra todos los hitos pendientes. Devuelve el oro.
static func claim_milestones() -> int:
	var got: int = 0
	for m: Dictionary in pending_milestones():
		got += int(m["premio"])
		claimed.append(m["id"])
	banked += got
	return got