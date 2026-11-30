class_name Progress
## Estado de la partida que sobrevive entre bajadas y se guarda (sección "partida" de Save): oro guardado,
## pociones y piso más profundo. El oro de la bajada (`run_gold`) se suma al guardado al volver por el portal y
## se pierde al morir, junto con una parte del guardado. Los números salen de data/economia.json.

const ECON_PATH: String = "res://data/economia.json"
const SAVE_SECTION: String = "partida"

static var banked: int = 0
static var run_gold: int = 0
static var potions: int = 3
static var deepest: int = 0
## Piso más hondo desde el que se volvió vivo por el portal: la entrada deja empezar en el siguiente.
static var portal_floor: int = 0
## 0 = aldea; 1..N = piso de la mazmorra; -1 = sala de pruebas.
static var floor_number: int = 0

static var _econ: Dictionary = {}


static func econ() -> Dictionary:
	if _econ.is_empty():
		_econ = JSON.parse_string(FileAccess.get_file_as_string(ECON_PATH))
	return _econ


static func new_game() -> void:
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
	return got


## Al morir: se pierde el oro de la bajada y una parte del guardado. Devuelve cuánto se perdió de cada uno.
static func die() -> Dictionary:
	var lost_bank: int = floori(banked * float(econ()["perdida_guardado"]))
	var lost := {"run": run_gold, "bank": lost_bank}
	banked -= lost_bank
	run_gold = 0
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
	return {"oro": banked, "pociones": potions, "piso_max": deepest, "portal": portal_floor}


static func from_dict(d: Dictionary) -> void:
	banked = maxi(0, int(d.get("oro", banked)))
	potions = clampi(int(d.get("pociones", potions)), 0, int(econ()["pociones_max"]))
	deepest = maxi(0, int(d.get("piso_max", deepest)))
	portal_floor = maxi(0, int(d.get("portal", portal_floor)))
