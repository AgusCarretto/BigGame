extends "res://tests/test_base.gd"
## Cada PNG del juego tiene crédito; el protagonista es solo CC0 u OGA-BY; se detectan licencias sin confirmar;
## los packs comerciales (COMERCIAL-VERIFICADA) tienen su licencia guardada, revisada y con los tres permisos.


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

	_section("todo el arte es CC0, OGA-BY o COMERCIAL-VERIFICADA (fuentes OFL y arte propio aparte)")
	var packs: Dictionary = Credits.load_packs()
	var blocked: Array[String] = []
	var unverified: Array[String] = []
	for r: Dictionary in rows:
		var lic: String = r["licencia"]
		var font: bool = lic.begins_with("SIL OFL") and str(r["archivo"]).get_extension() in ["ttf", "otf", "txt"]
		if lic == Credits.COMMERCIAL:
			var pack_id: String = str(r.get("pack", ""))
			for problem: String in Credits.pack_problems(pack_id, packs.get(pack_id)):
				unverified.append("%s: %s" % [r["archivo"], problem])
		elif not (Credits.is_free(lic) or lic == "propio" or font or lic == Credits.PROVISIONAL):
			blocked.append("%s (%s)" % [r["archivo"], lic])
	_check(blocked.is_empty(), "sin CC-BY, CC-BY-SA ni GPL: %s" % [blocked])
	_check(unverified.is_empty(), "los packs comerciales están verificados: %s" % [unverified])

	_section("packs comerciales: licencia guardada, revisada y con los tres permisos")
	for pack_id: String in packs:
		_check_eq(Credits.pack_problems(pack_id, packs[pack_id]).size(), 0, "pack %s" % pack_id)
	var readme: String = "docs/licencias/README.md"
	var ok_pack: Dictionary = {
		"nombre": "Pack de prueba", "autores": "Alguien", "url": "https://example.com",
		"licencia": readme, "licencia_sha256": FileAccess.get_sha256("res://" + readme),
		"permite": {"juegos_comerciales": true, "play_store": true, "hecho_con_ia": true},
		"citas": {"juegos_comerciales": "a", "play_store": "b", "hecho_con_ia": "c"},
		"revisado_por": "yo", "revisado_el": "2026-11-30",
	}
	_check_eq(Credits.pack_problems("ok", ok_pack).size(), 0, "un pack completo pasa")
	var no_ai: Dictionary = ok_pack.duplicate(true)
	no_ai["permite"]["hecho_con_ia"] = false
	_check_eq(Credits.pack_problems("no_ai", no_ai).size(), 1, "si no permite IA, falla")
	var no_quote: Dictionary = ok_pack.duplicate(true)
	no_quote["citas"].erase("play_store")
	_check_eq(Credits.pack_problems("no_quote", no_quote).size(), 1, "sin la cita de un permiso, falla")
	var changed: Dictionary = ok_pack.duplicate(true)
	changed["licencia_sha256"] = "0".repeat(64)
	_check_eq(Credits.pack_problems("changed", changed).size(), 1, "si la licencia cambió (sha256), falla")
	var outside: Dictionary = ok_pack.duplicate(true)
	outside["licencia"] = "CLAUDE.md"
	_check_eq(Credits.pack_problems("outside", outside).size(), 1, "una licencia fuera de docs/licencias/ falla")
	_check(not Credits.pack_problems("nada", null).is_empty(), "un pack que no está en packs.json falla")

	_section("licencias sin confirmar")
	var fake: Array = [
		{"archivo": "a.png", "verificacion": "archivo por archivo contra CREDITS"},
		{"archivo": "b.png", "verificacion": "sin confirmar: el zip no trae licencia"},
	]
	var bad: Array = Credits.unconfirmed(fake)
	_check(bad.size() == 1 and bad[0]["archivo"] == "b.png", "detecta la fila sin confirmar")
	_check_eq(Credits.unconfirmed(rows).size(), 0, "el juego no usa nada sin confirmar")

	_section("provisorios: solo imágenes generadas y voces TTS, y el export final no los deja pasar")
	var prov: Array = rows.filter(func(r: Dictionary) -> bool: return r["licencia"] == Credits.PROVISIONAL)
	var misplaced: Array = prov.filter(func(r: Dictionary) -> bool: return not Credits.PROVISIONAL_DIRS.any(func(d: String) -> bool: return str(r["archivo"]).begins_with(d)))
	_check_eq(misplaced, [], "los provisorios están en assets/prologo/ o assets/voz/")
	var jpgs: Array[String] = _files("res://assets", ".jpg")
	_check(jpgs.all(func(p: String) -> bool: return by_file.has(p)), "cada JPG tiene crédito")
	var out: Array = []
	var code: int = OS.execute("node", [ProjectSettings.globalize_path("res://tools/arte/importar.js"), "--check", "--final"], out, true)
	if code == -1:
		print("  (sin node: no se prueba el chequeo final)")
	else:
		_check_eq(code != 0, not prov.is_empty(), "con %d provisorios, importar.js --check --final %s" % [prov.size(), "falla" if not prov.is_empty() else "pasa"])
	_finish()


func _files(dir: String, ext: String) -> Array[String]:
	var out: Array[String] = []
	for f: String in DirAccess.get_files_at(dir):
		if f.ends_with(ext):
			out.append(dir.path_join(f))
	for d: String in DirAccess.get_directories_at(dir):
		out.append_array(_files(dir.path_join(d), ext))
	return out
