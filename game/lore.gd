class_name Lore
## R3.8c: lo que se lee en la mazmorra (data/lecturas.json): inscripciones de los fundadores y notas de los que bajaron
## después. Lo leído queda en Progress.lore (Diario > Notas) y, con todo leído y la zona 1 terminada, Elías tiene una
## línea nueva (Main.talk).

const PATH: String = "res://data/lecturas.json"

static var _cache: Dictionary = {}


static func data() -> Dictionary:
	if _cache.is_empty():
		_cache = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	return _cache


## Las lecturas de un piso, en orden.
static func of_floor(n: int) -> Array:
	return data()["pisos"].get(str(n), [])


## Los pisos que tienen lecturas, en orden.
static func floors() -> Array[int]:
	var out: Array[int] = []
	for k: String in data()["pisos"]:
		out.append(int(k))
	out.sort()
	return out


static func all() -> Array:
	var out: Array = []
	for n: int in floors():
		out.append_array(of_floor(n))
	return out


static func find(id: String) -> Dictionary:
	for e: Dictionary in all():
		if e["id"] == id:
			return e
	return {}


static func is_read(id: String) -> bool:
	return Progress.lore.has(id)


## Marca una lectura como leída. Devuelve si era nueva.
static func mark(id: String) -> bool:
	if find(id).is_empty() or Progress.lore.has(id):
		return false
	Progress.lore.append(id)
	return true


static func read_count() -> int:
	var n: int = 0
	for e: Dictionary in all():
		if Progress.lore.has(e["id"]):
			n += 1
	return n


static func all_read() -> bool:
	return read_count() == all().size()


## Quién habla: la clave del tipo ("Inscripción", "Nota" o "Rayado").
static func kind_key(e: Dictionary) -> String:
	match str(e.get("tipo", "nota")):
		"inscripcion":
			return "LORE_KIND_INSCRIPTION"
		"rayado":
			return "LORE_KIND_SCRATCH"
	return "LORE_KIND_NOTE"
