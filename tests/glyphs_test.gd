extends "res://tests/test_base.gd"
## La letra del juego tiene todos los caracteres que el juego puede mostrar: textos traducidos
## (i18n/textos.csv), cadenas de los scripts de game/ y de los datos (data/, salvo los de arte, que son rutas).
## En la web no hay fuente de respaldo: un carácter que falta sale como ▯ (pasaba con "→" en la herrería).
## También exige que nadie use tamaños de letra fuera de UiText (los únicos nítidos).


func _initialize() -> void:
	var sources: Dictionary = {} # texto -> de dónde sale
	sources[FileAccess.get_file_as_string("res://i18n/textos.csv")] = "i18n/textos.csv"
	for path: String in _files("res://game", ".gd"):
		var text: String = FileAccess.get_file_as_string(path)
		var re := RegEx.create_from_string("\"((?:[^\"\\\n]|\\.)*)\"")
		for m: RegExMatch in re.search_all(text):
			sources[m.get_string(1)] = path.get_file()
	for path: String in _files("res://data", ".json"):
		if not path.begins_with("res://data/art"):
			sources[FileAccess.get_file_as_string(path)] = path.get_file()
	var missing: Dictionary = {} # carácter -> archivos
	var seen: Dictionary = {}
	for text: String in sources:
		for i: int in text.length():
			var code: int = text.unicode_at(i)
			if code < 32:
				continue
			seen[code] = true
			if not UiText.has_char(code):
				var ch: String = String.chr(code)
				if not missing.has(ch):
					missing[ch] = {}
				missing[ch][sources[text]] = true
	for ch: String in missing:
		_check(false, "la fuente no tiene %s (U+%04X), que usa %s" % [ch, ch.unicode_at(0), ", ".join((missing[ch] as Dictionary).keys())])
	_check(missing.is_empty(), "la fuente tiene los %d caracteres distintos de los textos del juego" % seen.size())
	for ch: String in ["→", "✓", "✗", "▶", "á", "ñ", "¿", "¡", "…", "·"]:
		_check(UiText.has_char(ch.unicode_at(0)), "tiene %s" % ch)

	_section("tamaños")
	var re_size := RegEx.create_from_string(r'font_size"?\s*[,=]\s*([0-9]+)|ALIGNMENT_[A-Z]+,\s*-?[0-9.]+,\s*([0-9]+)')
	var bad: Array[String] = []
	for path: String in _files("res://game", ".gd"):
		for m: RegExMatch in re_size.search_all(FileAccess.get_file_as_string(path)):
			bad.append("%s: %s" % [path.get_file(), m.get_string()])
	_check_eq(bad, [] as Array[String], "los tamaños de letra salen de UiText (SIZE o BIG)")
	_finish()


func _files(dir: String, ext: String) -> Array[String]:
	var out: Array[String] = []
	for f: String in DirAccess.get_files_at(dir):
		if f.ends_with(ext):
			out.append(dir.path_join(f))
	for d: String in DirAccess.get_directories_at(dir):
		out.append_array(_files(dir.path_join(d), ext))
	return out
