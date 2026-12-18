class_name EntryPreload
extends RefCounted
## R3.11b: entrar a la casa al terminar el prólogo trababa ~1,2 s en la web. Casi todo era cargar unas 70 texturas
## chicas (los muebles de la casa, sus mapas de normales y las hojas del personaje) en el mismo cuadro en que se arma
## Main. Ahora Boot las carga de a poco mientras se ven el último plano y el logo (`step`: un rato por cuadro, como
## mucho BUDGET_MS) y quedan en la caché hasta que Main arma ese lugar (`release`). Son las mismas que la casa carga
## igual un instante después: la memoria no sube, solo se adelanta.
## La lista está en data/precarga.json: la genera tools/precarga.gd y tests/entry_preload_test.gd avisa si quedó vieja.

const LIST_PATH: String = "res://data/precarga.json"
## Lo que puede tardar `step` en un cuadro (ms): siempre carga al menos una.
const BUDGET_MS: float = 6.0

static var _place: String = ""
static var _queue: PackedStringArray = []
static var _held: Array[Resource] = []


## Lo que se precarga para entrar a `place` ("casa").
static func paths(place: String) -> PackedStringArray:
	if not FileAccess.file_exists(LIST_PATH):
		return PackedStringArray()
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(LIST_PATH))
	if not (data is Dictionary):
		return PackedStringArray()
	return PackedStringArray((data as Dictionary).get(place, []))


## Empieza a precargar lo de `place` (una sola vez: si ya empezó, no hace nada).
static func start(place: String) -> void:
	if _place == place:
		return
	release()
	_place = place
	for p: String in paths(place):
		if ResourceLoader.exists(p) and not ResourceLoader.has_cached(p):
			_queue.append(p)


## Carga lo que entre en BUDGET_MS (al menos una).
static func step() -> void:
	var t0: int = Time.get_ticks_usec()
	while not _queue.is_empty():
		var p: String = _queue[0]
		_queue.remove_at(0)
		var r: Resource = load(p)
		if r:
			_held.append(r)
		if (Time.get_ticks_usec() - t0) / 1000.0 >= BUDGET_MS:
			return


## El lugar que se está precargando ("" si nada).
static func place() -> String:
	return _place


static func pending() -> int:
	return _queue.size()


static func held() -> int:
	return _held.size()


## Suelta lo precargado (Main ya armó el lugar y lo usa, o se va a otro): lo que no use nadie sale de la memoria.
static func release() -> void:
	_place = ""
	_queue.clear()
	_held.clear()
