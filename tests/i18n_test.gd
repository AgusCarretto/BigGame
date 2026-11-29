extends "res://tests/test_base.gd"
## Cada clave del CSV tiene inglés y español, y cada tr("CLAVE") del juego existe en el CSV.

const CSV_PATH: String = "res://i18n/textos.csv"


func _initialize() -> void:
	var keys: Dictionary = {}
	var file := FileAccess.open(CSV_PATH, FileAccess.READ)
	var header: PackedStringArray = file.get_csv_line()
	_check_eq(Array(header), ["keys", "en", "es"], "columnas keys,en,es")
	while not file.eof_reached():
		var row: PackedStringArray = file.get_csv_line()
		if row.size() < 1 or row[0] == "":
			continue
		keys[row[0]] = true
		_check(row.size() == 3 and row[1].strip_edges() != "" and row[2].strip_edges() != "", "%s tiene en y es" % row[0])
	var regex := RegEx.create_from_string(r'tr\(\s*"([A-Z0-9_]+)"')
	for path: String in _scripts("res://game"):
		var text: String = FileAccess.get_file_as_string(path)
		for m: RegExMatch in regex.search_all(text):
			_check(keys.has(m.get_string(1)), "%s: %s está en el CSV" % [path.get_file(), m.get_string(1)])
	TranslationServer.set_locale("es")
	_check_eq(TranslationServer.translate("RETRY"), "Reintentar", "traducción al español cargada")
	TranslationServer.set_locale("en")
	_check_eq(TranslationServer.translate("RETRY"), "Try again", "traducción al inglés cargada")
	_finish()


func _scripts(dir: String) -> Array[String]:
	var out: Array[String] = []
	for f: String in DirAccess.get_files_at(dir):
		if f.ends_with(".gd") or f.ends_with(".tscn"):
			out.append(dir.path_join(f))
	for d: String in DirAccess.get_directories_at(dir):
		out.append_array(_scripts(dir.path_join(d)))
	return out
