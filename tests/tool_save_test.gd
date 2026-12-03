extends "res://tests/test_base.gd"
## Las herramientas (capturas, recorrido, medir FPS) corren con `--script`, como este test, y no pueden tocar la
## partida del jugador (user://save.json), ni leerla ni escribirla, aunque abran ventana o prendan el guardado a
## mano. Con `--ranura=<nombre>` usan una ranura aparte. Ver core/save.gd (_init, may_write).

const SaveScript := preload("res://core/save.gd")


func _initialize() -> void:
	_section("Guardado en una herramienta (--script)")
	_check(SaveScript.is_tool_run(), "este proceso cuenta como herramienta")
	var auto: Node = root.get_node_or_null("Save")
	_check(auto != null and not bool(auto.get("persistence_enabled")), "el autoload Save arranca sin guardado")
	_check(auto != null and not bool(auto.call("may_write", SaveScript.DEFAULT_PATH)), "el autoload no puede escribir la partida del jugador")

	var real: String = ProjectSettings.globalize_path(SaveScript.DEFAULT_PATH)
	var before: String = FileAccess.get_file_as_string(SaveScript.DEFAULT_PATH) if FileAccess.file_exists(SaveScript.DEFAULT_PATH) else "<no hay>"
	var before_time: int = FileAccess.get_modified_time(real) if FileAccess.file_exists(SaveScript.DEFAULT_PATH) else 0

	# Aunque una herramienta prenda el guardado a mano con la ruta de siempre, no escribe ni lee.
	var s: Node = SaveScript.new()
	_check(not bool(s.get("persistence_enabled")), "una instancia nueva tampoco guarda")
	s.set("persistence_enabled", true)
	s.set("path", SaveScript.DEFAULT_PATH)
	s.call("register_section", "prueba", func() -> Dictionary: return {"pisado": true}, func(_d: Dictionary) -> void: pass)
	_check(not bool(s.call("save_now")), "save_now con la ruta del jugador no escribe")
	_check(not bool(s.call("load_from_disk")), "load_from_disk con la ruta del jugador no lee")
	var after: String = FileAccess.get_file_as_string(SaveScript.DEFAULT_PATH) if FileAccess.file_exists(SaveScript.DEFAULT_PATH) else "<no hay>"
	_check(after == before, "la partida del jugador quedó igual byte a byte")
	if before_time != 0:
		_check_eq(FileAccess.get_modified_time(real), before_time, "ni siquiera cambió la fecha del archivo")

	# Una ranura aparte sí guarda (y en otro archivo).
	var slot_path: String = SaveScript.slot_path("prueba_herramienta")
	_check(slot_path != SaveScript.DEFAULT_PATH and slot_path.begins_with("user://save_"), "la ranura es otro archivo")
	s.set("path", slot_path)
	_check(bool(s.call("save_now")), "en la ranura aparte sí guarda")
	_check(FileAccess.file_exists(slot_path), "el archivo de la ranura existe")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(slot_path))
	s.free()

	_section("Las herramientas no esquivan la regla")
	var dir := DirAccess.open("res://tools")
	var tools: int = 0
	for f: String in dir.get_files():
		if not f.ends_with(".gd"):
			continue
		var src: String = FileAccess.get_file_as_string("res://tools/" + f)
		if not src.begins_with("extends SceneTree"):
			continue
		tools += 1
		_check(not src.contains("persistence_enabled = true"), "%s no prende el guardado" % f)
		_check(not src.contains("user://save.json") and not src.contains("DEFAULT_PATH"), "%s no apunta a la partida del jugador" % f)
		_check(not src.contains(".path ="), "%s no cambia la ruta del guardado" % f)
	_check(tools >= 5, "se revisaron las herramientas (%d)" % tools)
	_finish()
