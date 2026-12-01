class_name Hours
extends RefCounted
## Horario de atención de los locales (data/horarios.json): la tienda de Rosa y la herrería de Bruno abren a una hora
## y cierran a otra. Afuera de horario la puerta está cerrada. Quien atiende vende solo en su local (y Rosa, pociones
## en la posada).

const DATA_PATH: String = "res://data/horarios.json"

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
		for k: String in raw:
			if not k.begins_with("_"):
				_data[k] = raw[k]
	return _data


## Si el lugar tiene horario (los demás están siempre abiertos).
static func has_hours(place: String) -> bool:
	return data().has(place)


static func is_open(place: String, h: float) -> bool:
	if not has_hours(place):
		return true
	var d: Dictionary = data()[place]
	return h >= float(d["abre"]) and h < float(d["cierra"])


static func opens(place: String) -> int:
	return int(data()[place]["abre"])


static func closes(place: String) -> int:
	return int(data()[place]["cierra"])


## "8 a 19" (para el cartel de la puerta y los avisos).
static func text(place: String) -> String:
	return TranslationServer.translate("HOURS_RANGE") % [opens(place), closes(place)]


## El local donde atiende `who` ("" si no atiende en ninguno).
static func shop_of(who: String) -> String:
	for place: String in data():
		if str(data()[place]["quien"]) == who:
			return place
	return ""


## Qué ofrece `who` estando en `here`: "todo" en su local abierto, lo de "tambien" en otros lugares, "" si nada.
static func offer(who: String, here: String, h: float) -> String:
	var shop: String = shop_of(who)
	if shop == "":
		return ""
	if here == shop:
		return "todo" if is_open(shop, h) else ""
	return str((data()[shop].get("tambien", {}) as Dictionary).get(here, ""))
