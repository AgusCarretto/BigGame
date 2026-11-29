class_name Credits
## Créditos de los assets (data/credits.json, lo genera tools/arte/importar.js).

const PATH: String = "res://data/credits.json"
const FREE_PREFIXES: Array[String] = ["CC0", "OGA-BY"]


static func load_rows(path: String = PATH) -> Array:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Array else []


## Filas cuya licencia todavía no se confirmó (bloquean el export).
static func unconfirmed(rows: Array) -> Array:
	return rows.filter(func(r: Dictionary) -> bool: return str(r.get("verificacion", "")).to_lower().begins_with("sin confirmar"))


static func is_free(license: String) -> bool:
	for prefix: String in FREE_PREFIXES:
		if license.begins_with(prefix):
			return true
	return false
