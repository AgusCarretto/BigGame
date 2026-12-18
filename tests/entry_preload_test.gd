extends "res://tests/test_base.gd"
## R3.11b: la precarga de la casa (EntryPreload, data/precarga.json). La lista existe y está al día: armar Main como al
## terminar el prólogo no carga ninguna textura de assets/ que no esté en ella (si falla, correr tools/precarga.gd).
## Carga de a poco (un rato por cuadro), suelta al terminar y no repite lo que ya está en la caché.


func _initialize() -> void:
	_section("La lista")
	var list: PackedStringArray = EntryPreload.paths("casa")
	_check(list.size() >= 20, "data/precarga.json tiene la casa (%d texturas)" % list.size())
	var missing: Array[String] = []
	for p: String in list:
		if not ResourceLoader.exists(p):
			missing.append(p)
	_check_eq(missing, [], "todas existen")
	_check(list.has("res://assets/lpc/tiles/camas.png"), "con los muebles de la casa (la cama)")
	_check(Array(list).any(func(p: String) -> bool: return p.contains("/body/bodies/")), "y las hojas del personaje")

	_section("Carga de a poco")
	load("res://game/main.tscn")
	EntryPreload.start("casa")
	var queued: int = EntryPreload.pending()
	_check(queued > 0 and queued <= list.size(), "empieza con %d en espera" % queued)
	EntryPreload.step()
	_check(EntryPreload.held() >= 1 and EntryPreload.pending() < queued, "cada paso carga al menos una")
	var steps: int = 1
	var worst: float = 0.0
	while EntryPreload.pending() > 0 and steps < 500:
		var t0: int = Time.get_ticks_usec()
		EntryPreload.step()
		worst = maxf(worst, (Time.get_ticks_usec() - t0) / 1000.0)
		steps += 1
		await process_frame
	_check(steps > 1, "va repartida en varios cuadros (%d)" % steps)
	# Un paso se pasa del presupuesto como mucho por la última textura que cargó.
	_check(worst < EntryPreload.BUDGET_MS + 30.0, "ningún paso traba (el peor, %.1f ms)" % worst)
	_check_eq(EntryPreload.pending(), 0, "termina en %d pasos" % steps)
	_check_eq(EntryPreload.held(), queued, "quedan en memoria hasta que se usen")
	EntryPreload.start("casa")
	_check_eq(EntryPreload.pending(), 0, "pedirla otra vez no repite nada")
	EntryPreload.release()
	_check_eq(EntryPreload.held(), 0, "release suelta todo")
	_check_eq(EntryPreload.place(), "", "y no queda nada pendiente")
	await process_frame

	_section("Está al día")
	# Lo que carga armar Main al terminar el prólogo (partida nueva: tu casa y la creación), menos lo que ya estaba.
	var files: PackedStringArray = []
	_walk("res://assets", files)
	var before: Dictionary = {}
	for f: String in files:
		if ResourceLoader.has_cached(f):
			before[f] = true
	Main.ask_for_hero = true
	Main.fresh_start = true
	Main.awakening = true
	var main: Main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	for i: int in 8:
		await process_frame
	var outside: Array[String] = []
	var loaded: int = 0
	for f: String in files:
		if ResourceLoader.has_cached(f) and not before.has(f):
			loaded += 1
			if not list.has(f):
				outside.append(f)
	_check(loaded > 0, "armar la casa carga texturas (%d)" % loaded)
	_check_eq(outside, [], "todas están en la lista (si no, correr tools/precarga.gd)")
	_check(main.creation.is_open(), "la creación de personaje se abre (un par de cuadros después)")
	main.queue_free()
	await process_frame
	_finish()


func _walk(dir: String, out: PackedStringArray) -> void:
	for f: String in DirAccess.get_files_at(dir):
		if f.get_extension() == "png":
			out.append(dir.path_join(f))
	for d: String in DirAccess.get_directories_at(dir):
		if not d.begins_with("."):
			_walk(dir.path_join(d), out)
