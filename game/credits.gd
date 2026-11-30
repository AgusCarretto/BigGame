class_name Credits
## Créditos de los assets (data/credits.json, lo genera tools/arte/importar.js).

const PATH: String = "res://data/credits.json"
const FREE_PREFIXES: Array[String] = ["CC0", "OGA-BY"]
## Packs comprados o encargados, con la licencia guardada y revisada a mano (docs/licencias/README.md).
const COMMERCIAL: String = "COMERCIAL-VERIFICADA"
## Imágenes generadas y voces TTS de prueba: valen en itch, nunca en una versión final (export_web.ps1 -Final).
const PROVISIONAL: String = "PROVISORIA"
## Las únicas carpetas donde puede haber algo provisorio.
const PROVISIONAL_DIRS: Array[String] = ["assets/prologo/", "assets/voz/"]
const PACKS_PATH: String = "res://docs/licencias/packs.json"
const PACK_FIELDS: Array[String] = ["nombre", "autores", "url", "licencia", "licencia_sha256", "revisado_por", "revisado_el"]
const PACK_PERMITS: Array[String] = ["juegos_comerciales", "play_store", "hecho_con_ia"]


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


static func load_packs(path: String = PACKS_PATH) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed.get("packs", {}) if parsed is Dictionary else {}


## Problemas de un pack comercial (vacío si está bien). Misma lógica que tools/arte/comerciales.js.
static func pack_problems(id: String, pack: Variant) -> Array[String]:
	var out: Array[String] = []
	if not pack is Dictionary:
		out.append("el pack \"%s\" no está en docs/licencias/packs.json" % id)
		return out
	for field: String in PACK_FIELDS:
		if str(pack.get(field, "")).strip_edges().is_empty():
			out.append("%s: falta \"%s\"" % [id, field])
	var permits: Dictionary = pack.get("permite", {})
	var quotes: Dictionary = pack.get("citas", {})
	for permit: String in PACK_PERMITS:
		if permits.get(permit, false) != true:
			out.append("%s: no está revisado que la licencia permita %s" % [id, permit])
		if str(quotes.get(permit, "")).strip_edges().is_empty():
			out.append("%s: falta la cita de la licencia para %s" % [id, permit])
	var license: String = str(pack.get("licencia", ""))
	if not license.is_empty():
		var file: String = "res://" + license
		if not license.begins_with("docs/licencias/") or not FileAccess.file_exists(file):
			out.append("%s: la licencia tiene que estar guardada en docs/licencias/ (%s)" % [id, license])
		elif not str(pack.get("licencia_sha256", "")).is_empty() and FileAccess.get_sha256(file) != str(pack["licencia_sha256"]):
			out.append("%s: %s cambió desde la revisión (sha256 distinto)" % [id, license])
	return out
