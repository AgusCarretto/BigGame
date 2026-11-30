extends "res://tests/test_base.gd"
## Cada PNG del juego tiene crédito; el protagonista es solo CC0 u OGA-BY; se detectan licencias sin confirmar.


func _initialize() -> void:
	var rows: Array = Credits.load_rows()
	_check(rows.size() > 0, "data/credits.json cargado")
	var by_file: Dictionary = {}
	for r: Dictionary in rows:
		by_file["res://" + str(r["archivo"])] = r

	_section("cada PNG de assets/ tiene crédito")
	var pngs: Array[String] = _files("res://assets", ".png")
	_check(pngs.size() > 0, "hay PNG en assets/")
	var missing: Array[String] = []
	for p: String in pngs:
		if not by_file.has(p):
			missing.append(p)
	_check(missing.is_empty(), "sin crédito: %s" % [missing])

	_section("el protagonista es CC0 u OGA-BY")
	var parts: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/art/parts.json"))
	for capa: Dictionary in parts["chico"]["capas"]:
		for anim: String in capa["anims"]:
			var png: String = capa["anims"][anim]["png"]
			var license: String = by_file.get(png, {}).get("licencia", "")
			_check(Credits.is_free(license), "%s %s: %s" % [capa["id"], anim, license])
			break

	_section("todo el arte es CC0 u OGA-BY (fuentes OFL y arte propio aparte)")
	var blocked: Array[String] = []
	for r: Dictionary in rows:
		var lic: String = r["licencia"]
		var font: bool = lic.begins_with("SIL OFL") and str(r["archivo"]).get_extension() in ["ttf", "otf", "txt"]
		if not (Credits.is_free(lic) or lic == "propio" or font):
			blocked.append("%s (%s)" % [r["archivo"], lic])
	_check(blocked.is_empty(), "sin CC-BY, CC-BY-SA ni GPL: %s" % [blocked])

	_section("licencias sin confirmar")
	var fake: Array = [
		{"archivo": "a.png", "verificacion": "archivo por archivo contra CREDITS"},
		{"archivo": "b.png", "verificacion": "sin confirmar: el zip no trae licencia"},
	]
	var bad: Array = Credits.unconfirmed(fake)
	_check(bad.size() == 1 and bad[0]["archivo"] == "b.png", "detecta la fila sin confirmar")
	_check_eq(Credits.unconfirmed(rows).size(), 0, "el juego no usa nada sin confirmar")
	_finish()


func _files(dir: String, ext: String) -> Array[String]:
	var out: Array[String] = []
	for f: String in DirAccess.get_files_at(dir):
		if f.ends_with(ext):
			out.append(dir.path_join(f))
	for d: String in DirAccess.get_directories_at(dir):
		out.append_array(_files(dir.path_join(d), ext))
	return out
