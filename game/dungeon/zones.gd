class_name Zones
## Zonas de la mazmorra (data/zonas.json): bloques de pisos con un jefe al final. La boca de la mazmorra deja bajar
## al comienzo de cada zona alcanzada (Progress.zones); una zona se alcanza al vencer al jefe de la anterior.
## Los tests cambian los datos con `set_data`.

const DATA_PATH: String = "res://data/zonas.json"

static var _data: Array = []


static func all() -> Array:
	if _data.is_empty():
		_data = (JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH)) as Dictionary)["zonas"]
	return _data


## Para los tests: otras zonas (vacío vuelve a leer el archivo).
static func set_data(zones: Array) -> void:
	_data = zones.duplicate(true)


static func get_zone(id: int) -> Dictionary:
	for z: Dictionary in all():
		if int(z["id"]) == id:
			return z
	return {}


## Las zonas a las que se puede bajar desde la boca, en orden. La 1 siempre.
static func unlocked() -> Array:
	var out: Array = []
	for z: Dictionary in all():
		if int(z["id"]) == 1 or Progress.zones.has(int(z["id"])):
			out.append(z)
	return out


static func start_floor(id: int) -> int:
	return int(get_zone(id).get("piso_inicio", 1))


## Zona de un piso (0 si ninguna).
static func of_floor(floor_n: int) -> int:
	for z: Dictionary in all():
		var a: int = int(z["piso_inicio"])
		if floor_n >= a and floor_n < a + int(z["pisos"]):
			return int(z["id"])
	return 0


## Al vencer al jefe del último piso de una zona se alcanza la siguiente (si existe). Devuelve su id o 0.
static func on_boss_defeated(floor_n: int) -> int:
	var z: Dictionary = get_zone(of_floor(floor_n))
	if z.is_empty() or floor_n != int(z["piso_inicio"]) + int(z["pisos"]) - 1:
		return 0
	var next: Dictionary = get_zone(int(z["id"]) + 1)
	if next.is_empty() or Progress.zones.has(int(next["id"])):
		return 0
	Progress.zones.append(int(next["id"]))
	return int(next["id"])
